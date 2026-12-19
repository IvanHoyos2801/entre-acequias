"""Generador pictórico HD supersampled (4x -> Lanczos) para Entre Acequias (v4.4.0).
Produce 19 sprites ilustrados HD coherentes con el estilo cálido hand-painted de assets/sprites_hd/
(luz solar desde arriba-izquierda, contornos tinta marrón cálido, volumen suave y textura orgánica):
- 6 Cultivos HD (128x128): crop_wheat_1..3_hd, crop_pea_hd, crop_sunflower_hd, crop_pumpkin_hd
- 5 Fauna Patagónica HD: fauna_tero_hd, fauna_hornero_hd, fauna_choique_hd, fauna_zorro_hd, fauna_carpintero_hd
- 2 Props de Chacra HD: composter_hd, sign_post_hd
- 6 Adornos Plaza Criolla HD: decor_lamp_hd, decor_bench_hd, decor_pergola_hd, decor_fountain_hd, decor_willow_hd, decor_flowerbox_hd

Usa únicamente Python estándar + numpy + ffmpeg (sin Pillow).
"""
from __future__ import annotations

import math
import pathlib
import subprocess
import struct
import zlib
import numpy as np

OUT_HD = pathlib.Path(r"C:\Users\Ivan Hoyos\Documents\Entre-Acequias-1.1\godot_project\assets\sprites_hd")
OUT_HD.mkdir(parents=True, exist_ok=True)

INK = (52, 32, 20)


def guardar_png(arr: np.ndarray, ruta: pathlib.Path) -> None:
    h, w, _ = arr.shape
    raw_rows = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))

    def _chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + _chunk(b"IHDR", ihdr) + _chunk(b"IDAT", zlib.compress(raw_rows, 9)) + _chunk(b"IEND", b"")
    ruta.write_bytes(png)


def escalar_lanczos(arr: np.ndarray, dst_w: int, dst_h: int) -> np.ndarray:
    h, w, _ = arr.shape
    raw = subprocess.run(
        [
            "ffmpeg", "-v", "error",
            "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{w}x{h}", "-i", "-",
            "-vf", f"scale={dst_w}:{dst_h}:flags=lanczos",
            "-f", "rawvideo", "-pix_fmt", "rgba", "-",
        ],
        input=arr.tobytes(), capture_output=True, check=True,
    ).stdout
    return np.frombuffer(raw, dtype=np.uint8).reshape((dst_h, dst_w, 4)).copy()


