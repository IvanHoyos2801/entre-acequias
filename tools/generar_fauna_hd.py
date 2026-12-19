"""Generador pictórico HD orgánico (supersampling 4x -> Lanczos + contorno exterior único
sin costuras internas) y riggeador articulado para las 5 especies de fauna patagónica (v4.7.0).

Exporta:
- 5 sprites compuestos HD en godot_project/assets/sprites_hd/fauna_<id>_hd.png
- 5 rigs articulados por capas en godot_project/assets/rigs_hd/fauna_<id>_*.png
  (con parpadeo real head_blink, alas/cola/patas/cuello separados sin huecos ni costuras)

Usa únicamente Python estándar + numpy + ffmpeg (sin Pillow).
"""
from __future__ import annotations

import math
import pathlib
import sys
import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import procesar_sprites_hd as base_hd

OUT_HD = base_hd.OUT_HD
OUT_RIGS = pathlib.Path(r"C:\Users\Ivan Hoyos\Documents\Entre-Acequias-1.1\godot_project\assets\rigs_hd")
OUT_RIGS.mkdir(parents=True, exist_ok=True)


def _blur_f(img: np.ndarray, r: int) -> np.ndarray:
    if r <= 0:
        return img
    k = r * 2 + 1
    p = np.pad(img, ((r, r), (0, 0)), mode="edge")
    cs = np.cumsum(np.pad(p, ((1, 0), (0, 0)), mode="constant"), axis=0)
    by = (cs[k:] - cs[:-k]) / float(k)
    p2 = np.pad(by, ((0, 0), (r, r)), mode="edge")
    cs2 = np.cumsum(np.pad(p2, ((0, 0), (1, 0)), mode="constant"), axis=1)
    return (cs2[:, k:] - cs2[:, :-k]) / float(k)


def _aplicar_contorno_exterior(rgba: np.ndarray, col_borde: tuple[int, int, int] = (58, 38, 28), radio: int = 3) -> np.ndarray:
    """Dibuja un contorno cálido ilustrado ÚNICAMENTE alrededor de la silueta exterior (cero costuras internas)."""
    a = rgba[:, :, 3].astype(np.float32) / 255.0
    # Dilatación suave del alpha para halo exterior limpio
    dil = a.copy()
    for _ in range(radio):
        p = np.pad(dil, 1, mode="constant", constant_values=0.0)
        dil = np.maximum.reduce([
            dil, p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:],
            p[:-2, :-2] * 0.85, p[:-2, 2:] * 0.85, p[2:, :-2] * 0.85, p[2:, 2:] * 0.85,
        ])
    dil = np.clip(_blur_f(dil, 1) * 1.15, 0.0, 1.0)
    borde_a = np.clip(dil - a * 0.92, 0.0, 1.0)
    out = np.zeros_like(rgba, dtype=np.float32)
    out_a = np.clip(a + borde_a * (1.0 - a), 0.0, 1.0)
    safe = np.maximum(out_a, 1e-6)
    for c in range(3):
        out[:, :, c] = (rgba[:, :, c].astype(np.float32) * a + col_borde[c] * borde_a * (1.0 - a)) / safe
    # Oscurecimiento sutil del borde interior de 2 px (técnica de pintura storybook)
    er = a.copy()
    for _ in range(2):
        pe = np.pad(er, 1, mode="constant", constant_values=0.0)
        er = np.minimum.reduce([er, pe[:-2, 1:-1], pe[2:, 1:-1], pe[1:-1, :-2], pe[1:-1, 2:]])
    rim = np.clip((a - er) * 0.42, 0.0, 0.42)
    for c in range(3):
        out[:, :, c] = out[:, :, c] * (1.0 - rim) + col_borde[c] * rim
    res = np.zeros_like(rgba)
    res[:, :, :3] = np.clip(out[:, :, :3], 0.0, 255.0).astype(np.uint8)
    res[:, :, 3] = np.clip(out_a * 255.0, 0.0, 255.0).astype(np.uint8)
    return res


