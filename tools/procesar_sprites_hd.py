"""Procesador profesional de assets HD para Entre Acequias (v4.2.0).
Convierte los JPG crudos generados (sobre fondo magenta #FF00FF o retratos 1:1)
a sprites PNG HD transparentes sin halos (flood-fill chroma-key + despill + tight crop),
deriva las 4 estaciones para Álamos y Manzanos HD y los guarda en godot_project/assets/sprites_hd/.
Usa únicamente Python estándar + numpy + ffmpeg (sin Pillow).
"""
from __future__ import annotations

import pathlib
import subprocess
import struct
import zlib
from collections import deque
import numpy as np

BRAIN = pathlib.Path(r"C:\Users\Ivan Hoyos\.gemini\antigravity\brain\e32f58db-6d14-43d2-9811-6833aaad8dd9")
OUT_HD = pathlib.Path(r"C:\Users\Ivan Hoyos\Documents\Entre-Acequias-1.1\godot_project\assets\sprites_hd")
OUT_HD.mkdir(parents=True, exist_ok=True)


def cargar_rgba(ruta: pathlib.Path, ancho_dst: int | None = None, alto_dst: int | None = None) -> np.ndarray:
    """Decodifica cualquier imagen a numpy RGBA uint8 usando ffmpeg."""
    # Obtener dimensiones originales con ffprobe
    if ancho_dst is None or alto_dst is None:
        pr = subprocess.run(
            ["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=s=x:p=0", str(ruta)],
            capture_output=True, text=True, check=True,
        )
        w, h = [int(x) for x in pr.stdout.strip().split("x")]
    else:
        w, h = ancho_dst, alto_dst
    vf = f"scale={w}:{h}:flags=lanczos" if (ancho_dst is not None) else "null"
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(ruta), "-vf", vf, "-f", "rawvideo", "-pix_fmt", "rgba", "-"],
        capture_output=True, check=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.uint8).reshape((h, w, 4)).copy()


def guardar_png(arr: np.ndarray, ruta: pathlib.Path) -> None:
    """Guarda un array numpy (H, W, 4) uint8 como PNG RGBA comprimido."""
    h, w, _ = arr.shape
    raw_rows = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))

    def _chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + _chunk(b"IHDR", ihdr) + _chunk(b"IDAT", zlib.compress(raw_rows, 9)) + _chunk(b"IEND", b"")
    ruta.write_bytes(png)


def escalar_rgba(arr: np.ndarray, nuevo_w: int, nuevo_h: int) -> np.ndarray:
    """Escala RGBA uint8 con filtro Lanczos nítido vía ffmpeg."""
    h, w, _ = arr.shape
    if h == nuevo_h and w == nuevo_w:
        return arr
    raw = subprocess.run(
        [
            "ffmpeg", "-v", "error",
            "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{w}x{h}", "-i", "-",
            "-vf", f"scale={nuevo_w}:{nuevo_h}:flags=lanczos",
            "-f", "rawvideo", "-pix_fmt", "rgba", "-",
        ],
        input=arr.tobytes(), capture_output=True, check=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.uint8).reshape((nuevo_h, nuevo_w, 4)).copy()


