"""Generador de Mapas PBR 2D (Normal + Specular para CanvasTexture + DirectionalLight2D)
y Retrato HD Coherente del Protagonista (v5.0.0 · Bloque B + Pipeline 2.5D HD).

1. Regenera portrait_granjero_hd.png (160x160) directamente desde raw_avatar_s_hd
   para que el retrato del HUD sea 100% idéntico al protagonista joven en el mapa.
2. Genera mapas normales tangentes (*_n.png) y mapas especulares (*_s.png)
   para los edificios, maquinaria y árboles heroicos HD en godot_project/assets/sprites_pbr/.

Usa únicamente Python estándar + numpy + ffmpeg (sin Pillow).
"""
from __future__ import annotations

import pathlib
import sys
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import procesar_sprites_hd as base_hd

OUT_HD = base_hd.OUT_HD
OUT_PBR = pathlib.Path(r"C:\Users\Ivan Hoyos\Documents\Entre-Acequias-1.1\godot_project\assets\sprites_pbr")
OUT_PBR.mkdir(parents=True, exist_ok=True)
OUT_BASE = pathlib.Path(r"C:\Users\Ivan Hoyos\Documents\Entre-Acequias-1.1\godot_project\assets\sprites")


def _blur_2d(img: np.ndarray, radio: int) -> np.ndarray:
    if radio <= 0:
        return img
    k = radio * 2 + 1
    p = np.pad(img, ((radio, radio), (0, 0)), mode="edge")
    cs = np.cumsum(np.pad(p, ((1, 0), (0, 0)), mode="constant"), axis=0)
    by = (cs[k:] - cs[:-k]) / float(k)
    p2 = np.pad(by, ((0, 0), (radio, radio)), mode="edge")
    cs2 = np.cumsum(np.pad(p2, ((0, 0), (1, 0)), mode="constant"), axis=1)
    return (cs2[:, k:] - cs2[:, :-k]) / float(k)