class Lienzo:
    """Lienzo RGBA float32 con pinceladas orgánicas suaves y luz cálida patagónica."""

    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.buf = np.zeros((h, w, 4), dtype=np.float32)
        self.yy, self.xx = np.mgrid[0:h, 0:w].astype(np.float32)

    def _mezclar(self, mask: np.ndarray, col: np.ndarray, alpha_mul: float = 1.0, solo_dentro: bool = False) -> None:
        a = np.clip(mask * alpha_mul, 0.0, 1.0)
        if solo_dentro:
            a = a * self.buf[:, :, 3]
        if not np.any(a > 0.002):
            return
        dst_a = self.buf[:, :, 3]
        out_a = a + dst_a * (1.0 - a)
        safe = np.maximum(out_a, 1e-6)
        for c in range(3):
            self.buf[:, :, c] = (col[:, :, c] * a + self.buf[:, :, c] * dst_a * (1.0 - a)) / safe
        self.buf[:, :, 3] = out_a

    def elipse(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        c_claro: tuple[int, int, int],
        c_oscuro: tuple[int, int, int],
        rot_deg: float = 0.0,
        suavidad: float = 1.8,
        textura: float = 0.0,
        alpha: float = 1.0,
        solo_dentro: bool = False,
    ) -> None:
        rad = math.radians(rot_deg)
        ca, sa = math.cos(rad), math.sin(rad)
        dx = self.xx - cx
        dy = self.yy - cy
        lx = dx * ca + dy * sa
        ly = -dx * sa + dy * ca
        dist = np.sqrt((lx / max(1.0, rx)) ** 2 + (ly / max(1.0, ry)) ** 2)
        aa = suavidad / max(2.0, min(rx, ry))
        mask = np.clip((1.0 + aa - dist) / (2.0 * aa), 0.0, 1.0)

        nx = np.clip(lx / max(1.0, rx), -1.0, 1.0)
        ny = np.clip(ly / max(1.0, ry), -1.0, 1.0)
        luz = np.clip(0.60 - nx * 0.24 - ny * 0.38 - (dist ** 2) * 0.14, 0.0, 1.0)
        if textura > 0.0:
            ond = np.sin(lx * 0.34 + ly * 0.14) * np.cos(ly * 0.42 - lx * 0.08)
            luz = np.clip(luz + ond * textura, 0.0, 1.0)

        col = np.zeros((self.h, self.w, 3), dtype=np.float32)
        for c in range(3):
            col[:, :, c] = c_oscuro[c] * (1.0 - luz) + c_claro[c] * luz
        self._mezclar(mask, col, alpha_mul=alpha, solo_dentro=solo_dentro)

    def curva(
        self,
        puntos: list[tuple[float, float, float]],
        c_claro: tuple[int, int, int],
        c_oscuro: tuple[int, int, int],
        textura: float = 0.0,
        alpha: float = 1.0,
        solo_dentro: bool = False,
    ) -> None:
        """Tubo orgánico continuo sin costuras a lo largo de una curva Catmull-Rom/polilínea con radio variable."""
        # Interpolar densamente para suavidad perfecta
        dense: list[tuple[float, float, float]] = []
        for i in range(len(puntos) - 1):
            x0, y0, r0 = puntos[i]
            x1, y1, r1 = puntos[i + 1]
            pasos = max(6, int(math.hypot(x1 - x0, y1 - y0) / 5.0))
            for s in range(pasos):
                u = s / float(pasos)
                dense.append((x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, r0 + (r1 - r0) * u))
        dense.append(puntos[-1])

        min_signed = np.full((self.h, self.w), 1e9, dtype=np.float32)
        best_nx = np.zeros((self.h, self.w), dtype=np.float32)
        best_ny = np.zeros((self.h, self.w), dtype=np.float32)
        for i in range(len(dense) - 1):
            x0, y0, r0 = dense[i]
            x1, y1, r1 = dense[i + 1]
            vx, vy = x1 - x0, y1 - y0
            l2 = max(1e-4, vx * vx + vy * vy)
            t = np.clip(((self.xx - x0) * vx + (self.yy - y0) * vy) / l2, 0.0, 1.0)
            px = x0 + t * vx
            py = y0 + t * vy
            rad = r0 + (r1 - r0) * t
            dx = self.xx - px
            dy = self.yy - py
            d = np.sqrt(dx * dx + dy * dy)
            signed = d - rad
            mejor = signed < min_signed
            if np.any(mejor):
                min_signed = np.where(mejor, signed, min_signed)
                inv_r = 1.0 / np.maximum(1.0, rad)
                best_nx = np.where(mejor, dx * inv_r, best_nx)
                best_ny = np.where(mejor, dy * inv_r, best_ny)

        mask = np.clip((1.6 - min_signed) / 3.2, 0.0, 1.0)
        luz = np.clip(0.58 - np.clip(best_nx, -1.0, 1.0) * 0.24 - np.clip(best_ny, -1.0, 1.0) * 0.36, 0.0, 1.0)
        if textura > 0.0:
            ond = np.sin(self.xx * 0.30 + self.yy * 0.22) * np.cos(self.yy * 0.36 - self.xx * 0.12)
            luz = np.clip(luz + ond * textura, 0.0, 1.0)
        col = np.zeros((self.h, self.w, 3), dtype=np.float32)
        for c in range(3):
            col[:, :, c] = c_oscuro[c] * (1.0 - luz) + c_claro[c] * luz
        self._mezclar(mask, col, alpha_mul=alpha, solo_dentro=solo_dentro)

    def poligono(
        self,
        pts: list[tuple[float, float]],
        c_claro: tuple[int, int, int],
        c_oscuro: tuple[int, int, int],
        alpha: float = 1.0,
        solo_dentro: bool = False,
    ) -> None:
        n = len(pts)
        inside = np.zeros((self.h, self.w), dtype=bool)
        min_d = np.full((self.h, self.w), 1e9, dtype=np.float32)
        for i in range(n):
            x0, y0 = pts[i]
            x1, y1 = pts[(i + 1) % n]
            cond = ((y0 > self.yy) != (y1 > self.yy)) & (
                self.xx < (x1 - x0) * (self.yy - y0) / (y1 - y0 + 1e-6) + x0
            )
            inside ^= cond
            vx, vy = x1 - x0, y1 - y0
            l2 = max(1.0, vx * vx + vy * vy)
            t = np.clip(((self.xx - x0) * vx + (self.yy - y0) * vy) / l2, 0.0, 1.0)
            d = np.sqrt((self.xx - (x0 + t * vx)) ** 2 + (self.yy - (y0 + t * vy)) ** 2)
            min_d = np.minimum(min_d, d)

        signed = np.where(inside, min_d, -min_d)
        mask = np.clip((signed + 1.5) / 3.0, 0.0, 1.0)
        xs_p = [p[0] for p in pts]
        ys_p = [p[1] for p in pts]
        u = np.clip((self.xx - min(xs_p)) / max(1.0, max(xs_p) - min(xs_p)), 0.0, 1.0)
        v = np.clip((self.yy - min(ys_p)) / max(1.0, max(ys_p) - min(ys_p)), 0.0, 1.0)
        luz = np.clip(0.76 - u * 0.24 - v * 0.46, 0.0, 1.0)
        col = np.zeros((self.h, self.w, 3), dtype=np.float32)
        for c in range(3):
            col[:, :, c] = c_oscuro[c] * (1.0 - luz) + c_claro[c] * luz
        self._mezclar(mask, col, alpha_mul=alpha, solo_dentro=solo_dentro)

    def ojo(self, cx: float, cy: float, r: float, iris: tuple[int, int, int], cerrado: bool = False) -> None:
        if cerrado:
            self.curva([(cx - r * 1.05, cy + r * 0.08, r * 0.22), (cx, cy + r * 0.34, r * 0.24), (cx + r * 1.05, cy + r * 0.08, r * 0.20)], (54, 34, 24), (34, 20, 14))
            return
        self.elipse(cx, cy, r * 1.18, r * 1.18, (46, 30, 22), (24, 16, 12))
        self.elipse(cx, cy, r * 0.96, r * 0.96, iris, tuple(int(c * 0.52) for c in iris))
        self.elipse(cx + r * 0.14, cy + r * 0.04, r * 0.55, r * 0.55, (22, 16, 16), (10, 8, 8))
        self.elipse(cx - r * 0.28, cy - r * 0.30, r * 0.32, r * 0.32, (255, 255, 255), (245, 248, 255))

    def a_uint8(self, contorno: bool = True, col_borde: tuple[int, int, int] = (58, 38, 28), radio: int = 3) -> np.ndarray:
        out = np.zeros((self.h, self.w, 4), dtype=np.uint8)
        out[:, :, :3] = np.clip(self.buf[:, :, :3], 0.0, 255.0).astype(np.uint8)
        out[:, :, 3] = np.clip(self.buf[:, :, 3] * 255.0, 0.0, 255.0).astype(np.uint8)
        if contorno:
            return _aplicar_contorno_exterior(out, col_borde=col_borde, radio=radio)
        return out