def chroma_key_magenta(arr: np.ndarray) -> np.ndarray:
    """Elimina fondo magenta (#FF00FF) con flood-fill conectado al borde + despill de halos."""
    h, w, _ = arr.shape
    r = arr[:, :, 0].astype(np.int16)
    g = arr[:, :, 1].astype(np.int16)
    b = arr[:, :, 2].astype(np.int16)

    # Máscara generosa de candidatos magenta (cubre compresión JPEG cerca del borde)
    # Nota: el magenta puro tiene R alto, B alto y G mucho más bajo que min(R, B)
    min_rb = np.minimum(r, b)
    es_magenta = (min_rb - g > 48) & (r > 130) & (b > 130) & (np.abs(r - b) < 85)

    # También incluir huecos internos puros (#FF00FF muy cercano) como el interior de cercos/rejas/patas!
    es_magenta_puro = (r > 195) & (b > 195) & (g < 85) & (np.abs(r - b) < 55)

    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if es_magenta[0, x]:
            bg[0, x] = True
            q.append((0, x))
        if es_magenta[h - 1, x]:
            bg[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if es_magenta[y, 0]:
            bg[y, 0] = True
            q.append((y, 0))
        if es_magenta[y, w - 1]:
            bg[y, w - 1] = True
            q.append((y, w - 1))

    # Flood-fill 4-conectado desde los bordes
    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx] and es_magenta[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))

    # Sumar huecos de magenta (entre patas de cisterna, barandas, tejido de gallinero, ramas de árbol)
    es_magenta_hueco = (min_rb - g > 38) & (r > 135) & (b > 135) & (np.abs(r - b) < 75)
    bg |= es_magenta_puro | es_magenta_hueco

    # Dilatar 2 veces para limpiar compresión JPEG magenta del contorno
    for thr in (26, 16):
        pad = np.pad(bg, 1, mode="constant", constant_values=True)
        vecino_bg = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
        halo = vecino_bg & (~bg) & (min_rb - g > thr) & (b > g + 10)
        bg |= halo

    out = arr.copy()
    out[bg, 3] = 0

    # Segundo pase de despill suave en el nuevo borde de 1 px (quitar tono rosado residual sin borrar contorno)
    pad2 = np.pad(bg, 1, mode="constant", constant_values=True)
    borde = (pad2[:-2, 1:-1] | pad2[2:, 1:-1] | pad2[1:-1, :-2] | pad2[1:-1, 2:]) & (~bg)
    spill = borde & (min_rb > g + 8)
    # Neutralizar exceso de magenta llevando R y B hacia el tono oscuro cálido del contorno
    ys, xs = np.where(spill)
    for y, x in zip(ys, xs):
        rv, gv, bv = int(out[y, x, 0]), int(out[y, x, 1]), int(out[y, x, 2])
        exceso = min(rv, bv) - gv
        if exceso > 18:
            # Oscurecer suavemente a contorno café/neutro y reducir ligeramente alpha
            out[y, x, 0] = max(24, rv - int(exceso * 0.72))
            out[y, x, 2] = max(24, bv - int(exceso * 0.85))
            out[y, x, 3] = 215 if exceso < 42 else 140

    # Recorte ajustado al contenido opaco (tight crop con margen de 2 px)
    mask_vis = out[:, :, 3] > 20
    ys_v, xs_v = np.where(mask_vis)
    if len(ys_v) == 0:
        return out
    y0, y1 = max(0, int(ys_v.min()) - 2), min(h, int(ys_v.max()) + 3)
    x0, x1 = max(0, int(xs_v.min()) - 2), min(w, int(xs_v.max()) + 3)
    return out[y0:y1, x0:x1].copy()


def _buscar_raw(nombre_raw: str) -> pathlib.Path:
    candidatos = sorted(BRAIN.glob(f"{nombre_raw}*.jpg"), key=lambda p: p.stat().st_mtime)
    if not candidatos:
        raise FileNotFoundError(f"No se encontró imagen raw con prefijo: {nombre_raw}")
    return candidatos[-1]