def regenerar_retrato_granjero_coherente() -> None:
    """Construye portrait_granjero_hd.png (160x160) desde raw_avatar_s_hd sobre fondo cálido del Alto Valle."""
    raw = base_hd.cargar_rgba(base_hd._buscar_raw("raw_avatar_s_hd"))
    rec = base_hd.chroma_key_magenta(raw)
    h, w, _ = rec.shape

    # Encuadre tipo busto/retrato (cabeza, sombrero de paja y hombros con tiradores marrones)
    y0 = 0
    y1 = int(h * 0.54)
    # Centrar horizontalmente en cuadrado con margen amable
    lado = max(y1 - y0, int(w * 1.12))
    lienzo = np.zeros((lado, lado, 4), dtype=np.float32)

    # Fondo pictórico cálido de galería y prado del Alto Valle (coherente con los otros 4 retratos HD)
    yy, xx = np.mgrid[0:lado, 0:lado].astype(np.float32)
    u = xx / float(lado)
    v = yy / float(lado)
    # Cielo dorado cálido arriba -> bardas suaves -> prado verde soleado abajo
    c_top = np.array([242.0, 214.0, 152.0], dtype=np.float32)
    c_mid = np.array([204.0, 168.0, 114.0], dtype=np.float32)
    c_bot = np.array([116.0, 142.0, 74.0], dtype=np.float32)
    t1 = np.clip(v / 0.58, 0.0, 1.0)
    t2 = np.clip((v - 0.52) / 0.48, 0.0, 1.0)
    for c in range(3):
        bg = c_top[c] * (1.0 - t1) + c_mid[c] * t1
        bg = bg * (1.0 - t2) + c_bot[c] * t2
        # Halo solar cálido detrás del sombrero + poste de madera sutil a la izquierda
        sol = np.exp(-(((u - 0.78) ** 2 + (v - 0.24) ** 2) / 0.14)) * 38.0
        lienzo[:, :, c] = np.clip(bg + sol, 0.0, 255.0)
    # Viga/poste cálido de la galería en el borde izquierdo (toque de profundidad)
    poste = (u < 0.14)
    col_mad = [126.0, 84.0, 52.0]
    for c in range(3):
        grad_m = 0.80 + 0.30 * np.clip(u / 0.14, 0.0, 1.0)
        lienzo[:, :, c] = np.where(poste, np.clip(col_mad[c] * grad_m, 0.0, 255.0), lienzo[:, :, c])
    # Viñeta interior suave
    dist_c = np.sqrt((u - 0.5) ** 2 + (v - 0.5) ** 2)
    vin = 1.0 - np.clip((dist_c - 0.35) * 0.45, 0.0, 0.22)
    for c in range(3):
        lienzo[:, :, c] *= vin
    lienzo[:, :, 3] = 255.0

    # Componer el busto del protagonista joven centrado (deja aire arriba del sombrero)
    busto = rec[y0:y1, :, :]
    bh, bw, _ = busto.shape
    off_x = (lado - bw) // 2
    off_y = lado - bh
    sx0 = max(0, -off_x)
    dx0 = max(0, off_x)
    ancho_c = min(bw - sx0, lado - dx0)
    sy0 = max(0, -off_y)
    dy0 = max(0, off_y)
    alto_c = min(bh - sy0, lado - dy0)

    src_sub = busto[sy0:sy0 + alto_c, sx0:sx0 + ancho_c].astype(np.float32)
    a = src_sub[:, :, 3:4] / 255.0
    dst_sub = lienzo[dy0:dy0 + alto_c, dx0:dx0 + ancho_c, :3]
    lienzo[dy0:dy0 + alto_c, dx0:dx0 + ancho_c, :3] = src_sub[:, :, :3] * a + dst_sub * (1.0 - a)

    u8 = np.clip(lienzo, 0, 255).astype(np.uint8)
    u8[:, :, 3] = 255
    ret_160 = base_hd.escalar_rgba(u8, 160, 160)
    # Marco biselado dorado artesanal idéntico al de procesar_retrato()
    ret_160[0:2, :, :3] = [246, 185, 75]
    ret_160[-2:, :, :3] = [148, 102, 34]
    ret_160[:, 0:2, :3] = [246, 185, 75]
    ret_160[:, -2:, :3] = [148, 102, 34]
    ret_160[2:3, 2:-2, :3] = [56, 42, 26]
    ret_160[-3:-2, 2:-2, :3] = [56, 42, 26]
    ret_160[2:-2, 2:3, :3] = [56, 42, 26]
    ret_160[2:-2, -3:-2, :3] = [56, 42, 26]
    ret_160[:, :, 3] = 255

    dst_hd = OUT_HD / "portrait_granjero_hd.png"
    base_hd.guardar_png(ret_160, dst_hd)
    print(f"RETRATO COHERENTE HD OK: {dst_hd.name} (160x160, {dst_hd.stat().st_size/1024:.1f} KB)")

    # Actualizar también el fallback 48x48 con marco dorado nítido (coherente con v2.9)
    ret_48 = base_hd.escalar_rgba(ret_160, 48, 48)
    ret_48[0:2, :, :3] = [246, 185, 75]
    ret_48[-2:, :, :3] = [148, 102, 34]
    ret_48[:, 0:2, :3] = [246, 185, 75]
    ret_48[:, -2:, :3] = [148, 102, 34]
    ret_48[:, :, 3] = 255
    base_hd.guardar_png(ret_48, OUT_BASE / "portrait_granjero.png")
    print("RETRATO COHERENTE BASE OK: portrait_granjero.png (48x48)")