def _componer(capas: list[np.ndarray]) -> np.ndarray:
    h, w, _ = capas[0].shape
    acc = np.zeros((h, w, 4), dtype=np.float32)
    for lay in capas:
        a = lay[:, :, 3].astype(np.float32) / 255.0
        rgb = lay[:, :, :3].astype(np.float32)
        dst_a = acc[:, :, 3]
        out_a = a + dst_a * (1.0 - a)
        safe = np.maximum(out_a, 1e-6)
        for c in range(3):
            acc[:, :, c] = (rgb[:, :, c] * a + acc[:, :, c] * dst_a * (1.0 - a)) / safe
        acc[:, :, 3] = out_a
    res = np.zeros((h, w, 4), dtype=np.uint8)
    res[:, :, :3] = np.clip(acc[:, :, :3], 0.0, 255.0).astype(np.uint8)
    res[:, :, 3] = np.clip(acc[:, :, 3] * 255.0, 0.0, 255.0).astype(np.uint8)
    return res


def _exportar_rig_fauna(
    rig_id: str,
    spec_id: str,
    tam_hi: tuple[int, int],
    alto_dst: int,
    capas_orden: list[tuple[str, np.ndarray, tuple[float, float]]],
    head_blink_hi: np.ndarray | None = None,
    head_pivot: tuple[float, float] | None = None,
) -> dict:
    w_hi, h_hi = tam_hi
    comp_hi = _componer([c[1] for c in capas_orden])
    vis = comp_hi[:, :, 3] > 20
    ys, xs = np.where(vis)
    y0, y1 = max(0, int(ys.min()) - 6), min(h_hi, int(ys.max()) + 7)
    x0, x1 = max(0, int(xs.min()) - 6), min(w_hi, int(xs.max()) + 7)
    cw_hi, ch_hi = x1 - x0, y1 - y0
    escala = float(alto_dst) / float(ch_hi)
    ancho_dst = max(16, int(round(cw_hi * escala)))

    comp_crop = comp_hi[y0:y1, x0:x1]
    comp_dst = base_hd._limpiar_borde_post_escala(base_hd.escalar_rgba(comp_crop, ancho_dst, alto_dst))
    ruta_hd = OUT_HD / f"fauna_{spec_id}_hd.png"
    base_hd.guardar_png(comp_dst, ruta_hd)
    print(f"FAUNA HD OK: {ruta_hd.name} ({ancho_dst}x{alto_dst}, {ruta_hd.stat().st_size/1024:.1f} KB)")

    def _exp_capa(nombre: str, arr_hi: np.ndarray, piv_abs: tuple[float, float]) -> dict:
        rec = arr_hi[y0:y1, x0:x1]
        v_p = rec[:, :, 3] > 18
        py_s, px_s = np.where(v_p)
        piv_rel_x = (piv_abs[0] - x0) * escala
        piv_rel_y = (piv_abs[1] - y0) * escala
        ruta_p = OUT_RIGS / f"{rig_id}_{nombre}.png"
        if len(py_s) == 0:
            base_hd.guardar_png(np.zeros((2, 2, 4), dtype=np.uint8), ruta_p)
            return {"file": ruta_p.name, "pivot": [round(piv_rel_x, 2), round(piv_rel_y, 2)], "offset": [0.0, 0.0], "size": [2, 2]}
        pad = 4
        ry0, ry1 = max(0, int(py_s.min()) - pad), min(ch_hi, int(py_s.max()) + pad + 1)
        rx0, rx1 = max(0, int(px_s.min()) - pad), min(cw_hi, int(px_s.max()) + pad + 1)
        sub = rec[ry0:ry1, rx0:rx1]
        dw = max(4, int(round((rx1 - rx0) * escala)))
        dh = max(4, int(round((ry1 - ry0) * escala)))
        esc = base_hd._limpiar_borde_post_escala(base_hd.escalar_rgba(sub, dw, dh))
        base_hd.guardar_png(esc, ruta_p)
        return {
            "file": ruta_p.name,
            "pivot": [round(piv_rel_x, 2), round(piv_rel_y, 2)],
            "offset": [round(rx0 * escala - piv_rel_x, 2), round(ry0 * escala - piv_rel_y, 2)],
            "size": [dw, dh],
        }

    parts: dict[str, dict] = {}
    for nombre, arr_hi, piv in capas_orden:
        parts[nombre] = _exp_capa(nombre, arr_hi, piv)
    if head_blink_hi is not None and head_pivot is not None:
        parts["head_blink"] = _exp_capa("head_blink", head_blink_hi, head_pivot)

    print(f"RIG FAUNA OK: {rig_id} ({ancho_dst}x{alto_dst}, {len(parts)} capas)")
    return {
        "tipo": "fauna",
        "especie": spec_id,
        "canvas": [ancho_dst, alto_dst],
        "parts": parts,
    }