class LienzoHD:
    """Lienzo RGBA float32 de alta resolución con pinceles pictóricos sombreados (luz arriba-izquierda)."""

    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.buf = np.zeros((h, w, 4), dtype=np.float32)

    def _blend_mask(self, x0: int, y0: int, x1: int, y1: int, mask: np.ndarray, col: np.ndarray) -> None:
        """Mezcla Porter-Duff source-over sobre la subregión [y0:y1, x0:x1]."""
        sa = np.clip(mask, 0.0, 1.0)
        if not np.any(sa > 0.002):
            return
        dst = self.buf[y0:y1, x0:x1]
        da = dst[:, :, 3] / 255.0
        out_a = sa + da * (1.0 - sa)
        safe_a = np.where(out_a > 1e-5, out_a, 1.0)
        for c in range(3):
            dst[:, :, c] = (col[:, :, c] * sa + dst[:, :, c] * da * (1.0 - sa)) / safe_a
        dst[:, :, 3] = out_a * 255.0

    def elipse_volumetrica(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        col_luz: tuple[int, int, int],
        col_base: tuple[int, int, int],
        col_sombra: tuple[int, int, int],
        angulo: float = 0.0,
        borde: float = 4.0,
        alpha: float = 1.0,
        col_borde: tuple[int, int, int] = INK,
    ) -> None:
        pad = int(max(rx, ry) + borde + 6)
        x0, x1 = max(0, int(cx - pad)), min(self.w, int(cx + pad + 1))
        y0, y1 = max(0, int(cy - pad)), min(self.h, int(cy + pad + 1))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        dx = xx - cx
        dy = yy - cy
        ca, sa = math.cos(-angulo), math.sin(-angulo)
        ux = (dx * ca - dy * sa) / max(1.0, rx)
        uy = (dx * sa + dy * ca) / max(1.0, ry)
        r = np.sqrt(ux * ux + uy * uy)
        px_scale = max(1.0, min(rx, ry))
        edge_w = borde / px_scale

        # Máscara total suave
        m_ext = np.clip((1.0 + edge_w - r) * px_scale * 0.75, 0.0, 1.0) * alpha
        if not np.any(m_ext > 0.003):
            return
        m_int = np.clip((1.0 - r) * px_scale * 0.85, 0.0, 1.0)

        # Iluminación esférica arriba-izquierda (-0.42, -0.45)
        luz = np.clip(0.55 - 0.55 * (ux * 0.72 + uy * 0.78) + 0.12 * (1.0 - r), 0.0, 1.0)
        # Microtextura pictórica sutil
        ruido = (np.sin(xx * 0.27 + yy * 0.19) * np.cos(yy * 0.23 - xx * 0.11)) * 0.045
        t = np.clip(luz + ruido, 0.0, 1.0)

        col = np.zeros((y1 - y0, x1 - x0, 3), dtype=np.float32)
        for c in range(3):
            # Interpolar sombra -> base -> luz
            low = col_sombra[c] * (1.0 - t * 2.0) + col_base[c] * (t * 2.0)
            high = col_base[c] * (2.0 - t * 2.0) + col_luz[c] * (t * 2.0 - 1.0)
            fill_c = np.where(t < 0.5, low, high)
            col[:, :, c] = col_borde[c] * (1.0 - m_int) + fill_c * m_int

        self._blend_mask(x0, y0, x1, y1, m_ext, col)

    def capsula(
        self,
        p0: tuple[float, float],
        p1: tuple[float, float],
        r0: float,
        r1: float,
        col_luz: tuple[int, int, int],
        col_base: tuple[int, int, int],
        col_sombra: tuple[int, int, int],
        borde: float = 3.5,
        col_borde: tuple[int, int, int] = INK,
    ) -> None:
        rmax = max(r0, r1) + borde + 4
        x0 = max(0, int(min(p0[0], p1[0]) - rmax))
        x1 = min(self.w, int(max(p0[0], p1[0]) + rmax + 1))
        y0 = max(0, int(min(p0[1], p1[1]) - rmax))
        y1 = min(self.h, int(max(p0[1], p1[1]) + rmax + 1))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        vx, vy = p1[0] - p0[0], p1[1] - p0[1]
        l2 = max(1e-4, vx * vx + vy * vy)
        t = np.clip(((xx - p0[0]) * vx + (yy - p0[1]) * vy) / l2, 0.0, 1.0)
        px = p0[0] + t * vx
        py = p0[1] + t * vy
        dx = xx - px
        dy = yy - py
        dist = np.sqrt(dx * dx + dy * dy)
        rad = r0 * (1.0 - t) + r1 * t
        m_ext = np.clip((rad + borde - dist) * 0.8, 0.0, 1.0)
        if not np.any(m_ext > 0.003):
            return
        m_int = np.clip((rad - dist) * 0.9, 0.0, 1.0)
        # Sombreado cilíndrico arriba-izquierda
        nrm = np.where(rad > 0.5, (-dx * 0.65 - dy * 0.75) / np.maximum(1.0, rad), 0.0)
        s = np.clip(0.52 + 0.48 * nrm, 0.0, 1.0)
        col = np.zeros((y1 - y0, x1 - x0, 3), dtype=np.float32)
        for c in range(3):
            low = col_sombra[c] * (1.0 - s * 2.0) + col_base[c] * (s * 2.0)
            high = col_base[c] * (2.0 - s * 2.0) + col_luz[c] * (s * 2.0 - 1.0)
            fill_c = np.where(s < 0.5, low, high)
            col[:, :, c] = col_borde[c] * (1.0 - m_int) + fill_c * m_int
        self._blend_mask(x0, y0, x1, y1, m_ext, col)

    def poligono(
        self,
        pts: list[tuple[float, float]],
        col_top: tuple[int, int, int],
        col_bot: tuple[int, int, int],
        borde: float = 4.0,
        col_borde: tuple[int, int, int] = INK,
        alpha: float = 1.0,
    ) -> None:
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0 = max(0, int(min(xs) - borde - 4))
        x1 = min(self.w, int(max(xs) + borde + 5))
        y0 = max(0, int(min(ys) - borde - 4))
        y1 = min(self.h, int(max(ys) + borde + 5))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        n = len(pts)
        dentro = np.zeros_like(xx, dtype=bool)
        min_d = np.full_like(xx, 1e6, dtype=np.float32)
        for i in range(n):
            ax, ay = pts[i]
            bx, by = pts[(i + 1) % n]
            cond = ((ay > yy) != (by > yy)) & (xx < (bx - ax) * (yy - ay) / ((by - ay) + 1e-6) + ax)
            dentro ^= cond
            vx, vy = bx - ax, by - ay
            l2 = max(1e-4, vx * vx + vy * vy)
            tt = np.clip(((xx - ax) * vx + (yy - ay) * vy) / l2, 0.0, 1.0)
            d = np.sqrt((xx - (ax + tt * vx)) ** 2 + (yy - (ay + tt * vy)) ** 2)
            min_d = np.minimum(min_d, d)

        signed = np.where(dentro, min_d, -min_d)
        m_ext = np.clip((signed + borde) * 0.85, 0.0, 1.0) * alpha
        if not np.any(m_ext > 0.003):
            return
        m_int = np.clip(signed * 0.9, 0.0, 1.0)
        frac_y = np.clip((yy - min(ys)) / max(1.0, max(ys) - min(ys)), 0.0, 1.0)
        ruido = np.sin(xx * 0.18 + yy * 0.22) * 0.04
        fy = np.clip(frac_y + ruido, 0.0, 1.0)
        col = np.zeros((y1 - y0, x1 - x0, 3), dtype=np.float32)
        for c in range(3):
            fill_c = col_top[c] * (1.0 - fy) + col_bot[c] * fy
            col[:, :, c] = col_borde[c] * (1.0 - m_int) + fill_c * m_int
        self._blend_mask(x0, y0, x1, y1, m_ext, col)

    def curva(
        self,
        p0: tuple[float, float],
        p1: tuple[float, float],
        p2: tuple[float, float],
        r0: float,
        r1: float,
        col_luz: tuple[int, int, int],
        col_base: tuple[int, int, int],
        col_sombra: tuple[int, int, int],
        pasos: int = 12,
        borde: float = 3.0,
        col_borde: tuple[int, int, int] = INK,
    ) -> None:
        """Trazo Bézier cuadrático continuo en un solo pase (cero anillos internos entre segmentos)."""
        pts = []
        rads = []
        for i in range(pasos + 1):
            t = i / pasos
            mt = 1.0 - t
            pts.append((
                mt * mt * p0[0] + 2 * mt * t * p1[0] + t * t * p2[0],
                mt * mt * p0[1] + 2 * mt * t * p1[1] + t * t * p2[1],
            ))
            rads.append(r0 * (1.0 - t) + r1 * t)
        rmax = max(r0, r1) + borde + 5
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0 = max(0, int(min(xs) - rmax))
        x1 = min(self.w, int(max(xs) + rmax + 1))
        y0 = max(0, int(min(ys) - rmax))
        y1 = min(self.h, int(max(ys) + rmax + 1))
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        min_sd = np.full_like(xx, 1e6, dtype=np.float32)
        best_nrm = np.zeros_like(xx, dtype=np.float32)
        for i in range(pasos):
            ax, ay = pts[i]
            bx, by = pts[i + 1]
            vx, vy = bx - ax, by - ay
            l2 = max(1e-4, vx * vx + vy * vy)
            tt = np.clip(((xx - ax) * vx + (yy - ay) * vy) / l2, 0.0, 1.0)
            px = ax + tt * vx
            py = ay + tt * vy
            dx = xx - px
            dy = yy - py
            dist = np.sqrt(dx * dx + dy * dy)
            rad = rads[i] * (1.0 - tt) + rads[i + 1] * tt
            sd = dist - rad
            mejor = sd < min_sd
            min_sd = np.where(mejor, sd, min_sd)
            nrm = (-dx * 0.65 - dy * 0.75) / np.maximum(1.0, rad)
            best_nrm = np.where(mejor, nrm, best_nrm)
        m_ext = np.clip((borde - min_sd) * 0.85, 0.0, 1.0)
        if not np.any(m_ext > 0.003):
            return
        m_int = np.clip((-min_sd) * 0.9, 0.0, 1.0)
        s = np.clip(0.52 + 0.48 * best_nrm, 0.0, 1.0)
        col = np.zeros((y1 - y0, x1 - x0, 3), dtype=np.float32)
        for c in range(3):
            low = col_sombra[c] * (1.0 - s * 2.0) + col_base[c] * (s * 2.0)
            high = col_base[c] * (2.0 - s * 2.0) + col_luz[c] * (s * 2.0 - 1.0)
            fill_c = np.where(s < 0.5, low, high)
            col[:, :, c] = col_borde[c] * (1.0 - m_int) + fill_c * m_int
        self._blend_mask(x0, y0, x1, y1, m_ext, col)

    def exportar(self, nombre: str, dst_w: int, dst_h: int) -> None:
        rgba = np.clip(self.buf, 0, 255).astype(np.uint8)
        esc = escalar_lanczos(rgba, dst_w, dst_h)
        dst = OUT_HD / nombre
        guardar_png(esc, dst)
        print(f"HD LOCAL OK: {nombre} ({dst_w}x{dst_h}, {dst.stat().st_size/1024:.1f} KB)")