def generar_mapas_pbr_sprite(ruta_hd: pathlib.Path, fuerza_normal: float = 2.6, brillo_base: float = 0.22) -> tuple[pathlib.Path, pathlib.Path]:
    """Genera Normal Map tangente (*_n.png) + Specular Map (*_s.png) calibrado para Godot 4 CanvasTexture."""
    arr = base_hd.cargar_rgba(ruta_hd)
    h, w, _ = arr.shape
    a = (arr[:, :, 3].astype(np.float32) / 255.0)
    r = arr[:, :, 0].astype(np.float32) / 255.0
    g = arr[:, :, 1].astype(np.float32) / 255.0
    b = arr[:, :, 2].astype(np.float32) / 255.0

    # Altura híbrida = relieve de luminancia + abombamiento suave de silueta (para volumen 3D bajo DirectionalLight2D)
    lum = 0.30 * r + 0.59 * g + 0.11 * b
    sil_suave = _blur_2d(a, max(2, min(h, w) // 26))
    altura = (lum * 0.55 + sil_suave * 0.45) * a
    altura_s = _blur_2d(altura, 1)

    # Gradientes Sobel
    p = np.pad(altura_s, 1, mode="edge")
    gx = (
        (p[:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:])
        - (p[:-2, :-2] + 2.0 * p[1:-1, :-2] + p[2:, :-2])
    ) * 0.25
    gy = (
        (p[2:, :-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:])
        - (p[:-2, :-2] + 2.0 * p[:-2, 1:-1] + p[:-2, 2:])
    ) * 0.25

    # Ejes tangentes Godot 2D: X derecho (+R), Y arriba (+G), Z saliente (+B)
    nx = -gx * fuerza_normal
    ny = gy * fuerza_normal
    nz = np.ones_like(nx)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-6)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len

    # Mezclar a normal plana (0.5, 0.5, 1.0) donde alpha es transparente
    norm_u8 = np.zeros((h, w, 4), dtype=np.uint8)
    norm_u8[:, :, 0] = np.clip((nx * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    norm_u8[:, :, 1] = np.clip((ny * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    norm_u8[:, :, 2] = np.clip((nz * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    norm_u8[:, :, 3] = arr[:, :, 3]

    # Mapa especular PBR: realza metal galvanizado/chapa (baja saturación + luminancia media-alta) y vidrios/brillos
    sat = np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)
    es_metal = np.clip((0.22 - sat) / 0.20, 0.0, 1.0) * np.clip((lum - 0.30) / 0.45, 0.0, 1.0)
    es_brillo = np.clip((lum - 0.68) / 0.30, 0.0, 1.0)
    spec = np.clip(brillo_base + es_metal * 0.52 + es_brillo * 0.28, 0.0, 0.95) * a
    spec_v = np.clip(spec * 255.0, 0, 255).astype(np.uint8)
    spec_u8 = np.zeros((h, w, 4), dtype=np.uint8)
    spec_u8[:, :, 0] = spec_v
    spec_u8[:, :, 1] = spec_v
    spec_u8[:, :, 2] = spec_v
    spec_u8[:, :, 3] = arr[:, :, 3]

    stem = ruta_hd.stem
    dst_n = OUT_PBR / f"{stem}_n.png"
    dst_s = OUT_PBR / f"{stem}_s.png"
    base_hd.guardar_png(norm_u8, dst_n)
    base_hd.guardar_png(spec_u8, dst_s)
    return dst_n, dst_s


def main() -> None:
    regenerar_retrato_granjero_coherente()

    # Mapas PBR 2D (Normal + Specular) para edificios heroicos, maquinaria y árboles estacionales
    objetivos = [
        ("house_hd.png", 2.8, 0.20),
        ("shed_hd.png", 2.8, 0.28),
        ("cistern_hd.png", 3.2, 0.42),
        ("coop_hd.png", 2.6, 0.20),
        ("oven_hd.png", 3.0, 0.16),
        ("oven_lit_hd.png", 3.0, 0.26),
        ("jam_house_hd.png", 2.8, 0.22),
        ("winery_hd.png", 2.8, 0.24),
        ("windmill_hd.png", 3.2, 0.40),
        ("tractor_hd.png", 3.0, 0.38),
        ("apiary_hd.png", 2.5, 0.18),
        ("tree_primavera_hd.png", 2.2, 0.14),
        ("tree_verano_hd.png", 2.2, 0.14),
        ("tree_otono_hd.png", 2.2, 0.15),
        ("tree_invierno_hd.png", 2.4, 0.28),
        ("apple_tree_primavera_hd.png", 2.2, 0.15),
        ("apple_tree_verano_hd.png", 2.2, 0.16),
        ("apple_tree_otono_hd.png", 2.2, 0.16),
        ("apple_tree_invierno_hd.png", 2.4, 0.26),
    ]
    total = 0
    for nombre, f_n, b_s in objetivos:
        ruta = OUT_HD / nombre
        if ruta.exists():
            generar_mapas_pbr_sprite(ruta, fuerza_normal=f_n, brillo_base=b_s)
            total += 1
    total_kb = sum(p.stat().st_size for p in OUT_PBR.glob("*.png")) / 1024.0
    print(f"PBR 2D OK: {total} sprites con Normal+Specular ({total * 2} PNG, {total_kb:.1f} KB) -> {OUT_PBR}")


if __name__ == "__main__":
    main()