def construir_tero() -> dict:
    W, H = 360, 360
    # Patas rosadas detrás del cuerpo (Z-order natural)
    leg_l = Lienzo(W, H)
    leg_l.curva([(166, 220, 7.5), (156, 276, 4.6), (154, 326, 4.0)], (228, 118, 126), (168, 68, 78))
    leg_l.curva([(140, 329, 3.0), (154, 326, 3.8), (176, 330, 2.8)], (220, 110, 118), (158, 62, 72))

    leg_r = Lienzo(W, H)
    leg_r.curva([(194, 220, 7.5), (196, 276, 4.8), (202, 328, 4.2)], (242, 134, 140), (180, 76, 86))
    leg_r.curva([(186, 331, 3.0), (202, 328, 4.0), (224, 332, 2.8)], (232, 122, 130), (170, 68, 78))

    # Cola blanca con punta negra estilizada
    tail = Lienzo(W, H)
    tail.poligono([(126, 186), (54, 204), (66, 224), (134, 210)], (246, 244, 236), (204, 198, 188))
    tail.poligono([(78, 198), (54, 204), (66, 224), (92, 218)], (56, 56, 64), (24, 24, 30), solo_dentro=True)

    # Cuerpo orgánico redondeado: vientre crema, lomo gris-bronce y pechera negra icónica
    body = Lienzo(W, H)
    body.elipse(178, 194, 72, 44, (250, 248, 240), (208, 202, 192), rot_deg=-8)
    body.elipse(168, 174, 72, 28, (166, 154, 134), (108, 98, 84), rot_deg=-10, textura=0.07, solo_dentro=True)
    body.elipse(218, 182, 34, 38, (54, 56, 66), (22, 24, 30), rot_deg=14, solo_dentro=True)
    body.elipse(182, 228, 56, 14, (176, 168, 158), (144, 136, 126), alpha=0.35, solo_dentro=True)

    # Ala plegada con reflejo bronce-verdoso y franja blanca nítida
    wing = Lienzo(W, H)
    wing.curva([(196, 176, 22), (154, 186, 21), (108, 202, 11)], (158, 152, 130), (96, 98, 78), textura=0.06)
    wing.curva([(192, 180, 7.5), (152, 190, 6.5), (118, 198, 4.0)], (246, 244, 238), (212, 208, 198), solo_dentro=True)
    wing.curva([(186, 194, 8.0), (144, 204, 7.0), (106, 206, 5.0)], (54, 58, 66), (26, 28, 34), solo_dentro=True)

    def _cabeza(cerrado: bool) -> np.ndarray:
        hd = Lienzo(W, H)
        # Copete negro fino hacia atrás
        hd.curva([(210, 102, 4.4), (180, 88, 3.0), (150, 78, 1.8)], (52, 52, 62), (22, 22, 28))
        hd.curva([(206, 108, 3.4), (182, 98, 2.4), (160, 92, 1.4)], (52, 52, 62), (22, 22, 28))
        # Cuello y cabeza fundidos en una sola forma orgánica gris perla
        hd.curva([(210, 168, 24), (218, 138, 21), (226, 114, 26)], (216, 212, 204), (156, 150, 142))
        hd.elipse(226, 114, 28, 24, (220, 216, 208), (164, 158, 150))
        # Frente/garganta negra + mejilla blanca suave dentro de la silueta
        hd.elipse(242, 130, 16, 18, (46, 46, 54), (22, 22, 28), solo_dentro=True)
        hd.elipse(220, 120, 14, 10, (248, 246, 240), (222, 218, 210), solo_dentro=True)
        # Pico rosado con punta negra
        hd.poligono([(248, 109), (288, 117), (248, 125)], (238, 118, 124), (178, 66, 74))
        hd.poligono([(269, 113), (288, 117), (269, 121)], (46, 46, 54), (18, 18, 24), solo_dentro=True)
        hd.ojo(235, 110, 6.8, (206, 46, 56), cerrado=cerrado)
        return hd.a_uint8(contorno=True, radio=3)

    capas = [
        ("leg_l", leg_l.a_uint8(True, radio=2), (166, 222)),
        ("leg_r", leg_r.a_uint8(True, radio=2), (194, 222)),
        ("tail", tail.a_uint8(True, radio=3), (126, 198)),
        ("body", body.a_uint8(True, radio=3), (178, 194)),
        ("wing", wing.a_uint8(True, radio=2), (190, 176)),
        ("head", _cabeza(False), (212, 162)),
    ]
    return _exportar_rig_fauna("fauna_tero", "tero", (W, H), 88, capas, _cabeza(True), (212, 162))