def _puntos_rombo_parcela(n_filas: int, n_cols: int, cx: float = 256.0, cy: float = 382.0, radio_x: float = 165.0, radio_y: float = 78.0) -> list[tuple[float, float]]:
    pts = []
    for fy in range(n_filas):
        for fx in range(n_cols):
            u = (fx + 0.5) / n_cols - 0.5
            v = (fy + 0.5) / n_filas - 0.5
            px = cx + (u - v) * radio_x
            py = cy + (u + v) * radio_y
            pts.append((px, py))
    pts.sort(key=lambda p: p[1])
    return pts


# ============================================================
# 1. CULTIVOS HD (6 sprites 128x128 desde lienzo 512x512)
# ============================================================

def gen_trigo(etapa: int) -> None:
    c = LienzoHD(512, 512)
    pts = _puntos_rombo_parcela(4 if etapa == 1 else 5, 4 if etapa == 1 else 5, cy=386.0, radio_x=172.0, radio_y=80.0)
    for i, (px, py) in enumerate(pts):
        jx = math.sin(i * 2.3) * 8.0
        jy = math.cos(i * 1.9) * 5.0
        bx, by = px + jx, py + jy
        if etapa == 1:
            # Brotes tiernos arqueados en abanico verde fresco
            for b in (-1, 0, 1):
                ang = b * 0.45 + math.sin(i + b) * 0.12
                alto = 62.0 + (i % 3) * 10.0 - abs(b) * 10.0
                c.curva(
                    (bx + b * 4, by),
                    (bx + math.sin(ang) * 28, by - alto * 0.65),
                    (bx + math.sin(ang) * 46, by - alto),
                    6.5, 2.2,
                    (172, 224, 92), (108, 174, 58), (58, 108, 36),
                    pasos=6, borde=2.8,
                )
        elif etapa == 2:
            # Trigo en crecimiento verde-lima con primeras espigas claras
            for b in (-1, 1):
                inclin = b * 18.0 + math.sin(i * 1.7) * 10.0
                alto = 128.0 + (i % 4) * 14.0
                c.curva(
                    (bx + b * 5, by),
                    (bx + inclin * 0.5, by - alto * 0.55),
                    (bx + inclin, by - alto),
                    6.2, 3.0,
                    (192, 222, 92), (124, 178, 58), (64, 106, 36),
                    pasos=7, borde=2.6,
                )
                # Espiga verde-dorada
                ex, ey = bx + inclin, by - alto
                for g in range(3):
                    c.elipse_volumetrica(
                        ex + (g - 1) * 4, ey - 10 - g * 9, 8.5, 13.0,
                        (236, 232, 128), (186, 198, 76), (118, 136, 44),
                        angulo=inclin * 0.012, borde=2.4,
                    )
        else:
            # Trigo maduro dorado abundante y curvado por el peso del grano
            for b in (-1, 0, 1):
                inclin = b * 22.0 + math.sin(i * 1.3 + b) * 16.0
                alto = 165.0 + (i % 4) * 18.0 - abs(b) * 14.0
                c.curva(
                    (bx + b * 6, by + 4),
                    (bx + inclin * 0.45, by - alto * 0.6),
                    (bx + inclin, by - alto),
                    6.0, 3.2,
                    (236, 206, 98), (194, 154, 60), (118, 86, 32),
                    pasos=7, borde=2.4,
                )
                # Espiga dorada tupida con granitos
                ex, ey = bx + inclin, by - alto
                ang_e = inclin * 0.011
                for g in range(5):
                    ox = math.sin(ang_e) * g * 10.0 + ((-1) ** g) * 4.5
                    oy = -g * 10.0
                    c.elipse_volumetrica(
                        ex + ox, ey + oy, 9.5, 14.5,
                        (255, 234, 132), (235, 184, 62), (162, 104, 28),
                        angulo=ang_e + ((-1) ** g) * 0.25, borde=2.4,
                    )
    c.exportar(f"crop_wheat_{etapa}_hd.png", 128, 128)


