"""Generador determinista de sprites PNG pixel art artesanales (v2.2.0) para Entre Acequias.
Inspirado en concept_art/arte-v09/01-construccion.png y principios de pixel art isométrico 2:1:
- Paletas con hue-shifting (sombras frías azul-petróleo, luces cálidas oro-lima)
- Pasto sin costuras (sin bordes duros de grilla) + variaciones orgánicas
- Casa con galería, parra de uvas, mesa con termo/mate, bicicleta y tejas terracota
- Cultivos frondosos, acequia empedrada con compuerta, alameda de álamos y fauna patagónica
Usa únicamente biblioteca estándar de Python (struct + zlib).
Salida: godot_project/assets/sprites/*.png
"""
from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "godot_project" / "assets" / "sprites"


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def blend_col(c1: tuple[int, int, int, int], c2: tuple[int, int, int, int], t: float) -> tuple[int, int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
        int(c1[3] + (c2[3] - c1[3]) * t),
    )


class Canvas:
    def __init__(self, w: int, h: int) -> None:
        self.w = w
        self.h = h
        self.buf = bytearray(w * h * 4)

    def p(self, x: int, y: int, col: tuple[int, int, int, int]) -> None:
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

    def rect(self, x: int, y: int, w: int, h: int, col: tuple[int, int, int, int]) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.p(xx, yy, col)

    def line(self, x0: int, y0: int, x1: int, y1: int, col: tuple[int, int, int, int]) -> None:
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

    def circle(self, cx: int, cy: int, r: int, col: tuple[int, int, int, int]) -> None:
        r2 = r * r
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2:
                    self.p(x, y, col)

    def dither_poly(
        self,
        pts: list[tuple[int, int]],
        col_a: tuple[int, int, int, int],
        col_b: tuple[int, int, int, int],
        ratio: float = 0.25,
    ) -> None:
        """Relleno con dithering Bayer 2x2 para riqueza artesanal sin planos lisos."""
        ys = [y for _, y in pts]
        ymin, ymax = max(0, min(ys)), min(self.h - 1, max(ys))
        n = len(pts)
        bayer = ((0, 2), (3, 1))
        thr = int(ratio * 4.0)
        for y in range(ymin, ymax + 1):
            xs = []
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

    def ellipse(self, cx: int, cy: int, rx: int, ry: int, col: tuple[int, int, int, int]) -> None:
        if rx <= 0 or ry <= 0:
            return
        for y in range(cy - ry, cy + ry + 1):
            for x in range(cx - rx, cx + rx + 1):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                    self.p(x, y, col)

    def poly(self, pts: list[tuple[int, int]], col: tuple[int, int, int, int]) -> None:
        ys = [y for _, y in pts]
        ymin, ymax = max(0, min(ys)), min(self.h - 1, max(ys))
        n = len(pts)
        for y in range(ymin, ymax + 1):
            xs = []
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= y < y2) or (y2 <= y < y1):
                    xs.append(x1 + (y - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(xs[i]), int(xs[i + 1]) + 1):
                    self.p(x, y, col)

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


def en_rombo(x: int, y: int, cx: int = 32, cy: int = 16, rx: float = 32.0, ry: float = 16.0) -> bool:
    return abs(x - cx) / rx + abs(y - cy) / ry <= 1.0


def _pasto_hue_shift(paleta: tuple[str, str, str, str, str], semilla: int, con_flores: bool = False) -> Canvas:
    # Nivel v2.8.0: Prado sereno de bajo ruido (estándar comercial indie) con claros suaves y mechoncitos agrupados
    c = Canvas(64, 32)
    cols = [hex_rgba(h) for h in paleta]
    for y in range(32):
        for x in range(64):
            if en_rombo(x, y):
                # Ondas suaves en bloques 3x2 para textura orgánica calma (sin ruido sal-y-pimienta)
                gx, gy = (x + semilla * 3) // 3, (y + semilla * 2) // 2
                n = ((gx * 19 + gy * 37 + semilla * 11) ^ (gx * 7 - gy * 13)) % 16
                if n < 3:
                    c.p(x, y, cols[1])
                elif n < 13:
                    c.p(x, y, cols[2])
                else:
                    c.p(x, y, cols[3])
    # Apenas 3-4 mechoncitos artesanales de pasto agrupados con sombra y punta cálida
    tufts = [(19, 15), (36, 12), (44, 18), (29, 21)]
    for idx, (bx, by) in enumerate(tufts):
        if (idx + semilla) % 4 == 0:
            continue
        ox = bx + ((semilla * 5 + idx * 3) % 5) - 2
        oy = by + ((semilla * 3 + idx * 5) % 3) - 1
        if en_rombo(ox, oy, 32, 16, 26.0, 12.5):
            c.p(ox, oy, cols[0])
            c.p(ox + 1, oy, cols[0])
            c.p(ox - 1, oy - 1, cols[1])
            c.p(ox + 1, oy - 1, cols[3])
            c.p(ox, oy - 2, cols[4])
    if con_flores:
        fl_cols = [hex_rgba("fff9e6"), hex_rgba("ffe066"), hex_rgba("c59ef2")]
        fx, fy = 26 + (semilla * 7) % 14, 13 + (semilla * 5) % 7
        c.p(fx, fy + 1, cols[0])
        c.p(fx, fy, fl_cols[semilla % 3])
        c.p(fx + 2, fy + 1, fl_cols[(semilla + 1) % 3])
        c.p(fx - 2, fy + 2, fl_cols[0])
    return c


def gen_terrenos() -> None:
    # Pasto primaveral armónico y sereno + 2 variaciones suaves
    pal_prim = ("4d8230", "6ca63d", "7ab344", "88bf4d", "a8d962")
    _pasto_hue_shift(pal_prim, 1, False).save("terrain_grass.png")
    _pasto_hue_shift(pal_prim, 2, True).save("terrain_grass_v2.png")
    _pasto_hue_shift(pal_prim, 3, False).save("terrain_grass_v3.png")

    # Tierra labrada rica en relieve (seca y húmeda) con bordes suaves redondeados y surcos profundos
    for fname, borde, sombra, base, cresta, brillo in [
        ("terrain_soil.png", "4a2e19", "663f24", "8c5b38", "a87148", "bf895c"),
        ("terrain_soil_wet.png", "2e1b0f", "402615", "593720", "6e462b", "825738"),
    ]:
        s = Canvas(64, 32)
        cb, cs, cba, cc, cbr = hex_rgba(borde), hex_rgba(sombra), hex_rgba(base), hex_rgba(cresta), hex_rgba(brillo)
        for y in range(32):
            for x in range(64):
                if en_rombo(x, y, 32, 16, 30.5, 15.0):
                    d = abs(x - 32) / 30.5 + abs(y - 16) / 15.0
                    if d > 0.90:
                        s.p(x, y, cb if ((x + y) % 3 != 0) else cs)
                    else:
                        banda = (x // 2 + y) % 6
                        if banda == 0:
                            s.p(x, y, cs)
                        elif banda == 1:
                            s.p(x, y, cb)
                        elif banda in (2, 3):
                            s.p(x, y, cba)
                        elif banda == 4:
                            s.p(x, y, cc)
                        else:
                            s.p(x, y, cbr if ((x * 5 + y * 3) % 4 == 0) else cc)
        s.save(fname)

    # Acequia turquesa con orilla empedrada patagónica y agua cristalina (64x32)
    w = Canvas(64, 32)
    or_os = hex_rgba("5e5244")
    or_cl = hex_rgba("8c7d6b")
    piedra1 = hex_rgba("b8ac9a")
    piedra2 = hex_rgba("d4cab8")
    ag_prof = hex_rgba("157c9c")
    ag_med = hex_rgba("22b0d1")
    ag_luz = hex_rgba("4ed4ed")
    esp = hex_rgba("c9f7ff")
    for y in range(32):
        for x in range(64):
            if en_rombo(x, y):
                # Canal orientado a lo largo de columna X=9 (dx=-32t, dy=+16t -> dx/32 + dy/16 == 0)
                u = abs((x - 32) / 32.0 + (y - 16) / 16.0)
                if u < 0.54:
                    if u > 0.43:
                        w.p(x, y, ag_prof)
                    elif ((x + y * 2) % 9) < 2:
                        w.p(x, y, ag_luz)
                    else:
                        w.p(x, y, ag_med)
                elif u < 0.76:
                    # Piedras redondas de la orilla con mechoncitos de pasto invadiendo el borde
                    h = (x * 7 + y * 13) % 11
                    if u > 0.67 and h in (2, 8):
                        w.p(x, y, hex_rgba("6ca63d"))
                    else:
                        w.p(x, y, piedra2 if h == 0 else (piedra1 if h < 4 else (or_cl if h < 8 else or_os)))
                else:
                    # Transición suave idéntica al prado base
                    w.p(x, y, hex_rgba("6ca63d") if ((x // 2 + y) % 3 == 0) else hex_rgba("7ab344"))
    w.line(38, 12, 26, 18, esp)
    w.line(35, 16, 25, 21, esp)
    w.p(32, 15, hex_rgba("ffffff"))
    w.save("terrain_water.png")

    # Puente de madera con tablones con relieve y postes torneados (64x32)
    b = Canvas(64, 32)
    m_luz, m_med, m_os, m_lin = hex_rgba("d9a366"), hex_rgba("b57c45"), hex_rgba("7d4f27"), hex_rgba("4a2d15")
    # Sombra sobre el agua
    b.poly([(14, 14), (40, 27), (50, 22), (24, 9)], (10, 42, 56, 110))
    pts = [(15, 11), (41, 24), (49, 20), (23, 7)]
    b.poly(pts, m_med)
    for i in range(7):
        tx = 17 + i * 4
        ty = 11 + i * 2
        b.line(tx, ty, tx + 8, ty - 4, m_lin)
        b.line(tx + 1, ty, tx + 9, ty - 4, m_luz if i % 2 == 0 else m_med)
    b.line(15, 11, 41, 24, m_lin)
    b.line(23, 7, 49, 20, m_lin)
    b.line(15, 12, 41, 25, m_os)
    for px, py in [(17, 10), (40, 21), (25, 6), (48, 17)]:
        b.rect(px, py - 5, 3, 6, m_os)
        b.rect(px, py - 5, 1, 5, m_luz)
        b.p(px + 1, py - 6, hex_rgba("f0c48a"))
    b.save("terrain_bridge.png")

    # Compuerta de la acequia (64x48, pivote 32,32) — ícono de 01-construccion.png!
    sg = Canvas(64, 48)
    # Pilares de piedra patagónica a ambos lados del canal
    for px, py in [(16, 18), (38, 28)]:
        sg.rect(px, py - 8, 9, 13, hex_rgba("8f8476"))
        sg.rect(px, py - 8, 4, 13, hex_rgba("b3a898"))
        sg.rect(px, py - 9, 9, 2, hex_rgba("d4cab8"))
        sg.line(px, py - 4, px + 8, py - 4, hex_rgba("5e554b"))
        sg.line(px, py + 1, px + 8, py + 1, hex_rgba("5e554b"))
    # Viga superior de madera y tornillo/volante de compuerta
    sg.line(20, 12, 42, 23, hex_rgba("5e3a1e"))
    sg.line(20, 11, 42, 22, hex_rgba("a66e3c"))
    sg.line(20, 10, 42, 21, hex_rgba("cfa068"))
    sg.rect(29, 7, 4, 14, hex_rgba("5c3a1e"))
    sg.rect(26, 5, 10, 3, hex_rgba("8f5c30"))
    sg.line(27, 5, 34, 5, hex_rgba("e0b478"))
    # Tabla de compuerta y caída de espuma blanca al agua
    sg.poly([(24, 18), (38, 25), (38, 32), (24, 25)], hex_rgba("6e4524"))
    for fx in range(25, 38, 2):
        fy = 26 + (fx - 25) // 2
        sg.line(fx, fy, fx - 2, fy + 5, hex_rgba("d9f8ff"))
        sg.p(fx - 2, fy + 6, hex_rgba("ffffff"))
    sg.save("sluice_gate.png")

    # Matita decorativa de lavandas y margaritas del valle (32x24, pivote 16,18)
    bf = Canvas(32, 24)
    bf.ellipse(16, 18, 10, 4, (24, 56, 20, 75))
    for lx, ly in [(11, 15), (16, 14), (21, 16), (14, 17), (19, 18)]:
        bf.circle(lx, ly, 3, hex_rgba("457a28"))
        bf.circle(lx - 1, ly - 1, 2, hex_rgba("6ab03c"))
    for fx, fy, col in [(11, 11, "b88ce8"), (12, 9, "d7b8ff"), (16, 10, "fff9e6"), (17, 11, "ffd24c"), (21, 12, "fff9e6"), (22, 13, "ffd24c")]:
        bf.p(fx, fy, hex_rgba(col))
        bf.p(fx + 1, fy, hex_rgba(col))
    bf.save("bush_flowers.png")


def gen_cultivos() -> None:
    # Trigo 3 fases (64x64, pivote 32,48) — frondoso y dorado en fase 3 como 01-construccion.png
    for fase, alto, c_somb, c_tallo, c_punta, c_brillo in [
        (1, 8, "4a8528", "7ec940", "a9e65c", "cef584"),
        (2, 15, "3c7524", "64b534", "95db52", "c8f078"),
        (3, 21, "8f5915", "cf9528", "f2c444", "fff099"),
    ]:
        c = Canvas(64, 64)
        cs, ct, cp, cb = hex_rgba(c_somb), hex_rgba(c_tallo), hex_rgba(c_punta), hex_rgba(c_brillo)
        paso_r = range(-3, 4) if fase == 3 else range(-2, 3)
        paso_c = range(-2, 3) if fase == 3 else range(-1, 2)
        for sx in paso_r:
            for sy in paso_c:
                px = 32 + (sx - sy) * (4 if fase == 3 else 6)
                py = 47 + (sx + sy) * (2 if fase == 3 else 3)
                if not en_rombo(px, py - 31, 32, 16, 28.0, 14.0):
                    continue
                var_h = ((sx * 7 + sy * 11) % 3) - 1
                h_ef = alto + var_h
                c.line(px, py, px, py - h_ef, ct)
                c.line(px + 1, py - 1, px + 1, py - h_ef // 2, cs)
                c.rect(px - 1, py - h_ef - 3, 3, 4 if fase == 3 else 3, cp)
                c.p(px, py - h_ef - 3, cb)
                if fase == 3:
                    c.p(px - 1, py - h_ef - 4, cb)
        c.save(f"crop_wheat_{fase}.png")

    # Arveja con tutores de caña y florcitas blancas (64x64) — fiel a 01-construccion.png!
    p = Canvas(64, 64)
    cana, cana_l = hex_rgba("8c6239"), hex_rgba("c2925e")
    v1, v2, v3 = hex_rgba("2e6e28"), hex_rgba("4ca338"), hex_rgba("7cd152")
    for sy in (-1, 0, 1):
        # Travesaño de caña por fila
        x_a, y_a = 32 + (-2 - sy) * 6, 46 + (-2 + sy) * 3 - 10
        x_b, y_b = 32 + (2 - sy) * 6, 46 + (2 + sy) * 3 - 10
        p.line(x_a, y_a, x_b, y_b, cana)
        p.line(x_a, y_a - 1, x_b, y_b - 1, cana_l)
        for sx in range(-2, 3):
            px = 32 + (sx - sy) * 6
            py = 46 + (sx + sy) * 3
            p.line(px, py, px, py - 16, cana)
            p.circle(px, py - 7, 3, v1)
            p.circle(px - 1, py - 9, 3, v2)
            p.circle(px + 1, py - 12, 2, v3)
            p.p(px, py - 13, hex_rgba("fff8e6"))
            p.p(px + 1, py - 11, hex_rgba("fff8e6"))
    p.save("crop_pea.png")

    # Girasol alto con hojas anchas y discos dorados (64x64)
    g = Canvas(64, 64)
    for sx in (-1, 0, 1):
        for sy in (-1, 0, 1):
            px = 32 + (sx - sy) * 8
            py = 47 + (sx + sy) * 4
            g.line(px, py, px, py - 20, hex_rgba("357526"))
            g.line(px + 1, py, px + 1, py - 18, hex_rgba("52a33a"))
            g.ellipse(px - 3, py - 8, 3, 2, hex_rgba("4ca338"))
            g.ellipse(px + 3, py - 11, 3, 2, hex_rgba("6ec44d"))
            g.circle(px, py - 21, 5, hex_rgba("e8a61e"))
            g.circle(px, py - 22, 4, hex_rgba("ffd94a"))
            g.circle(px, py - 21, 2, hex_rgba("4d2c12"))
            g.p(px - 1, py - 22, hex_rgba("784822"))
    g.save("crop_sunflower.png")

    # Zapallo anco entre hojas frondosas (64x64)
    z = Canvas(64, 64)
    for sx in (-1, 0, 1):
        for sy in (-1, 0, 1):
            px = 32 + (sx - sy) * 8
            py = 47 + (sx + sy) * 4
            z.ellipse(px, py - 1, 7, 3, hex_rgba("2e6b24"))
            z.ellipse(px - 2, py - 3, 5, 3, hex_rgba("4ca338"))
            z.ellipse(px + 3, py - 2, 4, 2, hex_rgba("6ec44d"))
            z.ellipse(px, py - 5, 5, 4, hex_rgba("c96218"))
            z.ellipse(px - 1, py - 6, 4, 3, hex_rgba("eb8628"))
            z.circle(px - 2, py - 7, 2, hex_rgba("ffba57"))
            z.rect(px - 1, py - 10, 2, 2, hex_rgba("3c7026"))
    z.save("crop_pumpkin.png")


def gen_arquitectura() -> None:
    # Casa de La Vuelta (192x112) — fiel a 01-construccion.png:
    # revoque crema cálido, parra verde con uvas, mesa con termo/mate, bicicleta y tejas terracota!
    base = Canvas(192, 112)
    # Sombra proyectada azul-violácea hacia abajo-derecha
    base.poly([(28, 76), (100, 111), (176, 75), (104, 40)], (22, 34, 48, 66))
    # Piso de lajas en la galería derecha
    base.poly([(96, 104), (168, 68), (156, 62), (84, 98)], hex_rgba("c4b296"))
    for lx in range(100, 160, 10):
        ly = 102 - int((lx - 96) * 0.5)
        base.line(lx, ly, lx + 8, ly - 4, hex_rgba("9e8c72"))
    # Paredes crema con hue-shifting, dithering Bayer sutil y ladrillos envejecidos
    p_izq = [(32, 72), (96, 104), (96, 68), (32, 36)]
    p_der = [(96, 104), (156, 74), (156, 38), (96, 68)]
    base.dither_poly(p_izq, hex_rgba("f7ecd6"), hex_rgba("ebd9b7"), 0.28)
    base.dither_poly(p_der, hex_rgba("dac4a0"), hex_rgba("c7ae87"), 0.30)
    # Oclusión ambiental suave en la unión pared-piso
    base.poly([(32, 72), (96, 104), (96, 101), (32, 69)], (42, 30, 22, 65))
    base.poly([(96, 104), (156, 74), (156, 71), (96, 101)], (36, 26, 20, 75))
    # Textura sutil de revoque antiguo
    for rx, ry in [(44, 58), (62, 76), (78, 84), (112, 82), (138, 68)]:
        base.rect(rx, ry, 5, 2, hex_rgba("e2cfa9"))
        base.rect(rx + 2, ry + 2, 4, 2, hex_rgba("c7b28e"))
    # Sombra proyectada bajo el alero
    base.poly([(32, 43), (96, 75), (96, 68), (32, 36)], (62, 42, 38, 65))
    base.poly([(96, 75), (156, 45), (156, 38), (96, 68)], (48, 32, 30, 75))
    # Zócalo de piedra
    base.poly([(32, 72), (96, 104), (96, 97), (32, 65)], hex_rgba("9c907f"))
    base.poly([(96, 104), (156, 74), (156, 67), (96, 97)], hex_rgba("786e60"))
    # Ventana izquierda con postigo verde y malvones rojos
    base.poly([(48, 64), (66, 73), (66, 56), (48, 47)], hex_rgba("4a2e19"))
    base.poly([(50, 63), (64, 70), (64, 57), (50, 50)], hex_rgba("2b596b"))
    base.line(52, 53, 62, 59, hex_rgba("96e3fa"))
    base.line(57, 54, 57, 67, hex_rgba("4a2e19"))
    base.rect(52, 66, 11, 4, hex_rgba("b8442a"))
    for fx, fy in [(54, 65), (57, 64), (60, 65)]:
        base.circle(fx, fy, 1, hex_rgba("ff4747"))
        base.p(fx + 1, fy + 1, hex_rgba("489932"))
    # Bicicleta turquesa apoyada contra la pared izquierda (detalle de 01-construccion.png!)
    base.circle(74, 88, 4, hex_rgba("1e2c33"))
    base.circle(74, 88, 2, hex_rgba("8cd8f0"))
    base.circle(86, 94, 4, hex_rgba("1e2c33"))
    base.circle(86, 94, 2, hex_rgba("8cd8f0"))
    base.line(74, 88, 80, 84, hex_rgba("00897b"))
    base.line(80, 84, 86, 94, hex_rgba("00897b"))
    base.line(78, 81, 82, 83, hex_rgba("3d291a"))
    # Puerta verde petróleo en la galería
    base.poly([(112, 95), (128, 87), (128, 63), (112, 71)], hex_rgba("4f311b"))
    base.poly([(114, 94), (126, 88), (126, 65), (114, 71)], hex_rgba("006b60"))
    base.line(120, 91, 120, 68, hex_rgba("004d44"))
    base.p(124, 78, hex_rgba("f6b94b"))
    # Mesa con mantel a cuadros, termo y mate bajo la galería!
    base.rect(133, 82, 14, 5, hex_rgba("fff5e0"))
    base.rect(136, 83, 8, 4, hex_rgba("d94c34"))
    base.line(134, 87, 134, 93, hex_rgba("5e3a1e"))
    base.line(145, 87, 145, 93, hex_rgba("5e3a1e"))
    base.rect(137, 77, 3, 5, hex_rgba("cfd8de")) # termo
    base.circle(142, 81, 2, hex_rgba("784824"))   # mate
    # Postes de galería y PARRA VERDE con racimos de uva violeta!
    base.line(156, 75, 156, 40, hex_rgba("6e4728"))
    base.line(130, 88, 130, 52, hex_rgba("6e4728"))
    for px, py in [(106, 66), (116, 61), (126, 56), (136, 51), (146, 46), (154, 42)]:
        base.circle(px, py, 5, hex_rgba("2e6b24"))
        base.circle(px - 1, py - 1, 4, hex_rgba("57a638"))
        base.circle(px - 2, py - 2, 2, hex_rgba("9de058"))
    for ux, uy in [(118, 66), (138, 56), (150, 50)]:
        base.circle(ux, uy, 2, hex_rgba("6c2c8c"))
        base.p(ux, uy + 2, hex_rgba("9b54c4"))
    borde = hex_rgba("5e4633")
    for a, b in [((32, 72), (96, 104)), ((96, 104), (156, 74)), ((32, 72), (32, 36)), ((96, 104), (96, 68)), ((156, 74), (156, 38))]:
        base.line(a[0], a[1], b[0], b[1], borde)
    base.save("house_base.png")

    # Techo separado de tejas terracota acanaladas con textura Bayer (192x112)
    roof = Canvas(192, 112)
    t_poly = [(96, 4), (164, 38), (96, 72), (28, 38)]
    roof.dither_poly(t_poly, hex_rgba("d95838"), hex_rgba("e6704c"), 0.32)
    roof.dither_poly([(96, 4), (164, 38), (96, 72)], hex_rgba("b53e24"), hex_rgba("9e321b"), 0.30)
    for k in range(1, 14):
        ox = int(96 - k * 4.9)
        oy = int(6 + k * 2.45)
        roof.line(ox, oy, ox + 64, oy + 32, hex_rgba("872715") if k % 2 == 0 else hex_rgba("ed7d58"))
    # Textura de tejas transversales
    for k in range(2, 12, 2):
        tx = 34 + k * 5
        ty = 38 - int(k * 2.5)
        roof.line(tx, ty, tx + 60, ty + 30, hex_rgba("782112", 110))
    roof.line(96, 4, 96, 72, hex_rgba("f59b78"))
    # Chimenea de piedra/ladrillo con sombrerete
    roof.rect(85, 9, 10, 17, hex_rgba("e3d1b3"))
    roof.rect(91, 9, 4, 17, hex_rgba("bfa888"))
    for ly in (13, 17, 21):
        roof.line(85, ly, 94, ly, hex_rgba("967a5c"))
    roof.rect(83, 7, 14, 3, hex_rgba("782313"))
    roof.line(84, 7, 95, 7, hex_rgba("e67450"))
    for i in range(4):
        p1, p2 = t_poly[i], t_poly[(i + 1) % 4]
        roof.line(p1[0], p1[1], p2[0], p2[1], hex_rgba("5e1a0d"))
    roof.save("house_roof.png")

    # Galpón artesanal (192x104) — madera cálida, chapa acanalada, leña y cajones de fruta
    sh = Canvas(192, 104)
    sh.poly([(28, 72), (98, 103), (170, 71), (100, 39)], (22, 34, 48, 60))
    sh.dither_poly([(34, 68), (96, 98), (96, 66), (34, 36)], hex_rgba("9e7048"), hex_rgba("875c39"), 0.30)
    sh.dither_poly([(96, 98), (158, 68), (158, 36), (96, 66)], hex_rgba("755132"), hex_rgba("5e3e24"), 0.30)
    for tx in range(40, 94, 7):
        ty_b = 68 + int((tx - 34) * 0.48)
        sh.line(tx, ty_b, tx, ty_b - 30, hex_rgba("6e4a2b"))
        sh.line(tx + 1, ty_b, tx + 1, ty_b - 30, hex_rgba("ad7f54"))
    sh.dither_poly([(96, 8), (162, 38), (96, 68), (30, 38)], hex_rgba("8fa0ad"), hex_rgba("798a99"), 0.30)
    sh.dither_poly([(96, 8), (162, 38), (96, 68)], hex_rgba("6c7c8a"), hex_rgba("596773"), 0.30)
    for k in range(1, 12):
        sh.line(int(96 - k * 5.5), int(10 + k * 2.75), int(158 - k * 5.5), int(40 + k * 2.75), hex_rgba("4f5b66") if k % 2 == 0 else hex_rgba("b4c4d1"))
    sh.line(96, 8, 96, 68, hex_rgba("d6e4f0"))
    # Portón abierto parcialmente con cajones de manzanas y bolsas de harina
    sh.poly([(110, 90), (140, 75), (140, 53), (110, 68)], hex_rgba("382414"))
    for cx, cy, col_f in [(116, 82, "e64937"), (125, 78, "9de058"), (133, 74, "f6b94b")]:
        sh.rect(cx - 3, cy - 3, 7, 5, hex_rgba("a67142"))
        sh.circle(cx, cy - 3, 2, hex_rgba(col_f))
    for bx, by in [(144, 78), (150, 75), (147, 72)]:
        sh.circle(bx, by, 4, hex_rgba("f2e6ce"))
        sh.p(bx, by - 3, hex_rgba("b58b55"))
    # Farol cálido sobre el portón
    sh.circle(125, 55, 2, hex_rgba("ffe073"))
    sh.save("shed.png")

    # Cisterna tanque australiano metálico con brillos y torre de madera (128x104)
    ci = Canvas(128, 104)
    ci.ellipse(66, 88, 24, 11, (22, 34, 48, 56))
    mad, mad_l, mad_s = hex_rgba("70492b"), hex_rgba("9c6c42"), hex_rgba("4a2e19")
    for a, b in [((44, 88), (50, 52)), ((84, 88), (78, 52)), ((64, 94), (64, 54)), ((46, 72), (82, 72)), ((47, 84), (79, 58)), ((81, 84), (49, 58))]:
        ci.line(a[0], a[1], b[0], b[1], mad)
        ci.line(a[0] - 1, a[1], b[0] - 1, b[1], mad_l)
    ci.line(84, 86, 84, 24, mad_l)
    ci.line(88, 84, 88, 24, mad_s)
    for ey in range(30, 84, 7):
        ci.line(84, ey, 88, ey, mad_l)
    # Tambor galvanizado con gradiente metálico real
    for xx in range(41, 87):
        t = (xx - 41) / 45.0
        col = hex_rgba("e3eef5") if 0.16 <= t <= 0.28 else (hex_rgba("b6c4cf") if t < 0.52 else (hex_rgba("8695a3") if t < 0.80 else hex_rgba("637280")))
        ci.line(xx, 21, xx, 53, col)
    for yy in range(25, 52, 5):
        ci.line(41, yy, 86, yy, hex_rgba("52606b"))
        ci.line(41, yy + 1, 86, yy + 1, hex_rgba("d0dde6", 140))
    ci.ellipse(64, 21, 23, 6, hex_rgba("cddae3"))
    ci.ellipse(62, 20, 18, 4, hex_rgba("eef6fa"))
    ci.rect(58, 54, 4, 36, hex_rgba("2c7996"))
    ci.save("cistern.png")

    # Gallinero con veleta de gallito, corral tejido y rampa (128x96)
    co = Canvas(128, 96)
    co.poly([(64, 42), (114, 66), (64, 90), (14, 66)], hex_rgba("789c3b"))
    co.poly([(64, 46), (108, 66), (64, 86), (20, 66)], hex_rgba("8dad47"))
    for px, py in [(18, 66), (40, 77), (64, 88), (88, 77), (110, 66)]:
        co.rect(px - 1, py - 10, 2, 11, hex_rgba("6b4728"))
    co.line(18, 60, 64, 82, hex_rgba("dbe3e8", 185))
    co.line(64, 82, 110, 60, hex_rgba("dbe3e8", 185))
    co.dither_poly([(36, 56), (64, 70), (64, 47), (36, 33)], hex_rgba("c99057"), hex_rgba("b37b46"), 0.28)
    co.dither_poly([(64, 70), (92, 56), (92, 33), (64, 47)], hex_rgba("966337"), hex_rgba("7d4f28"), 0.28)
    co.poly([(46, 61), (56, 66), (56, 54), (46, 49)], hex_rgba("382110"))
    # Rampita
    co.poly([(44, 68), (52, 72), (56, 65), (48, 61)], hex_rgba("cfa068"))
    co.dither_poly([(64, 17), (97, 34), (64, 51), (31, 34)], hex_rgba("d9593b"), hex_rgba("c7482c"), 0.30)
    co.dither_poly([(64, 17), (97, 34), (64, 51)], hex_rgba("b33e25"), hex_rgba("99321c"), 0.30)
    co.line(64, 17, 64, 51, hex_rgba("f28d6b"))
    # Veleta de gallito arriba (detalle de 01-construccion.png!)
    co.line(64, 17, 64, 9, hex_rgba("3d3834"))
    co.circle(64, 8, 2, hex_rgba("f6b94b"))
    co.circle(96, 68, 4, hex_rgba("34c2e0"))
    for gx, gy, col in [(46, 73, "fff6e0"), (66, 79, "e8ba6b"), (84, 71, "de7d4b")]:
        co.circle(gx, gy, 4, hex_rgba(col))
        co.p(gx + 2, gy - 4, hex_rgba("d4402a"))
        co.p(gx + 4, gy - 1, hex_rgba("f6b94b"))
    co.save("coop_hens.png")

    # Horno de barro tradicional (128x96)
    for fname, encendido in [("oven_idle.png", False), ("oven_lit.png", True)]:
        ov = Canvas(128, 96)
        ov.dither_poly([(64, 42), (114, 66), (64, 90), (14, 66)], hex_rgba("948572"), hex_rgba("7f705f"), 0.32)
        ov.dither_poly([(40, 62), (64, 74), (64, 52), (40, 40)], hex_rgba("c97b53"), hex_rgba("b36640"), 0.28)
        ov.dither_poly([(64, 74), (88, 62), (88, 40), (64, 52)], hex_rgba("9c5738"), hex_rgba("82452a"), 0.28)
        ov.poly([(69, 69), (83, 62), (83, 52), (69, 59)], hex_rgba("361e10"))
        for lx, ly in [(73, 64), (77, 62), (80, 60), (75, 59)]:
            ov.circle(lx, ly, 2, hex_rgba("b57a48"))
        ov.circle(64, 40, 18, hex_rgba("bd7b4d"))
        ov.circle(60, 37, 14, hex_rgba("db9b6b"))
        ov.circle(56, 34, 8, hex_rgba("ebb586"))
        ov.rect(70, 19, 6, 13, hex_rgba("995838"))
        ov.circle(54, 52, 6, hex_rgba("ff7a29" if encendido else "29211c"))
        if encendido:
            ov.circle(54, 53, 3, hex_rgba("fff08a"))
            ov.circle(73, 14, 4, hex_rgba("f5f5f5", 180))
            ov.circle(78, 8, 3, hex_rgba("ffffff", 130))
        ov.save(fname)


def gen_personajes() -> None:
    # Nivel v2.8.0: Personajes con silueta orgánica redondeada, pañuelo de campo y colored outlines
    def _dibujar_granjero(espaldas: bool, mira_x: int, paso: int) -> Canvas:
        d = Canvas(48, 64)
        d.ellipse(24, 59, 9, 3, (18, 28, 38, 72))
        dy_izq = -3 if paso == 1 else (1 if paso == 2 else 0)
        dy_der = 1 if paso == 1 else (-3 if paso == 2 else 0)
        br_izq = 2 if paso == 1 else (-2 if paso == 2 else 0)
        br_der = -2 if paso == 1 else (2 if paso == 2 else 0)
        out_piel = hex_rgba("7a4932")
        out_ropa = hex_rgba("5e2016")
        out_pant = hex_rgba("1d3247")
        out_bota = hex_rgba("361f12")
        # Botas redondeadas con brillo
        d.ellipse(20, 56 + dy_izq, 3, 4, out_bota)
        d.rect(18, 53 + dy_izq, 4, 5, hex_rgba("6b4226"))
        d.p(19, 54 + dy_izq, hex_rgba("96623c"))
        d.ellipse(28, 56 + dy_der, 3, 4, out_bota)
        d.rect(26, 53 + dy_der, 4, 5, hex_rgba("57351d"))
        # Bombacha de campo / pantalón con pliegue
        d.poly([(18, 40), (30, 40), (31, 53), (25, 53), (24, 46), (23, 53), (17, 53)], out_pant)
        d.rect(18, 41, 5, 11, hex_rgba("4578a3"))
        d.rect(25, 41, 5, 11, hex_rgba("325c80"))
        # Torso con hombros redondeados y cinto criollo
        d.ellipse(24, 33, 8, 8, out_ropa)
        d.ellipse(24, 33, 7, 7, hex_rgba("e66340"))
        d.poly([(24, 26), (31, 28), (31, 39), (24, 39)], hex_rgba("c24527"))
        d.rect(17, 38, 14, 2, hex_rgba("59361d"))
        d.rect(22, 38, 4, 2, hex_rgba("f6b94b"))
        # Pañuelo celeste/crema al cuello
        d.poly([(19, 26), (29, 26), (24, 31)], hex_rgba("fff4db"))
        d.line(20, 26, 28, 26, hex_rgba("d9c298"))
        # Brazos orgánicos con manos
        d.ellipse(15, 32 + br_izq, 3, 6, out_ropa)
        d.rect(14, 28 + br_izq, 3, 8, hex_rgba("d95434"))
        d.circle(15, 37 + br_izq, 2, hex_rgba("f5c8a0"))
        d.ellipse(33, 32 + br_der, 3, 6, out_ropa)
        d.rect(31, 28 + br_der, 3, 8, hex_rgba("b53c20"))
        d.circle(33, 37 + br_der, 2, hex_rgba("dea981"))
        # Cabeza redondeada con sombra bajo el sombrero y expresión cálida
        d.circle(24, 20, 7, out_piel)
        d.circle(24, 20, 6, hex_rgba("59361e" if espaldas else "f5c9a1"))
        if not espaldas:
            # Sombra suave bajo el ala del sombrero + rubor + ojos con brillo
            d.rect(19, 15, 10, 2, hex_rgba("dba47d"))
            d.rect(20 + mira_x, 19, 2, 2, hex_rgba("2b1d14"))
            d.p(20 + mira_x, 19, hex_rgba("ffffff"))
            d.rect(26 + mira_x, 19, 2, 2, hex_rgba("2b1d14"))
            d.p(26 + mira_x, 19, hex_rgba("ffffff"))
            d.p(19 + mira_x, 21, (230, 128, 112, 130))
            d.p(28 + mira_x, 21, (230, 128, 112, 130))
            d.line(22 + mira_x, 23, 25 + mira_x, 23, hex_rgba("b5674e"))
        # Sombrero criollo de paja curvado con cinta bordó
        d.ellipse(24, 14, 13, 3, hex_rgba("8f6a28"))
        d.ellipse(24, 13, 12, 2, hex_rgba("f2d277"))
        d.ellipse(24, 10, 7, 4, hex_rgba("8f6a28"))
        d.ellipse(24, 10, 6, 3, hex_rgba("fae294"))
        d.rect(18, 11, 12, 2, hex_rgba("a32e1c"))
        return d

    _dibujar_granjero(False, 0, 0).save("avatar.png")
    for sufijo, espaldas, mira_x in [("s", False, 0), ("n", True, 0), ("e", False, 2), ("o", False, -2)]:
        for paso in (0, 1, 2):
            nombre_out = f"avatar_{sufijo}.png" if paso == 0 else f"avatar_{sufijo}_{paso}.png"
            _dibujar_granjero(espaldas, mira_x, paso).save(nombre_out)

    # Luz Ferreyra (silueta orgánica, pañuelo verde petróleo y camisa crema)
    lz = Canvas(48, 64)
    lz.ellipse(24, 59, 9, 3, (18, 28, 38, 72))
    lz.ellipse(20, 56, 3, 4, hex_rgba("3d2415"))
    lz.ellipse(28, 56, 3, 4, hex_rgba("3d2415"))
    lz.rect(18, 53, 4, 5, hex_rgba("6b4226"))
    lz.rect(26, 53, 4, 5, hex_rgba("57351d"))
    lz.poly([(18, 40), (30, 40), (31, 53), (25, 53), (24, 46), (23, 53), (17, 53)], hex_rgba("27394a"))
    lz.rect(18, 41, 5, 11, hex_rgba("45627d"))
    lz.rect(25, 41, 5, 11, hex_rgba("344b61"))
    lz.ellipse(24, 33, 8, 8, hex_rgba("8f7d60"))
    lz.ellipse(24, 33, 7, 7, hex_rgba("fff5de"))
    lz.poly([(24, 26), (31, 28), (31, 39), (24, 39)], hex_rgba("e6d6b8"))
    lz.poly([(18, 26), (30, 26), (24, 32)], hex_rgba("006b60"))
    lz.line(20, 27, 28, 27, hex_rgba("1fa898"))
    lz.circle(24, 20, 7, hex_rgba("7a4932"))
    lz.circle(24, 20, 6, hex_rgba("f0be96"))
    lz.rect(20, 19, 2, 2, hex_rgba("2b1d14"))
    lz.p(20, 19, hex_rgba("ffffff"))
    lz.rect(26, 19, 2, 2, hex_rgba("2b1d14"))
    lz.p(26, 19, hex_rgba("ffffff"))
    lz.ellipse(24, 14, 9, 4, hex_rgba("382417"))
    lz.ellipse(24, 13, 8, 3, hex_rgba("5c3d28"))
    lz.circle(31, 15, 3, hex_rgba("f6b94b"))
    lz.save("worker_luz.png")


def gen_estaciones() -> None:
    paletas = {
        "verano": ("3f7524", "5c962f", "6ca837", "7cb842", "9ed457"),
        "otono": ("736924", "948630", "a69638", "baa642", "d9c159"),
        "invierno": ("475c4f", "62786a", "718a7b", "839c8d", "a5bdb0"),
    }
    for est, pal in paletas.items():
        _pasto_hue_shift(pal, 5, False).save(f"terrain_grass_{est}.png")

    # Álamos columnares del Alto Valle — 2 variantes por estación (32x64 estándar + 32x72 esbelto)
    copa_cols = {
        "primavera": ("265928", "448a30", "6dc23e", "a2e354", "e0f786"),
        "verano": ("1b4a22", "32752a", "53a336", "7ecc47", "aee66c"),
        "otono": ("783d14", "b56218", "e39522", "fac83e", "fff08a"),
        "invierno": ("4a3b30", "6e5a4a", "8f7b6b", "b8c8d4", "e6f2fa"),
    }
    for est, (c0, c1, c2, c3, c4) in copa_cols.items():
        for variante, alto, clusters in [
            ("", 64, [(35, 9, 0), (27, 9, 0), (19, 8, 0), (12, 6, 0), (6, 4, 0)]),
            ("_b", 72, [(44, 8, -1), (36, 9, 1), (27, 8, -1), (19, 7, 1), (12, 5, 0), (6, 3, 0)]),
        ]:
            tr = Canvas(32, alto)
            base_y = alto - 6
            tr.ellipse(18, base_y, 10, 4, (18, 30, 38, 60))
            tr.rect(14, base_y - 20, 4, 21, hex_rgba("593a24"))
            tr.line(15, base_y - 20, 15, base_y, hex_rgba("8a5f3e"))
            if est == "invierno":
                for bx, by in [(8, base_y - 29), (24, base_y - 31), (9, base_y - 39), (23, base_y - 41), (12, base_y - 47), (20, base_y - 48), (16, 6)]:
                    tr.line(16, base_y - 17, bx, by, hex_rgba(c1))
                    tr.circle(bx, by, 1, hex_rgba(c4))
            else:
                for cy, r, ox in clusters:
                    tr.circle(17 + ox, cy + 1, r, hex_rgba(c0))
                    tr.circle(16 + ox, cy, r - 1, hex_rgba(c1))
                    tr.circle(14 + ox, cy - 1, max(2, r - 2), hex_rgba(c2))
                    tr.circle(12 + ox, cy - 2, max(1, r - 4), hex_rgba(c3))
                for cy, r, ox in clusters[::2]:
                    tr.p(12 + ox, cy - 2, hex_rgba(c4))
                    tr.p(13 + ox, cy - 2, hex_rgba(c4))
            tr.save(f"tree_{est}{variante}.png")

    # Tractor rural Surco 65 (64x48, pivote 32,36)
    tc = Canvas(64, 48)
    tc.poly([(14, 34), (36, 44), (54, 34), (32, 24)], (18, 28, 40, 62))
    tc.poly([(16, 28), (36, 36), (36, 22), (16, 14)], hex_rgba("2a7836"))
    tc.poly([(36, 36), (50, 28), (50, 18), (36, 22)], hex_rgba("1c5726"))
    tc.poly([(22, 16), (36, 22), (48, 18), (34, 12)], hex_rgba("45ad52"))
    tc.line(18, 22, 35, 29, hex_rgba("f6b94b"))
    tc.rect(20, 8, 12, 9, hex_rgba("242426"))
    tc.rect(21, 9, 10, 6, hex_rgba("96e3fa"))
    tc.rect(19, 6, 14, 3, hex_rgba("f6b94b"))
    tc.line(43, 17, 43, 7, hex_rgba("4a4e54"))
    tc.p(44, 6, hex_rgba("e0e4e8"))
    tc.circle(23, 33, 8, hex_rgba("1f2124"))
    tc.circle(23, 33, 4, hex_rgba("f6b94b"))
    tc.circle(44, 31, 5, hex_rgba("1f2124"))
    tc.circle(44, 31, 2, hex_rgba("f6b94b"))
    tc.save("tractor.png")


def gen_v21_artesanales() -> None:
    # 1. Molino rural de celosía y base de piedra (64x80, pivote 32,68) — inspirado en 01-construccion.png!
    wm = Canvas(64, 80)
    wm.ellipse(34, 69, 18, 8, (18, 28, 40, 58))
    # Base de piedra del valle
    wm.poly([(20, 68), (44, 68), (40, 56), (24, 56)], hex_rgba("8f8476"))
    wm.poly([(32, 68), (44, 68), (40, 56), (32, 56)], hex_rgba("6e6459"))
    wm.rect(29, 60, 6, 8, hex_rgba("4f311b"))
    # Torre de celosía metálica/madera criolla
    h1, h2 = hex_rgba("635042"), hex_rgba("9c826e")
    wm.line(23, 58, 30, 18, h1)
    wm.line(24, 58, 31, 18, h2)
    wm.line(41, 58, 34, 18, h1)
    wm.line(32, 58, 32, 18, h2)
    for y0, y1 in [(56, 44), (44, 32), (32, 22)]:
        wm.line(25, y0, 39, y1, h1)
        wm.line(39, y0, 25, y1, h2)
        wm.line(25, y1, 39, y1, h1)
    # Plataforma superior y timón/cola del molino
    wm.rect(27, 16, 10, 4, hex_rgba("8f5c30"))
    wm.poly([(35, 16), (48, 11), (48, 18), (35, 19)], hex_rgba("c84b31"))
    wm.line(36, 16, 47, 12, hex_rgba("f59876"))
    wm.save("windmill_base.png")

    # 2. Compostera de madera criolla (48x40, pivote 24,30)
    cp = Canvas(48, 40)
    cp.poly([(10, 30), (24, 37), (38, 30), (24, 23)], (18, 28, 40, 56))
    cp.poly([(12, 28), (24, 34), (24, 20), (12, 14)], hex_rgba("96643a"))
    cp.poly([(24, 34), (36, 28), (36, 14), (24, 20)], hex_rgba("6b4423"))
    for dy in [18, 23, 28]:
        cp.line(12, dy - 2, 24, dy + 4, hex_rgba("4a2e16"))
        cp.line(24, dy + 4, 36, dy - 2, hex_rgba("3b2310"))
    cp.poly([(14, 15), (24, 20), (34, 15), (24, 10)], hex_rgba("3b2818"))
    cp.circle(24, 13, 5, hex_rgba("488a30"))
    cp.circle(22, 11, 3, hex_rgba("7ec94a"))
    cp.circle(27, 13, 2, hex_rgba("b2eb73"))
    cp.save("composter.png")

    # 3. Colmenar con dos cajones blancos y techos terracota (48x40, pivote 24,30)
    ap = Canvas(48, 40)
    ap.poly([(8, 30), (24, 37), (40, 30), (24, 23)], (18, 28, 40, 54))
    for ox, oy in [(11, 14), (25, 16)]:
        ap.rect(ox, oy + 4, 12, 12, hex_rgba("f7eed7"))
        ap.rect(ox + 7, oy + 4, 5, 12, hex_rgba("d9cbb0"))
        ap.rect(ox - 1, oy + 1, 14, 4, hex_rgba("cf6d34"))
        ap.line(ox, oy + 1, ox + 11, oy + 1, hex_rgba("f29b63"))
        ap.line(ox, oy + 10, ox + 11, oy + 10, hex_rgba("b5a484"))
        ap.rect(ox + 3, oy + 13, 5, 2, hex_rgba("2b241d"))
        ap.line(ox + 1, oy + 16, ox + 1, oy + 19, hex_rgba("5e3e22"))
        ap.line(ox + 10, oy + 16, ox + 10, oy + 19, hex_rgba("5e3e22"))
    ap.p(10, 31, hex_rgba("ffd24c"))
    ap.p(38, 30, hex_rgba("fff6e0"))
    ap.save("apiary.png")

    # 4. Cartel de entrada criollo (48x44, pivote 24,36)
    sg = Canvas(48, 44)
    sg.ellipse(24, 36, 12, 5, (18, 28, 40, 50))
    sg.rect(13, 18, 3, 19, hex_rgba("5e3b1e"))
    sg.rect(32, 18, 3, 19, hex_rgba("4a2e16"))
    sg.rect(8, 10, 32, 14, hex_rgba("8f5c30"))
    sg.rect(9, 11, 30, 12, hex_rgba("ad7240"))
    sg.rect(10, 12, 28, 10, hex_rgba("fff3d6"))
    sg.line(13, 15, 34, 15, hex_rgba("5e3b1e"))
    sg.line(16, 19, 31, 19, hex_rgba("8c5d36"))
    sg.poly([(6, 11), (42, 11), (38, 7), (10, 7)], hex_rgba("d45335"))
    sg.line(10, 7, 38, 7, hex_rgba("f59573"))
    sg.save("sign_post.png")

    # 5. Tero del camino (32x32, pivote 16,26)
    tr = Canvas(32, 32)
    tr.ellipse(16, 26, 6, 3, (18, 28, 40, 48))
    tr.line(14, 19, 13, 26, hex_rgba("d1564a"))
    tr.line(17, 19, 18, 26, hex_rgba("d1564a"))
    tr.circle(15, 16, 5, hex_rgba("a8adb5"))
    tr.circle(15, 18, 3, hex_rgba("faf8f2"))
    tr.rect(14, 14, 4, 3, hex_rgba("242426"))
    tr.circle(19, 12, 3, hex_rgba("dce0e6"))
    tr.line(17, 10, 13, 6, hex_rgba("242426"))
    tr.line(22, 12, 25, 13, hex_rgba("e07046"))
    tr.p(20, 11, hex_rgba("d63b30"))
    tr.save("fauna_tero.png")

    # 6. Poste con nido de barro y pareja de horneros (36x44, pivote 18,38)
    ho = Canvas(36, 44)
    ho.ellipse(18, 38, 8, 3, (18, 28, 40, 50))
    ho.rect(16, 18, 4, 21, hex_rgba("634024"))
    ho.line(17, 18, 17, 38, hex_rgba("8c5d36"))
    ho.circle(18, 13, 7, hex_rgba("b57645"))
    ho.circle(16, 11, 5, hex_rgba("d6935e"))
    ho.circle(21, 14, 3, hex_rgba("3b2412"))
    ho.circle(10, 15, 3, hex_rgba("ad6332"))
    ho.p(8, 14, hex_rgba("242426"))
    ho.circle(26, 14, 3, hex_rgba("c2733e"))
    ho.p(28, 13, hex_rgba("242426"))
    ho.save("fauna_hornero.png")

    # 7. Choiques en la barda (44x36, pivote 22,30)
    ch = Canvas(44, 36)
    for ox, oy in [(14, 18), (28, 15)]:
        ch.ellipse(ox, oy + 11, 5, 2, (18, 28, 40, 44))
        ch.line(ox - 2, oy + 4, ox - 3, oy + 12, hex_rgba("706556"))
        ch.line(ox + 2, oy + 4, ox + 3, oy + 12, hex_rgba("706556"))
        ch.circle(ox, oy + 1, 5, hex_rgba("8d877a"))
        ch.circle(ox - 1, oy, 3, hex_rgba("b0a999"))
        ch.line(ox + 3, oy - 1, ox + 6, oy - 8, hex_rgba("9c9586"))
        ch.line(ox + 4, oy - 1, ox + 7, oy - 8, hex_rgba("857e70"))
        ch.circle(ox + 7, oy - 9, 2, hex_rgba("c2bba8"))
        ch.p(ox + 9, oy - 9, hex_rgba("635748"))
    ch.save("fauna_choique.png")


def gen_nivel2_flora_e_iconos() -> None:
    # --- Flora y rocas ricas del Valle del Río Negro (Nivel 2/5) ---

    # 1. Arbusto tupido con florecitas amarillas (36x32, pivote 18,26)
    sh = Canvas(36, 32)
    sh.ellipse(19, 26, 13, 5, (18, 32, 38, 64))
    for cx, cy, r in [(12, 20, 7), (23, 20, 7), (18, 16, 8), (15, 22, 6)]:
        sh.circle(cx + 1, cy + 1, r, hex_rgba("225426"))
        sh.circle(cx, cy, r - 1, hex_rgba("3c822c"))
        sh.circle(cx - 1, cy - 1, max(2, r - 2), hex_rgba("63b53c"))
        sh.circle(cx - 2, cy - 2, max(1, r - 4), hex_rgba("96db56"))
    for fx, fy in [(11, 16), (17, 11), (22, 17), (15, 20), (20, 14)]:
        sh.p(fx, fy, hex_rgba("ffe059"))
        sh.p(fx + 1, fy, hex_rgba("fff6b8"))
    sh.save("shrub_valley.png")

    # 2. Mata alta de lavanda patagónica (28x32, pivote 14,27)
    lv = Canvas(28, 32)
    lv.ellipse(15, 27, 9, 3, (18, 30, 38, 55))
    for ox in range(-6, 7, 2):
        h_s = 13 + (abs(ox) % 3) * 2
        lv.line(14 + ox, 25, 14 + ox - (1 if ox < 0 else -1), 25 - h_s, hex_rgba("457d34"))
        for fy in range(25 - h_s, 25 - h_s + 7, 2):
            lv.rect(13 + ox, fy, 2, 2, hex_rgba("8c54c7") if fy % 4 == 0 else hex_rgba("b685eb"))
            lv.p(13 + ox, fy, hex_rgba("e0c4ff"))
    lv.save("lavender_clump.png")

    # 3. Parche de margaritas blancas con centro dorado (32x24, pivote 16,18)
    ds = Canvas(32, 24)
    ds.ellipse(16, 18, 11, 4, (18, 32, 28, 48))
    for cx, cy in [(10, 15), (16, 13), (22, 16), (14, 18), (20, 19)]:
        ds.circle(cx, cy, 3, hex_rgba("3f7a2a"))
        ds.circle(cx, cy - 1, 2, hex_rgba("66b03c"))
    for fx, fy in [(9, 12), (14, 10), (19, 11), (23, 14), (13, 15), (18, 16)]:
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            ds.p(fx + dx, fy + dy, hex_rgba("fffdf5"))
        ds.p(fx, fy, hex_rgba("f6b94b"))
    ds.save("daisy_patch.png")

    # 4. Roca patagónica con musgo (32x24, pivote 16,18)
    rk = Canvas(32, 24)
    rk.ellipse(17, 19, 10, 4, (18, 28, 38, 56))
    rk.poly([(7, 18), (11, 11), (20, 10), (25, 16), (22, 20), (10, 20)], hex_rgba("787066"))
    rk.poly([(9, 16), (12, 11), (19, 11), (21, 15), (14, 17)], hex_rgba("a39b8e"))
    rk.poly([(11, 12), (18, 11), (19, 13), (13, 14)], hex_rgba("c9c1b4"))
    # Musgo verde cálido en un costado
    rk.circle(10, 17, 2, hex_rgba("528c32"))
    rk.p(11, 16, hex_rgba("8cd152"))
    rk.save("rock_valley.png")

    # --- 6 Íconos pixel art 20x20 para el HUD (estilo 01-construccion.png) ---

    # 5. Flor de peral/manzano del valle (emblema de La Vuelta · 20x20)
    ib = Canvas(20, 20)
    ib.line(4, 16, 15, 6, hex_rgba("784d2a"))
    ib.line(5, 16, 15, 7, hex_rgba("a67142"))
    ib.ellipse(13, 13, 3, 2, hex_rgba("52a338"))
    ib.ellipse(6, 9, 2, 2, hex_rgba("74c74c"))
    for dx, dy in [(0, -3), (3, -1), (2, 3), (-2, 3), (-3, -1)]:
        ib.circle(10 + dx, 9 + dy, 2, hex_rgba("fff7eb"))
        ib.p(10 + dx, 9 + dy, hex_rgba("ffd9de"))
    ib.circle(10, 9, 2, hex_rgba("f6b94b"))
    ib.p(9, 8, hex_rgba("fff2a6"))
    ib.save("icon_blossom.png")

    # 6. Moneda Peso Rural ($R · 20x20)
    ic = Canvas(20, 20)
    ic.circle(10, 10, 8, hex_rgba("7a4c14"))
    ic.circle(10, 10, 7, hex_rgba("e09c24"))
    ic.circle(9, 9, 5, hex_rgba("ffd24c"))
    ic.circle(8, 8, 2, hex_rgba("fff6b8"))
    ic.rect(9, 6, 2, 8, hex_rgba("9e6214"))
    ic.rect(7, 8, 6, 1, hex_rgba("9e6214"))
    ic.rect(7, 11, 6, 1, hex_rgba("9e6214"))
    ic.save("icon_coin.png")

    # 7. Gota de agua de acequia (20x20)
    iw = Canvas(20, 20)
    iw.poly([(10, 2), (16, 11), (10, 17), (4, 11)], hex_rgba("146b87"))
    iw.circle(10, 12, 6, hex_rgba("146b87"))
    iw.circle(10, 12, 5, hex_rgba("22b0d1"))
    iw.poly([(10, 4), (14, 11), (10, 15), (6, 11)], hex_rgba("3ccceb"))
    iw.circle(8, 11, 2, hex_rgba("b8f3ff"))
    iw.p(8, 9, hex_rgba("ffffff"))
    iw.save("icon_water.png")

    # 8. Cajón de galpón con fruta (20x20)
    ik = Canvas(20, 20)
    ik.rect(3, 6, 14, 11, hex_rgba("4a2e16"))
    ik.rect(4, 7, 12, 9, hex_rgba("b57c45"))
    ik.line(4, 10, 15, 10, hex_rgba("6e4524"))
    ik.line(4, 13, 15, 13, hex_rgba("6e4524"))
    ik.rect(5, 7, 10, 1, hex_rgba("deb078"))
    for fx, col in [(6, "e64937"), (10, "9de058"), (13, "f6b94b")]:
        ik.circle(fx, 6, 2, hex_rgba(col))
    ik.save("icon_crate.png")

    # 9. Espiga de trigo / semilla (20x20)
    isd = Canvas(20, 20)
    isd.line(6, 16, 14, 4, hex_rgba("8f5d1a"))
    for ox, oy in [(13, 5), (11, 7), (13, 8), (9, 10), (11, 11), (8, 13)]:
        isd.circle(ox, oy, 2, hex_rgba("f2c444"))
        isd.p(ox, oy - 1, hex_rgba("fff2a6"))
    isd.save("icon_seed.png")

    # 10. Martillo de construcción (20x20)
    ih = Canvas(20, 20)
    ih.line(5, 16, 13, 8, hex_rgba("6b4222"))
    ih.line(6, 16, 14, 8, hex_rgba("b57c45"))
    ih.poly([(9, 5), (15, 3), (17, 7), (13, 10)], hex_rgba("5e6b75"))
    ih.poly([(10, 5), (15, 4), (16, 6), (12, 8)], hex_rgba("b4c4d1"))
    ih.save("icon_hammer.png")


def gen_nivel3_valle_y_ui() -> None:
    # --- Nivel 3/5: Frutales del Alto Valle, orilla viva, props de chacra y 4 íconos HUD ---

    # 1-4. Manzanos / Perales estacionales del Alto Valle (48x56, pivote 24,50)
    paletas_frutal = {
        "primavera": ("255928", "418c34", "6abf45", "9ee362", "fff2f5", "ffc2d1"),
        "verano":    ("1d4f22", "347a2c", "55a638", "82cc4e", "d93829", "ff7a5c"),
        "otono":     ("6e3518", "ad5820", "de8d28", "f7c64d", "f29f33", "ffe073"),
        "invierno":  ("4a382c", "695244", "877061", "b8c4cc", "e8f2fa", "ffffff"),
    }
    for est, (c1, c2, c3, c4, det1, det2) in paletas_frutal.items():
        fr = Canvas(48, 56)
        fr.ellipse(25, 50, 14, 5, (18, 30, 38, 62))
        # Tronco nudoso con raíces
        fr.poly([(21, 50), (27, 50), (26, 30), (22, 30)], hex_rgba("5e3b22"))
        fr.line(22, 49, 22, 31, hex_rgba("875a36"))
        fr.line(24, 34, 15, 25, hex_rgba("5e3b22"))
        fr.line(24, 34, 33, 24, hex_rgba("5e3b22"))
        fr.line(24, 31, 24, 20, hex_rgba("4a2e1a"))
        if est == "invierno":
            # Ramas finas con rocío / escarcha suave
            for a, b in [((15, 25), (10, 19)), ((15, 25), (18, 17)), ((33, 24), (38, 18)), ((33, 24), (29, 16)), ((24, 20), (20, 13)), ((24, 20), (28, 12))]:
                fr.line(a[0], a[1], b[0], b[1], hex_rgba(c2))
                fr.p(b[0], b[1], hex_rgba(det1))
            for sx, sy in [(15, 24), (24, 19), (32, 23), (20, 14), (28, 13)]:
                fr.rect(sx - 1, sy - 1, 3, 2, hex_rgba(det1))
        else:
            # Copa frondosa en capas con hue-shifting y dithering natural
            clusters = [(16, 25, 9), (32, 24, 9), (24, 18, 11), (19, 19, 8), (29, 19, 8), (24, 26, 9)]
            for cx, cy, r in clusters:
                fr.circle(cx + 1, cy + 2, r, hex_rgba(c1))
            for cx, cy, r in clusters:
                fr.circle(cx, cy, r - 1, hex_rgba(c2))
            for cx, cy, r in [(17, 22, 6), (29, 21, 6), (23, 15, 8), (21, 22, 6)]:
                fr.circle(cx, cy, r, hex_rgba(c3))
            for cx, cy, r in [(18, 17, 4), (25, 12, 5), (29, 16, 4)]:
                fr.circle(cx, cy, r, hex_rgba(c4))
            # Flores en primavera / Manzanas rojas en verano / Hojas doradas brillantes en otoño
            for fx, fy in [(14, 23), (21, 14), (28, 18), (33, 23), (23, 24), (17, 18), (26, 12)]:
                fr.circle(fx, fy, 2 if est == "verano" else 1, hex_rgba(det1))
                fr.p(fx - 1, fy - 1, hex_rgba(det2))
        fr.save(f"apple_tree_{est}.png")

    # 5. Juncos y totoras de acequia (28x28, pivote 14,24)
    rd = Canvas(28, 28)
    for ox, h in [(-8, 14), (-5, 18), (-2, 16), (1, 19), (4, 15), (7, 17)]:
        tilt = -2 if ox < 0 else 2
        rd.line(14 + ox, 24, 14 + ox + tilt, 24 - h, hex_rgba("2e6b29"))
        rd.line(14 + ox + 1, 24, 14 + ox + tilt + 1, 24 - h + 2, hex_rgba("58a83c"))
        if abs(ox) in (5, 1, 7):
            # Espiga de totora marrón aterciopelada
            rd.rect(14 + ox + tilt - 1, 24 - h + 1, 3, 5, hex_rgba("6e3f20"))
            rd.p(14 + ox + tilt, 24 - h + 2, hex_rgba("a6693a"))
    rd.save("reeds_bank.png")

    # 6. Pila de leña rajada y banquito de campo (44x32, pivote 22,26)
    wp = Canvas(44, 32)
    wp.ellipse(23, 26, 16, 5, (18, 28, 38, 60))
    # Troncos apilados en perspectiva isométrica
    for row in range(3):
        for col in range(4 - row):
            lx = 10 + col * 6 + row * 3
            ly = 23 - row * 4
            wp.rect(lx, ly - 3, 7, 4, hex_rgba("6e4423"))
            wp.line(lx, ly - 3, lx + 6, ly - 3, hex_rgba("9c663a"))
            wp.circle(lx + 7, ly - 1, 2, hex_rgba("e3be8a"))
            wp.p(lx + 7, ly - 1, hex_rgba("a67642"))
    # Tocón con hacha clavada al costado derecho
    wp.rect(31, 19, 7, 7, hex_rgba("784c28"))
    wp.ellipse(34, 19, 4, 2, hex_rgba("ebd0a0"))
    wp.line(35, 18, 40, 10, hex_rgba("a67142"))
    wp.poly([(33, 15), (37, 13), (38, 17), (34, 18)], hex_rgba("9aaab8"))
    wp.save("woodpile_bench.png")

    # 7. Fardos de alfalfa / heno dorados (44x30, pivote 22,25)
    hb = Canvas(44, 30)
    hb.ellipse(23, 25, 17, 5, (18, 28, 38, 58))
    def _fardo(fx: int, fy: int) -> None:
        hb.dither_poly([(fx, fy), (fx + 12, fy - 6), (fx + 20, fy - 2), (fx + 8, fy + 4)], hex_rgba("f2c852"), hex_rgba("deb03a"), 0.32)
        hb.dither_poly([(fx, fy), (fx + 8, fy + 4), (fx + 8, fy + 10), (fx, fy + 6)], hex_rgba("c99628"), hex_rgba("b07e1c"), 0.30)
        hb.dither_poly([(fx + 8, fy + 4), (fx + 20, fy - 2), (fx + 20, fy + 4), (fx + 8, fy + 10)], hex_rgba("a37218"), hex_rgba("8a5d12"), 0.30)
        # Piolas de atado
        hb.line(fx + 5, fy - 2, fx + 13, fy + 2, hex_rgba("6e4722"))
        hb.line(fx + 13, fy + 2, fx + 13, fy + 8, hex_rgba("523418"))
    _fardo(6, 17)
    _fardo(18, 19)
    _fardo(12, 11)
    hb.save("hay_bales.png")

    # 8. Bebedero rústico con agua brillante (36x24, pivote 18,19)
    wt = Canvas(36, 24)
    wt.ellipse(19, 19, 13, 4, (18, 28, 38, 54))
    wt.poly([(6, 14), (18, 20), (30, 14), (30, 19), (18, 23), (6, 19)], hex_rgba("6e492b"))
    wt.poly([(6, 14), (18, 20), (18, 23), (6, 19)], hex_rgba("8c5f3a"))
    wt.poly([(6, 14), (18, 8), (30, 14), (18, 20)], hex_rgba("a67448"))
    wt.poly([(9, 14), (18, 10), (27, 14), (18, 18)], hex_rgba("22b0d1"))
    wt.line(13, 13, 21, 13, hex_rgba("9ef0ff"))
    wt.p(16, 15, hex_rgba("ffffff"))
    wt.save("water_trough.png")

    # --- 4 Íconos pixel art 20x20 adicionales para la barra superior ---

    # 9. Reloj de bolsillo / Planificador (20x20)
    ick = Canvas(20, 20)
    ick.rect(8, 2, 4, 2, hex_rgba("b87b22"))
    ick.circle(10, 11, 7, hex_rgba("784d18"))
    ick.circle(10, 11, 6, hex_rgba("e6a632"))
    ick.circle(10, 11, 5, hex_rgba("fff5db"))
    ick.line(10, 11, 10, 7, hex_rgba("2b2623"))
    ick.line(10, 11, 13, 12, hex_rgba("c84b31"))
    ick.p(10, 11, hex_rgba("2b2623"))
    ick.save("icon_clock.png")

    # 10. Llave / Taller (20x20)
    iwc = Canvas(20, 20)
    iwc.line(5, 15, 13, 7, hex_rgba("52606b"))
    iwc.line(6, 15, 14, 7, hex_rgba("b4c4d1"))
    iwc.circle(14, 6, 3, hex_rgba("8696a3"))
    iwc.circle(15, 5, 2, hex_rgba("1c1d20", 0))
    iwc.rect(14, 4, 3, 2, hex_rgba("d6e4f0"))
    iwc.circle(5, 15, 2, hex_rgba("8696a3"))
    iwc.save("icon_wrench.png")

    # 11. Mapa desplegado (20x20)
    imp = Canvas(20, 20)
    imp.poly([(3, 5), (8, 3), (8, 15), (3, 17)], hex_rgba("e8d6b3"))
    imp.poly([(8, 3), (12, 5), (12, 17), (8, 15)], hex_rgba("cfb88e"))
    imp.poly([(12, 5), (17, 3), (17, 15), (12, 17)], hex_rgba("f2e2c2"))
    imp.line(5, 10, 10, 8, hex_rgba("34a3c4"))
    imp.line(10, 8, 15, 11, hex_rgba("34a3c4"))
    imp.circle(14, 7, 2, hex_rgba("d94534"))
    imp.save("icon_map.png")

    # 12. Balanza / Bolsa D2 (20x20)
    imk = Canvas(20, 20)
    imk.line(10, 4, 10, 16, hex_rgba("b87b22"))
    imk.rect(6, 16, 8, 2, hex_rgba("784d18"))
    imk.line(4, 6, 16, 6, hex_rgba("f6b94b"))
    imk.line(5, 6, 4, 11, hex_rgba("d4c4a1"))
    imk.line(5, 6, 7, 11, hex_rgba("d4c4a1"))
    imk.line(15, 6, 13, 11, hex_rgba("d4c4a1"))
    imk.line(15, 6, 16, 11, hex_rgba("d4c4a1"))
    imk.rect(3, 11, 5, 2, hex_rgba("f2c444"))
    imk.rect(12, 11, 5, 2, hex_rgba("f2c444"))
    imk.save("icon_market.png")


def gen_nivel4_equipo_y_retratos() -> None:
    # --- Nivel 4/5: 3 trabajadores de cuerpo entero (48x64), 5 retratos (48x48) y 4 emblemas estacionales (20x20) ---
    out = hex_rgba("2b1e16")

    def _trabajador(nombre: str, camisa1: str, camisa2: str, pant1: str, pant2: str, sombrero: str, pelo: str, accesorio: str) -> None:
        w = Canvas(48, 64)
        w.ellipse(24, 59, 9, 4, (18, 28, 38, 76))
        # Botas
        # Botas redondeadas + pantalón orgánico
        w.ellipse(20, 56, 3, 4, hex_rgba("361f12"))
        w.rect(18, 53, 4, 5, hex_rgba("6b4226"))
        w.ellipse(28, 56, 3, 4, hex_rgba("361f12"))
        w.rect(26, 53, 4, 5, hex_rgba("57351d"))
        w.poly([(18, 40), (30, 40), (31, 53), (25, 53), (24, 46), (23, 53), (17, 53)], hex_rgba("273340"))
        w.rect(18, 41, 5, 11, hex_rgba(pant1))
        w.rect(25, 41, 5, 11, hex_rgba(pant2))
        # Torso redondeado + delantal / chaleco
        w.ellipse(24, 33, 8, 8, hex_rgba("59483b"))
        w.ellipse(24, 33, 7, 7, hex_rgba(camisa1))
        w.poly([(24, 26), (31, 28), (31, 39), (24, 39)], hex_rgba(camisa2))
        if accesorio == "delantal_verde":
            w.rect(19, 30, 10, 13, hex_rgba("4c8738"))
            w.rect(20, 31, 8, 11, hex_rgba("69ad4c"))
            w.rect(32, 34, 6, 5, hex_rgba("8aa0ad"))
            w.line(37, 36, 40, 33, hex_rgba("b8ccd6"))
        elif accesorio == "delantal_harina":
            w.rect(19, 29, 10, 14, hex_rgba("f5ebd6"))
            w.rect(20, 30, 8, 12, hex_rgba("fff9eb"))
            w.line(33, 24, 33, 48, hex_rgba("8a5a32"))
            w.rect(31, 20, 5, 5, hex_rgba("cfa068"))
        elif accesorio == "chaleco_flete":
            w.rect(17, 27, 4, 11, hex_rgba("b8442a"))
            w.rect(27, 27, 4, 11, hex_rgba("8f321d"))
            w.rect(14, 34, 10, 7, hex_rgba("a67142"))
            w.rect(15, 35, 8, 5, hex_rgba("cfa068"))
        # Brazos orgánicos con manos
        w.ellipse(15, 32, 3, 5, hex_rgba("59483b"))
        w.rect(14, 28, 3, 7, hex_rgba(camisa1))
        w.circle(15, 36, 2, hex_rgba("f5c8a0"))
        w.ellipse(33, 32, 3, 5, hex_rgba("59483b"))
        w.rect(31, 28, 3, 7, hex_rgba(camisa2))
        w.circle(33, 36, 2, hex_rgba("dea981"))
        # Cabeza redondeada con expresión amable
        w.circle(24, 20, 7, hex_rgba("7a4932"))
        w.circle(24, 20, 6, hex_rgba("f2c29b"))
        w.rect(18, 14, 12, 3, hex_rgba(pelo))
        w.rect(17, 16, 2, 5, hex_rgba(pelo))
        w.rect(29, 16, 2, 5, hex_rgba(pelo))
        w.rect(20, 19, 2, 2, hex_rgba("241a14"))
        w.p(20, 19, hex_rgba("ffffff"))
        w.rect(26, 19, 2, 2, hex_rgba("241a14"))
        w.p(26, 19, hex_rgba("ffffff"))
        w.line(22, 23, 25, 23, hex_rgba("b5624a"))
        # Sombrero / Boina / Gorra redondeados
        if sombrero == "paja":
            w.ellipse(24, 14, 12, 3, hex_rgba("8f6a28"))
            w.ellipse(24, 13, 11, 2, hex_rgba("f0c467"))
            w.ellipse(24, 10, 6, 3, hex_rgba("d9a343"))
            w.rect(19, 11, 10, 2, hex_rgba("3c822c"))
        elif sombrero == "boina":
            w.ellipse(24, 12, 9, 4, hex_rgba("1d2f45"))
            w.ellipse(24, 12, 8, 3, hex_rgba("2e4a6b"))
            w.ellipse(22, 11, 5, 2, hex_rgba("4a709c"))
            w.p(24, 8, hex_rgba("1d2f45"))
        elif sombrero == "gorra":
            w.ellipse(24, 12, 8, 4, hex_rgba("00453d"))
            w.ellipse(24, 12, 7, 3, hex_rgba("006b60"))
            w.rect(24, 13, 10, 2, hex_rgba("004d44"))
        w.save(nombre)

    _trabajador("worker_malena.png", "e6d5b8", "cfb893", "4b5d73", "394859", "paja", "4f2e1d", "delantal_verde")
    _trabajador("worker_ramiro.png", "dce6ed", "b8c7d4", "5c4636", "453326", "boina", "594b42", "delantal_harina")
    _trabajador("worker_nadia.png", "f0c259", "cf9e3a", "384d63", "2a3b4d", "gorra", "2b2019", "chaleco_flete")

    # 5 Retratos pixel art expresivos (48x48) con marco carbón/ámbar estilo RPG cozy
    def _retrato(nombre: str, fondo1: str, fondo2: str, piel: str, piel_s: str, pelo: str, ropa1: str, ropa2: str, sombrero: str) -> None:
        r = Canvas(48, 48)
        # Marco exterior ámbar + fondo degradado con dithering
        r.rect(0, 0, 48, 48, hex_rgba("302820"))
        r.rect(1, 1, 46, 46, hex_rgba("d9a03b"))
        r.rect(2, 2, 44, 44, hex_rgba("1e2229"))
        r.dither_poly([(3, 3), (44, 3), (44, 44), (3, 44)], hex_rgba(fondo1), hex_rgba(fondo2), 0.35)
        # Hombros y camisa
        r.poly([(8, 44), (13, 32), (35, 32), (40, 44)], hex_rgba(ropa1))
        r.poly([(24, 32), (35, 32), (40, 44), (24, 44)], hex_rgba(ropa2))
        r.poly([(19, 32), (24, 38), (29, 32)], hex_rgba("fff2d6"))
        # Cuello y rostro
        r.rect(20, 28, 8, 6, hex_rgba(piel_s))
        r.circle(24, 21, 10, out)
        r.circle(24, 21, 9, hex_rgba(piel))
        r.poly([(25, 12), (33, 17), (32, 27), (25, 30)], hex_rgba(piel_s))
        # Pelo
        r.circle(24, 15, 9, hex_rgba(pelo))
        r.circle(24, 22, 8, hex_rgba(piel))
        r.rect(14, 16, 3, 10, hex_rgba(pelo))
        r.rect(31, 16, 3, 10, hex_rgba(pelo))
        # Ojos expresivos con brillo + sonrisa amable + rubor suave
        r.rect(18, 20, 3, 3, hex_rgba("241a14"))
        r.p(18, 20, hex_rgba("ffffff"))
        r.rect(27, 20, 3, 3, hex_rgba("241a14"))
        r.p(27, 20, hex_rgba("ffffff"))
        r.rect(16, 24, 3, 2, (235, 132, 118, 120))
        r.rect(29, 24, 3, 2, (235, 132, 118, 120))
        r.line(21, 26, 27, 26, hex_rgba("9e4b38"))
        r.p(20, 25, hex_rgba("9e4b38"))
        r.p(28, 25, hex_rgba("9e4b38"))
        # Sombrero / Pañuelo característico
        if sombrero == "paja_roja":
            r.rect(8, 12, 32, 4, out)
            r.rect(9, 13, 30, 2, hex_rgba("f0c467"))
            r.rect(14, 6, 20, 7, out)
            r.rect(15, 7, 18, 6, hex_rgba("e0aa48"))
            r.rect(15, 11, 18, 2, hex_rgba("c84b31"))
        elif sombrero == "panuelo_luz":
            r.rect(13, 10, 22, 5, hex_rgba("006b60"))
            r.rect(15, 11, 18, 3, hex_rgba("2aa898"))
            r.circle(33, 13, 3, hex_rgba("f6b94b"))
        elif sombrero == "paja_verde":
            r.rect(9, 12, 30, 4, out)
            r.rect(10, 13, 28, 2, hex_rgba("ebd083"))
            r.rect(15, 6, 18, 7, out)
            r.rect(16, 7, 16, 6, hex_rgba("d9b359"))
            r.rect(16, 11, 16, 2, hex_rgba("4ca338"))
        elif sombrero == "boina_azul":
            r.ellipse(24, 11, 12, 5, out)
            r.ellipse(24, 11, 11, 4, hex_rgba("2e4a6b"))
            r.ellipse(22, 10, 8, 2, hex_rgba("4a709c"))
            r.rect(23, 6, 2, 2, hex_rgba("1d2f45"))
        elif sombrero == "gorra_verde":
            r.rect(13, 8, 22, 6, out)
            r.rect(14, 9, 20, 5, hex_rgba("006b60"))
            r.rect(22, 12, 16, 3, hex_rgba("004d44"))
            r.rect(18, 10, 8, 2, hex_rgba("f6b94b"))
        r.save(nombre)

    _retrato("portrait_granjero.png", "3b6340", "284732", "f2c29b", "db9f76", "593722", "c84b31", "9c3520", "paja_roja")
    _retrato("portrait_luz.png",      "245c66", "1a414a", "e8b48c", "cc936a", "2b1e18", "f2c852", "c99a2c", "panuelo_luz")
    _retrato("portrait_malena.png",   "396b38", "264d2a", "f5c9a4", "dba780", "5c341f", "579c42", "3d752e", "paja_verde")
    _retrato("portrait_ramiro.png",   "5e4936", "423224", "e6b38a", "c99369", "6e6259", "f2e8d5", "d1c4ab", "boina_azul")
    _retrato("portrait_nadia.png",    "6e4332", "4d2d22", "edb991", "d19870", "241a16", "c85234", "963922", "gorra_verde")

    # 4 Emblemas estacionales pixel art 20x20 para la barra superior y mapa
    # Primavera: flor rosada-blanca de manzano
    esp = Canvas(20, 20)
    esp.line(4, 16, 15, 6, hex_rgba("784d2a"))
    esp.ellipse(13, 13, 3, 2, hex_rgba("52a338"))
    for dx, dy in [(0, -3), (3, -1), (2, 3), (-2, 3), (-3, -1)]:
        esp.circle(10 + dx, 9 + dy, 2, hex_rgba("fff5f7"))
        esp.p(10 + dx, 9 + dy, hex_rgba("ffc2d1"))
    esp.circle(10, 9, 2, hex_rgba("f6b94b"))
    esp.save("icon_spring.png")

    # Verano: sol radiante dorado del Alto Valle
    esv = Canvas(20, 20)
    for dx, dy in [(0, -7), (0, 7), (-7, 0), (7, 0), (-5, -5), (5, -5), (-5, 5), (5, 5)]:
        esv.line(10, 10, 10 + dx, 10 + dy, hex_rgba("f6b94b"))
    esv.circle(10, 10, 5, hex_rgba("e68a1e"))
    esv.circle(10, 10, 4, hex_rgba("ffd94a"))
    esv.circle(9, 9, 2, hex_rgba("fff8c4"))
    esv.save("icon_summer.png")

    # Otoño: hoja dorada-terracota de álamo
    eso = Canvas(20, 20)
    eso.poly([(10, 2), (16, 9), (14, 15), (10, 14), (6, 15), (4, 9)], hex_rgba("c9521e"))
    eso.poly([(10, 3), (14, 9), (13, 13), (10, 12), (7, 13), (6, 9)], hex_rgba("f09c2b"))
    eso.line(10, 4, 10, 17, hex_rgba("783214"))
    eso.line(10, 9, 7, 7, hex_rgba("ffe073"))
    eso.line(10, 10, 13, 8, hex_rgba("ffe073"))
    eso.save("icon_autumn.png")

    # Invierno: cristal de escarcha patagónica
    esi = Canvas(20, 20)
    for a, b in [((10, 2), (10, 18)), ((2, 10), (18, 10)), ((4, 4), (16, 16)), ((16, 4), (4, 16))]:
        esi.line(a[0], a[1], b[0], b[1], hex_rgba("76d4f2"))
    for px, py in [(10, 4), (10, 16), (4, 10), (16, 10)]:
        esi.circle(px, py, 1, hex_rgba("d6f4ff"))
    esi.circle(10, 10, 3, hex_rgba("b8f0ff"))
    esi.p(10, 10, hex_rgba("ffffff"))
    esi.save("icon_winter.png")


def gen_nivel5_showcase() -> None:
    # --- Nivel 5/5: Escudo oficial 64x64, medallas de logros, brújula/pluma y destello de cosecha ---

    # 1. Medalla dorada de logro cumplido (24x24)
    tg = Canvas(24, 24)
    tg.rect(7, 19, 10, 3, hex_rgba("5e3a18"))
    tg.rect(8, 18, 8, 2, hex_rgba("9c6428"))
    tg.rect(10, 14, 4, 5, hex_rgba("c98b1e"))
    tg.poly([(5, 4), (19, 4), (17, 13), (12, 16), (7, 13)], hex_rgba("8f5b12"))
    tg.poly([(6, 5), (18, 5), (16, 12), (12, 15), (8, 12)], hex_rgba("f0b429"))
    tg.poly([(7, 6), (13, 6), (12, 13), (9, 11)], hex_rgba("ffe066"))
    tg.line(4, 6, 4, 10, hex_rgba("d99a1e"))
    tg.line(5, 11, 7, 11, hex_rgba("d99a1e"))
    tg.line(19, 6, 19, 10, hex_rgba("d99a1e"))
    tg.line(17, 11, 19, 11, hex_rgba("d99a1e"))
    tg.p(9, 7, hex_rgba("ffffff"))
    tg.save("badge_trophy_gold.png")

    # 2. Medalla apagada / logro pendiente (24x24)
    tl = Canvas(24, 24)
    tl.rect(7, 19, 10, 3, hex_rgba("2c2f36"))
    tl.rect(10, 14, 4, 5, hex_rgba("3c404a"))
    tl.poly([(5, 4), (19, 4), (17, 13), (12, 16), (7, 13)], hex_rgba("2e3138"))
    tl.poly([(6, 5), (18, 5), (16, 12), (12, 15), (8, 12)], hex_rgba("4f545e"))
    tl.poly([(7, 6), (12, 6), (11, 12), (9, 10)], hex_rgba("686f7d"))
    tl.save("badge_trophy_locked.png")

    # 3. Pluma de fauna del valle (24x24)
    bf = Canvas(24, 24)
    bf.line(5, 19, 18, 5, hex_rgba("e6d8c3"))
    bf.poly([(7, 16), (12, 8), (19, 4), (17, 11), (10, 17)], hex_rgba("3b9c8c"))
    bf.poly([(9, 14), (13, 8), (18, 5), (16, 10)], hex_rgba("66d1be"))
    bf.line(6, 18, 17, 6, hex_rgba("fff5e0"))
    bf.save("badge_feather.png")

    # 4. Brújula del Alto Valle (24x24)
    bc = Canvas(24, 24)
    bc.circle(12, 12, 9, hex_rgba("6e491c"))
    bc.circle(12, 12, 8, hex_rgba("d99d34"))
    bc.circle(12, 12, 6, hex_rgba("fff4d6"))
    bc.poly([(12, 6), (14, 12), (12, 12), (10, 12)], hex_rgba("c84b31"))
    bc.poly([(12, 18), (14, 12), (12, 12), (10, 12)], hex_rgba("2a668a"))
    bc.circle(12, 12, 1, hex_rgba("f6b94b"))
    bc.save("badge_compass.png")

    # 5. Escudo oficial ilustrado "Entre Acequias" (64x64) para Menú Showcase
    em = Canvas(64, 64)
    # Escudo clásico borde dorado y fondo valle patagónico
    esc_ext = [(10, 8), (54, 8), (54, 34), (44, 50), (32, 58), (20, 50), (10, 34)]
    esc_int = [(13, 11), (51, 11), (51, 33), (42, 47), (32, 54), (22, 47), (13, 33)]
    em.poly(esc_ext, hex_rgba("6e4516"))
    em.dither_poly(esc_int, hex_rgba("8cd2eb"), hex_rgba("b5e4f5"), 0.30)
    # Sol dorado del Alto Valle
    em.circle(32, 22, 10, hex_rgba("ffe073", 120))
    em.circle(32, 22, 6, hex_rgba("ffd24c"))
    em.circle(31, 21, 3, hex_rgba("fff8cc"))
    # Bardas patagónicas mesetarias
    em.poly([(13, 32), (24, 24), (40, 24), (51, 30), (51, 36), (13, 36)], hex_rgba("c48a5a"))
    em.poly([(13, 34), (28, 28), (51, 32), (51, 38), (13, 38)], hex_rgba("9c663b"))
    # Prado fértil inferior
    em.dither_poly([(13, 34), (51, 34), (42, 47), (32, 54), (22, 47)], hex_rgba("5ea637"), hex_rgba("4c8f2e"), 0.32)
    # Acequia turquesa serpenteando en el centro
    em.poly([(30, 34), (35, 34), (38, 48), (32, 54), (26, 48)], hex_rgba("1c9ec2"))
    em.line(31, 36, 33, 50, hex_rgba("8cecff"))
    # Dos espigas doradas enmarcando los lados
    for sx, dir_x in [(18, 1), (46, -1)]:
        em.line(sx, 44, sx + dir_x * 4, 18, hex_rgba("b87b18"))
        for gy in range(20, 39, 4):
            em.circle(sx + dir_x * (4 - (gy - 20) // 6), gy, 2, hex_rgba("ffd24c"))
    # Contorno dorado brillante del escudo
    for i in range(len(esc_ext)):
        p1, p2 = esc_ext[i], esc_ext[(i + 1) % len(esc_ext)]
        em.line(p1[0], p1[1], p2[0], p2[1], hex_rgba("f6b94b"))
    em.save("emblem_valley.png")

    # 6. Destello pixel art de cosecha lista (16x16)
    sp = Canvas(16, 16)
    sp.line(8, 2, 8, 14, hex_rgba("ffd24c"))
    sp.line(2, 8, 14, 8, hex_rgba("ffd24c"))
    sp.line(5, 5, 11, 11, hex_rgba("fff099"))
    sp.line(11, 5, 5, 11, hex_rgba("fff099"))
    sp.circle(8, 8, 2, hex_rgba("ffffff"))
    sp.save("sparkle_harvest.png")


if __name__ == "__main__":
    gen_terrenos()
    gen_cultivos()
    gen_arquitectura()
    gen_personajes()
    gen_estaciones()
    gen_v21_artesanales()
    gen_nivel2_flora_e_iconos()
    gen_nivel3_valle_y_ui()
    gen_nivel4_equipo_y_retratos()
    gen_nivel5_showcase()
    print("Sprites generados:", len(list(OUT.glob("*.png"))))