def _limpiar_borde_post_escala(esc: np.ndarray) -> np.ndarray:
    """Limpia alpha débil y elimina cualquier halo magenta residual tras reescalado Lanczos."""
    a = esc[:, :, 3]
    esc[a < 105, 3] = 0
    bg_post = esc[:, :, 3] == 0
    pad_p = np.pad(bg_post, 1, mode="constant", constant_values=True)
    borde_p = (pad_p[:-2, 1:-1] | pad_p[2:, 1:-1] | pad_p[1:-1, :-2] | pad_p[1:-1, 2:]) & (~bg_post)
    rp = esc[:, :, 0].astype(np.int16)
    gp = esc[:, :, 1].astype(np.int16)
    bp = esc[:, :, 2].astype(np.int16)
    mrb_p = np.minimum(rp, bp)
    # Quitar píxeles fucsia/violeta del borde o hendiduras diminutas post-Lanczos (ej. entre brazo y torso)
    fucsia_borde = (borde_p & (mrb_p - gp > 20) & (bp > gp + 12)) | ((~bg_post) & (mrb_p - gp > 32) & (bp > gp + 24) & (rp > gp + 20))
    esc[fucsia_borde, 3] = 0
    bg_post2 = esc[:, :, 3] == 0
    pad_p2 = np.pad(bg_post2, 1, mode="constant", constant_values=True)
    borde_p2 = (pad_p2[:-2, 1:-1] | pad_p2[2:, 1:-1] | pad_p2[1:-1, :-2] | pad_p2[1:-1, 2:]) & (~bg_post2)
    ys_s, xs_s = np.where(borde_p2 & (mrb_p > gp + 6) & (bp > gp + 6))
    for y, x in zip(ys_s, xs_s):
        gv = int(esc[y, x, 1])
        rv = int(esc[y, x, 0])
        bv = int(esc[y, x, 2])
        ex = min(rv, bv) - gv
        esc[y, x, 0] = max(22, rv - int(ex * 0.78))
        esc[y, x, 2] = max(18, bv - int(ex * 0.92))
    a2 = esc[:, :, 3]
    esc[(a2 >= 105) & (a2 < 215), 3] = 225
    esc[a2 >= 215, 3] = 255
    return esc


def procesar_retrato(nombre_raw: str, nombre_dst: str, tam: int = 160) -> None:
    ruta_src = _buscar_raw(nombre_raw)
    arr = cargar_rgba(ruta_src, tam, tam)
    # Marco biselado dorado artesanal de 3 px estilo RPG cozy
    arr[0:2, :, :3] = [246, 185, 75]
    arr[-2:, :, :3] = [148, 102, 34]
    arr[:, 0:2, :3] = [246, 185, 75]
    arr[:, -2:, :3] = [148, 102, 34]
    arr[2:3, 2:-2, :3] = [56, 42, 26]
    arr[-3:-2, 2:-2, :3] = [56, 42, 26]
    arr[2:-2, 2:3, :3] = [56, 42, 26]
    arr[2:-2, -3:-2, :3] = [56, 42, 26]
    arr[:, :, 3] = 255
    dst = OUT_HD / nombre_dst
    guardar_png(arr, dst)
    print(f"RETRATO HD OK: {nombre_dst} ({tam}x{tam}, {dst.stat().st_size/1024:.1f} KB)")


def procesar_edificio(nombre_raw: str, nombre_dst: str, ancho_objetivo: int) -> np.ndarray:
    ruta_src = _buscar_raw(nombre_raw)
    raw = cargar_rgba(ruta_src)
    rec = chroma_key_magenta(raw)
    h, w, _ = rec.shape
    alto_obj = max(32, int(round(h * (ancho_objetivo / float(w)))))
    esc = _limpiar_borde_post_escala(escalar_rgba(rec, ancho_objetivo, alto_obj))
    dst = OUT_HD / nombre_dst
    guardar_png(esc, dst)
    print(f"EDIFICIO HD OK: {nombre_dst} ({ancho_objetivo}x{alto_obj}, {dst.stat().st_size/1024:.1f} KB)")
    return esc


