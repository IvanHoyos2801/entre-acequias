"""Rigging 2D anatómico HD para Entre Acequias (v4.5.0).
Segmenta las ilustraciones HD de alta resolución (1024 px) de cada personaje y de Pampa
en capas articuladas con solapamiento de juntas (sin huecos al rotar), genera parpadeo real
de ojos en alta resolución (head_blink.png), exporta todas las piezas HD + rigs_manifest.json
a godot_project/assets/rigs_hd/ y genera una tira visual de verificación multi-pose.

Usa únicamente Python estándar + numpy + ffmpeg (sin Pillow).
"""
from __future__ import annotations

import json
import math
import pathlib
import sys
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import procesar_sprites_hd as base_hd

OUT_RIGS = pathlib.Path(r"C:\Users\Ivan Hoyos\Documents\Entre-Acequias-1.1\godot_project\assets\rigs_hd")
OUT_RIGS.mkdir(parents=True, exist_ok=True)
SCRATCH = pathlib.Path(r"C:\Users\Ivan Hoyos\.gemini\antigravity\brain\e32f58db-6d14-43d2-9811-6833aaad8dd9\scratch")


def _suavizar_mascara(mask: np.ndarray, radio: int = 3) -> np.ndarray:
    """Box blur separable rápido para transiciones suaves en uniones anatómicas."""
    f = mask.astype(np.float32)
    if radio <= 0:
        return f
    k = radio * 2 + 1
    pad_y = np.pad(f, ((radio, radio), (0, 0)), mode="edge")
    cs_y = np.cumsum(np.pad(pad_y, ((1, 0), (0, 0)), mode="constant"), axis=0)
    blur_y = (cs_y[k:] - cs_y[:-k]) / float(k)
    pad_x = np.pad(blur_y, ((0, 0), (radio, radio)), mode="edge")
    cs_x = np.cumsum(np.pad(pad_x, ((0, 0), (1, 0)), mode="constant"), axis=1)
    return (cs_x[:, k:] - cs_x[:, :-k]) / float(k)


def _dilatar_bool(mask: np.ndarray, pasos: int = 4) -> np.ndarray:
    m = mask.copy()
    for _ in range(pasos):
        p = np.pad(m, 1, mode="constant", constant_values=False)
        m = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:] | m
    return m


def _crear_parpadeo_en_cabeza(rgba: np.ndarray, ojos: list[tuple[float, float, float, float]]) -> np.ndarray:
    """Dibuja párpados cerrados orgánicos sobre los ojos en alta resolución (pre-reescalado)."""
    out = rgba.copy()
    h, w, _ = out.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for ox_n, oy_n, rx_n, ry_n in ojos:
        cx, cy = ox_n * w, oy_n * h
        rx, ry = max(4.0, rx_n * w), max(3.0, ry_n * h)
        # Muestrear tono cálido de piel en la mejilla justo DEBAJO del ojo (nunca toca cejas ni pelo!)
        sy = max(0, min(h - 1, int(cy + ry * 1.45)))
        sx0, sx1 = max(0, int(cx - rx * 0.45)), min(w, int(cx + rx * 0.45) + 1)
        parche = out[max(0, sy - 5):min(h, sy + 6), sx0:sx1]
        vis = parche[:, :, 3] > 200
        if np.any(vis):
            # Filtrar píxeles muy oscuros (líneas) y tomar mediana cálida
            rgb_v = parche[vis, :3].astype(np.float32)
            luma_v = rgb_v[:, 0] * 0.3 + rgb_v[:, 1] * 0.59 + rgb_v[:, 2] * 0.11
            claros = rgb_v[luma_v > 105.0]
            piel = np.median(claros, axis=0) if len(claros) > 0 else np.array([228.0, 178.0, 138.0])
        else:
            piel = np.array([228.0, 178.0, 138.0])
        piel_sombra = np.clip(piel * 0.87, 0, 255)
        pestana = np.array([58.0, 34.0, 22.0])

        # Región del globo ocular (elipse suave)
        d_el = np.sqrt(((xx - cx) / (rx * 1.08)) ** 2 + ((yy - cy) / (ry * 1.12)) ** 2)
        m_ojo = np.clip((1.05 - d_el) * 4.5, 0.0, 1.0) * (out[:, :, 3] > 180).astype(np.float32)

        # Sombreado suave del párpado cerrado (un poquito más oscuro abajo)
        grad_p = np.clip((yy - (cy - ry)) / max(1.0, 2.0 * ry), 0.0, 1.0)
        for c in range(3):
            tono_p = piel[c] * (1.0 - grad_p * 0.25) + piel_sombra[c] * (grad_p * 0.25)
            out[:, :, c] = np.clip(out[:, :, c] * (1.0 - m_ojo) + tono_p * m_ojo, 0, 255).astype(np.uint8)

        # Línea curva sonriente de pestañas cerradas (arco suave hacia abajo)
        u_x = (xx - cx) / max(1.0, rx * 0.96)
        y_arco = cy + ry * 0.24 - (1.0 - np.clip(u_x * u_x, 0.0, 1.0)) * (-ry * 0.26)
        grosor = max(2.2, ry * 0.20)
        m_linea = np.clip((grosor - np.abs(yy - y_arco)) * 0.9, 0.0, 1.0) * (np.abs(u_x) <= 1.02).astype(np.float32) * m_ojo
        for c in range(3):
            out[:, :, c] = np.clip(out[:, :, c] * (1.0 - m_linea) + pestana[c] * m_linea, 0, 255).astype(np.uint8)
    return out


