"""Motor artesanal de pixel art para Entre Acequias (v2.9.0).

Incluye herramientas profesionales de arte pixelado determinista usando únicamente
la biblioteca estándar de Python (math, struct, zlib):
- Contorno coloreado selectivo (sel-out) con hue-shifting hacia azul-ciruela frío
- Racimos orgánicos de follaje hoja por hoja (leaf_cluster) sin círculos geométricos
- Sombreado cilíndrico metálico con especular y remaches
- Tejas coloniales esculpidas, chapa acanalada con reflejo de cielo, madera con vetas
  y mampostería de piedra patagónica en perspectiva isométrica 2:1
- Plantillas pixel a pixel (pixel_grid) para siluetas de personajes, retratos y fauna
"""
from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "godot_project" / "assets" / "sprites"

RGBA = tuple[int, int, int, int]


def hex_rgba(h: str, a: int = 255) -> RGBA:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def blend_col(c1: RGBA, c2: RGBA, t: float) -> RGBA:
    t = max(0.0, min(1.0, t))
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
        int(c1[3] + (c2[3] - c1[3]) * t),
    )


def darken_cool(c: RGBA, factor: float = 0.42) -> RGBA:
    """Oscurece un color desplazando el matiz hacia sombras frías (azul-ciruela) típico del pixel art pro."""
    r = max(12, int(c[0] * factor * 0.92))
    g = max(12, int(c[1] * factor * 0.95))
    b = max(18, min(255, int(c[2] * factor * 1.12 + 12)))
    return (r, g, b, 255)


def lighten_warm(c: RGBA, t: float = 0.28) -> RGBA:
    """Ilumina un color desplazando el matiz hacia luces cálidas oro-crema."""
    return (
        min(255, int(c[0] + (255 - c[0]) * t * 1.08)),
        min(255, int(c[1] + (248 - c[1]) * t * 1.00)),
        min(255, int(c[2] + (214 - c[2]) * t * 0.80)),
        c[3],
    )


def hash2(x: int, y: int, seed: int = 0) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return (n ^ (n >> 16)) & 0xFFFFFFFF


def en_rombo(x: int, y: int, cx: int = 32, cy: int = 16, rx: float = 32.0, ry: float = 16.0) -> bool:
    return abs(x - cx) / rx + abs(y - cy) / ry <= 1.0


class Canvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.buf = bytearray(w * h * 4)

    def get(self, x: int, y: int) -> RGBA:
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            return (self.buf[i], self.buf[i + 1], self.buf[i + 2], self.buf[i + 3])
        return (0, 0, 0, 0)

    def p(self, x: int, y: int, col: RGBA) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            a = col[3]
            if a == 255:
                self.buf[i : i + 4] = bytes(col)
            elif a > 0:
                da = self.buf[i + 3]
                if da == 0:
                    self.buf[i : i + 4] = bytes(col)
                else:
                    inv = 255 - a
                    self.buf[i] = (col[0] * a + self.buf[i] * inv) // 255
                    self.buf[i + 1] = (col[1] * a + self.buf[i + 1] * inv) // 255
                    self.buf[i + 2] = (col[2] * a + self.buf[i + 2] * inv) // 255
                    self.buf[i + 3] = min(255, a + (da * inv) // 255)

    def set_raw(self, x: int, y: int, col: RGBA) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            i = (y * self.w + x) * 4
            self.buf[i : i + 4] = bytes(col)

    def rect(self, x: int, y: int, w: int, h: int, col: RGBA) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.p(xx, yy, col)

    def line(self, x0: int, y0: int, x1: int, y1: int, col: RGBA) -> None:
        dx = abs(x1 - x0)
        dy = -abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx + dy
        while True:
            self.p(x0, y0, col)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def circle(self, cx: int, cy: int, r: int, col: RGBA) -> None:
        r2 = r * r
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2:
                    self.p(x, y, col)

    def ellipse(self, cx: int, cy: int, rx: int, ry: int, col: RGBA) -> None:
        if rx <= 0 or ry <= 0:
            return
        for y in range(cy - ry, cy + ry + 1):
            for x in range(cx - rx, cx + rx + 1):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                    self.p(x, y, col)

    def poly(self, pts: list[tuple[int, int]], col: RGBA) -> None:
        ys = [y for _, y in pts]
        ymin, ymax = max(0, min(ys)), min(self.h - 1, max(ys))
        n = len(pts)
        for y in range(ymin, ymax + 1):
            xs: list[float] = []
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= y < y2) or (y2 <= y < y1):
                    xs.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(xs[i]), int(xs[i + 1]) + 1):
                    self.p(x, y, col)

    def dither_poly(self, pts: list[tuple[int, int]], col_a: RGBA, col_b: RGBA, ratio: float = 0.25) -> None:
        ys = [y for _, y in pts]
        ymin, ymax = max(0, min(ys)), min(self.h - 1, max(ys))
        n = len(pts)
        bayer = ((0, 2), (3, 1))
        thr = int(ratio * 4.0)
        for y in range(ymin, ymax + 1):
            xs: list[float] = []
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= y < y2) or (y2 <= y < y1):
                    xs.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(xs[i]), int(xs[i + 1]) + 1):
                    col = col_b if bayer[y & 1][x & 1] < thr else col_a
                    self.p(x, y, col)

    def poly_outline(self, pts: list[tuple[int, int]], col: RGBA) -> None:
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            self.line(a[0], a[1], b[0], b[1], col)

    def pixel_grid(
        self,
        rows: list[str],
        palette: dict[str, RGBA],
        ox: int = 0,
        oy: int = 0,
        flip_x: bool = False,
    ) -> None:
        """Dibuja arte pixel a pixel diseñado a mano desde filas de caracteres."""
        for r_idx, row in enumerate(rows):
            w_row = len(row)
            for c_idx, ch in enumerate(row):
                if ch == "." or ch == " ":
                    continue
                col = palette.get(ch)
                if col is None:
                    continue
                x = ox + (w_row - 1 - c_idx if flip_x else c_idx)
                y = oy + r_idx
                self.p(x, y, col)

    def leaf_cluster(
        self,
        cx: int,
        cy: int,
        rx: float,
        ry: float,
        pal5: tuple[RGBA, RGBA, RGBA, RGBA, RGBA],
        seed: int = 1,
        density: float = 1.0,
    ) -> None:
        """Dibuja un racimo orgánico de hojas (sin borde circular geométrico) con luz arriba-izquierda."""
        c0, c1, c2, c3, c4 = pal5
        x0, x1 = max(1, int(cx - rx - 3)), min(self.w - 2, int(cx + rx + 3))
        y0, y1 = max(1, int(cy - ry - 3)), min(self.h - 2, int(cy + ry + 3))

        # 1. Silueta orgánica rizada con micro-lóbulos foliares
        filled: list[tuple[int, int, float]] = []
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                dx = (x - cx) / max(1.0, rx)
                dy = (y - cy) / max(1.0, ry)
                ang = math.atan2(dy, dx)
                # 5 a 7 lóbulos irregulares para borde de hojas
                lobe = (
                    0.14 * math.sin(ang * 5.0 + seed * 1.7)
                    + 0.09 * math.cos(ang * 8.0 - seed * 2.3)
                    + 0.05 * math.sin(ang * 13.0 + seed * 0.9)
                )
                dist = math.sqrt(dx * dx + dy * dy)
                if dist <= 1.0 + lobe:
                    filled.append((x, y, dist))

        # 2. Iluminación direccional (luz desde arriba-izquierda (-0.65, -0.75)) + clusters de 2x2 hojas
        for x, y, dist in filled:
            dx = (x - cx) / max(1.0, rx)
            dy = (y - cy) / max(1.0, ry)
            # Iluminación de esfera orgánica + perturbación por agrupaciones de hojas 2x2
            lx = -dx * 0.62 - dy * 0.78
            hx = (x + seed) // 2
            hy = (y + seed * 3) // 2
            h = (hash2(hx, hy, seed) % 100) / 100.0
            # Pequeños huecos de profundidad entre hojas
            luz = lx + (h - 0.5) * 0.55 - max(0.0, dist - 0.72) * 0.45
            if luz < -0.34:
                col = c0
            elif luz < -0.02:
                col = c1
            elif luz < 0.34:
                col = c2
            elif luz < 0.66:
                col = c3
            else:
                col = c4
            self.p(x, y, col)

        # 3. Toques de hojitas individuales luminosas en la corona superior izquierda
        count = max(3, int(rx * ry * 0.06 * density))
        for i in range(count):
            h = hash2(i, seed, 91)
            ang = ((h % 360) / 360.0) * math.pi * 2.0
            rad = 0.25 + ((h >> 8) % 62) / 100.0
            lx = int(cx + math.cos(ang) * rx * rad - rx * 0.14)
            ly = int(cy + math.sin(ang) * ry * rad - ry * 0.16)
            if 1 <= lx < self.w - 1 and 1 <= ly < self.h - 1:
                if self.get(lx, ly)[3] >= 220:
                    col = c4 if (ly < cy and lx <= cx + 2) else c3
                    self.p(lx, ly, col)
                    self.p(lx + 1, ly, col)
                    if ly + 1 < self.h and self.get(lx, ly + 1)[3] >= 220:
                        self.p(lx, ly + 1, c1 if ly > cy else c2)

    def sel_out(
        self,
        dark_factor: float = 0.44,
        alpha_thr: int = 200,
        top_lighter: bool = True,
        clip_y_max: int | None = None,
    ) -> None:
        """Aplica contorno coloreado selectivo (sel-out) de 1 px alrededor de píxeles sólidos.

        Respeta sombras semitransparentes del suelo (a < alpha_thr) y pinta el borde
        de cada zona con un tono frío oscurecido derivado de su color vecino real.
        """
        src = bytes(self.buf)
        w, h = self.w, self.h
        ymax = h if clip_y_max is None else min(h, clip_y_max)

        def get_src(x: int, y: int) -> RGBA:
            if 0 <= x < w and 0 <= y < h:
                i = (y * w + x) * 4
                return (src[i], src[i + 1], src[i + 2], src[i + 3])
            return (0, 0, 0, 0)

        for y in range(ymax):
            for x in range(w):
                cur = get_src(x, y)
                if cur[3] >= alpha_thr:
                    continue
                # Revisar vecinos cardinales (4-conectado -> silueta pixel art ultra limpia sin esquinas gordas)
                neigh: list[tuple[int, int, RGBA]] = []
                for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                    nc = get_src(x + dx, y + dy)
                    if nc[3] >= alpha_thr:
                        neigh.append((dx, dy, nc))
                if not neigh:
                    continue
                # Promedio del color de vecinos sólidos
                rr = sum(n[2][0] for n in neigh) // len(neigh)
                gg = sum(n[2][1] for n in neigh) // len(neigh)
                bb = sum(n[2][2] for n in neigh) // len(neigh)
                # Borde superior/izquierdo ligeramente más suave (iluminado) que el inferior/derecho
                es_arriba_izq = any(dy == 1 or dx == 1 for dx, dy, _ in neigh) and not any(
                    dy == -1 or dx == -1 for dx, dy, _ in neigh
                )
                f = min(0.62, dark_factor + 0.12) if (top_lighter and es_arriba_izq) else dark_factor
                col = darken_cool((rr, gg, bb, 255), f)
                self.set_raw(x, y, col)

    def paste_over(self, other: "Canvas", ox: int = 0, oy: int = 0) -> None:
        for y in range(other.h):
            for x in range(other.w):
                c = other.get(x, y)
                if c[3] > 0:
                    self.p(ox + x, oy + y, c)

    def save(self, name: str) -> None:
        OUT.mkdir(parents=True, exist_ok=True)
        raw = bytearray()
        stride = self.w * 4
        for y in range(self.h):
            raw.append(0)
            raw.extend(self.buf[y * stride : (y + 1) * stride])

        def chunk(tag: bytes, data: bytes) -> bytes:
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

        ihdr = struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
        (OUT / name).write_bytes(png)