def procesar_personaje(nombre_raw: str, nombre_dst: str, alto_objetivo: int = 128) -> np.ndarray:
    ruta_src = _buscar_raw(nombre_raw)
    raw = cargar_rgba(ruta_src)
    rec = chroma_key_magenta(raw)
    h, w, _ = rec.shape
    ancho_obj = max(24, int(round(w * (alto_objetivo / float(h)))))
    esc = _limpiar_borde_post_escala(escalar_rgba(rec, ancho_obj, alto_objetivo))
    dst = OUT_HD / nombre_dst
    guardar_png(esc, dst)
    print(f"PERSONAJE HD OK: {nombre_dst} ({ancho_obj}x{alto_objetivo}, {dst.stat().st_size/1024:.1f} KB)")
    return esc


def crear_horno_encendido(oven_rgba: np.ndarray, nombre_dst: str = "oven_lit_hd.png") -> np.ndarray:
    """Ilumina únicamente el interior oscuro de la boca del Horno de barro HD con brasas y fuego cálido."""
    out = oven_rgba.copy().astype(np.float32)
    h, w, _ = out.shape
    yy, xx = np.mgrid[0:h, 0:w]
    # Centro exacto del hueco oscuro de la boca del horno (derecha-centro del domo)
    cx, cy = w * 0.68, h * 0.45
    rx, ry = w * 0.11, h * 0.11
    dist = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    a = out[:, :, 3] > 180
    lum = 0.30 * out[:, :, 0] + 0.59 * out[:, :, 1] + 0.11 * out[:, :, 2]

    # Interior oscuro del hueco (lum < 78) -> brasas naranjas/doradas suaves con degradado orgánico
    f_lum = np.clip((84.0 - lum) / 56.0, 0.0, 1.0)
    f_rad = np.clip(1.0 - dist / 1.05, 0.0, 1.0)
    peso_fuego = np.where(a & (dist < 1.05), f_lum * (f_rad ** 0.7), 0.0)
    # Centro más brillante amarillo-blanco y bordes naranja brasa
    calor_g = 120.0 + 115.0 * f_rad
    calor_b = 20.0 + 75.0 * (f_rad ** 2.0)
    out[:, :, 0] = np.clip(out[:, :, 0] * (1.0 - peso_fuego) + 255.0 * peso_fuego, 0, 255)
    out[:, :, 1] = np.clip(out[:, :, 1] * (1.0 - peso_fuego) + calor_g * peso_fuego, 0, 255)
    out[:, :, 2] = np.clip(out[:, :, 2] * (1.0 - peso_fuego) + calor_b * peso_fuego, 0, 255)

    # Reflejo cálido sutil en el arco de ladrillos inmediatamente adyacente
    halo = a & (dist < 1.55)
    f_h = np.where(halo, np.clip(1.0 - dist / 1.55, 0.0, 1.0) * 0.28 * (1.0 - peso_fuego), 0.0)
    out[:, :, 0] = np.clip(out[:, :, 0] + 90.0 * f_h, 0, 255)
    out[:, :, 1] = np.clip(out[:, :, 1] + 38.0 * f_h, 0, 255)
    out[:, :, 2] = np.clip(out[:, :, 2] - 8.0 * f_h, 0, 255)

    res = np.clip(out, 0, 255).astype(np.uint8)
    dst = OUT_HD / nombre_dst
    guardar_png(res, dst)
    print(f"HORNO ENCENDIDO HD OK: {nombre_dst} ({w}x{h}, {dst.stat().st_size/1024:.1f} KB)")
    return res