def construir_carpintero() -> dict:
    W, H = 360, 360
    tail = Lienzo(W, H)
    tail.poligono([(152, 228), (104, 326), (130, 328), (176, 242)], (56, 62, 74), (22, 24, 32))

    legs = Lienzo(W, H)
    legs.curva([(186, 236, 6.2), (214, 248, 4.4)], (78, 76, 84), (36, 36, 44))
    legs.curva([(180, 254, 6.0), (212, 266, 4.2)], (78, 76, 84), (36, 36, 44))

    body = Lienzo(W, H)
    body.elipse(172, 198, 43, 62, (66, 74, 92), (20, 22, 30), rot_deg=20, textura=0.05)
    body.elipse(188, 196, 18, 46, (84, 96, 118), (34, 38, 50), rot_deg=18, alpha=0.45, solo_dentro=True)

    wing = Lienzo(W, H)
    wing.elipse(156, 206, 26, 50, (66, 72, 88), (22, 24, 32), rot_deg=22)
    wing.elipse(154, 202, 10, 26, (248, 246, 240), (210, 208, 200), rot_deg=22, solo_dentro=True)

    def _cabeza(cerrado: bool) -> np.ndarray:
        hd = Lienzo(W, H)
        # Cresta carmesí rizada orgánica
        hd.curva([(200, 96, 10), (186, 72, 8), (174, 58, 3.5)], (242, 58, 52), (168, 22, 24))
        hd.curva([(194, 100, 8), (174, 84, 6), (158, 76, 2.8)], (234, 48, 44), (156, 20, 22))
        # Cuello y cabeza fundidos sin costura
        hd.curva([(184, 156, 23), (196, 128, 24), (208, 108, 28)], (244, 60, 54), (164, 24, 28))
        hd.elipse(208, 108, 29, 27, (248, 66, 58), (172, 26, 30))
        # Pico fuerte cincel gris pizarra
        hd.poligono([(230, 101), (294, 111), (230, 122)], (146, 152, 164), (66, 70, 82))
        hd.ojo(218, 106, 7.2, (250, 218, 76), cerrado=cerrado)
        return hd.a_uint8(contorno=True, radio=3)

    capas = [
        ("tail", tail.a_uint8(True, radio=3), (158, 238)),
        ("legs", legs.a_uint8(True, radio=2), (188, 246)),
        ("body", body.a_uint8(True, radio=3), (174, 196)),
        ("wing", wing.a_uint8(True, radio=2), (166, 178)),
        ("head", _cabeza(False), (190, 150)),
    ]
    return _exportar_rig_fauna("fauna_carpintero", "carpintero", (W, H), 88, capas, _cabeza(True), (190, 150))