def gen_arveja() -> None:
    c = LienzoHD(512, 512)
    pts = _puntos_rombo_parcela(3, 3, cy=380.0, radio_x=156.0, radio_y=72.0)
    for i, (px, py) in enumerate(pts):
        # Tutor de caña patagónica rústica
        alto_c = 175.0 + (i % 3) * 18.0
        inclin = (i % 3 - 1) * 10.0
        c.capsula((px, py + 8), (px + inclin, py - alto_c), 7.5, 5.0, (214, 174, 114), (168, 126, 74), (104, 72, 38), borde=3.0)
        # Follaje trepador en racimos frondosos
        for k in range(5):
            fy = py - 24 - k * 28.0
            fx = px + inclin * (k / 5.0) + math.sin(i * 2.1 + k * 1.6) * 20.0
            c.elipse_volumetrica(
                fx, fy, 26.0 - k * 1.8, 20.0 - k * 1.2,
                (144, 212, 86), (78, 158, 56), (40, 94, 34),
                angulo=math.sin(k + i) * 0.5, borde=2.8,
            )
            # Vainas colgantes verde brillante
            if k in (1, 2, 3):
                c.curva(
                    (fx + 10, fy + 4), (fx + 22, fy + 18), (fx + 14, fy + 34),
                    6.5, 4.5, (186, 236, 102), (118, 192, 62), (62, 118, 36),
                    pasos=5, borde=2.4,
                )
        # Florecitas blancas de arveja
        for fl in range(2):
            c.elipse_volumetrica(
                px + (fl * 2 - 1) * 18, py - 95 - fl * 32, 9.0, 8.0,
                (255, 255, 250), (242, 238, 222), (190, 184, 168),
                borde=2.2,
            )
    c.exportar("crop_pea_hd.png", 128, 128)


def gen_girasol() -> None:
    c = LienzoHD(512, 512)
    pts = _puntos_rombo_parcela(3, 3, cy=388.0, radio_x=152.0, radio_y=70.0)
    for i, (px, py) in enumerate(pts):
        alto = 185.0 + (i % 3) * 22.0
        inclin = math.sin(i * 1.8) * 16.0
        # Tallo robusto verde
        c.curva(
            (px, py + 6), (px + inclin * 0.5, py - alto * 0.5), (px + inclin, py - alto),
            9.5, 6.5, (148, 204, 78), (88, 152, 52), (46, 92, 32),
            pasos=7, borde=3.0,
        )
        # Dos hojas anchas acorazonadas
        for lado in (-1, 1):
            c.elipse_volumetrica(
                px + inclin * 0.45 + lado * 26, py - alto * 0.42 + lado * 8,
                26.0, 16.0, (146, 208, 82), (82, 148, 52), (42, 88, 30),
                angulo=lado * 0.45, borde=2.8,
            )
        # Flor de girasol: 12 pétalos dorados radiales + centro tostado
        fx, fy = px + inclin, py - alto
        r_fl = 34.0 if i >= 4 else 30.0
        for p in range(12):
            a = p * (math.tau / 12.0) + i * 0.2
            c.elipse_volumetrica(
                fx + math.cos(a) * r_fl * 0.82, fy + math.sin(a) * r_fl * 0.72,
                14.5, 7.2,
                (255, 240, 118), (248, 194, 42), (196, 124, 18),
                angulo=a, borde=2.2,
            )
        c.elipse_volumetrica(
            fx, fy, r_fl * 0.55, r_fl * 0.48,
            (138, 84, 42), (92, 52, 26), (48, 26, 14),
            borde=2.8,
        )
        # Brillo sutil de semillas en el centro
        c.elipse_volumetrica(fx - 4, fy - 4, 6.0, 5.0, (186, 128, 66), (138, 84, 42), (92, 52, 26), borde=0.0)
    c.exportar("crop_sunflower_hd.png", 128, 128)


def gen_zapallo() -> None:
    c = LienzoHD(512, 512)
    # Guías y hojas anchas cubriendo el suelo
    hojas = _puntos_rombo_parcela(4, 4, cy=380.0, radio_x=176.0, radio_y=84.0)
    for i, (hx, hy) in enumerate(hojas):
        c.elipse_volumetrica(
            hx, hy, 36.0, 22.0,
            (132, 198, 76), (72, 142, 48), (38, 84, 28),
            angulo=math.sin(i * 1.4) * 0.6, borde=3.0,
        )
    # 5 Zapallos Anco / criollos anaranjados volumétricos con gajos
    zapallos = [
        (256, 326, 1.05),
        (184, 362, 0.96),
        (332, 364, 0.98),
        (222, 408, 1.08),
        (304, 412, 1.02),
    ]
    for zx, zy, esc in zapallos:
        # 3 gajos solapados para volumen realista
        for gx, sc_x, sc_y in ((-18 * esc, 26 * esc, 30 * esc), (18 * esc, 26 * esc, 30 * esc), (0.0, 28 * esc, 34 * esc)):
            c.elipse_volumetrica(
                zx + gx, zy, sc_x, sc_y,
                (255, 194, 92), (234, 134, 42), (162, 74, 20),
                borde=3.2,
            )
        # Cabito leñoso curvado arriba
        c.curva(
            (zx, zy - 28 * esc), (zx + 6 * esc, zy - 44 * esc), (zx + 16 * esc, zy - 48 * esc),
            6.5 * esc, 3.8 * esc, (152, 186, 78), (94, 128, 46), (52, 74, 26),
            pasos=5, borde=2.6,
        )
    # Florecita amarilla de zapallo
    c.elipse_volumetrica(158, 392, 14, 11, (255, 232, 110), (242, 182, 44), (178, 112, 22), borde=2.4)
    c.exportar("crop_pumpkin_hd.png", 128, 128)


# ============================================================
# 2. FAUNA PATAGÓNICA HD (5 especies ilustradas)
# ============================================================