def recolorar_estacion_arbol(base_rgba: np.ndarray, estacion: str, es_manzano: bool = False) -> np.ndarray:
    """Deriva variantes de Verano, Otoño e Invierno alterando solo el follaje y conservando el tronco."""
    out = base_rgba.copy()
    a = out[:, :, 3] > 40
    r = out[:, :, 0].astype(np.float32)
    g = out[:, :, 1].astype(np.float32)
    b = out[:, :, 2].astype(np.float32)

    # Detectar follaje (verde dominante o amarillo-verde) vs tronco (rojo > verde y saturación cálida)
    es_hoja = a & ((g >= r * 0.90) & (g > b * 0.98) & (g > 38))
    es_flor = a & (r > 195) & (g > 155) & (b > 150) & (np.abs(r - g) < 55)

    if estacion == "verano":
        # Verde frondoso intenso y soleado; en manzano convertir flores en manzanitas rojas!
        out[es_hoja, 0] = np.clip(r[es_hoja] * 0.86, 0, 255).astype(np.uint8)
        out[es_hoja, 1] = np.clip(g[es_hoja] * 1.06, 0, 255).astype(np.uint8)
        out[es_hoja, 2] = np.clip(b[es_hoja] * 0.82, 0, 255).astype(np.uint8)
        if es_manzano:
            out[es_flor, 0] = np.clip(r[es_flor] * 1.05, 0, 255).astype(np.uint8)
            out[es_flor, 1] = np.clip(g[es_flor] * 0.34, 0, 255).astype(np.uint8)
            out[es_flor, 2] = np.clip(b[es_flor] * 0.28, 0, 255).astype(np.uint8)
    elif estacion == "otono":
        # Dorado patagónico luminoso + ámbar y cobrizo en sombras
        lum = 0.30 * r + 0.59 * g + 0.11 * b
        out[es_hoja, 0] = np.clip(lum[es_hoja] * 1.38 + 26.0, 0, 255).astype(np.uint8)
        out[es_hoja, 1] = np.clip(lum[es_hoja] * 0.94 + 4.0, 0, 255).astype(np.uint8)
        out[es_hoja, 2] = np.clip(lum[es_hoja] * 0.28, 0, 255).astype(np.uint8)
        if es_manzano:
            out[es_flor, 0] = np.clip(r[es_flor] * 0.96, 0, 255).astype(np.uint8)
            out[es_flor, 1] = np.clip(g[es_flor] * 0.62, 0, 255).astype(np.uint8)
            out[es_flor, 2] = np.clip(b[es_flor] * 0.22, 0, 255).astype(np.uint8)
    elif estacion == "invierno":
        # Follaje frío invernal gris-azulado con escarcha blanca en zonas altas/brillantes
        lum = 0.30 * r + 0.59 * g + 0.11 * b
        escarcha = es_hoja & (lum > 118.0)
        frio = es_hoja & (~escarcha)
        out[frio, 0] = np.clip(lum[frio] * 0.78 + 10.0, 0, 255).astype(np.uint8)
        out[frio, 1] = np.clip(lum[frio] * 0.92 + 16.0, 0, 255).astype(np.uint8)
        out[frio, 2] = np.clip(lum[frio] * 1.05 + 26.0, 0, 255).astype(np.uint8)
        out[escarcha, 0] = np.clip(lum[escarcha] * 1.25 + 48.0, 0, 255).astype(np.uint8)
        out[escarcha, 1] = np.clip(lum[escarcha] * 1.28 + 54.0, 0, 255).astype(np.uint8)
        out[escarcha, 2] = np.clip(lum[escarcha] * 1.32 + 64.0, 0, 255).astype(np.uint8)
        if es_manzano:
            out[es_flor, 0] = 228
            out[es_flor, 1] = 238
            out[es_flor, 2] = 248
    return out


