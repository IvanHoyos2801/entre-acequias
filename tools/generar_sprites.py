"""Generador determinista de sprites PNG pixel art transparentes para Entre Acequias.
Usa únicamente biblioteca estándar de Python (struct + zlib).
Salida: godot_project/assets/sprites/*.png
"""
from __future__ import annotations

import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "godot_project" / "assets" / "sprites"


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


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


def en_rombo(x: int, y: int, cx: int = 32, cy: int = 16, rx: float = 31.5, ry: float = 15.5) -> bool:
    return abs(x - cx) / rx + abs(y - cy) / ry <= 1.0


def gen_terrenos() -> None:
    # Pasto primaveral 64x32
    c = Canvas(64, 32)
    g1, g2, g3, gb = hex_rgba("7cb342"), hex_rgba("85bd4a"), hex_rgba("6ea338"), hex_rgba("55822a")
    for y in range(32):
        for x in range(64):
            if en_rombo(x, y):
                d = abs(x - 32) / 31.5 + abs(y - 16) / 15.5
                if d > 0.94:
                    c.p(x, y, gb)
                else:
                    h = (x * 13 + y * 29) % 11
                    c.p(x, y, g2 if h < 3 else (g3 if h == 7 else g1))
    # Briznas pixel art sutiles
    for bx, by in [(22, 15), (38, 12), (31, 20), (44, 17)]:
        c.p(bx, by, hex_rgba("9bd15c"))
        c.p(bx, by - 1, hex_rgba("b2e072"))
    c.save("terrain_grass.png")

    # Tierra seca y húmeda 64x32
    for fname, base, surco, luz, borde in [
        ("terrain_soil.png", "8b5e3c", "5c3a20", "a4734d", "472b16"),
        ("terrain_soil_wet.png", "5a3820", "3b2210", "6e472b", "2b180b"),
    ]:
        s = Canvas(64, 32)
        cb, cs, cl, cbd = hex_rgba(base), hex_rgba(surco), hex_rgba(luz), hex_rgba(borde)
        for y in range(32):
            for x in range(64):
                if en_rombo(x, y):
                    d = abs(x - 32) / 31.5 + abs(y - 16) / 15.5
                    if d > 0.92:
                        s.p(x, y, cbd)
                    else:
                        banda = (x // 2 + y) % 5
                        s.p(x, y, cs if banda == 0 else (cl if banda == 2 else cb))
        s.save(fname)

    # Acequia turquesa 64x32
    w = Canvas(64, 32)
    orilla, piedra, agua1, agua2, espuma = hex_rgba("8c7b65"), hex_rgba("aba08e"), hex_rgba("1fa8c9"), hex_rgba("34c2e0"), hex_rgba("b8f3ff")
    for y in range(32):
        for x in range(64):
            if en_rombo(x, y):
                if en_rombo(x, y, 32, 16, 25.0, 12.5):
                    w.p(x, y, agua2 if ((x + y * 2) % 7 < 2) else agua1)
                else:
                    w.p(x, y, piedra if ((x * 7 + y * 11) % 5 == 0) else orilla)
    w.line(24, 14, 34, 19, espuma)
    w.line(30, 11, 39, 15, espuma)
    w.save("terrain_water.png")

    # Puente madera 64x32
    b = Canvas(64, 32)
    m1, m2, md = hex_rgba("b37d4a"), hex_rgba("966235"), hex_rgba("5c3a1d")
    pts = [(16, 12), (40, 24), (48, 20), (24, 8)]
    b.poly(pts, m1)
    for i in range(6):
        tx = 18 + i * 4
        ty = 11 + i * 2
        b.line(tx, ty, tx + 8, ty - 4, md if i % 2 == 0 else m2)
    b.line(16, 12, 40, 24, md)
    b.line(24, 8, 48, 20, md)
    # Postes
    for px, py in [(18, 10), (40, 21), (26, 6), (47, 17)]:
        b.rect(px, py - 4, 2, 5, md)
        b.p(px, py - 4, hex_rgba("d4a068"))
    b.save("terrain_bridge.png")


def gen_cultivos() -> None:
    # Trigo 3 fases (64x64, pivote 32,48)
    for fase, alto, col_tallo, col_punta in [
        (1, 7, "87d643", "b5f06c"),
        (2, 13, "63b833", "94de52"),
        (3, 18, "d9a838", "ffe073"),
    ]:
        c = Canvas(64, 64)
        ct, cp, cs = hex_rgba(col_tallo), hex_rgba(col_punta), hex_rgba("457a22" if fase < 3 else "9c6f1c")
        for sx in range(-2, 3):
            for sy in range(-1, 2):
                px = 32 + (sx - sy) * 6
                py = 46 + (sx + sy) * 3
                c.line(px, py, px, py - alto, ct)
                c.p(px + 1, py - alto // 2, cs)
                c.rect(px - 1, py - alto - 2, 3, 3 if fase == 3 else 2, cp)
        c.save(f"crop_wheat_{fase}.png")

    # Arveja 64x64
    p = Canvas(64, 64)
    for sx in range(-2, 3):
        for sy in range(-1, 2):
            px = 32 + (sx - sy) * 6
            py = 46 + (sx + sy) * 3
            p.line(px, py, px, py - 14, hex_rgba("489c3b"))
            p.circle(px, py - 10, 2, hex_rgba("69cc54"))
            p.p(px + 1, py - 13, hex_rgba("fff6e0"))
    p.save("crop_pea.png")

    # Girasol 64x64
    g = Canvas(64, 64)
    for sx in range(-1, 2):
        for sy in range(-1, 2):
            px = 32 + (sx - sy) * 8
            py = 46 + (sx + sy) * 4
            g.line(px, py, px, py - 18, hex_rgba("4c9934"))
            g.line(px, py - 9, px + 3, py - 11, hex_rgba("66b848"))
            g.circle(px, py - 19, 4, hex_rgba("ffd23f"))
            g.circle(px, py - 19, 2, hex_rgba("5c391a"))
    g.save("crop_sunflower.png")

    # Zapallo anco 64x64
    z = Canvas(64, 64)
    for sx in range(-1, 2):
        for sy in range(-1, 2):
            px = 32 + (sx - sy) * 8
            py = 46 + (sx + sy) * 4
            z.line(px - 4, py, px + 4, py - 2, hex_rgba("488f35"))
            z.circle(px, py - 3, 4, hex_rgba("e67e22"))
            z.circle(px - 1, py - 4, 2, hex_rgba("f5a642"))
            z.p(px, py - 7, hex_rgba("3c7026"))
    z.save("crop_pumpkin.png")


def gen_arquitectura() -> None:
    # Casa: base y techo terracota separados (192x112) — detalle artesanal v1.3.0
    base = Canvas(192, 112)
    # Sombra de apoyo sobre el suelo
    base.poly([(26, 74), (96, 109), (166, 74), (96, 39)], (0, 0, 0, 52))
    p_izq = [(32, 72), (96, 104), (96, 68), (32, 36)]
    p_der = [(96, 104), (160, 72), (160, 36), (96, 68)]
    base.poly(p_izq, hex_rgba("f2e6ce"))
    base.poly(p_der, hex_rgba("dac8a6"))
    # Sombra proyectada bajo el alero
    base.poly([(32, 42), (96, 74), (96, 68), (32, 36)], (70, 48, 30, 55))
    base.poly([(96, 74), (160, 42), (160, 36), (96, 68)], (55, 38, 24, 65))
    # Zócalo de piedra patagónica en la base
    base.poly([(32, 72), (96, 104), (96, 97), (32, 65)], hex_rgba("9b9080"))
    base.poly([(96, 104), (160, 72), (160, 65), (96, 97)], hex_rgba("7e7466"))
    # Puerta verde petróleo con marco madera, escalón y picaporte dorado
    base.poly([(116, 93), (134, 84), (134, 60), (116, 69)], hex_rgba("5e3c23"))
    base.poly([(118, 92), (132, 85), (132, 62), (118, 69)], hex_rgba("006b60"))
    base.line(125, 88, 125, 65, hex_rgba("005048"))
    base.p(129, 75, hex_rgba("f6b94b"))
    base.poly([(116, 95), (136, 85), (138, 87), (118, 97)], hex_rgba("b8a992"))
    # Ventana con marco, reflejo celeste y maceta con malvones rojos
    base.poly([(50, 65), (68, 74), (68, 57), (50, 48)], hex_rgba("5e3c23"))
    base.poly([(52, 64), (66, 71), (66, 58), (52, 51)], hex_rgba("356478"))
    base.line(54, 54, 63, 60, hex_rgba("8cd8f0"))
    base.line(59, 55, 59, 68, hex_rgba("5e3c23"))
    base.rect(54, 67, 10, 4, hex_rgba("b5442b"))
    for fx, fy in [(56, 66), (59, 65), (62, 66)]:
        base.p(fx, fy, hex_rgba("ff4f4f"))
        base.p(fx + 1, fy + 1, hex_rgba("4f9c38"))
    # Horcón de madera de galería en la esquina derecha
    base.line(152, 75, 152, 42, hex_rgba("6e4b30"))
    borde = hex_rgba("68513c")
    for a, b in [((32, 72), (96, 104)), ((96, 104), (160, 72)), ((32, 72), (32, 36)), ((96, 104), (96, 68)), ((160, 72), (160, 36))]:
        base.line(a[0], a[1], b[0], b[1], borde)
    base.save("house_base.png")

    # Techo separado (mismo tamaño 192x112 para alinear 1:1 con house_base.png)
    roof = Canvas(192, 112)
    t_poly = [(96, 4), (164, 38), (96, 72), (28, 38)]
    roof.poly(t_poly, hex_rgba("c84b31"))
    # Mitad izquierda más iluminada, mitad derecha sombreada + chapa acanalada
    roof.poly([(96, 4), (164, 38), (96, 72)], hex_rgba("b33f27"))
    for k in range(1, 12):
        ox = int(96 - k * 5.6)
        oy = int(6 + k * 2.8)
        roof.line(ox, oy, ox + 64, oy + 32, hex_rgba("962f1b") if k % 2 == 0 else hex_rgba("e06a4d"))
    # Cumbrera central destacada
    roof.line(96, 4, 96, 72, hex_rgba("e88464"))
    # Chimenea de ladrillo visto con sombrerete
    roof.rect(86, 10, 10, 16, hex_rgba("d9c4a3"))
    for ly in (13, 17, 21):
        roof.line(86, ly, 95, ly, hex_rgba("9c7c5c"))
    roof.rect(84, 8, 14, 3, hex_rgba("7a2414"))
    for i in range(4):
        p1, p2 = t_poly[i], t_poly[(i + 1) % 4]
        roof.line(p1[0], p1[1], p2[0], p2[1], hex_rgba("6e1e10"))
    roof.save("house_roof.png")

    # Galpón (192x104) — tablones, portón con cruces y bolsas de harina
    sh = Canvas(192, 104)
    sh.poly([(28, 70), (96, 102), (164, 70), (96, 38)], (0, 0, 0, 48))
    sh.poly([(34, 68), (96, 98), (96, 66), (34, 36)], hex_rgba("8f6845"))
    sh.poly([(96, 98), (158, 68), (158, 36), (96, 66)], hex_rgba("6d4d31"))
    # Tablones verticales en la fachada
    for tx in range(40, 94, 8):
        ty_b = 68 + int((tx - 34) * 0.48)
        sh.line(tx, ty_b, tx, ty_b - 30, hex_rgba("755132"))
    # Techo de chapa galvanizada con brillos metálicos
    sh.poly([(96, 8), (162, 38), (96, 68), (30, 38)], hex_rgba("7e8c96"))
    sh.poly([(96, 8), (162, 38), (96, 68)], hex_rgba("697680"))
    for k in range(1, 11):
        sh.line(96 - k * 6, 10 + k * 3, 158 - k * 6, 40 + k * 3, hex_rgba("525d66") if k % 2 == 0 else hex_rgba("9aa9b4"))
    sh.line(96, 8, 96, 68, hex_rgba("bccad4"))
    # Portón doble con refuerzo en X y herrajes
    sh.poly([(112, 89), (140, 75), (140, 54), (112, 68)], hex_rgba("452f1b"))
    sh.line(126, 82, 126, 61, hex_rgba("2a1c0f"))
    sh.line(113, 68, 139, 74, hex_rgba("5e4126"))
    sh.line(113, 88, 139, 55, hex_rgba("5e4126"))
    # Bolsas de harina apiladas junto al portón
    for bx, by in [(144, 78), (150, 75), (147, 73)]:
        sh.circle(bx, by, 4, hex_rgba("efe4cc"))
        sh.p(bx, by - 3, hex_rgba("b38b59"))
    sh.save("shed.png")

    # Cisterna (128x104) — tanque australiano con aros, escalera y riostras en X
    ci = Canvas(128, 104)
    ci.circle(64, 88, 22, (0, 0, 0, 42))
    mad = hex_rgba("6e4a2c")
    mad_luz = hex_rgba("8f643e")
    ci.line(44, 88, 50, 52, mad)
    ci.line(84, 88, 78, 52, mad)
    ci.line(64, 94, 64, 54, mad_luz)
    ci.line(46, 72, 82, 72, mad)
    ci.line(47, 84, 79, 58, mad)
    ci.line(81, 84, 49, 58, mad)
    # Escalerita lateral
    ci.line(84, 86, 84, 24, mad_luz)
    ci.line(88, 84, 88, 24, mad)
    for ey in range(30, 84, 8):
        ci.line(84, ey, 88, ey, mad_luz)
    # Tambor metálico con volumen y brillo especular
    ci.rect(42, 22, 44, 32, hex_rgba("8f9ca6"))
    ci.rect(42, 22, 16, 32, hex_rgba("aebbc4"))
    ci.rect(46, 22, 4, 32, hex_rgba("d3e0e8"))
    for yy in range(26, 52, 6):
        ci.line(42, yy, 85, yy, hex_rgba("62707a"))
    ci.rect(40, 18, 48, 5, hex_rgba("c4d0d9"))
    ci.line(40, 18, 87, 18, hex_rgba("eef6fa"))
    # Caño azul de salida hacia la acequia
    ci.rect(58, 54, 4, 36, hex_rgba("3b7a94"))
    ci.save("cistern.png")

    # Gallinero (128x96) — corral con alambre tejido, casilla y bebedero
    co = Canvas(128, 96)
    co.poly([(64, 42), (114, 66), (64, 90), (14, 66)], hex_rgba("859b44"))
    # Postes y tejido del corral
    for px, py in [(18, 66), (40, 77), (64, 88), (88, 77), (110, 66)]:
        co.line(px, py, px, py - 10, hex_rgba("6b492c"))
    co.line(18, 60, 64, 82, hex_rgba("c9d1d6", 175))
    co.line(64, 82, 110, 60, hex_rgba("c9d1d6", 175))
    co.poly([(36, 56), (64, 70), (64, 48), (36, 34)], hex_rgba("b57e4a"))
    co.poly([(64, 70), (92, 56), (92, 34), (64, 48)], hex_rgba("8a5b32"))
    co.poly([(46, 61), (56, 66), (56, 54), (46, 49)], hex_rgba("3b2412")) # puertita
    co.poly([(64, 18), (96, 34), (64, 50), (32, 34)], hex_rgba("c84b31"))
    co.line(64, 18, 64, 50, hex_rgba("e67457"))
    # Bebedero celeste
    co.circle(96, 68, 4, hex_rgba("34c2e0"))
    # Tres gallinitas pixel art (Pinta, Canela y Pepa)
    for gx, gy, col in [(46, 72, "fff6e0"), (66, 78, "e6b86a"), (84, 70, "d97a4a")]:
        co.circle(gx, gy, 4, hex_rgba(col))
        co.p(gx + 2, gy - 4, hex_rgba("c84b31"))
        co.p(gx + 4, gy - 1, hex_rgba("f6b94b"))
    co.save("coop_hens.png")

    # Horno apagado y encendido (128x96) — ladrillos vistos, leña y cúpula de barro
    for fname, encendido in [("oven_idle.png", False), ("oven_lit.png", True)]:
        ov = Canvas(128, 96)
        ov.poly([(64, 42), (114, 66), (64, 90), (14, 66)], hex_rgba("9a8873"))
        ov.poly([(40, 62), (64, 74), (64, 52), (40, 40)], hex_rgba("b86f4c"))
        ov.poly([(64, 74), (88, 62), (88, 40), (64, 52)], hex_rgba("8f5034"))
        # Nicho de leña apilada en la base derecha
        ov.poly([(69, 69), (83, 62), (83, 52), (69, 59)], hex_rgba("3b2214"))
        for lx, ly in [(73, 64), (77, 62), (80, 60), (75, 59)]:
            ov.circle(lx, ly, 2, hex_rgba("a67144"))
        # Cúpula de barro sombreada
        ov.circle(64, 40, 18, hex_rgba("c78658"))
        ov.circle(60, 38, 13, hex_rgba("db9d6e"))
        ov.circle(64, 42, 15, hex_rgba("be7c4e", 110))
        # Chimenea trasera
        ov.rect(70, 20, 6, 12, hex_rgba("9c5d3c"))
        # Boca del horno
        ov.circle(54, 52, 6, hex_rgba("ff7a29" if encendido else "2b231d"))
        if encendido:
            ov.circle(54, 53, 3, hex_rgba("ffe87a"))
            ov.circle(73, 15, 4, hex_rgba("ededed", 175))
            ov.circle(77, 9, 3, hex_rgba("ffffff", 135))
        ov.save(fname)


def gen_personajes() -> None:
    # Protagonista 48x64 (pies en 24,60)
    a = Canvas(48, 64)
    a.circle(24, 59, 8, (0, 0, 0, 75))
    a.rect(18, 53, 5, 7, hex_rgba("4a2e19"))
    a.rect(25, 53, 5, 7, hex_rgba("4a2e19"))
    a.rect(18, 40, 12, 14, hex_rgba("2f5373"))
    a.rect(16, 26, 16, 15, hex_rgba("c84b31"))
    a.rect(13, 28, 3, 11, hex_rgba("b03b23"))
    a.rect(32, 28, 3, 11, hex_rgba("b03b23"))
    a.circle(24, 20, 6, hex_rgba("f0c29a"))
    a.p(22, 19, hex_rgba("242426"))
    a.p(26, 19, hex_rgba("242426"))
    a.rect(12, 13, 24, 3, hex_rgba("e6c26e"))
    a.rect(17, 7, 14, 7, hex_rgba("d9b157"))
    a.rect(17, 11, 14, 2, hex_rgba("8f2d1b"))
    a.save("avatar.png")

    # Luz Ferreyra 48x64 (pañuelo verde petróleo)
    lz = Canvas(48, 64)
    lz.circle(24, 59, 8, (0, 0, 0, 75))
    lz.rect(18, 53, 5, 7, hex_rgba("5c3a20"))
    lz.rect(25, 53, 5, 7, hex_rgba("5c3a20"))
    lz.rect(17, 40, 14, 14, hex_rgba("3c4f63"))
    lz.rect(16, 26, 16, 15, hex_rgba("fff1d2"))
    lz.rect(18, 25, 12, 4, hex_rgba("006b60")) # pañuelo característico
    lz.circle(24, 20, 6, hex_rgba("eab892"))
    lz.p(22, 19, hex_rgba("242426"))
    lz.p(26, 19, hex_rgba("242426"))
    lz.rect(14, 12, 20, 4, hex_rgba("4a3222"))
    lz.save("worker_luz.png")

    # 4 direcciones del protagonista (N, S, E, O) 48x64, pivote (24,60) + 2 cuadros de caminata por dirección
    for sufijo, espaldas, mira_x in [("s", False, 0), ("n", True, 0), ("e", False, 2), ("o", False, -2)]:
        for paso in (0, 1, 2):
            d = Canvas(48, 64)
            d.circle(24, 59, 8, (0, 0, 0, 75))
            # Desplazamiento alternado de botas y brazos para caminata natural
            dy_izq = -3 if paso == 1 else (1 if paso == 2 else 0)
            dy_der = 1 if paso == 1 else (-3 if paso == 2 else 0)
            br_izq = 2 if paso == 1 else (-2 if paso == 2 else 0)
            br_der = -2 if paso == 1 else (2 if paso == 2 else 0)
            d.rect(18, 53 + dy_izq, 5, 7, hex_rgba("4a2e19"))
            d.rect(25, 53 + dy_der, 5, 7, hex_rgba("4a2e19"))
            d.rect(18, 40, 12, 14, hex_rgba("2f5373"))
            d.rect(16, 26, 16, 15, hex_rgba("c84b31"))
            d.rect(13, 28 + br_izq, 3, 11, hex_rgba("b03b23"))
            d.rect(32, 28 + br_der, 3, 11, hex_rgba("b03b23"))
            d.circle(24, 20, 6, hex_rgba("5e3a20" if espaldas else "f0c29a"))
            if not espaldas:
                d.p(22 + mira_x, 19, hex_rgba("242426"))
                d.p(26 + mira_x, 19, hex_rgba("242426"))
            d.rect(12, 13, 24, 3, hex_rgba("e6c26e"))
            d.rect(17, 7, 14, 7, hex_rgba("d9b157"))
            d.rect(17, 11, 14, 2, hex_rgba("8f2d1b"))
            nombre_out = f"avatar_{sufijo}.png" if paso == 0 else f"avatar_{sufijo}_{paso}.png"
            d.save(nombre_out)


def gen_estaciones() -> None:
    # Variantes estacionales de pasto 64x32
    paletas = {
        "verano": ("82b53e", "94c44b", "6ea032", "557e24"),
        "otono": ("9ea342", "b5b04a", "878c36", "6b6b28"),
        "invierno": ("7d9675", "91ab8a", "6b8264", "556950"),
    }
    for est, (p1, p2, p3, pb) in paletas.items():
        c = Canvas(64, 32)
        g1, g2, g3, gb = hex_rgba(p1), hex_rgba(p2), hex_rgba(p3), hex_rgba(pb)
        for y in range(32):
            for x in range(64):
                if en_rombo(x, y):
                    d = abs(x - 32) / 31.5 + abs(y - 16) / 15.5
                    if d > 0.94:
                        c.p(x, y, gb)
                    else:
                        h = (x * 13 + y * 29) % 11
                        c.p(x, y, g2 if h < 3 else (g3 if h == 7 else g1))
        c.save(f"terrain_grass_{est}.png")

    # Álamos columnares del Alto Valle (32x64, pivote 16,58) en 4 estaciones con luz/sombra
    copa_cols = {
        "primavera": ("4d8f2c", "6ebf40", "9de364", "fff6d6"),
        "verano": ("2f6e22", "499130", "6bb846", "94d966"),
        "otono": ("b56f18", "df9824", "f7c644", "ffe680"),
        "invierno": ("5c493a", "7d6754", "9e8b7a", "d4e4f0"),
    }
    for est, (cs, c1, c2, c3) in copa_cols.items():
        tr = Canvas(32, 64)
        tr.circle(16, 58, 7, (0, 0, 0, 62))
        tr.rect(14, 38, 4, 20, hex_rgba("66452c"))
        tr.line(15, 38, 15, 57, hex_rgba("875d3d"))
        if est == "invierno":
            for bx, by in [(9, 28), (23, 26), (10, 18), (22, 16), (13, 10), (19, 9), (16, 5)]:
                tr.line(16, 40, bx, by, hex_rgba(cs))
                tr.p(bx, by, hex_rgba(c3))
                tr.p(bx, by - 1, hex_rgba(c3))
        else:
            # Silueta columnar en 4 pisos con lado derecho en sombra e izquierdo iluminado
            for cy, r in [(32, 8), (24, 8), (16, 7), (9, 5)]:
                tr.circle(17, cy, r, hex_rgba(cs))
                tr.circle(15, cy - 1, r - 1, hex_rgba(c1))
                tr.circle(13, cy - 2, max(2, r - 3), hex_rgba(c2))
            for fx, fy in [(11, 29), (19, 25), (13, 18), (18, 13), (15, 7)]:
                tr.p(fx, fy, hex_rgba(c3))
        tr.save(f"tree_{est}.png")

    # Tractor rural Surco 65 (64x48, pivote 32,36) — maquinaria visible en la chacra
    tc = Canvas(64, 48)
    tc.poly([(14, 34), (36, 44), (52, 34), (30, 24)], (0, 0, 0, 58)) # sombra
    # Cuerpo y capó verde pampeano con franja dorada
    tc.poly([(16, 28), (36, 36), (36, 22), (16, 14)], hex_rgba("2d7a36"))
    tc.poly([(36, 36), (50, 28), (50, 18), (36, 22)], hex_rgba("205c28"))
    tc.poly([(22, 16), (36, 22), (48, 18), (34, 12)], hex_rgba("3ea149"))
    tc.line(18, 22, 35, 29, hex_rgba("f6b94b"))
    # Asiento/cabina trasera y caño de escape
    tc.rect(20, 8, 12, 9, hex_rgba("242426"))
    tc.rect(21, 9, 10, 6, hex_rgba("8cd8f0"))
    tc.rect(19, 6, 14, 3, hex_rgba("f6b94b"))
    tc.line(43, 17, 43, 7, hex_rgba("4a4e54"))
    tc.p(44, 6, hex_rgba("d0d4d8"))
    # Rueda trasera grande y rueda delantera chica
    tc.circle(23, 33, 8, hex_rgba("1f2124"))
    tc.circle(23, 33, 4, hex_rgba("f6b94b"))
    tc.circle(44, 31, 5, hex_rgba("1f2124"))
    tc.circle(44, 31, 2, hex_rgba("f6b94b"))
    tc.save("tractor.png")


def gen_v21_artesanales() -> None:
    # 1. Torre del molino de piedra y madera (64x80, pivote 32,68) — aspas animadas giran en Terreno
    wm = Canvas(64, 80)
    wm.circle(32, 68, 16, (0, 0, 0, 56))
    # Base de piedra del valle
    wm.poly([(18, 66), (46, 66), (42, 46), (22, 46)], hex_rgba("8f887d"))
    wm.poly([(32, 66), (46, 66), (42, 46), (32, 46)], hex_rgba("70695f"))
    for py in range(50, 65, 5):
        wm.line(22, py, 42, py, hex_rgba("5e574e"))
    # Puerta criolla
    wm.rect(28, 55, 8, 11, hex_rgba("5c3a1e"))
    wm.rect(29, 56, 6, 9, hex_rgba("7a4e2a"))
    # Torre de madera superior
    wm.poly([(22, 46), (42, 46), (37, 20), (27, 20)], hex_rgba("d9c4a3"))
    wm.poly([(32, 46), (42, 46), (37, 20), (32, 20)], hex_rgba("bca480"))
    wm.line(23, 35, 40, 35, hex_rgba("785838"))
    wm.rect(29, 27, 6, 6, hex_rgba("40342b"))
    wm.rect(30, 28, 4, 4, hex_rgba("f6b94b"))
    # Sombrero de chapa colorado
    wm.poly([(24, 21), (40, 21), (32, 11)], hex_rgba("c84b31"))
    wm.poly([(32, 21), (40, 21), (32, 11)], hex_rgba("96321e"))
    wm.save("windmill_base.png")

    # 2. Compostera de madera criolla (48x40, pivote 24,30)
    cp = Canvas(48, 40)
    cp.poly([(10, 30), (24, 37), (38, 30), (24, 23)], (0, 0, 0, 55))
    cp.poly([(12, 28), (24, 34), (24, 20), (12, 14)], hex_rgba("8c5d36"))
    cp.poly([(24, 34), (36, 28), (36, 14), (24, 20)], hex_rgba("694324"))
    for dy in [18, 23, 28]:
        cp.line(12, dy - 2, 24, dy + 4, hex_rgba("4a2e16"))
        cp.line(24, dy + 4, 36, dy - 2, hex_rgba("3d2511"))
    # Humus oscuro + brote verde
    cp.poly([(14, 15), (24, 20), (34, 15), (24, 10)], hex_rgba("3d2a1a"))
    cp.circle(24, 13, 5, hex_rgba("4e8a34"))
    cp.circle(22, 11, 3, hex_rgba("7bc44c"))
    cp.circle(27, 13, 2, hex_rgba("9de364"))
    cp.save("composter.png")

    # 3. Colmenar con dos cajones blancos y techos terracota (48x40, pivote 24,30)
    ap = Canvas(48, 40)
    ap.poly([(8, 30), (24, 37), (40, 30), (24, 23)], (0, 0, 0, 52))
    for ox, oy in [(11, 14), (25, 16)]:
        ap.rect(ox, oy + 4, 12, 12, hex_rgba("f4ead0"))
        ap.rect(ox + 7, oy + 4, 5, 12, hex_rgba("d9ccb0"))
        ap.rect(ox - 1, oy + 1, 14, 4, hex_rgba("c86b32"))
        ap.line(ox, oy + 10, ox + 11, oy + 10, hex_rgba("b5a484"))
        ap.rect(ox + 3, oy + 13, 5, 2, hex_rgba("2b241d"))
        ap.line(ox + 1, oy + 16, ox + 1, oy + 19, hex_rgba("5e3e22"))
        ap.line(ox + 10, oy + 16, ox + 10, oy + 19, hex_rgba("5e3e22"))
    # Flores silvestres al pie
    ap.p(10, 31, hex_rgba("f6b94b"))
    ap.p(38, 30, hex_rgba("fff1d2"))
    ap.save("apiary.png")

    # 4. Cartel de entrada criollo (48x44, pivote 24,36)
    sg = Canvas(48, 44)
    sg.circle(24, 36, 10, (0, 0, 0, 48))
    sg.rect(13, 18, 3, 19, hex_rgba("5e3b1e"))
    sg.rect(32, 18, 3, 19, hex_rgba("4a2e16"))
    sg.rect(8, 10, 32, 14, hex_rgba("8f5c30"))
    sg.rect(9, 11, 30, 12, hex_rgba("a86f3e"))
    sg.rect(10, 12, 28, 10, hex_rgba("fff1d2"))
    sg.line(13, 15, 34, 15, hex_rgba("5e3b1e"))
    sg.line(16, 19, 31, 19, hex_rgba("8c5d36"))
    # Tejadito de madera arriba
    sg.poly([(6, 11), (42, 11), (38, 7), (10, 7)], hex_rgba("c84b31"))
    sg.save("sign_post.png")

    # 5. Tero del camino (32x32, pivote 16,26)
    tr = Canvas(32, 32)
    tr.circle(16, 26, 6, (0, 0, 0, 45))
    tr.line(14, 19, 13, 26, hex_rgba("c45448"))
    tr.line(17, 19, 18, 26, hex_rgba("c45448"))
    tr.circle(15, 16, 5, hex_rgba("a8adb5"))
    tr.circle(15, 18, 3, hex_rgba("f6f4ee"))
    tr.rect(14, 14, 4, 3, hex_rgba("242426"))
    tr.circle(19, 12, 3, hex_rgba("d4d8de"))
    tr.line(17, 10, 13, 6, hex_rgba("242426"))
    tr.line(22, 12, 25, 13, hex_rgba("d66c44"))
    tr.p(20, 11, hex_rgba("c43830"))
    tr.save("fauna_tero.png")

    # 6. Poste con nido de barro y pareja de horneros (36x44, pivote 18,38)
    ho = Canvas(36, 44)
    ho.circle(18, 38, 7, (0, 0, 0, 48))
    ho.rect(16, 18, 4, 21, hex_rgba("634024"))
    ho.line(17, 18, 17, 38, hex_rgba("825734"))
    # Hornito de barro redondeado
    ho.circle(18, 13, 7, hex_rgba("b57645"))
    ho.circle(16, 11, 5, hex_rgba("cc8a56"))
    ho.circle(21, 14, 3, hex_rgba("3b2412"))
    # Pareja de horneros
    ho.circle(10, 15, 3, hex_rgba("a86132"))
    ho.p(8, 14, hex_rgba("242426"))
    ho.circle(26, 14, 3, hex_rgba("ba6e3c"))
    ho.p(28, 13, hex_rgba("242426"))
    ho.save("fauna_hornero.png")

    # 7. Choiques en la barda (44x36, pivote 22,30)
    ch = Canvas(44, 36)
    for ox, oy in [(14, 18), (28, 15)]:
        ch.circle(ox, oy + 11, 5, (0, 0, 0, 42))
        ch.line(ox - 2, oy + 4, ox - 3, oy + 12, hex_rgba("706556"))
        ch.line(ox + 2, oy + 4, ox + 3, oy + 12, hex_rgba("706556"))
        ch.circle(ox, oy + 1, 5, hex_rgba("8d877a"))
        ch.circle(ox - 1, oy, 3, hex_rgba("a8a192"))
        ch.line(ox + 3, oy - 1, ox + 6, oy - 8, hex_rgba("9c9586"))
        ch.line(ox + 4, oy - 1, ox + 7, oy - 8, hex_rgba("857e70"))
        ch.circle(ox + 7, oy - 9, 2, hex_rgba("b8b1a2"))
        ch.p(ox + 9, oy - 9, hex_rgba("635748"))
    ch.save("fauna_choique.png")


if __name__ == "__main__":
    gen_terrenos()
    gen_cultivos()
    gen_arquitectura()
    gen_personajes()
    gen_estaciones()
    gen_v21_artesanales()
    print("Sprites generados:", len(list(OUT.glob("*.png"))))