def _solo_componente_principal(mask: np.ndarray, alpha_src: np.ndarray) -> np.ndarray:
    """Conserva únicamente el componente conexo más grande de píxeles visibles (elimina islas/manos sueltas)."""
    vis = mask & (alpha_src > 32)
    h, w = vis.shape
    ys, xs = np.where(vis)
    if len(ys) == 0:
        return mask
    visited = np.zeros((h, w), dtype=bool)
    mejor_pts: list[tuple[int, int]] = []
    for sy, sx in zip(ys, xs):
        if visited[sy, sx]:
            continue
        stack = [(int(sy), int(sx))]
        visited[sy, sx] = True
        pts: list[tuple[int, int]] = []
        while stack:
            cy, cx = stack.pop()
            pts.append((cy, cx))
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < h and 0 <= nx < w and vis[ny, nx] and not visited[ny, nx]:
                    visited[ny, nx] = True
                    stack.append((ny, nx))
        if len(pts) > len(mejor_pts):
            mejor_pts = pts
    limpia = np.zeros((h, w), dtype=bool)
    for py, px in mejor_pts:
        limpia[py, px] = True
    return limpia


def _rellenar_pantalon_tras_mano(rgba: np.ndarray, mask_mano_en_pierna: np.ndarray, mask_pierna: np.ndarray) -> np.ndarray:
    """Rellena con color vecino del pantalón el área detrás de una mano pegada al muslo para evitar huecos."""
    if not np.any(mask_mano_en_pierna):
        return rgba
    out = rgba.copy()
    # Tomar color mediano de los píxeles de la pierna vecinos a la mano
    borde_p = _dilatar_bool(mask_mano_en_pierna, 12) & mask_pierna & (~mask_mano_en_pierna) & (out[:, :, 3] > 200)
    if np.any(borde_p):
        med = np.median(out[borde_p, :3], axis=0).astype(np.uint8)
        out[mask_mano_en_pierna, :3] = med
        out[mask_mano_en_pierna, 3] = 255
    return out


def _recortar_y_exportar_pieza(
    rgba_hi: np.ndarray,
    mask_hi: np.ndarray,
    escala_h: float,
    piv_hi: tuple[float, float],
    ruta_png: pathlib.Path,
) -> dict:
    """Aplica máscara suave sobre imagen alta res, recorta con margen, reescala Lanczos y retorna pivote relativo."""
    h, w, _ = rgba_hi.shape
    parte = rgba_hi.copy()
    alpha_f = (parte[:, :, 3].astype(np.float32) / 255.0) * np.clip(mask_hi, 0.0, 1.0)
    parte[:, :, 3] = np.clip(alpha_f * 255.0, 0, 255).astype(np.uint8)

    vis = parte[:, :, 3] > 16
    ys, xs = np.where(vis)
    if len(ys) == 0:
        # Pieza vacía fallback 2x2 transparente
        vacio = np.zeros((2, 2, 4), dtype=np.uint8)
        base_hd.guardar_png(vacio, ruta_png)
        return {"file": ruta_png.name, "pivot": [piv_hi[0] * escala_h, piv_hi[1] * escala_h], "offset": [0.0, 0.0], "size": [2, 2]}

    pad = 8
    y0, y1 = max(0, int(ys.min()) - pad), min(h, int(ys.max()) + pad + 1)
    x0, x1 = max(0, int(xs.min()) - pad), min(w, int(xs.max()) + pad + 1)
    crop = parte[y0:y1, x0:x1]
    ch, cw, _ = crop.shape
    dst_w = max(4, int(round(cw * escala_h)))
    dst_h = max(4, int(round(ch * escala_h)))
    esc = base_hd._limpiar_borde_post_escala(base_hd.escalar_rgba(crop, dst_w, dst_h))
    base_hd.guardar_png(esc, ruta_png)

    # Coordenadas del top-left de la pieza relativas al pivote (en espacio del canvas final)
    piv_x_dst = piv_hi[0] * escala_h
    piv_y_dst = piv_hi[1] * escala_h
    off_x_dst = x0 * escala_h - piv_x_dst
    off_y_dst = y0 * escala_h - piv_y_dst
    return {
        "file": ruta_png.name,
        "pivot": [round(piv_x_dst, 2), round(piv_y_dst, 2)],
        "offset": [round(off_x_dst, 2), round(off_y_dst, 2)],
        "size": [dst_w, dst_h],
    }