def gen_tero() -> None:
    c = LienzoHD(384, 384)
    # Patas rosadas largas del tero
    c.capsula((176, 250), (168, 340), 5.0, 4.0, (238, 134, 146), (204, 96, 110), (138, 56, 68), borde=2.8)
    c.capsula((208, 250), (222, 336), 5.0, 4.0, (238, 134, 146), (204, 96, 110), (138, 56, 68), borde=2.8)
    # Cuerpo blanco/gris perla
    c.elipse_volumetrica(188, 214, 72, 46, (244, 240, 232), (210, 206, 198), (146, 142, 136), angulo=-0.18, borde=4.0)
    # Ala pardo-oliva con brillo bronceado
    c.elipse_volumetrica(166, 208, 60, 32, (166, 152, 128), (118, 108, 92), (66, 60, 52), angulo=-0.22, borde=3.5)
    # Pecho negro característico del tero
    c.elipse_volumetrica(226, 214, 34, 34, (74, 78, 86), (42, 44, 52), (24, 26, 32), borde=3.4)
    # Cabeza gris-blanca con antifaz negro y copete largo
    c.elipse_volumetrica(236, 156, 30, 28, (238, 236, 230), (192, 190, 184), (130, 128, 124), borde=3.5)
    c.curva((212, 144), (176, 130), (148, 142), 5.0, 2.2, (82, 86, 94), (42, 46, 54), (22, 24, 28), pasos=6, borde=2.4)
    # Pico rosado punta negra + ojo rojo vivo
    c.poligono([(260, 150), (298, 158), (260, 166)], (242, 132, 140), (180, 68, 78), borde=3.0)
    c.elipse_volumetrica(246, 150, 6.5, 6.5, (236, 72, 62), (192, 42, 38), (110, 20, 20), borde=2.0)
    c.elipse_volumetrica(244, 148, 2.2, 2.2, (255, 255, 255), (255, 255, 255), (240, 240, 240), borde=0.0)
    c.exportar("fauna_tero_hd.png", 96, 96)


def gen_hornero() -> None:
    c = LienzoHD(384, 448)
    # Poste de quebracho patagónico
    c.poligono([(160, 210), (224, 210), (232, 426), (152, 426)], (168, 124, 82), (96, 66, 42), borde=4.0)
    # Hornito de barro redondo sobre el poste con boca lateral
    c.elipse_volumetrica(192, 178, 68, 56, (226, 168, 114), (186, 126, 76), (124, 78, 44), borde=4.0)
    c.elipse_volumetrica(226, 186, 18, 26, (76, 46, 28), (44, 26, 16), (26, 14, 10), borde=3.0)
    # Hornero posado orgulloso arriba del nido (plumaje rufous/canela)
    c.capsula((178, 118), (176, 136), 4.0, 3.5, (140, 112, 86), (104, 80, 60), (68, 50, 36), borde=2.2)
    c.capsula((198, 118), (202, 136), 4.0, 3.5, (140, 112, 86), (104, 80, 60), (68, 50, 36), borde=2.2)
    c.elipse_volumetrica(182, 98, 42, 26, (218, 144, 86), (178, 104, 54), (118, 64, 32), angulo=-0.15, borde=3.5)
    # Pechito crema claro + cola levantada
    c.elipse_volumetrica(198, 106, 22, 16, (248, 234, 210), (224, 202, 172), (174, 148, 118), borde=2.2)
    c.poligono([(146, 98), (106, 82), (114, 106), (152, 108)], (186, 106, 56), (120, 64, 30), borde=3.0)
    # Cabeza y pico fino
    c.elipse_volumetrica(214, 72, 22, 20, (216, 142, 84), (174, 102, 52), (116, 62, 30), borde=3.2)
    c.poligono([(232, 68), (260, 74), (232, 80)], (146, 126, 106), (92, 76, 62), borde=2.6)
    c.elipse_volumetrica(222, 68, 4.8, 4.8, (54, 36, 24), (28, 18, 12), (16, 10, 8), borde=1.5)
    c.elipse_volumetrica(221, 66.5, 1.8, 1.8, (255, 255, 255), (255, 255, 255), (240, 240, 240), borde=0.0)
    c.exportar("fauna_hornero_hd.png", 96, 112)


def gen_choique() -> None:
    c = LienzoHD(448, 448)
    # Patas largas fuertes de ñandú patagónico
    c.capsula((196, 260), (186, 404), 8.5, 6.0, (212, 186, 144), (168, 140, 102), (112, 90, 62), borde=3.5)
    c.capsula((242, 260), (262, 400), 8.5, 6.0, (212, 186, 144), (168, 140, 102), (112, 90, 62), borde=3.5)
    # Cuerpo plumoso grande pardo-gris moteado de blanco
    c.elipse_volumetrica(206, 226, 94, 68, (186, 168, 144), (138, 122, 102), (84, 72, 58), angulo=-0.12, borde=4.2)
    for px, py in ((150, 232), (176, 252), (210, 256), (240, 242), (166, 212)):
        c.elipse_volumetrica(px, py, 24, 14, (236, 228, 214), (186, 174, 156), (122, 112, 98), angulo=-0.3, borde=2.4)
    # Cuello largo curvo
    c.curva((266, 198), (288, 140), (296, 90), 22.0, 14.0, (206, 190, 168), (156, 140, 120), (102, 88, 72), pasos=8, borde=3.8)
    # Cabeza pequeña + pico chato + ojo expresivo
    c.elipse_volumetrica(308, 82, 26, 20, (214, 198, 176), (164, 148, 128), (106, 92, 76), borde=3.4)
    c.poligono([(328, 78), (364, 86), (328, 94)], (228, 192, 134), (168, 134, 84), borde=3.0)
    c.elipse_volumetrica(316, 78, 5.5, 5.5, (54, 38, 24), (24, 16, 10), (12, 8, 6), borde=1.6)
    c.elipse_volumetrica(314.5, 76.5, 2.0, 2.0, (255, 255, 255), (255, 255, 255), (240, 240, 240), borde=0.0)
    c.exportar("fauna_choique_hd.png", 112, 112)