def construir_hornero() -> dict:
    W, H = 360, 360
    leg_l = Lienzo(W, H)
    leg_l.curva([(164, 226, 5.6), (156, 300, 4.0)], (126, 90, 64), (72, 48, 32))
    leg_l.curva([(140, 304, 2.8), (156, 300, 3.6), (176, 306, 2.6)], (118, 82, 58), (66, 44, 30))

    leg_r = Lienzo(W, H)
    leg_r.curva([(194, 226, 5.6), (198, 302, 4.0)], (134, 96, 68), (78, 52, 36))
    leg_r.curva([(182, 306, 2.8), (198, 302, 3.6), (220, 308, 2.6)], (126, 88, 62), (72, 48, 32))

    tail = Lienzo(W, H)
    tail.poligono([(124, 198), (54, 162), (66, 190), (132, 222)], (204, 108, 58), (128, 58, 26))

    body = Lienzo(W, H)
    body.elipse(176, 204, 65, 47, (242, 218, 186), (194, 152, 112), rot_deg=-8)
    body.elipse(164, 182, 66, 34, (208, 116, 64), (138, 66, 32), rot_deg=-10, textura=0.06, solo_dentro=True)

    wing = Lienzo(W, H)
    wing.elipse(158, 198, 45, 22, (198, 108, 56), (126, 58, 28), rot_deg=-12, textura=0.05)
    wing.curva([(132, 202, 4.2), (184, 192, 3.4)], (232, 154, 98), (176, 98, 52), solo_dentro=True)

    def _cabeza(cerrado: bool) -> np.ndarray:
        hd = Lienzo(W, H)
        hd.curva([(206, 174, 24), (218, 148, 28), (226, 138, 28)], (214, 124, 70), (146, 74, 36))
        hd.elipse(222, 140, 32, 28, (216, 126, 72), (148, 76, 38))
        hd.elipse(230, 156, 22, 14, (246, 226, 198), (214, 182, 146), solo_dentro=True)
        hd.curva([(206, 126, 4.0), (236, 124, 3.0)], (246, 226, 196), (216, 184, 148), solo_dentro=True)
        hd.poligono([(248, 134), (294, 144), (248, 148)], (134, 102, 78), (68, 48, 34))
        hd.ojo(234, 136, 6.8, (64, 36, 22), cerrado=cerrado)
        return hd.a_uint8(contorno=True, radio=3)

    capas = [
        ("leg_l", leg_l.a_uint8(True, radio=2), (164, 226)),
        ("leg_r", leg_r.a_uint8(True, radio=2), (194, 226)),
        ("tail", tail.a_uint8(True, radio=3), (126, 208)),
        ("body", body.a_uint8(True, radio=3), (176, 204)),
        ("wing", wing.a_uint8(True, radio=2), (186, 186)),
        ("head", _cabeza(False), (208, 168)),
    ]
    return _exportar_rig_fauna("fauna_hornero", "hornero", (W, H), 80, capas, _cabeza(True), (208, 168))