def _construir_rig_humano(
    rig_id: str,
    prefijo_raw: str,
    alto_dst: int,
    cfg: dict,
    espejar: bool = False,
) -> dict:
    raw = base_hd.cargar_rgba(base_hd._buscar_raw(prefijo_raw))
    rec = base_hd.chroma_key_magenta(raw)
    if espejar:
        rec = np.ascontiguousarray(rec[:, ::-1, :])
    h, w, _ = rec.shape
    escala = float(alto_dst) / float(h)
    ancho_dst = int(round(w * escala))

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / float(w)
    v = yy / float(h)

    # Si espejamos, espejar coordenadas X de configuración
    def _fx(x_val: float) -> float:
        return (1.0 - x_val) if espejar else x_val

    neck_y = cfg["neck_y"]
    waist_y = cfg["waist_y"]
    leg_split = _fx(cfg["leg_split"])
    arm_l_x = cfg["arm_l_x"]
    arm_r_x = cfg["arm_r_x"]
    ov = 0.024 # solapamiento anatómico 2.4% para cero huecos en juntas!

    # 1. Cabeza (+ sombrero/pañuelo)
    m_head = (v <= neck_y + ov * 0.7)
    # 2. Piernas (debajo de cintura, con solapamiento hacia arriba debajo de la camisa)
    if "leg_diag" in cfg:
        # Corte diagonal limpio para perfil caminando (avatar_e / avatar_o)
        x_top, y_top, x_bot, y_bot = cfg["leg_diag"]
        x_top, x_bot = _fx(x_top), _fx(x_bot)
        x_lim = x_top + (x_bot - x_top) * np.clip((v - y_top) / max(0.05, y_bot - y_top), 0.0, 1.0)
        m_leg_l = (v >= waist_y - ov) & (u <= x_lim + ov * 0.5)
        m_leg_r = (v >= waist_y - ov) & (u >= x_lim - ov * 0.5)
        if espejar:
            m_leg_l, m_leg_r = m_leg_r, m_leg_l
    else:
        m_leg_l = (v >= waist_y - ov) & (u <= leg_split + ov * 0.45)
        m_leg_r = (v >= waist_y - ov) & (u >= leg_split - ov * 0.45)

    # 3. Brazos (o bloque frontal de herramienta/canasto/pan/libreta) — ANTES de finalizar piernas para restarlos!
    arm_mode = cfg.get("arm_mode", "sides")
    if arm_mode == "sides":
        al_lim = _fx(arm_l_x)
        ar_lim = _fx(arm_r_x)
        if not espejar:
            m_arm_l = (v >= neck_y - ov * 0.4) & (v <= cfg.get("arm_bot", 0.78)) & (u <= al_lim + ov * 0.7)
            m_arm_r = (v >= neck_y - ov * 0.4) & (v <= cfg.get("arm_bot", 0.78)) & (u >= ar_lim - ov * 0.7)
            m_torso = (v >= neck_y - ov * 0.9) & (v <= waist_y + ov * 1.1) & (u >= al_lim - ov * 0.6) & (u <= ar_lim + ov * 0.6)
        else:
            m_arm_r = (v >= neck_y - ov * 0.4) & (v <= cfg.get("arm_bot", 0.78)) & (u >= al_lim - ov * 0.7)
            m_arm_l = (v >= neck_y - ov * 0.4) & (v <= cfg.get("arm_bot", 0.78)) & (u <= ar_lim + ov * 0.7)
            m_torso = (v >= neck_y - ov * 0.9) & (v <= waist_y + ov * 1.1) & (u >= ar_lim - ov * 0.6) & (u <= al_lim + ov * 0.6)
        # CRÍTICO (Audit v4.5.1): excluir brazos y manos de las piernas para CERO manos duplicadas!
        m_leg_l = m_leg_l & (~m_arm_l) & (~m_arm_r)
        m_leg_r = m_leg_r & (~m_arm_l) & (~m_arm_r)
    elif arm_mode == "ramiro":
        # Ramiro: brazo izq + llave inglesa en x <= 0.43; brazo der + mano sobre muslo derecho en x >= 0.74
        m_arm_l = (v >= 0.18) & (v <= 0.56) & (u <= 0.43) & ((u <= 0.36) | (v <= 0.31))
        # Incluir la mano derecha entera (incluso donde toca ligeramente el borde derecho del mameluco)
        rr = rec[:, :, 0].astype(np.int16)
        gg = rec[:, :, 1].astype(np.int16)
        bb = rec[:, :, 2].astype(np.int16)
        es_piel = (rec[:, :, 3] > 180) & (rr > 135) & (rr > bb + 28) & (gg > bb + 12)
        mano_der = es_piel & (u >= 0.68) & (v >= 0.54) & (v <= 0.72)
        m_arm_r = ((v >= neck_y) & (v <= 0.72) & (u >= arm_r_x - ov)) | _dilatar_bool(mano_der, 3)
        m_head = (v <= neck_y + ov * 0.7) & (~m_arm_l)
        m_torso = (v >= neck_y - ov) & (v <= waist_y + ov * 1.1) & (u >= arm_l_x - ov * 0.6) & (u <= arm_r_x + ov * 0.6)
        m_leg_l = m_leg_l & (~m_arm_l) & (~m_arm_r)
        m_leg_r = m_leg_r & (~m_arm_l) & (~m_arm_r)
    elif arm_mode == "luz":
        # Luz: brazo izquierdo con canasto; brazo derecho colgando en x >= 0.76
        m_arm_l = (v >= 0.27) & (v <= 0.65) & (u <= 0.52) & ((u <= 0.38) | (v >= 0.43))
        m_arm_r = (v >= 0.27) & (v <= 0.68) & (u >= 0.76)
        m_torso = (v >= neck_y - ov) & (v <= waist_y + ov * 1.1) & (~(m_arm_l & (u < 0.32))) & (u <= 0.84)
        m_leg_l = m_leg_l & (~m_arm_l) & (~m_arm_r)
        m_leg_r = m_leg_r & (~m_arm_l) & (~m_arm_r)
    else:
        # Malena (pan) / Nadia (libreta): recortar SOLO el objeto + antebrazos en forma ovalada/compacta (sin duplicar pecho!)
        prop_y0, prop_y1 = cfg["prop_y"]
        px0, px1 = cfg.get("prop_x", (0.04, 0.86))
        cy_p = (prop_y0 + prop_y1) * 0.5
        ry_p = (prop_y1 - prop_y0) * 0.52
        cx_p = (px0 + px1) * 0.5
        rx_p = (px1 - px0) * 0.52
        m_arm_l = (((u - cx_p) / max(0.05, rx_p)) ** 2 + ((v - cy_p) / max(0.05, ry_p)) ** 2) <= 1.0
        m_arm_r = np.zeros_like(m_arm_l, dtype=bool)
        m_torso = (v >= neck_y - ov) & (v <= waist_y + ov * 1.1)

    # Eliminar cualquier islita suelta desconectada en piernas y brazos!
    alpha_src = rec[:, :, 3]
    m_leg_l = _solo_componente_principal(m_leg_l, alpha_src)
    m_leg_r = _solo_componente_principal(m_leg_r, alpha_src)
    if np.any(m_arm_l):
        m_arm_l = _solo_componente_principal(m_arm_l, alpha_src)
    if np.any(m_arm_r):
        m_arm_r = _solo_componente_principal(m_arm_r, alpha_src)

    # Suavizar ligeramente los bordes de corte internos para transiciones invisibles
    def _suav(m_bool: np.ndarray) -> np.ndarray:
        return _suavizar_mascara(m_bool.astype(np.float32), radio=3)

    pivs = cfg["pivots"]
    def _piv(nombre: str) -> tuple[float, float]:
        px, py = pivs[nombre]
        return (_fx(px) * w, py * h)

    # Rellenar borde del pantalón detrás de una mano pegada al muslo (ej. Ramiro) para que no quede muesca al mover el brazo
    rec_legs = rec
    if arm_mode == "ramiro":
        m_leg_r_orig = (v >= waist_y - ov) & (u >= leg_split - ov * 0.45)
        rec_legs = _rellenar_pantalon_tras_mano(rec, mano_der & m_leg_r_orig, m_leg_r_orig)
        m_leg_r = _solo_componente_principal(m_leg_r | (mano_der & m_leg_r_orig), rec_legs[:, :, 3])

    partes: dict[str, dict] = {}
    partes["leg_l"] = _recortar_y_exportar_pieza(rec_legs, _suav(m_leg_l), escala, _piv("leg_r" if espejar else "leg_l"), OUT_RIGS / f"{rig_id}_leg_l.png")
    partes["leg_r"] = _recortar_y_exportar_pieza(rec_legs, _suav(m_leg_r), escala, _piv("leg_l" if espejar else "leg_r"), OUT_RIGS / f"{rig_id}_leg_r.png")
    partes["torso"] = _recortar_y_exportar_pieza(rec, _suav(m_torso), escala, _piv("torso"), OUT_RIGS / f"{rig_id}_torso.png")
    partes["arm_l"] = _recortar_y_exportar_pieza(rec, _suav(m_arm_l), escala, _piv("arm_r" if espejar else "arm_l"), OUT_RIGS / f"{rig_id}_arm_l.png")
    if np.any(m_arm_r):
        partes["arm_r"] = _recortar_y_exportar_pieza(rec, _suav(m_arm_r), escala, _piv("arm_l" if espejar else "arm_r"), OUT_RIGS / f"{rig_id}_arm_r.png")
    partes["head"] = _recortar_y_exportar_pieza(rec, _suav(m_head), escala, _piv("head"), OUT_RIGS / f"{rig_id}_head.png")

    ojos = cfg.get("eyes", [])
    if ojos:
        ojos_adj = [(_fx(ox), oy, rx, ry) for ox, oy, rx, ry in ojos]
        rec_blink = _crear_parpadeo_en_cabeza(rec, ojos_adj)
        partes["head_blink"] = _recortar_y_exportar_pieza(rec_blink, _suav(m_head), escala, _piv("head"), OUT_RIGS / f"{rig_id}_head_blink.png")

    print(f"RIG HUMANO OK: {rig_id} ({ancho_dst}x{alto_dst}, {len(partes)} capas)")
    return {
        "tipo": "humano",
        "arm_mode": arm_mode,
        "canvas": [ancho_dst, alto_dst],
        "parts": partes,
    }