def gen_zorro() -> None:
    c = LienzoHD(448, 384)
    # Cola tupida gris-plateada con punta oscura
    c.curva((140, 244), (72, 210), (76, 142), 28.0, 18.0, (214, 206, 196), (158, 148, 138), (94, 86, 80), pasos=9, borde=4.0)
    c.elipse_volumetrica(78, 144, 22, 24, (96, 88, 84), (62, 56, 54), (36, 32, 32), borde=3.2)
    # Patitas ocráceas
    for px, py in ((162, 260), (200, 264), (256, 262), (288, 268)):
        c.capsula((px, py), (px + 4, 336), 11.0, 8.5, (226, 174, 122), (186, 132, 84), (120, 80, 48), borde=3.4)
    # Cuerpo esbelto gris-ocre patagónico
    c.elipse_volumetrica(220, 228, 86, 48, (206, 186, 164), (156, 138, 120), (96, 84, 72), angulo=-0.08, borde=4.0)
    # Pecho crema
    c.elipse_volumetrica(278, 228, 32, 34, (250, 240, 224), (226, 212, 192), (176, 160, 140), borde=2.8)
    # Cabeza alerta con orejas grandes triangulares
    c.poligono([(274, 150), (262, 92), (304, 132)], (216, 152, 102), (146, 92, 56), borde=3.6)
    c.poligono([(308, 148), (326, 92), (344, 144)], (216, 152, 102), (146, 92, 56), borde=3.6)
    c.elipse_volumetrica(302, 168, 42, 34, (228, 172, 122), (186, 132, 86), (124, 82, 50), borde=3.8)
    # Hocico crema + nariz negra + ojito brillante
    c.poligono([(324, 162), (370, 178), (324, 192)], (250, 240, 226), (212, 196, 176), borde=3.2)
    c.elipse_volumetrica(368, 177, 8.5, 7.0, (70, 64, 62), (34, 30, 30), (16, 14, 14), borde=2.0)
    c.elipse_volumetrica(318, 164, 6.5, 6.5, (72, 48, 26), (34, 22, 12), (16, 10, 6), borde=1.8)
    c.elipse_volumetrica(316.5, 162, 2.4, 2.4, (255, 255, 255), (255, 255, 255), (240, 240, 240), borde=0.0)
    c.exportar("fauna_zorro_hd.png", 112, 96)


def gen_carpintero() -> None:
    c = LienzoHD(384, 448)
    # Tronco vertical de lenga/álamo a la derecha donde trepa el carpintero negro patagónico
    c.poligono([(230, 48), (318, 48), (332, 424), (220, 424)], (152, 114, 82), (88, 62, 42), borde=4.2)
    # Cola negra apoyada en el tronco
    c.poligono([(186, 252), (146, 356), (186, 358), (218, 262)], (66, 70, 78), (30, 32, 38), borde=3.6)
    # Cuerpo negro azabache con franja blanca en el ala
    c.elipse_volumetrica(182, 212, 46, 74, (84, 90, 104), (44, 48, 56), (22, 24, 30), angulo=0.18, borde=4.0)
    c.elipse_volumetrica(162, 222, 16, 44, (250, 248, 244), (224, 220, 214), (172, 168, 164), angulo=0.18, borde=2.6)
    # Cabeza y cresta roja brillante característica del carpintero gigante patagónico!
    c.elipse_volumetrica(196, 120, 32, 30, (242, 68, 56), (198, 38, 32), (132, 20, 18), borde=3.6)
    c.poligono([(188, 96), (154, 72), (178, 110)], (252, 82, 66), (186, 34, 28), borde=3.0)
    # Pico fuerte gris-marfil golpeando el tronco + ojo amarillo brillante
    c.poligono([(222, 114), (264, 122), (222, 132)], (216, 212, 200), (144, 138, 128), borde=3.0)
    c.elipse_volumetrica(208, 116, 6.0, 6.0, (255, 232, 92), (234, 192, 42), (168, 128, 22), borde=1.8)
    c.elipse_volumetrica(209, 116, 2.8, 2.8, (26, 22, 20), (14, 12, 10), (8, 8, 8), borde=0.0)
    c.exportar("fauna_carpintero_hd.png", 96, 112)


# ============================================================
# 3. PROPS DE CHACRA Y PLAZA CRIOLLA HD (8 sprites ilustrados)
# ============================================================

def gen_compostera() -> None:
    c = LienzoHD(448, 448)
    # Caja isométrica de listones de madera patagónica con tierra fértil y brotes arriba
    # Cara izquierda
    c.poligono([(78, 214), (224, 286), (224, 392), (78, 320)], (184, 136, 86), (132, 90, 52), borde=4.2)
    # Cara derecha
    c.poligono([(224, 286), (370, 214), (370, 320), (224, 392)], (146, 102, 62), (96, 64, 38), borde=4.2)
    # Divisiones de tablones horizontales
    for dy in (34, 68):
        c.capsula((84, 216 + dy), (220, 284 + dy), 3.0, 3.0, (92, 60, 34), (66, 42, 22), (44, 26, 14), borde=1.0)
        c.capsula((228, 284 + dy), (364, 216 + dy), 3.0, 3.0, (78, 50, 28), (54, 34, 18), (36, 22, 12), borde=1.0)
    # Borde superior madera
    c.poligono([(224, 142), (370, 214), (224, 286), (78, 214)], (216, 170, 114), (168, 124, 78), borde=4.2)
    # Montículo rico de compost oscuro adentro
    c.elipse_volumetrica(224, 206, 98, 46, (124, 86, 56), (86, 56, 36), (52, 32, 20), borde=3.4)
    # Hojitas verdes frescas y brotecitos encima
    for bx, by in ((186, 194), (224, 182), (262, 196)):
        c.elipse_volumetrica(bx - 10, by - 14, 16, 9, (158, 222, 86), (92, 166, 54), (48, 102, 34), angulo=-0.4, borde=2.6)
        c.elipse_volumetrica(bx + 10, by - 16, 16, 9, (158, 222, 86), (92, 166, 54), (48, 102, 34), angulo=0.4, borde=2.6)
    c.exportar("composter_hd.png", 112, 112)