def main() -> None:
    # 1. 5 Retratos HD 160x160
    procesar_retrato("raw_portrait_granjero", "portrait_granjero_hd.png", 160)
    procesar_retrato("raw_portrait_luz", "portrait_luz_hd.png", 160)
    procesar_retrato("raw_portrait_malena", "portrait_malena_hd.png", 160)
    procesar_retrato("raw_portrait_ramiro", "portrait_ramiro_hd.png", 160)
    procesar_retrato("raw_portrait_nadia", "portrait_nadia_hd.png", 160)

    # 2. Edificios Heroicos Isométricos, Maquinaria e Instalaciones HD (2x densidad de píxeles)
    procesar_edificio("raw_house_hd", "house_hd.png", 340)
    procesar_edificio("raw_shed_hd", "shed_hd.png", 320)
    procesar_edificio("raw_cistern_hd", "cistern_hd.png", 210)
    procesar_edificio("raw_coop_hd", "coop_hd.png", 256)
    procesar_edificio("raw_jam_house_hd", "jam_house_hd.png", 256)
    procesar_edificio("raw_winery_hd", "winery_hd.png", 264)
    oven_base = procesar_edificio("raw_oven_hd", "oven_hd.png", 240)
    crear_horno_encendido(oven_base, "oven_lit_hd.png")
    procesar_edificio("raw_windmill_hd", "windmill_hd.png", 180)
    procesar_edificio("raw_tractor_hd", "tractor_hd.png", 184)
    procesar_edificio("raw_apiary_hd", "apiary_hd.png", 128)

    # 3. Álamo y Manzano HD en las 4 estaciones (8 sprites HD)
    poplar_prim = procesar_edificio("raw_poplar_hd", "tree_primavera_hd.png", 92)
    for est in ("verano", "otono", "invierno"):
        v_est = recolorar_estacion_arbol(poplar_prim, est, es_manzano=False)
        dst = OUT_HD / f"tree_{est}_hd.png"
        guardar_png(v_est, dst)
        print(f"ALAMO HD OK: {dst.name} ({dst.stat().st_size/1024:.1f} KB)")

    apple_prim = procesar_edificio("raw_apple_tree_hd", "apple_tree_primavera_hd.png", 128)
    for est in ("verano", "otono", "invierno"):
        v_est = recolorar_estacion_arbol(apple_prim, est, es_manzano=True)
        dst = OUT_HD / f"apple_tree_{est}_hd.png"
        guardar_png(v_est, dst)
        print(f"MANZANO HD OK: {dst.name} ({dst.stat().st_size/1024:.1f} KB)")

    # 4. Personajes Cuerpo Entero y Mascota Pampa HD (v4.7.0 — identidad 100% unificada en las 4 direcciones)
    av_s = procesar_personaje("raw_avatar_s_hd", "avatar_s_hd.png", 128)
    procesar_personaje("raw_avatar_n_hd", "avatar_n_hd.png", 128)
    # avatar_e y avatar_o derivan del MISMO protagonista (avatar_s 3/4 derecha y su espejo izquierda)
    # para garantizar 100% coherencia facial, de ropa y proporciones entre reposo y movimiento.
    dst_e = OUT_HD / "avatar_e_hd.png"
    guardar_png(av_s, dst_e)
    print(f"PERSONAJE HD OK: avatar_e_hd.png ({av_s.shape[1]}x{av_s.shape[0]}, {dst_e.stat().st_size/1024:.1f} KB)")
    av_o = np.ascontiguousarray(av_s[:, ::-1, :])
    dst_o = OUT_HD / "avatar_o_hd.png"
    guardar_png(av_o, dst_o)
    print(f"PERSONAJE HD OK: avatar_o_hd.png ({av_o.shape[1]}x{av_o.shape[0]}, {dst_o.stat().st_size/1024:.1f} KB)")

    procesar_personaje("raw_worker_luz_hd", "worker_luz_hd.png", 124)
    procesar_personaje("raw_worker_malena_hd", "worker_malena_hd.png", 122)
    procesar_personaje("raw_worker_ramiro_hd_v2", "worker_ramiro_hd.png", 130)
    procesar_personaje("raw_worker_nadia_hd", "worker_nadia_hd.png", 124)
    procesar_edificio("raw_pampa_hd", "pet_pampa_hd.png", 96)

    total_kb = sum(p.stat().st_size for p in OUT_HD.glob("*.png")) / 1024.0
    print(f"\nTOTAL SPRITES HD: {len(list(OUT_HD.glob('*.png')))} PNG ({total_kb:.1f} KB)")


if __name__ == "__main__":
    main()