def _point_in_poly(x: int, y: int, pts: list[tuple[int, int]]) -> bool:
    inside = False
    n = len(pts)
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / ((yj - yi) or 1e-9) + xi):
            inside = not inside
        j = i
    return inside


def draw_wood_planks_iso(
    c: Canvas,
    pts: list[tuple[int, int]],
    col_light: RGBA,
    col_mid: RGBA,
    col_dark: RGBA,
    col_seam: RGBA,
    plank_w: int = 6,
    seed: int = 1,
    vertical: bool = True,
) -> None:
    """Rellena un polígono de pared isométrica con tablones de madera con veta y clavos."""
    ys = [y for _, y in pts]
    xs = [x for x, _ in pts]
    ymin, ymax = max(0, min(ys)), min(c.h - 1, max(ys))
    xmin, xmax = max(0, min(xs)), min(c.w - 1, max(xs))
    for y in range(ymin, ymax + 1):
        for x in range(xmin, xmax + 1):
            if not _point_in_poly(x, y, pts):
                continue
            if vertical:
                idx = x // plank_w
                local = x % plank_w
                var = (hash2(idx, 3, seed) % 3) - 1
                grain = hash2(x, y // 3, seed + idx) % 12
                if local == 0:
                    col = col_seam
                elif local == 1:
                    col = col_light if var >= 0 else col_mid
                elif local == plank_w - 1:
                    col = col_dark
                else:
                    if grain == 0:
                        col = col_dark
                    elif grain == 1 and var >= 0:
                        col = col_light
                    else:
                        col = col_mid if var >= 0 else blend_col(col_mid, col_dark, 0.35)
                # Clavos discretos en uniones horizontales
                if local in (2, plank_w - 2) and (y + idx * 5) % 18 == 0:
                    col = col_seam
            else:
                idx = y // plank_w
                local = y % plank_w
                grain = hash2(x // 3, y, seed + idx) % 10
                if local == 0:
                    col = col_seam
                elif local == 1:
                    col = col_light
                elif local == plank_w - 1:
                    col = col_dark
                else:
                    col = col_dark if grain == 0 else col_mid
            c.p(x, y, col)


def draw_stone_wall_iso(
    c: Canvas,
    pts: list[tuple[int, int]],
    pal: tuple[RGBA, RGBA, RGBA, RGBA],
    seed: int = 1,
) -> None:
    """Rellena un zócalo o muro con sillares de piedra patagónica variados y junta oscura."""
    c_seam, c_dark, c_mid, c_light = pal
    ys = [y for _, y in pts]
    xs = [x for x, _ in pts]
    ymin, ymax = max(0, min(ys)), min(c.h - 1, max(ys))
    xmin, xmax = max(0, min(xs)), min(c.w - 1, max(xs))
    for y in range(ymin, ymax + 1):
        for x in range(xmin, xmax + 1):
            if not _point_in_poly(x, y, pts):
                continue
            # Proyección aproximada siguiendo la inclinación 2:1 de la pared
            row = (y + x // 2) // 4
            off = (row % 2) * 4
            col_i = (x + off) // 7
            lx = (x + off) % 7
            ly = (y + x // 2) % 4
            if lx == 0 or ly == 0:
                col = c_seam
            else:
                h = hash2(col_i, row, seed) % 5
                if ly == 1 and lx in (1, 2, 3):
                    col = c_light if h > 0 else c_mid
                elif h == 0:
                    col = c_dark
                elif h < 4:
                    col = c_mid
                else:
                    col = c_light
            c.p(x, y, col)