def gen_cartel() -> None:
    c = LienzoHD(448, 480)
    # Dos postes de madera tallada
    c.poligono([(136, 178), (168, 178), (172, 434), (132, 434)], (178, 128, 82), (104, 68, 40), borde=4.0)
    c.poligono([(280, 178), (312, 178), (316, 434), (276, 434)], (162, 114, 72), (92, 60, 34), borde=4.0)
    # Tablero principal de madera crema/miel con marco artesanal
    c.poligono([(72, 128), (376, 128), (370, 272), (78, 272)], (228, 180, 118), (168, 118, 70), borde=4.5)
    c.poligono([(92, 148), (356, 148), (352, 252), (96, 252)], (246, 228, 188), (220, 192, 144), borde=3.2)
    # Tejadillo protector arriba del cartel
    c.poligono([(56, 134), (224, 72), (392, 134), (376, 152), (224, 98), (72, 152)], (214, 96, 62), (148, 54, 34), borde=4.2)
    # Líneas caligráficas sugeridas en la tabla
    c.capsula((132, 188), (316, 188), 5.5, 5.5, (124, 82, 46), (96, 62, 34), (66, 42, 22), borde=1.2)
    c.capsula((156, 222), (292, 222), 4.5, 4.5, (144, 102, 62), (112, 76, 44), (78, 50, 28), borde=1.0)
    # Florecitas silvestres al pie del cartel
    for fx, fy, col in ((124, 422, (246, 198, 72)), (152, 434, (238, 142, 178)), (306, 426, (255, 246, 224))):
        c.elipse_volumetrica(fx, fy, 18, 12, (132, 198, 76), (76, 142, 48), (42, 86, 28), borde=2.4)
        c.elipse_volumetrica(fx, fy - 8, 9, 8, col, col, (160, 110, 60), borde=2.0)
    c.exportar("sign_post_hd.png", 112, 120)


def gen_farol() -> None:
    c = LienzoHD(320, 512)
    # Base de piedra octogonal + columna de hierro forjado negro-bronce
    c.elipse_volumetrica(160, 456, 56, 24, (192, 182, 166), (144, 134, 120), (88, 80, 72), borde=4.0)
    c.capsula((160, 448), (160, 174), 13.0, 9.5, (112, 118, 124), (68, 72, 78), (36, 38, 44), borde=3.6)
    # Ménsula ornamental superior
    c.curva((160, 210), (198, 186), (186, 152), 6.0, 4.5, (116, 120, 126), (72, 76, 82), (38, 40, 46), pasos=7, borde=2.6)
    c.curva((160, 210), (122, 186), (134, 152), 6.0, 4.5, (116, 120, 126), (72, 76, 82), (38, 40, 46), pasos=7, borde=2.6)
    # Fanál cálido ámbar dorado con vidrios y sombrerete
    c.poligono([(120, 104), (200, 104), (186, 178), (134, 178)], (255, 244, 176), (242, 182, 66), borde=4.2)
    c.elipse_volumetrica(160, 142, 22, 24, (255, 255, 232), (255, 226, 118), (240, 174, 54), borde=0.0)
    c.poligono([(104, 108), (160, 56), (216, 108)], (104, 110, 118), (52, 56, 64), borde=4.0)
    c.exportar("decor_lamp_hd.png", 80, 128)


def gen_banco() -> None:
    c = LienzoHD(448, 384)
    # Patas de hierro forjado
    for px, py in ((108, 236), (154, 260), (294, 260), (340, 236)):
        c.capsula((px, py), (px, py + 74), 7.5, 6.5, (104, 108, 116), (62, 66, 72), (34, 36, 42), borde=3.0)
    # Respaldo curvo de madera cálida (2 tablones)
    for dy in (0, 34):
        c.poligono([(96, 134 + dy), (352, 134 + dy), (348, 160 + dy), (100, 160 + dy)], (220, 166, 106), (160, 110, 64), borde=3.8)
    # Asiento de tablones
    c.poligono([(84, 218), (364, 218), (346, 264), (102, 264)], (232, 182, 122), (172, 120, 72), borde=4.2)
    c.exportar("decor_bench_hd.png", 112, 96)


def gen_pergola() -> None:
    c = LienzoHD(448, 480)
    # 4 columnas de madera
    for px, py, h in ((110, 170, 242), (338, 170, 242), (168, 206, 238), (280, 206, 238)):
        c.capsula((px, py), (px, py + h), 11.0, 11.5, (194, 144, 92), (144, 98, 58), (92, 58, 32), borde=3.6)
    # Vigas superiores isométricas
    c.poligono([(70, 168), (224, 96), (378, 168), (224, 238)], (210, 158, 102), (146, 98, 56), borde=4.2)
    # Parra frondosa de uvas Malbec cubriendo la pérgola
    for fx, fy, rx, ry in (
        (134, 150, 48, 30), (192, 120, 56, 34), (256, 124, 54, 34),
        (314, 154, 48, 30), (224, 168, 62, 34), (166, 178, 46, 28), (286, 182, 46, 28),
    ):
        c.elipse_volumetrica(fx, fy, rx, ry, (134, 196, 76), (74, 138, 48), (38, 82, 28), borde=3.2)
    # Racimos colgantes de uva Malbec morada!
    for rx, ry in ((146, 206), (224, 214), (302, 208)):
        for gy, cnt in ((0, 3), (12, 2), (24, 1)):
            for gx in range(cnt):
                ox = (gx - (cnt - 1) * 0.5) * 14.0
                c.elipse_volumetrica(rx + ox, ry + gy, 9.0, 9.0, (166, 86, 176), (112, 46, 128), (62, 22, 74), borde=2.2)
    c.exportar("decor_pergola_hd.png", 112, 120)