def _construir_rig_pampa(alto_dst: int = 100) -> dict:
    raw = base_hd.cargar_rgba(base_hd._buscar_raw("raw_pampa_hd"))
    rec = base_hd.chroma_key_magenta(raw)
    h, w, _ = rec.shape
    escala = float(alto_dst) / float(h)
    ancho_dst = int(round(w * escala))

    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / float(w)
    v = yy / float(h)

    # Cola peluda arriba-izquierda (pivote en la grupa 0.21, 0.36)
    m_tail = (u <= 0.245) & (v <= 0.44) & ((u + v * 0.45) <= 0.39)
    # Cabeza + pañuelo rojo arriba-derecha (corte diagonal limpio siguiendo el pañuelo)
    x_head_lim = 0.51 + 0.14 * np.clip((v - 0.28) / 0.36, 0.0, 1.0)
    m_head = (u >= x_head_lim - 0.02) & (v <= 0.65)
    # 4 Patas articuladas debajo del torso
    m_leg_bl = (v >= 0.56) & (u <= 0.28)
    m_leg_br = (v >= 0.56) & (u >= 0.24) & (u <= 0.46)
    m_leg_fl = (v >= 0.61) & (u >= 0.48) & (u <= 0.69)
    m_leg_fr = (v >= 0.60) & (u >= 0.67) & (u <= 0.90)
    # Cuerpo central (incluye solapamiento suave con grupa, cuello y hombros)
    m_body = (~(m_tail & (u < 0.19))) & (~(m_head & (u > x_head_lim + 0.04))) & (v <= 0.68)

    def _suav(mb: np.ndarray) -> np.ndarray:
        return _suavizar_mascara(mb.astype(np.float32), radio=4)

    partes: dict[str, dict] = {}
    partes["tail"] = _recortar_y_exportar_pieza(rec, _suav(m_tail), escala, (0.21 * w, 0.35 * h), OUT_RIGS / "pampa_tail.png")
    partes["leg_bl"] = _recortar_y_exportar_pieza(rec, _suav(m_leg_bl), escala, (0.19 * w, 0.60 * h), OUT_RIGS / "pampa_leg_bl.png")
    partes["leg_br"] = _recortar_y_exportar_pieza(rec, _suav(m_leg_br), escala, (0.35 * w, 0.60 * h), OUT_RIGS / "pampa_leg_br.png")
    partes["leg_fl"] = _recortar_y_exportar_pieza(rec, _suav(m_leg_fl), escala, (0.58 * w, 0.64 * h), OUT_RIGS / "pampa_leg_fl.png")
    partes["leg_fr"] = _recortar_y_exportar_pieza(rec, _suav(m_leg_fr), escala, (0.76 * w, 0.64 * h), OUT_RIGS / "pampa_leg_fr.png")
    partes["body"] = _recortar_y_exportar_pieza(rec, _suav(m_body), escala, (0.44 * w, 0.50 * h), OUT_RIGS / "pampa_body.png")
    partes["head"] = _recortar_y_exportar_pieza(rec, _suav(m_head), escala, (0.59 * w, 0.42 * h), OUT_RIGS / "pampa_head.png")

    rec_blink = _crear_parpadeo_en_cabeza(rec, [(0.795, 0.238, 0.042, 0.034), (0.905, 0.228, 0.034, 0.030)])
    partes["head_blink"] = _recortar_y_exportar_pieza(rec_blink, _suav(m_head), escala, (0.59 * w, 0.42 * h), OUT_RIGS / "pampa_head_blink.png")

    print(f"RIG PAMPA OK: ({ancho_dst}x{alto_dst}, {len(partes)} capas)")
    return {
        "tipo": "perro",
        "canvas": [ancho_dst, alto_dst],
        "parts": partes,
    }