def construir_zorro() -> dict:
    W, H = 380, 340
    # Cola tupida en curva S peluda (nada de polígonos cuadrados!)
    tail = Lienzo(W, H)
    tail.curva(
        [(122, 204, 16), (92, 210, 26), (56, 194, 30), (34, 166, 20), (26, 148, 8)],
        (194, 188, 176), (118, 114, 106), textura=0.07,
    )
    tail.curva([(66, 198, 22), (42, 174, 22), (28, 152, 11)], (72, 70, 76), (34, 34, 38), solo_dentro=True)
    tail.curva([(36, 162, 12), (26, 148, 7)], (244, 240, 230), (208, 202, 190), solo_dentro=True)

    # 4 Patas orgánicas con muslo suave naciendo bajo el cuerpo
    def _pata(x0: float, y0: float, x1: float, y1: float, oscuro: bool = False) -> np.ndarray:
        lg = Lienzo(W, H)
        c1 = (206, 174, 134) if not oscuro else (168, 138, 104)
        c2 = (146, 116, 84) if not oscuro else (112, 88, 64)
        lg.curva([(x0, y0, 18), (x0 - 3, (y0 + y1) * 0.52, 12), (x1, y1, 9.5)], c1, c2)
        lg.elipse(x1 + 5, y1 + 4, 12, 7.5, (76, 64, 56), (38, 32, 28))
        return lg.a_uint8(contorno=True, radio=2)

    leg_bl = _pata(134, 210, 122, 294, oscuro=True)
    leg_br = _pata(162, 212, 156, 298, oscuro=False)
    leg_fl = _pata(224, 212, 220, 294, oscuro=True)
    leg_fr = _pata(248, 212, 252, 298, oscuro=False)

    # Cuerpo esbelto de zorro patagónico con lomo gris plateado y pecho crema peludo
    body = Lienzo(W, H)
    body.curva([(126, 198, 40), (186, 194, 44), (242, 196, 40)], (218, 196, 160), (146, 128, 102), textura=0.07)
    body.elipse(182, 174, 74, 26, (166, 168, 168), (102, 106, 110), rot_deg=-3, textura=0.08, solo_dentro=True)
    body.elipse(246, 202, 32, 32, (248, 242, 228), (214, 202, 182), solo_dentro=True)
    body.elipse(188, 230, 62, 14, (238, 228, 208), (198, 184, 160), alpha=0.65, solo_dentro=True)

    def _cabeza(cerrado: bool) -> np.ndarray:
        hd = Lienzo(W, H)
        # Orejas grandes erguidas suaves
        hd.curva([(256, 118, 16), (250, 88, 11), (246, 66, 4)], (202, 136, 88), (134, 80, 44))
        hd.curva([(256, 114, 10), (251, 90, 6.5), (248, 76, 2.5)], (246, 224, 200), (210, 180, 152), solo_dentro=True)
        hd.curva([(288, 116, 16), (296, 86, 11), (300, 64, 4)], (212, 144, 94), (140, 84, 48))
        hd.curva([(290, 112, 10), (296, 88, 6.5), (298, 74, 2.5)], (248, 226, 204), (212, 182, 154), solo_dentro=True)
        # Cuello + cráneo + hocico fundidos orgánicamente en una sola forma!
        hd.curva([(250, 174, 26), (266, 148, 34), (282, 138, 34)], (196, 178, 152), (132, 118, 98), textura=0.05)
        hd.curva([(286, 140, 24), (314, 148, 14), (338, 152, 7)], (228, 208, 182), (174, 148, 120))
        # Mejillas y barbilla crema suave
        hd.elipse(286, 156, 36, 18, (250, 244, 232), (218, 206, 188), solo_dentro=True)
        # Nariz negra brillante
        hd.elipse(340, 150, 7.5, 6.0, (54, 48, 52), (18, 16, 18))
        hd.elipse(338, 148, 2.6, 2.0, (190, 190, 200), (120, 120, 130))
        hd.ojo(282, 132, 6.6, (78, 48, 26), cerrado=cerrado)
        hd.ojo(306, 134, 5.8, (78, 48, 26), cerrado=cerrado)
        return hd.a_uint8(contorno=True, radio=3)

    capas = [
        ("tail", tail.a_uint8(True, radio=3), (120, 204)),
        ("leg_bl", leg_bl, (134, 212)),
        ("leg_fl", leg_fl, (224, 212)),
        ("leg_br", leg_br, (162, 212)),
        ("leg_fr", leg_fr, (248, 212)),
        ("body", body.a_uint8(True, radio=3), (190, 198)),
        ("head", _cabeza(False), (254, 168)),
    ]
    return _exportar_rig_fauna("fauna_zorro", "zorro", (W, H), 86, capas, _cabeza(True), (254, 168))