def gen_fuente() -> None:
    c = LienzoHD(448, 448)
    # Pileta circular isométrica de piedra labrada patagónica
    c.elipse_volumetrica(224, 314, 152, 72, (196, 186, 168), (152, 142, 126), (98, 90, 80), borde=4.5)
    c.elipse_volumetrica(224, 286, 152, 68, (224, 216, 198), (182, 172, 154), (128, 118, 104), borde=4.2)
    # Agua celeste cristalina dentro de la pileta
    c.elipse_volumetrica(224, 286, 124, 52, (136, 232, 250), (54, 182, 214), (28, 124, 158), borde=3.0)
    # Pedestal central + taza superior con chorritos de agua
    c.capsula((224, 282), (224, 166), 28.0, 18.0, (218, 210, 192), (170, 162, 146), (112, 104, 94), borde=3.8)
    c.elipse_volumetrica(224, 168, 66, 28, (226, 218, 200), (178, 170, 154), (120, 112, 100), borde=3.8)
    c.elipse_volumetrica(224, 162, 48, 18, (152, 238, 255), (66, 192, 224), (34, 134, 168), borde=2.2)
    # Chorros arqueados brillantes cayendo
    for lado in (-1, 1):
        c.curva((224, 138), (224 + lado * 48, 134), (224 + lado * 66, 272), 6.0, 4.0, (238, 252, 255), (142, 232, 250), (66, 182, 212), pasos=9, borde=1.8)
    c.elipse_volumetrica(224, 132, 18, 22, (242, 254, 255), (156, 236, 252), (82, 196, 224), borde=1.8)
    c.exportar("decor_fountain_hd.png", 112, 112)


def gen_sauce() -> None:
    c = LienzoHD(512, 544)
    # Tronco nudoso cálido de sauce llorón patagónico
    c.curva((248, 496), (236, 376), (254, 240), 34.0, 22.0, (176, 134, 92), (126, 88, 56), (76, 50, 32), pasos=8, borde=4.2)
    # Mesita de mate bajo la sombra del sauce (a la derecha del tronco)
    c.capsula((340, 444), (340, 496), 8.0, 8.0, (176, 128, 82), (128, 86, 52), (80, 50, 28), borde=3.0)
    c.elipse_volumetrica(340, 442, 44, 22, (226, 178, 118), (176, 126, 74), (118, 78, 44), borde=3.8)
    # Termo verde y mate sobre la mesita!
    c.capsula((326, 434), (326, 398), 8.5, 8.0, (78, 174, 124), (34, 122, 84), (18, 74, 50), borde=2.6)
    c.elipse_volumetrica(352, 430, 10, 11, (198, 146, 92), (146, 98, 56), (92, 58, 32), borde=2.4)
    # Copa frondosa y cortinas colgantes verdes luminosas del sauce llorón
    for fx, fy, rx, ry in (
        (170, 200, 86, 66), (256, 144, 114, 84), (344, 202, 86, 66),
        (210, 222, 92, 64), (304, 226, 88, 62),
    ):
        c.elipse_volumetrica(fx, fy, rx, ry, (158, 224, 102), (96, 172, 66), (48, 104, 42), borde=3.6)
    # Ramas lloronas cayendo suaves
    for i, rx in enumerate(range(118, 398, 34)):
        largo = 138 + (i % 3) * 32
        c.curva(
            (rx, 214 + abs(rx - 256) * 0.16),
            (rx + math.sin(i) * 14, 214 + largo * 0.55),
            (rx + math.sin(i + 1) * 18, 214 + largo),
            11.0, 4.5, (166, 230, 108), (102, 176, 68), (52, 108, 42),
            pasos=7, borde=2.4,
        )
    c.exportar("decor_willow_hd.png", 128, 136)


def gen_cantero() -> None:
    c = LienzoHD(448, 352)
    # Cantero isométrico de ladrillo visto terracota
    c.poligono([(72, 206), (224, 282), (224, 328), (72, 252)], (214, 118, 82), (154, 72, 46), borde=4.0)
    c.poligono([(224, 282), (376, 206), (376, 252), (224, 328)], (178, 88, 58), (122, 52, 34), borde=4.0)
    c.poligono([(224, 132), (376, 206), (224, 282), (72, 206)], (134, 94, 62), (86, 56, 36), borde=4.0)
    # Follaje verde y flores de colores del Alto Valle (lavanda, caléndula, malvón)
    for fx, fy, rx in ((154, 192, 42), (224, 174, 50), (294, 192, 42), (224, 218, 48)):
        c.elipse_volumetrica(fx, fy, rx, 26, (142, 208, 84), (78, 148, 52), (42, 90, 30), borde=3.0)
    flores = [
        (146, 174, (242, 108, 118)), (184, 162, (255, 222, 86)),
        (224, 152, (168, 126, 232)), (266, 166, (255, 246, 232)),
        (304, 176, (246, 124, 102)), (214, 202, (255, 212, 76)), (258, 204, (176, 134, 238)),
    ]
    for fx, fy, col in flores:
        c.elipse_volumetrica(fx, fy, 15, 13, (255, 250, 240), col, (int(col[0] * 0.65), int(col[1] * 0.65), int(col[2] * 0.65)), borde=2.4)
    c.exportar("decor_flowerbox_hd.png", 112, 88)


def main() -> None:
    # 12 sprites HD curados de alta calidad (6 cultivos + compostera + cartel + 4 adornos plaza)
    for etapa in (1, 2, 3):
        gen_trigo(etapa)
    gen_arveja()
    gen_girasol()
    gen_zapallo()
    gen_compostera()
    gen_cartel()
    gen_farol()
    gen_banco()
    gen_fuente()
    gen_cantero()
    # Limpiar variantes que quedan reservadas para ilustración manual futura
    for quitar in (
        "fauna_tero_hd.png", "fauna_hornero_hd.png", "fauna_choique_hd.png",
        "fauna_zorro_hd.png", "fauna_carpintero_hd.png", "decor_willow_hd.png", "decor_pergola_hd.png",
    ):
        p = OUT_HD / quitar
        if p.exists():
            p.unlink()
    total = len(list(OUT_HD.glob("*.png")))
    total_kb = sum(p.stat().st_size for p in OUT_HD.glob("*.png")) / 1024.0
    print(f"\nTOTAL SPRITES HD EN CARPETA: {total} PNG ({total_kb:.1f} KB)")


if __name__ == "__main__":
    main()