def main() -> None:
    manifest: dict[str, dict] = {}

    cfg_avatar_s = {
        "neck_y": 0.352, "waist_y": 0.595, "leg_split": 0.505, "arm_l_x": 0.315, "arm_r_x": 0.725, "arm_bot": 0.72,
        "pivots": {"head": (0.52, 0.345), "torso": (0.51, 0.58), "arm_l": (0.33, 0.40), "arm_r": (0.70, 0.40), "leg_l": (0.40, 0.60), "leg_r": (0.62, 0.60)},
        "eyes": [(0.475, 0.232, 0.056, 0.034), (0.662, 0.228, 0.050, 0.032)],
    }
    cfg_avatar_e = {
        "neck_y": 0.282, "waist_y": 0.545, "leg_split": 0.48, "leg_diag": (0.47, 0.54, 0.42, 0.92),
        "arm_l_x": 0.285, "arm_r_x": 0.655, "arm_bot": 0.68,
        "pivots": {"head": (0.53, 0.275), "torso": (0.48, 0.54), "arm_l": (0.32, 0.34), "arm_r": (0.63, 0.35), "leg_l": (0.43, 0.56), "leg_r": (0.52, 0.56)},
        "eyes": [(0.505, 0.174, 0.052, 0.026), (0.642, 0.170, 0.038, 0.024)],
    }
    cfg_avatar_n = {
        "neck_y": 0.382, "waist_y": 0.635, "leg_split": 0.515, "arm_l_x": 0.285, "arm_r_x": 0.725, "arm_bot": 0.78,
        "pivots": {"head": (0.52, 0.375), "torso": (0.51, 0.62), "arm_l": (0.30, 0.44), "arm_r": (0.71, 0.44), "leg_l": (0.39, 0.65), "leg_r": (0.64, 0.65)},
        "eyes": [],
    }
    cfg_luz = {
        "arm_mode": "luz", "neck_y": 0.252, "waist_y": 0.515, "leg_split": 0.545, "arm_l_x": 0.38, "arm_r_x": 0.78,
        "pivots": {"head": (0.56, 0.245), "torso": (0.57, 0.50), "arm_l": (0.32, 0.33), "arm_r": (0.79, 0.34), "leg_l": (0.44, 0.53), "leg_r": (0.68, 0.53)},
        "eyes": [(0.585, 0.155, 0.082, 0.028), (0.800, 0.153, 0.072, 0.028)],
    }
    cfg_malena = {
        "arm_mode": "front_prop", "prop_y": (0.45, 0.62), "prop_x": (0.04, 0.78), "neck_y": 0.342, "waist_y": 0.795, "leg_split": 0.505, "arm_l_x": 0.22, "arm_r_x": 0.78,
        "pivots": {"head": (0.50, 0.335), "torso": (0.50, 0.76), "arm_l": (0.40, 0.53), "arm_r": (0.68, 0.53), "leg_l": (0.38, 0.80), "leg_r": (0.64, 0.80)},
        "eyes": [(0.338, 0.225, 0.072, 0.028), (0.568, 0.228, 0.070, 0.028)],
    }
    cfg_ramiro = {
        "arm_mode": "ramiro", "neck_y": 0.292, "waist_y": 0.595, "leg_split": 0.585, "arm_l_x": 0.375, "arm_r_x": 0.775,
        "pivots": {"head": (0.56, 0.285), "torso": (0.57, 0.58), "arm_l": (0.35, 0.36), "arm_r": (0.77, 0.36), "leg_l": (0.47, 0.60), "leg_r": (0.68, 0.60)},
        "eyes": [(0.488, 0.172, 0.048, 0.022), (0.635, 0.172, 0.048, 0.022)],
    }
    cfg_nadia = {
        "arm_mode": "front_prop", "prop_y": (0.40, 0.61), "prop_x": (0.02, 0.72), "neck_y": 0.312, "waist_y": 0.595, "leg_split": 0.555, "arm_l_x": 0.22, "arm_r_x": 0.80,
        "pivots": {"head": (0.50, 0.305), "torso": (0.52, 0.58), "arm_l": (0.36, 0.50), "arm_r": (0.75, 0.50), "leg_l": (0.43, 0.60), "leg_r": (0.66, 0.60)},
        "eyes": [(0.372, 0.190, 0.056, 0.026), (0.605, 0.192, 0.056, 0.026)],
    }

    manifest["avatar_s"] = _construir_rig_humano("avatar_s", "raw_avatar_s_hd", 128, cfg_avatar_s, espejar=False)
    # v4.7.0: avatar_e y avatar_o usan EXACTAMENTE el mismo protagonista (raw_avatar_s_hd)
    # para que nunca cambie de persona al pasar de reposo a movimiento!
    manifest["avatar_e"] = _construir_rig_humano("avatar_e", "raw_avatar_s_hd", 128, cfg_avatar_s, espejar=False)
    manifest["avatar_o"] = _construir_rig_humano("avatar_o", "raw_avatar_s_hd", 128, cfg_avatar_s, espejar=True)
    manifest["avatar_n"] = _construir_rig_humano("avatar_n", "raw_avatar_n_hd", 128, cfg_avatar_n, espejar=False)
    manifest["worker_luz"] = _construir_rig_humano("worker_luz", "raw_worker_luz_hd", 124, cfg_luz, espejar=False)
    manifest["worker_malena"] = _construir_rig_humano("worker_malena", "raw_worker_malena_hd", 122, cfg_malena, espejar=False)
    manifest["worker_ramiro"] = _construir_rig_humano("worker_ramiro", "raw_worker_ramiro_hd_v2", 130, cfg_ramiro, espejar=False)
    manifest["worker_nadia"] = _construir_rig_humano("worker_nadia", "raw_worker_nadia_hd", 124, cfg_nadia, espejar=False)
    manifest["pet_pampa"] = _construir_rig_pampa(100)

    # v4.7.0: 5 especies de fauna patagónica HD articulada (14 rigs totales!)
    import generar_fauna_hd
    manifest.update(generar_fauna_hd.generar_todos_los_rigs_fauna())

    ruta_json = OUT_RIGS / "rigs_manifest.json"
    ruta_json.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    total_png = len(list(OUT_RIGS.glob("*.png")))
    total_kb = sum(p.stat().st_size for p in OUT_RIGS.glob("*.png")) / 1024.0
    print(f"\nRIGS HD COMPLETOS: {len(manifest)} rigs, {total_png} capas PNG ({total_kb:.1f} KB) -> {ruta_json}")


if __name__ == "__main__":
    main()