def construir_choique() -> dict:
    W, H = 380, 380
    # Patas largas continuas sin cortes internos, detrás del cuerpo
    leg_l = Lienzo(W, H)
    leg_l.curva([(170, 218, 13), (156, 282, 7.2), (158, 352, 6.2)], (210, 186, 150), (144, 124, 96))
    leg_l.curva([(140, 356, 4.0), (158, 352, 5.4), (186, 356, 3.6)], (196, 172, 138), (132, 112, 86))

    leg_r = Lienzo(W, H)
    leg_r.curva([(202, 218, 13), (206, 284, 7.2), (214, 354, 6.2)], (222, 198, 162), (156, 134, 106))
    leg_r.curva([(196, 358, 4.0), (214, 354, 5.4), (242, 358, 3.6)], (206, 182, 148), (142, 122, 94))

    # Cuerpo plumoso grande moteado con delicadas puntas blancas patagónicas
    body = Lienzo(W, H)
    body.elipse(172, 196, 86, 60, (166, 150, 130), (96, 86, 74), rot_deg=-6, textura=0.09)
    # Plumas escalonadas suaves (sin bordes negros) + delicadas motitas blancas
    for fx, fy, rx, ry in [
        (114, 192, 26, 14), (134, 170, 28, 14), (162, 166, 28, 14),
        (142, 200, 26, 14), (176, 192, 26, 14), (124, 214, 24, 12),
        (162, 216, 24, 12), (196, 182, 22, 12), (146, 184, 24, 12),
    ]:
        body.elipse(fx, fy, rx, ry, (152, 136, 118), (104, 92, 78), rot_deg=-18, alpha=0.85, solo_dentro=True)
        body.elipse(fx - rx * 0.56, fy + ry * 0.24, 5.2, 3.6, (248, 246, 238), (222, 218, 208), alpha=0.92, solo_dentro=True)

    def _cuello_cabeza(cerrado: bool) -> np.ndarray:
        nh = Lienzo(W, H)
        # Cuello largo continuo en curva S elegante (100% sin costuras!)
        nh.curva(
            [(228, 180, 25), (246, 148, 18), (258, 112, 14), (266, 78, 13.5), (276, 68, 19)],
            (204, 188, 166), (138, 124, 106), textura=0.04,
        )
        nh.elipse(276, 68, 24, 18, (206, 190, 168), (142, 128, 110))
        nh.poligono([(294, 62), (332, 70), (294, 77)], (222, 196, 152), (158, 134, 96))
        nh.ojo(284, 64, 5.8, (56, 38, 24), cerrado=cerrado)
        return nh.a_uint8(contorno=True, radio=3)

    capas = [
        ("leg_l", leg_l.a_uint8(True, radio=2), (170, 222)),
        ("leg_r", leg_r.a_uint8(True, radio=2), (202, 222)),
        ("body", body.a_uint8(True, radio=3), (176, 196)),
        ("head", _cuello_cabeza(False), (232, 174)),
    ]
    return _exportar_rig_fauna("fauna_choique", "choique", (W, H), 106, capas, _cuello_cabeza(True), (232, 174))


def generar_todos_los_rigs_fauna() -> dict[str, dict]:
    return {
        "fauna_tero": construir_tero(),
        "fauna_carpintero": construir_carpintero(),
        "fauna_hornero": construir_hornero(),
        "fauna_zorro": construir_zorro(),
        "fauna_choique": construir_choique(),
    }


if __name__ == "__main__":
    rigs = generar_todos_los_rigs_fauna()
    print(f"\nFAUNA HD ARTICULADA OK: {len(rigs)} especies generadas.")
