"""Sprites artesanales de arquitectura, construcciones y maquinaria (v2.9.0)."""
from __future__ import annotations

from pixel_engine import (
    Canvas,
    _point_in_poly,
    blend_col,
    draw_stone_wall_iso,
    draw_wood_planks_iso,
    hash2,
    hex_rgba,
)


def _draw_terracotta_roof(
    c: Canvas,
    top: tuple[int, int],
    right: tuple[int, int],
    bottom: tuple[int, int],
    left: tuple[int, int],
    rows: int = 11,
) -> None:
    """Techo isométrico de tejas coloniales esculpidas fila por fila con cumbrera y brillo."""
    c.poly([top, right, bottom, left], hex_rgba("c94e32"))
    # Plano izquierdo (sol cálido) y plano derecho (sombra terracota-ciruela)
    c.dither_poly([top, bottom, left], hex_rgba("de6240"), hex_rgba("cf5232"), 0.30)
    c.dither_poly([top, right, bottom], hex_rgba("ad3c24"), hex_rgba("96301b"), 0.32)

    poly_roof = [top, right, bottom, left]
    # Hiladas paralelas al alero con ondulaciones de teja curva (recortadas estrictamente al rombo del techo)
    for k in range(1, rows + 1):
        t = k / (rows + 0.3)
        # Lado izquierdo: desde arista top->left hacia arista bottom->left
        x0 = int(top[0] + (left[0] - top[0]) * t)
        y0 = int(top[1] + (left[1] - top[1]) * t)
        x1 = int(bottom[0] + (left[0] - top[0]) * t)
        y1 = int(bottom[1] + (left[1] - top[1]) * t)
        steps = max(8, abs(x1 - x0))
        for s in range(steps + 1):
            u = s / steps
            px = int(x0 + (x1 - x0) * u)
            py = int(y0 + (y1 - y0) * u)
            if px <= top[0] and _point_in_poly(px, py, poly_roof):
                wave = (s + k * 2) % 5
                if _point_in_poly(px, py + 1, poly_roof):
                    c.p(px, py + 1, hex_rgba("782112"))
                if wave in (1, 2) and _point_in_poly(px, py - 1, poly_roof):
                    c.p(px, py - 1, hex_rgba("f28d66"))
                elif wave == 0:
                    c.p(px, py, hex_rgba("9e2e1a"))
                else:
                    c.p(px, py, hex_rgba("e36b46"))

        # Lado derecho (en sombra): desde arista top->right hacia arista bottom->right
        rx0 = int(top[0] + (right[0] - top[0]) * t)
        ry0 = int(top[1] + (right[1] - top[1]) * t)
        rx1 = int(bottom[0] + (right[0] - top[0]) * t)
        ry1 = int(bottom[1] + (right[1] - top[1]) * t)
        rsteps = max(8, abs(rx1 - rx0))
        for s in range(rsteps + 1):
            u = s / rsteps
            px = int(rx0 + (rx1 - rx0) * u)
            py = int(ry0 + (ry1 - ry0) * u)
            if px >= top[0] and _point_in_poly(px, py, poly_roof):
                wave = (s + k * 2) % 5
                if _point_in_poly(px, py + 1, poly_roof):
                    c.p(px, py + 1, hex_rgba("5e1a0f"))
                if wave in (1, 2) and _point_in_poly(px, py - 1, poly_roof):
                    c.p(px, py - 1, hex_rgba("cc5437"))
                elif wave == 0:
                    c.p(px, py, hex_rgba("782214"))

    # Cumbrera central de tejas montadas con brillo cálido
    for y in range(top[1] + 1, bottom[1]):
        c.p(top[0] - 1, y, hex_rgba("f7a481") if y % 4 != 0 else hex_rgba("db6846"))
        c.p(top[0], y, hex_rgba("ffd0ad") if y % 4 == 1 else hex_rgba("eb7c57"))
        c.p(top[0] + 1, y, hex_rgba("8f2918"))

    # Alero inferior con borde de madera oscura
    c.line(left[0], left[1] + 1, bottom[0], bottom[1] + 1, hex_rgba("5c2012"))
    c.line(bottom[0], bottom[1] + 1, right[0], right[1] + 1, hex_rgba("47170d"))


def gen_arquitectura() -> None:
    # =========================================================================
    # 1. CASA DE LA VUELTA — BASE (192x112)
    # =========================================================================
    base = Canvas(192, 112)
    # Sombra proyectada azul-violácea en el suelo
    base.poly([(25, 76), (100, 111), (178, 74), (103, 39)], (20, 32, 48, 66))

    # Galería derecha con pisos de lajas patagónicas variadas
    gal_pts = [(94, 104), (168, 68), (154, 60), (84, 96)]
    base.poly(gal_pts, hex_rgba("c9b799"))
    for i in range(9):
        lx = 98 + i * 7
        ly = 101 - int(i * 3.5)
        col_laja = hex_rgba("d9c8ab") if i % 2 == 0 else hex_rgba("bca98b")
        base.poly([(lx, ly), (lx + 6, ly - 3), (lx + 1, ly - 6), (lx - 5, ly - 3)], col_laja)
        base.line(lx, ly, lx + 6, ly - 3, hex_rgba("8f7e65"))
    base.line(94, 104, 168, 68, hex_rgba("6e5f4b"))

    # Paredes de revoque crema artesanal (sol a la izquierda, sombra cálida a la derecha)
    p_izq = [(32, 72), (96, 104), (96, 66), (32, 34)]
    p_der = [(96, 104), (156, 74), (156, 36), (96, 66)]
    base.dither_poly(p_izq, hex_rgba("f9efdb"), hex_rgba("eedcc0"), 0.24)
    base.dither_poly(p_der, hex_rgba("dbc5a0"), hex_rgba("cab089"), 0.28)

    # Pequeños ladrillos asomando bajo el revoque antiguo (detalle artesanal)
    for rx, ry, col_a, col_b in [
        (38, 56, "d9a882", "b87c5a"),
        (78, 79, "e6cfa8", "c99c77"),
        (106, 78, "c2a57c", "a17a56"),
        (141, 61, "bfa27a", "96704e"),
    ]:
        base.rect(rx, ry, 4, 2, hex_rgba(col_a))
        base.rect(rx + 2, ry + 2, 4, 2, hex_rgba(col_b))

    # Zócalo de sillares de piedra patagónica en la base de ambas paredes
    draw_stone_wall_iso(
        base,
        [(32, 72), (96, 104), (96, 95), (32, 63)],
        (hex_rgba("5e564c"), hex_rgba("807668"), hex_rgba("a39888"), hex_rgba("c9bfb0")),
        seed=11,
    )
    draw_stone_wall_iso(
        base,
        [(96, 104), (156, 74), (156, 65), (96, 95)],
        (hex_rgba("453e37"), hex_rgba("665e53"), hex_rgba("82786a"), hex_rgba("9e9485")),
        seed=17,
    )

    # Sombra profunda arrojada por el alero del techo sobre las paredes
    base.poly([(32, 43), (96, 75), (96, 66), (32, 34)], (58, 36, 34, 88))
    base.poly([(96, 75), (156, 45), (156, 36), (96, 66)], (44, 28, 28, 96))
    # Arista central con luz y sombra bien marcadas
    base.line(95, 67, 95, 103, hex_rgba("fff6e3"))
    base.line(96, 67, 96, 103, hex_rgba("8c7456"))

    # Ventana izquierda con postigos abiertos verde petróleo, vidrio con cielo y macetero de malvones
    # Postigo izquierdo abierto
    base.poly([(40, 61), (47, 64), (47, 47), (40, 44)], hex_rgba("005950"))
    base.poly([(41, 60), (46, 63), (46, 48), (41, 45)], hex_rgba("15877a"))
    for ly in (49, 53, 57):
        base.line(41, ly, 46, ly + 2, hex_rgba("00423b"))
    # Postigo derecho abierto
    base.poly([(67, 74), (74, 78), (74, 61), (67, 57)], hex_rgba("005950"))
    base.poly([(68, 73), (73, 76), (73, 62), (68, 59)], hex_rgba("15877a"))
    for ly in (63, 67, 71):
        base.line(68, ly, 73, ly + 2, hex_rgba("00423b"))
    # Marco y vidrios
    base.poly([(47, 65), (67, 75), (67, 56), (47, 46)], hex_rgba("4a2d18"))
    base.poly([(49, 64), (65, 72), (65, 58), (49, 50)], hex_rgba("214e61"))
    base.poly([(50, 63), (64, 70), (64, 59), (50, 52)], hex_rgba("2d6d85"))
    # Reflejo diagonal del cielo
    base.line(51, 54, 60, 59, hex_rgba("a8ebff"))
    base.line(52, 57, 57, 60, hex_rgba("7cd5f0"))
    # Cruz de madera interior
    base.line(57, 54, 57, 68, hex_rgba("5c391e"))
    base.line(49, 57, 65, 65, hex_rgba("5c391e"))
    # Macetero de terracota con malvones rojos y hojitas
    base.poly([(49, 68), (65, 76), (64, 79), (50, 72)], hex_rgba("b54428"))
    base.line(49, 68, 65, 76, hex_rgba("e87854"))
    for fx, fy in [(52, 67), (56, 69), (60, 71), (63, 72)]:
        base.circle(fx, fy, 2, hex_rgba("347828"))
        base.p(fx - 1, fy - 1, hex_rgba("68bd44"))
    for fx, fy in [(52, 65), (57, 67), (61, 69)]:
        base.circle(fx, fy, 1, hex_rgba("e63939"))
        base.p(fx, fy - 1, hex_rgba("ff857a"))

    # Bicicleta turquesa apoyada contra la pared izquierda (detalle artesanal nítido)
    for wx, wy in [(74, 88), (87, 94)]:
        base.circle(wx, wy, 4, hex_rgba("222b33"))
        base.circle(wx, wy, 3, hex_rgba("b5c4cc"))
        base.circle(wx, wy, 2, hex_rgba("e8d8bc"))
        base.p(wx, wy, hex_rgba("36424a"))
    base.line(74, 88, 80, 82, hex_rgba("0d9488"))
    base.line(80, 82, 87, 94, hex_rgba("0d9488"))
    base.line(74, 88, 82, 89, hex_rgba("14b8a6"))
    base.line(82, 89, 86, 84, hex_rgba("0d9488"))
    base.line(85, 81, 88, 83, hex_rgba("3d291a"))  # manubrio
    base.rect(77, 80, 4, 2, hex_rgba("6e3f1f"))    # asiento cuero

    # Puerta criolla verde petróleo con dos tableros y picaporte dorado
    base.poly([(110, 96), (128, 87), (128, 61), (110, 70)], hex_rgba("4a2c16"))
    base.poly([(112, 95), (126, 88), (126, 63), (112, 70)], hex_rgba("006e63"))
    base.poly([(114, 79), (124, 74), (124, 66), (114, 71)], hex_rgba("00544b"))
    base.poly([(114, 91), (124, 86), (124, 80), (114, 85)], hex_rgba("00544b"))
    base.line(114, 71, 124, 66, hex_rgba("26a69a"))
    base.line(114, 85, 124, 80, hex_rgba("26a69a"))
    # Picaporte dorado
    base.rect(122, 77, 2, 2, hex_rgba("ffd24c"))
    base.p(122, 77, hex_rgba("fff6b8"))
    # Escalón de piedra frente a la puerta
    base.poly([(110, 97), (129, 88), (132, 90), (113, 99)], hex_rgba("b5a894"))

    # Mesa criolla con mantel a cuadros, termo de acero y mate con bombilla
    base.line(134, 87, 134, 94, hex_rgba("543318"))
    base.line(146, 87, 146, 94, hex_rgba("3d2410"))
    base.line(140, 89, 140, 95, hex_rgba("4a2d15"))
    base.rect(132, 81, 16, 6, hex_rgba("fff6e3"))
    for mx in range(133, 147, 3):
        base.rect(mx, 82, 2, 2, hex_rgba("d94534"))
        base.rect(mx + 1, 84, 2, 2, hex_rgba("d94534"))
    base.line(132, 81, 147, 81, hex_rgba("ffffff"))
    # Termo metálico + mate con bombilla
    base.rect(136, 75, 3, 6, hex_rgba("96a8b5"))
    base.line(136, 75, 136, 80, hex_rgba("e3f0f7"))
    base.rect(136, 74, 3, 1, hex_rgba("222b33"))
    base.circle(142, 80, 2, hex_rgba("784622"))
    base.p(141, 79, hex_rgba("b87846"))
    base.line(142, 78, 144, 75, hex_rgba("dce8f0"))  # bombilla

    # Postes torneados de la galería con viga superior y PARRA ORGÁNICA de uvas
    for px, py0, py1 in [(155, 74, 38), (130, 88, 50)]:
        base.rect(px - 1, py1, 3, py0 - py1 + 1, hex_rgba("5e3a1e"))
        base.line(px - 1, py1, px - 1, py0, hex_rgba("9c6a3e"))
        base.rect(px - 2, py0 - 2, 5, 3, hex_rgba("8f8476"))  # base de piedra

    pal_parra = (
        hex_rgba("1d4a22"),
        hex_rgba("31752c"),
        hex_rgba("52a638"),
        hex_rgba("82d44e"),
        hex_rgba("c2f279"),
    )
    for idx, (px, py) in enumerate([(106, 72), (118, 66), (130, 60), (142, 54), (153, 49), (160, 46)]):
        base.leaf_cluster(px, py, 6.5, 4.8, pal_parra, seed=20 + idx, density=1.2)
    # Racimos de uva Malbec violeta colgando bajo la parra con puntito de luz
    for ux, uy in [(116, 72), (135, 62), (150, 55)]:
        base.circle(ux, uy, 2, hex_rgba("5c207a"))
        base.p(ux - 1, uy - 1, hex_rgba("9b52c9"))
        base.p(ux + 1, uy + 1, hex_rgba("7a329e"))
        base.p(ux, uy + 2, hex_rgba("5c207a"))

    # Contorno coloreado selectivo profesional (respeta sombra translúcida del suelo)
    base.sel_out(dark_factor=0.42, alpha_thr=200)
    base.save("house_base.png")

    # =========================================================================
    # 2. CASA DE LA VUELTA — TECHO SEPARADO (192x112)
    # =========================================================================
    roof = Canvas(192, 112)
    _draw_terracotta_roof(roof, (96, 4), (165, 38), (96, 73), (27, 38), rows=13)
    # Chimenea de ladrillo visto con sombrerete
    roof.rect(84, 9, 11, 18, hex_rgba("e6d4b5"))
    roof.rect(91, 9, 4, 18, hex_rgba("bca584"))
    for ly in range(12, 26, 3):
        roof.line(84, ly, 94, ly, hex_rgba("94785a"))
        off = 3 if (ly // 3) % 2 == 0 else 6
        roof.p(84 + off, ly - 1, hex_rgba("94785a"))
    roof.rect(82, 6, 15, 3, hex_rgba("6e2012"))
    roof.line(83, 6, 95, 6, hex_rgba("f08660"))
    roof.rect(85, 4, 9, 2, hex_rgba("4f5b66"))
    roof.line(86, 4, 92, 4, hex_rgba("a3b4c2"))
    roof.sel_out(dark_factor=0.40, alpha_thr=200)
    roof.save("house_roof.png")

    # =========================================================================
    # 3. GALPÓN DE EMPAQUE Y HERRAMIENTAS (192x104)
    # =========================================================================
    sh = Canvas(192, 104)
    sh.poly([(26, 72), (98, 103), (172, 70), (100, 38)], (20, 32, 48, 62))

    # Paredes de tablones verticales con vetas y clavos
    draw_wood_planks_iso(
        sh,
        [(34, 68), (96, 98), (96, 65), (34, 35)],
        hex_rgba("bd8a59"),
        hex_rgba("9c6c42"),
        hex_rgba("7d5330"),
        hex_rgba("4f321a"),
        plank_w=6,
        seed=31,
        vertical=True,
    )
    draw_wood_planks_iso(
        sh,
        [(96, 98), (158, 68), (158, 35), (96, 65)],
        hex_rgba("8f633d"),
        hex_rgba("734d2e"),
        hex_rgba("573820"),
        hex_rgba("382212"),
        plank_w=6,
        seed=37,
        vertical=True,
    )
    # Zócalo de hormigón/piedra
    sh.poly([(34, 68), (96, 98), (96, 94), (34, 64)], hex_rgba("8c867c"))
    sh.poly([(96, 98), (158, 68), (158, 64), (96, 94)], hex_rgba("69645c"))
    # Sombra profunda bajo alero
    sh.poly([(34, 42), (96, 72), (96, 65), (34, 35)], (36, 22, 16, 95))
    sh.poly([(96, 72), (158, 42), (158, 35), (96, 65)], (28, 18, 14, 105))
    # Vigas esquineras de madera oscura
    for vx, vy0, vy1 in [(34, 36, 68), (95, 65, 98), (157, 36, 68)]:
        sh.rect(vx, vy0, 2, vy1 - vy0, hex_rgba("4a2d16"))
    # Ventanita alta en pared izquierda
    sh.poly([(54, 62), (70, 70), (70, 58), (54, 50)], hex_rgba("472b15"))
    sh.poly([(56, 61), (68, 67), (68, 59), (56, 53)], hex_rgba("2d4f63"))
    sh.line(57, 56, 66, 61, hex_rgba("8fd4eb"))
    sh.line(62, 55, 62, 65, hex_rgba("472b15"))

    # Portón corredizo con riel de hierro, cajones de fruta y bolsas de harina
    sh.line(106, 65, 146, 46, hex_rgba("2b3036"))
    sh.line(106, 66, 146, 47, hex_rgba("6f7c87"))
    sh.poly([(109, 91), (141, 75), (141, 51), (109, 67)], hex_rgba("24160c"))
    sh.poly([(111, 90), (139, 76), (139, 54), (111, 68)], hex_rgba("332012"))
    # Cajones de fruta con listones y frutas brillantes
    for cx, cy, fcol, fbr in [(116, 82, "e63e2e", "ff9980"), (125, 78, "78c439", "c6f57a"), (133, 74, "f2b134", "fff099")]:
        sh.rect(cx - 4, cy - 3, 8, 6, hex_rgba("9c6638"))
        sh.rect(cx - 3, cy - 2, 6, 4, hex_rgba("bd8552"))
        sh.line(cx - 4, cy, cx + 3, cy, hex_rgba("5e3a1c"))
        sh.circle(cx - 1, cy - 4, 2, hex_rgba(fcol))
        sh.circle(cx + 2, cy - 3, 2, hex_rgba(fcol))
        sh.p(cx - 2, cy - 5, hex_rgba(fbr))
        sh.p(cx + 1, cy - 4, hex_rgba(fbr))
    # Bolsas de harina atadas apoyadas afuera
    for bx, by in [(144, 78), (151, 75), (148, 71)]:
        sh.ellipse(bx, by, 4, 4, hex_rgba("d9cab0"))
        sh.ellipse(bx - 1, by - 1, 3, 3, hex_rgba("f7eed9"))
        sh.line(bx - 2, by - 3, bx + 2, by - 3, hex_rgba("966838"))
        sh.p(bx, by - 4, hex_rgba("e3d3b8"))
    # Farol cálido encendido sobre el portón
    sh.rect(124, 52, 3, 5, hex_rgba("2b3036"))
    sh.circle(125, 55, 4, (255, 224, 115, 70))
    sh.circle(125, 55, 2, hex_rgba("ffe885"))
    sh.p(125, 55, hex_rgba("ffffff"))

    # Techo de chapa acanalada con ondas realistas de 3 tonos y reflejo de cielo
    top, right, bottom, left = (96, 7), (163, 38), (96, 69), (29, 38)
    sh.dither_poly([top, bottom, left], hex_rgba("9bb0bf"), hex_rgba("8499a8"), 0.28)
    sh.dither_poly([top, right, bottom], hex_rgba("6d808f"), hex_rgba("5b6c7a"), 0.30)
    # Acanaladuras paralelas a la caída del agua (de la cumbrera hacia los bordes)
    for k in range(1, 14):
        ox = int(96 - k * 4.8)
        oy = int(8 + k * 2.25)
        sh.line(ox, oy, ox + 63, oy + 29, hex_rgba("4f5e6b"))
        sh.line(ox - 1, oy, ox + 62, oy + 29, hex_rgba("c9dce8") if ox < 96 else hex_rgba("9bb0bf"))
    # Cumbrera metálica brillante
    sh.line(95, 7, 95, 68, hex_rgba("eef7fc"))
    sh.line(96, 7, 96, 68, hex_rgba("b5cad9"))
    sh.line(97, 7, 97, 68, hex_rgba("485663"))
    # Borde metálico del alero
    sh.line(29, 39, 96, 70, hex_rgba("485663"))
    sh.line(96, 70, 163, 39, hex_rgba("36424d"))
    sh.sel_out(dark_factor=0.42, alpha_thr=200)
    sh.save("shed.png")

    # =========================================================================
    # 4. CISTERNA / TANQUE AUSTRALIANO ELEVADO (128x104)
    # =========================================================================
    ci = Canvas(128, 104)
    ci.ellipse(65, 89, 27, 11, (18, 30, 44, 62))
    # Zapatas de hormigón bajo las patas
    for zx, zy in [(43, 88), (64, 94), (84, 88)]:
        ci.ellipse(zx, zy, 5, 2, hex_rgba("8f8a80"))
        ci.ellipse(zx, zy - 1, 4, 2, hex_rgba("b8b2a6"))

    # Torre de quebracho con volumen (luz a la izquierda, sombra a la derecha)
    mad_l, mad_m, mad_s = hex_rgba("b07a4a"), hex_rgba("7d512d"), hex_rgba("4a2d17")
    vigas = [
        ((43, 88), (49, 51)),
        ((84, 88), (78, 51)),
        ((64, 94), (64, 53)),
        ((46, 72), (81, 72)),
        ((47, 84), (79, 57)),
        ((80, 84), (48, 57)),
    ]
    for a, b in vigas:
        ci.line(a[0] - 1, a[1], b[0] - 1, b[1], mad_l)
        ci.line(a[0], a[1], b[0], b[1], mad_m)
        ci.line(a[0] + 1, a[1], b[0] + 1, b[1], mad_s)
    # Plataforma de apoyo bajo el tambor
    ci.ellipse(64, 53, 24, 6, hex_rgba("5e3a1e"))
    ci.ellipse(64, 52, 24, 5, hex_rgba("8f5c34"))

    # Caño de bajada con brida y llave de paso roja
    ci.rect(57, 54, 4, 36, hex_rgba("1e5d75"))
    ci.line(58, 54, 58, 90, hex_rgba("5cc5e6"))
    ci.rect(56, 75, 6, 3, hex_rgba("c93a2b"))
    ci.p(57, 75, hex_rgba("ff8d78"))

    # Escalera metálica/madera con peldaños nítidos
    ci.line(85, 86, 85, 22, mad_l)
    ci.line(86, 86, 86, 22, mad_s)
    ci.line(90, 84, 90, 22, mad_m)
    for ey in range(26, 84, 6):
        ci.line(85, ey, 90, ey, mad_l)
        ci.line(85, ey + 1, 90, ey + 1, mad_s)

    # Tambor galvanizado con gradiente cilíndrico realista y aros remachados
    for xx in range(40, 88):
        t = (xx - 40) / 47.0
        if t < 0.14:
            col = hex_rgba("9cb1c2")
        elif t < 0.24:
            col = hex_rgba("dcecf7")
        elif t < 0.32:
            col = hex_rgba("f4fbff")
        elif t < 0.48:
            col = hex_rgba("bed0de")
        elif t < 0.68:
            col = hex_rgba("8fa3b3")
        elif t < 0.86:
            col = hex_rgba("6c7f8f")
        else:
            col = hex_rgba("506170")
        ci.line(xx, 20, xx, 52, col)

    # Aros de refuerzo con sombra, brillo y remaches
    for yy in (25, 32, 39, 46):
        ci.line(40, yy, 87, yy, hex_rgba("42515e"))
        ci.line(40, yy + 1, 87, yy + 1, hex_rgba("d9eaf5", 175))
        for rx in range(44, 86, 8):
            ci.p(rx, yy - 1, hex_rgba("eef7fc"))
            ci.p(rx, yy, hex_rgba("36424d"))

    # Tapa superior cónica con borde y escotilla
    ci.ellipse(64, 20, 24, 6, hex_rgba("8fa3b3"))
    ci.ellipse(64, 19, 23, 5, hex_rgba("d4e5f0"))
    ci.ellipse(61, 18, 16, 3, hex_rgba("f0f9ff"))
    ci.ellipse(72, 18, 4, 2, hex_rgba("6c7f8f"))
    ci.ellipse(72, 17, 3, 1, hex_rgba("dcecf7"))
    ci.sel_out(dark_factor=0.42, alpha_thr=200)
    ci.save("cistern.png")

    # =========================================================================
    # 5. GALLINERO ANIMADO EN 2 FRAMES (coop_hens.png y coop_hens_2.png · 128x96)
    # =========================================================================
    gallina_idle = [
        "....R...",
        "...CCCY.",
        "..CCCC..",
        "CCWWCC..",
        ".CCCC...",
        "..L.L...",
    ]
    gallina_picotea = [
        "........",
        ".....R..",
        "..CCCCY.",
        "CCWWCCC.",
        ".CCCCC..",
        "..L..L..",
    ]
    for fname_co, fase_co in [("coop_hens.png", 0), ("coop_hens_2.png", 1)]:
        co = Canvas(128, 96)
        co.poly([(64, 41), (115, 66), (64, 91), (13, 66)], hex_rgba("6b8f36"))
        co.dither_poly([(64, 45), (109, 66), (64, 87), (19, 66)], hex_rgba("8ca84c"), hex_rgba("a38c52"), 0.35)
        for sx, sy in [(38, 70), (54, 77), (74, 75), (89, 68), (61, 69), (47, 65)]:
            co.line(sx, sy, sx + 3, sy + 1, hex_rgba("e6c86e"))

        postes = [(16, 66), (39, 77), (64, 89), (89, 77), (112, 66)]
        for px, py in [(16, 66), (112, 66)]:
            co.rect(px - 1, py - 12, 3, 13, hex_rgba("5e3a1e"))
            co.line(px - 1, py - 12, px - 1, py, hex_rgba("9c6a3e"))

        draw_wood_planks_iso(
            co,
            [(35, 57), (64, 71), (64, 46), (35, 32)],
            hex_rgba("db9f63"),
            hex_rgba("bf8249"),
            hex_rgba("966233"),
            hex_rgba("59371a"),
            plank_w=5,
            seed=41,
            vertical=True,
        )
        draw_wood_planks_iso(
            co,
            [(64, 71), (93, 57), (93, 32), (64, 46)],
            hex_rgba("a6703f"),
            hex_rgba("87572e"),
            hex_rgba("694120"),
            hex_rgba("422712"),
            plank_w=5,
            seed=43,
            vertical=True,
        )
        co.poly([(45, 62), (56, 67), (56, 54), (45, 49)], hex_rgba("2b190d"))
        co.poly([(42, 69), (51, 73), (56, 66), (47, 62)], hex_rgba("c9965c"))
        for rx, ry in [(45, 67), (47, 65), (49, 63)]:
            co.line(rx, ry, rx + 5, ry + 2, hex_rgba("784d26"))
        co.poly([(73, 59), (83, 54), (83, 45), (73, 50)], hex_rgba("3b2210"))
        co.poly([(75, 58), (81, 55), (81, 47), (75, 50)], hex_rgba("2b4d5e"))
        co.line(78, 49, 78, 56, hex_rgba("b8834d"))

        _draw_terracotta_roof(co, (64, 16), (98, 33), (64, 50), (30, 33), rows=7)
        co.line(64, 16, 64, 7, hex_rgba("363a40"))
        co.line(61, 11, 67, 11, hex_rgba("5c626b"))
        co.pixel_grid(
            ["..YY.", ".YYY.", "YYYYY", ".YYY."],
            {"Y": hex_rgba("ffe066" if fase_co == 1 else "ffd24c")},
            ox=62,
            oy=4,
            flip_x=(fase_co == 1),
        )
        co.p(63 if fase_co == 1 else 65, 4, hex_rgba("e64230"))

        co.ellipse(95, 68, 5, 3, hex_rgba("5e3a1e"))
        co.ellipse(95, 67, 4, 2, hex_rgba("28b8d9"))
        co.p(94 + fase_co, 66, hex_rgba("c9f7ff"))

        gallinas_cfg = [
            (42 + fase_co * 2, 70, "fff8e6", "e0d2b4", False, fase_co == 1),
            (61 - fase_co * 2, 76, "f2c263", "c99138", True, fase_co == 0),
            (79 + fase_co, 68, "d96e3c", "a34822", False, fase_co == 1),
        ]
        for gx, gy, c_main, c_wing, flip, pic in gallinas_cfg:
            co.ellipse(gx + 3, gy + 5, 4, 1, (20, 30, 20, 70))
            co.pixel_grid(
                gallina_picotea if pic else gallina_idle,
                {
                    "R": hex_rgba("e03a2b"),
                    "Y": hex_rgba("f6b94b"),
                    "C": hex_rgba(c_main),
                    "W": hex_rgba(c_wing),
                    "L": hex_rgba("d98a2b"),
                },
                ox=gx,
                oy=gy,
                flip_x=flip,
            )
            ey = gy + (2 if pic else 1)
            co.p(gx + (2 if flip else 5), ey, hex_rgba("1f1814"))

        for px, py in postes[1:4]:
            co.rect(px - 1, py - 11, 3, 12, hex_rgba("5e3a1e"))
            co.line(px - 1, py - 11, px - 1, py, hex_rgba("9c6a3e"))
        for t in range(1, 14):
            u = t / 14.0
            lx, ly = int(16 + (64 - 16) * u), int(64 + (87 - 64) * u)
            rx, ry = int(64 + (112 - 64) * u), int(87 + (64 - 87) * u)
            co.line(lx, ly - 7, lx, ly - 1, (215, 226, 232, 130))
            co.line(rx, ry - 7, rx, ry - 1, (215, 226, 232, 130))
        co.line(16, 58, 64, 81, hex_rgba("e3edf2", 195))
        co.line(64, 81, 112, 58, hex_rgba("e3edf2", 195))
        co.line(16, 62, 64, 85, hex_rgba("c2d0d9", 150))
        co.line(64, 85, 112, 62, hex_rgba("c2d0d9", 150))
        co.sel_out(dark_factor=0.44, alpha_thr=200)
        co.save(fname_co)

    # =========================================================================
    # 6. HORNO DE BARRO TRADICIONAL (128x96 — apagado y encendido)
    # =========================================================================
    for fname, encendido in [("oven_idle.png", False), ("oven_lit.png", True)]:
        ov = Canvas(128, 96)
        ov.ellipse(65, 72, 46, 20, (18, 28, 40, 56))
        # Plataforma de piedra/lajas
        ov.dither_poly([(64, 42), (114, 66), (64, 90), (14, 66)], hex_rgba("a39582"), hex_rgba("8c7d6b"), 0.30)
        ov.poly_outline([(64, 42), (114, 66), (64, 90), (14, 66)], hex_rgba("6b5f50"))

        # Base de ladrillo visto con sillares
        draw_stone_wall_iso(
            ov,
            [(39, 63), (64, 75), (64, 52), (39, 40)],
            (hex_rgba("6e3420"), hex_rgba("a35136"), hex_rgba("c96f4a"), hex_rgba("e08d63")),
            seed=51,
        )
        draw_stone_wall_iso(
            ov,
            [(64, 75), (89, 63), (89, 40), (64, 52)],
            (hex_rgba("4f2416"), hex_rgba("783c26"), hex_rgba("995035"), hex_rgba("b56545")),
            seed=53,
        )
        # Borde de mesada de madera/ladrillo bajo la cúpula
        ov.poly([(37, 41), (64, 54), (91, 41), (64, 28)], hex_rgba("c98b5b"))
        ov.line(37, 41, 64, 54, hex_rgba("f0bc8d"))

        # Nicho inferior con leña cortada (anillos visibles)
        ov.poly([(69, 70), (84, 63), (84, 51), (69, 58)], hex_rgba("2b170b"))
        for lx, ly in [(73, 65), (78, 63), (81, 61), (75, 60), (79, 58)]:
            ov.circle(lx, ly, 2, hex_rgba("b87b46"))
            ov.p(lx, ly, hex_rgba("f0cc97"))

        # Cúpula de barro/adobe esculpida con gradiente orgánico esférico
        for y in range(18, 54):
            for x in range(44, 85):
                dx = (x - 64) / 20.0
                dy = (y - 39) / 17.5
                if dy > 0.55:
                    continue
                d2 = dx * dx + dy * dy
                if d2 <= 1.0:
                    luz = -dx * 0.65 - dy * 0.65
                    tex = (hash2(x // 2, y // 2, 77) % 10) / 50.0 - 0.1
                    v = luz + tex
                    if v < -0.35:
                        col = hex_rgba("8f5332")
                    elif v < 0.0:
                        col = hex_rgba("b56e43")
                    elif v < 0.35:
                        col = hex_rgba("d48d5d")
                    elif v < 0.68:
                        col = hex_rgba("e6a977")
                    else:
                        col = hex_rgba("f5c598")
                    ov.p(x, y, col)

        # Chimenea trasera con sombrerete
        ov.rect(71, 17, 6, 14, hex_rgba("965434"))
        ov.line(72, 17, 72, 30, hex_rgba("c97d53"))
        ov.rect(70, 15, 8, 2, hex_rgba("5e311d"))

        # Boca arqueada de ladrillo refractario
        ov.circle(53, 47, 8, hex_rgba("8c4328"))
        ov.circle(53, 47, 7, hex_rgba("bd623e"))
        ov.circle(53, 48, 5, hex_rgba("211914"))
        ov.rect(48, 48, 11, 5, hex_rgba("211914"))

        if encendido:
            # Resplandor cálido en la mesada + llamas multicapa + volutas de humo
            ov.circle(53, 49, 10, (255, 130, 36, 72))
            ov.circle(53, 49, 5, hex_rgba("e6481c"))
            ov.circle(53, 50, 4, hex_rgba("ff9124"))
            ov.circle(53, 50, 2, hex_rgba("fff085"))
            ov.p(53, 49, hex_rgba("ffffff"))
            # Humo suave saliendo de la chimenea
            ov.circle(74, 12, 4, (240, 245, 250, 150))
            ov.circle(78, 7, 3, (248, 252, 255, 115))
            ov.circle(82, 4, 2, (255, 255, 255, 80))

        ov.sel_out(dark_factor=0.42, alpha_thr=200)
        ov.save(fname)

    # =========================================================================
    # 7. MOLINO RURAL DE CELOSÍA (64x80)
    # =========================================================================
    wm = Canvas(64, 80)
    wm.ellipse(33, 69, 19, 8, (18, 28, 40, 58))
    draw_stone_wall_iso(
        wm,
        [(19, 68), (45, 68), (41, 54), (23, 54)],
        (hex_rgba("4f4840"), hex_rgba("756b5e"), hex_rgba("9c9182"), hex_rgba("c4b9a8")),
        seed=61,
    )
    wm.poly([(32, 68), (45, 68), (41, 54), (32, 54)], (28, 24, 22, 60))
    # Puertita de inspección en la base
    wm.rect(29, 59, 6, 9, hex_rgba("4a2d16"))
    wm.rect(30, 60, 4, 8, hex_rgba("7d4f28"))
    wm.p(33, 64, hex_rgba("ffd24c"))

    # Torre de celosía metálica con relieve luz/sombra
    h_l, h_m, h_s = hex_rgba("b5a290"), hex_rgba("786454"), hex_rgba("45382e")
    for x0, x1 in [(23, 29), (41, 35), (32, 32)]:
        wm.line(x0 - 1, 56, x1 - 1, 18, h_l)
        wm.line(x0, 56, x1, 18, h_m)
        wm.line(x0 + 1, 56, x1 + 1, 18, h_s)
    for y0, y1, xl, xr in [(54, 43, 24, 40), (43, 32, 26, 38), (32, 21, 28, 36)]:
        wm.line(xl, y0, xr, y1, h_m)
        wm.line(xr, y0, xl, y1, h_l)
        wm.line(xl, y1, xr, y1, h_s)
        wm.line(xl, y1 - 1, xr, y1 - 1, h_l)

    # Plataforma superior y timón/cola rojo criollo con franja crema
    wm.rect(26, 15, 12, 4, hex_rgba("6e4422"))
    wm.line(27, 15, 36, 15, hex_rgba("bd8854"))
    wm.poly([(35, 16), (50, 10), (50, 19), (35, 20)], hex_rgba("c94228"))
    wm.line(37, 16, 49, 12, hex_rgba("f59573"))
    wm.line(37, 17, 49, 15, hex_rgba("fff2d6"))
    wm.circle(32, 16, 3, hex_rgba("4f5b66"))
    wm.p(31, 15, hex_rgba("d6e4f0"))
    wm.sel_out(dark_factor=0.42, alpha_thr=200)
    wm.save("windmill_base.png")

    # =========================================================================
    # 8. TRACTOR RURAL SURCO 65 (64x48)
    # =========================================================================
    tc = Canvas(64, 48)
    tc.poly([(13, 35), (36, 45), (55, 34), (32, 24)], (18, 28, 40, 66))
    # Capot y carrocería verde rural con franja dorada
    tc.poly([(16, 28), (36, 37), (36, 22), (16, 13)], hex_rgba("2e853c"))
    tc.poly([(36, 37), (51, 29), (51, 18), (36, 22)], hex_rgba("1e5e29"))
    tc.poly([(22, 16), (36, 22), (49, 18), (35, 12)], hex_rgba("4dbf5c"))
    tc.line(17, 22, 35, 30, hex_rgba("ffd24c"))
    tc.line(36, 30, 50, 23, hex_rgba("d99b26"))
    # Parrilla delantera y faritos
    tc.poly([(46, 27), (50, 25), (50, 20), (46, 22)], hex_rgba("2a3036"))
    tc.p(49, 21, hex_rgba("fff5b8"))
    tc.p(46, 23, hex_rgba("fff5b8"))
    # Cabina vidriada con techo amarillo y reflejo
    tc.rect(19, 7, 14, 11, hex_rgba("232a30"))
    tc.rect(20, 9, 11, 7, hex_rgba("70c7e6"))
    tc.line(21, 10, 26, 14, hex_rgba("d9f8ff"))
    tc.rect(18, 5, 16, 3, hex_rgba("f6b94b"))
    tc.line(19, 5, 32, 5, hex_rgba("fff099"))
    # Caño de escape
    tc.rect(42, 7, 2, 11, hex_rgba("3d454d"))
    tc.p(43, 6, hex_rgba("d9e3eb"))
    # Ruedas grandes con tacos y llanta amarilla
    for cx, cy, r_out, r_in in [(23, 33, 8, 4), (44, 31, 5, 2)]:
        tc.circle(cx, cy, r_out, hex_rgba("1f2226"))
        tc.circle(cx - 1, cy - 1, r_out - 2, hex_rgba("363b42"))
        tc.circle(cx, cy, r_in, hex_rgba("f6b94b"))
        tc.circle(cx, cy, max(1, r_in - 2), hex_rgba("b87b1e"))
        tc.p(cx - 1, cy - 1, hex_rgba("fff2a6"))
    tc.sel_out(dark_factor=0.40, alpha_thr=200)
    tc.save("tractor.png")

    # =========================================================================
    # 9. COMPOSTERA (48x40), COLMENAR (48x40) Y CARTEL (48x44)
    # =========================================================================
    cp = Canvas(48, 40)
    cp.poly([(9, 30), (24, 38), (39, 30), (24, 22)], (18, 28, 40, 58))
    draw_wood_planks_iso(
        cp,
        [(11, 28), (24, 35), (24, 20), (11, 13)],
        hex_rgba("bd8854"),
        hex_rgba("9c6a3d"),
        hex_rgba("7a4e2a"),
        hex_rgba("4a2d16"),
        plank_w=4,
        seed=71,
        vertical=False,
    )
    draw_wood_planks_iso(
        cp,
        [(24, 35), (37, 28), (37, 13), (24, 20)],
        hex_rgba("8c5d36"),
        hex_rgba("6e4626"),
        hex_rgba("54331a"),
        hex_rgba("361f0e"),
        plank_w=4,
        seed=73,
        vertical=False,
    )
    cp.poly([(13, 14), (24, 20), (35, 14), (24, 8)], hex_rgba("3d2616"))
    cp.leaf_cluster(
        24,
        13,
        7.5,
        4.0,
        (hex_rgba("245422"), hex_rgba("3e872f"), hex_rgba("68bd44"), hex_rgba("9ee362"), hex_rgba("d4f78d")),
        seed=79,
    )
    cp.sel_out(dark_factor=0.44, alpha_thr=200)
    cp.save("composter.png")

    ap = Canvas(48, 40)
    ap.poly([(7, 30), (24, 38), (41, 30), (24, 22)], (18, 28, 40, 56))
    for ox, oy in [(10, 13), (25, 15)]:
        # Patitas
        ap.rect(ox + 1, oy + 16, 2, 4, hex_rgba("5c391c"))
        ap.rect(ox + 9, oy + 16, 2, 4, hex_rgba("422712"))
        # Cuerpo blanco crema con alzas apiladas
        ap.rect(ox, oy + 4, 12, 12, hex_rgba("faf2df"))
        ap.rect(ox + 7, oy + 4, 5, 12, hex_rgba("dbccb0"))
        ap.line(ox, oy + 8, ox + 11, oy + 8, hex_rgba("b5a282"))
        ap.line(ox, oy + 12, ox + 11, oy + 12, hex_rgba("b5a282"))
        ap.rect(ox + 3, oy + 13, 5, 2, hex_rgba("261d16"))
        # Techo terracota inclinado
        ap.rect(ox - 1, oy + 1, 14, 4, hex_rgba("cc5631"))
        ap.line(ox, oy + 1, ox + 11, oy + 1, hex_rgba("f59573"))
        ap.line(ox, oy + 4, ox + 11, oy + 4, hex_rgba("8a3319"))
    # Dos abejitas doradas volando
    for bx, by in [(16, 9), (34, 11)]:
        ap.p(bx, by, hex_rgba("ffd24c"))
        ap.p(bx + 1, by, hex_rgba("2b2016"))
        ap.p(bx, by - 1, hex_rgba("ffffff"))
    ap.sel_out(dark_factor=0.44, alpha_thr=200)
    ap.save("apiary.png")

    sg = Canvas(48, 44)
    sg.ellipse(24, 37, 13, 5, (18, 28, 40, 54))
    # Postes con luz y sombra
    for px in (12, 32):
        sg.rect(px, 18, 4, 19, hex_rgba("6e4422"))
        sg.line(px, 18, px, 36, hex_rgba("a67142"))
        sg.line(px + 3, 18, px + 3, 36, hex_rgba("452913"))
    # Marco y pizarra crema con letras sugeridas y clavos
    sg.rect(8, 10, 32, 15, hex_rgba("784b26"))
    sg.rect(9, 11, 30, 13, hex_rgba("b07643"))
    sg.rect(10, 12, 28, 11, hex_rgba("fff6e0"))
    sg.line(10, 12, 37, 12, hex_rgba("e3cfa6"))
    sg.line(13, 15, 34, 15, hex_rgba("5e3a1e"))
    sg.line(15, 18, 32, 18, hex_rgba("8c5d36"))
    sg.line(18, 20, 29, 20, hex_rgba("a6784e"))
    # Techito de tejas terracota
    sg.poly([(6, 11), (42, 11), (38, 6), (10, 6)], hex_rgba("cc4c2e"))
    sg.line(10, 6, 38, 6, hex_rgba("f59573"))
    for tx in range(10, 39, 4):
        sg.line(tx, 7, tx - 1, 10, hex_rgba("8f2d18"))
    sg.sel_out(dark_factor=0.42, alpha_thr=200)
    sg.save("sign_post.png")

    # =========================================================================
    # 10. DULCERÍA ARTESANAL DEL VALLE EN 2 FRAMES ANIMADOS (128x96 · v3.1.0)
    # =========================================================================
    for fname_jm, fase_jm in [("jam_house.png", 0), ("jam_house_2.png", 1)]:
        jm = Canvas(128, 96)
        # Sombra y plataforma empedrada
        jm.ellipse(65, 72, 46, 20, (18, 28, 40, 62))
        jm.dither_poly([(64, 42), (112, 66), (64, 90), (16, 66)], hex_rgba("b8ab96"), hex_rgba("a39580"), 0.28)
        jm.poly_outline([(64, 42), (112, 66), (64, 90), (16, 66)], hex_rgba("706556"))

        # Paredes crema cálido con zócalo de piedra patagónica
        jm.dither_poly([(32, 62), (64, 78), (64, 48), (32, 32)], hex_rgba("faf0dc"), hex_rgba("ebd8b7"), 0.25)
        jm.dither_poly([(64, 78), (96, 62), (96, 32), (64, 48)], hex_rgba("dec8a4"), hex_rgba("ccb38b"), 0.28)
        draw_stone_wall_iso(
            jm,
            [(32, 62), (64, 78), (64, 71), (32, 55)],
            (hex_rgba("5c5349"), hex_rgba("827769"), hex_rgba("a89c8c"), hex_rgba("cfc5b6")),
            seed=83,
        )
        draw_stone_wall_iso(
            jm,
            [(64, 78), (96, 62), (96, 55), (64, 71)],
            (hex_rgba("453e37"), hex_rgba("696055"), hex_rgba("877c6e"), hex_rgba("a39889")),
            seed=89,
        )
        # Sombra bajo alero
        jm.poly([(32, 38), (64, 54), (64, 48), (32, 32)], (52, 30, 28, 84))
        jm.poly([(64, 54), (96, 38), (96, 32), (64, 48)], (40, 24, 24, 94))

        # Ventana vitrina izquierda con frasquitos dorados de dulce de anco y mermelada
        jm.poly([(39, 55), (57, 64), (57, 49), (39, 40)], hex_rgba("4a2c16"))
        jm.poly([(41, 54), (55, 61), (55, 51), (41, 44)], hex_rgba("2b3c4a"))
        # Frasquitos iluminados en el estante
        for fx, fy, fcol in [(43, 52, "f59e24"), (48, 55, "e64533"), (52, 57, "ffd24c")]:
            jm.rect(fx, fy, 3, 4, hex_rgba(fcol))
            jm.p(fx, fy, hex_rgba("fff5b8"))
            jm.rect(fx, fy - 1, 3, 1, hex_rgba("d94534"))
        # Toldo rayado artesanal crema y rojo criollo sobre la vitrina
        for k in range(5):
            tx = 38 + k * 4
            ty = 40 + k * 2
            col_t = hex_rgba("d94832") if k % 2 == 0 else hex_rgba("fff4db")
            jm.poly([(tx, ty), (tx + 4, ty + 2), (tx + 2, ty + 6), (tx - 2, ty + 4)], col_t)

        # Puerta lateral derecha con vidrio cálido y cartelito de frasco
        jm.poly([(74, 72), (86, 66), (86, 48), (74, 54)], hex_rgba("4a2c16"))
        jm.poly([(76, 71), (84, 67), (84, 50), (76, 54)], hex_rgba("8f4a24"))
        jm.poly([(77, 59), (83, 56), (83, 52), (77, 55)], hex_rgba("ffe085" if fase_jm == 1 else "f2c259"))
        jm.p(82, 63, hex_rgba("ffd24c"))

        # Techo de tejas terracota esculpidas + chimenea de cobre con vapor aromático animado
        _draw_terracotta_roof(jm, (64, 15), (100, 33), (64, 51), (28, 33), rows=8)
        jm.rect(72, 13, 7, 13, hex_rgba("b86b3a"))
        jm.line(73, 13, 73, 25, hex_rgba("f0a56c"))
        jm.rect(71, 11, 9, 2, hex_rgba("693a1d"))
        # Volutas aromáticas dulces (suben alternadas entre frames)
        if fase_jm == 0:
            jm.circle(75, 8, 3, (255, 242, 212, 160))
            jm.circle(79, 4, 2, (255, 250, 232, 120))
        else:
            jm.circle(76, 6, 3, (255, 244, 218, 170))
            jm.circle(81, 3, 2, (255, 252, 238, 125))
            jm.circle(74, 10, 2, (255, 236, 198, 135))

        jm.sel_out(dark_factor=0.42, alpha_thr=200)
        jm.save(fname_jm)

    # =========================================================================
    # 11. BODEGA Y SECADERO REGIONAL EN 2 FRAMES ANIMADOS (128x96 · v3.2.0)
    # =========================================================================
    for fname_wn, fase_wn in [("winery_house.png", 0), ("winery_house_2.png", 1)]:
        wn = Canvas(128, 96)
        # Sombra y patio de piedra laja cuyana
        wn.ellipse(65, 73, 47, 20, (18, 28, 40, 64))
        wn.dither_poly([(64, 42), (114, 67), (64, 91), (14, 67)], hex_rgba("b5a48e"), hex_rgba("9c8b76"), 0.30)
        wn.poly_outline([(64, 42), (114, 67), (64, 91), (14, 67)], hex_rgba("665a4c"))

        # Paredes de adobe ocre rosado (identidad cuyana) con zócalo de piedra
        wn.dither_poly([(30, 62), (64, 79), (64, 48), (30, 31)], hex_rgba("edd5b4"), hex_rgba("deb98e"), 0.28)
        wn.dither_poly([(64, 79), (98, 62), (98, 31), (64, 48)], hex_rgba("cfa87e"), hex_rgba("bd936a"), 0.30)
        draw_stone_wall_iso(
            wn,
            [(30, 62), (64, 79), (64, 71), (30, 54)],
            (hex_rgba("5c5047"), hex_rgba("827366"), hex_rgba("a69686"), hex_rgba("c9baa8")),
            seed=97,
        )
        draw_stone_wall_iso(
            wn,
            [(64, 79), (98, 62), (98, 54), (64, 71)],
            (hex_rgba("453c35"), hex_rgba("695c52"), hex_rgba("85766a"), hex_rgba("a19284")),
            seed=101,
        )
        # Sombra bajo alero
        wn.poly([(30, 37), (64, 54), (64, 48), (30, 31)], (54, 28, 30, 88))
        wn.poly([(64, 54), (98, 37), (98, 31), (64, 48)], (42, 22, 26, 98))

        # Portón arqueado de roble con herrajes en la pared izquierda
        wn.poly([(41, 66), (55, 73), (55, 53), (41, 46)], hex_rgba("3b2212"))
        wn.poly([(43, 66), (53, 71), (53, 54), (43, 49)], hex_rgba("784422"))
        wn.line(48, 51, 48, 69, hex_rgba("472714"))
        wn.line(43, 57, 53, 62, hex_rgba("2c2f36"))
        wn.line(43, 63, 53, 68, hex_rgba("2c2f36"))

        # Ventanita alta con luz cálida + farolito colgante
        wn.poly([(74, 57), (86, 51), (86, 43), (74, 49)], hex_rgba("422614"))
        wn.poly([(76, 55), (84, 51), (84, 45), (76, 49)], hex_rgba("ffdf7d" if fase_wn == 1 else "ebbd52"))
        wn.rect(60, 52, 3, 4, hex_rgba("ffe894" if fase_wn == 0 else "ffd052"))

        # Dos toneles de roble afuera (lado derecho) con aros de hierro
        for bx, by in [(74, 69), (86, 63)]:
            wn.ellipse(bx, by + 4, 5, 2, (18, 28, 40, 72))
            wn.rect(bx - 4, by - 6, 9, 10, hex_rgba("8f5329"))
            wn.rect(bx - 3, by - 6, 3, 10, hex_rgba("ba7440"))
            wn.rect(bx + 2, by - 6, 3, 10, hex_rgba("5e3418"))
            wn.line(bx - 4, by - 3, bx + 4, by - 3, hex_rgba("2e323b"))
            wn.line(bx - 4, by + 1, bx + 4, by + 1, hex_rgba("2e323b"))
            wn.ellipse(bx, by - 6, 4, 2, hex_rgba("cf8e57"))

        # Techo de tejas coloniales + parra de uvas Malbec colgando del alero
        _draw_terracotta_roof(wn, (64, 14), (102, 33), (64, 52), (26, 33), rows=8)
        # Parra verde con racimos borgoña Malbec sobre la esquina delantera
        pal_parra_b = (
            hex_rgba("1d4a22"),
            hex_rgba("31752c"),
            hex_rgba("52a638"),
            hex_rgba("82d44e"),
            hex_rgba("c2f279"),
        )
        wn.leaf_cluster(35, 39, 6.0, 4.5, pal_parra_b, seed=111, density=1.2)
        wn.leaf_cluster(46, 45, 5.5, 4.2, pal_parra_b, seed=113, density=1.2)
        for ux, uy in [(34, 44), (38, 46), (45, 49), (49, 51)]:
            dy_u = 1 if fase_wn == 1 and ux % 2 == 0 else 0
            wn.circle(ux, uy + dy_u, 2, hex_rgba("5e1a4a"))
            wn.p(ux - 1, uy - 1 + dy_u, hex_rgba("b54c8f"))

        # Chimenea del secadero de yerba con humo suave animado
        wn.rect(74, 12, 7, 13, hex_rgba("9c4a30"))
        wn.line(75, 12, 75, 24, hex_rgba("d97a54"))
        wn.rect(73, 10, 9, 2, hex_rgba("5e2b1b"))
        if fase_wn == 0:
            wn.circle(78, 7, 3, (238, 244, 232, 150))
            wn.circle(82, 4, 2, (245, 250, 240, 110))
        else:
            wn.circle(77, 5, 3, (238, 244, 232, 160))
            wn.circle(83, 2, 2, (245, 250, 240, 115))
            wn.circle(76, 9, 2, (226, 236, 220, 125))

        wn.sel_out(dark_factor=0.42, alpha_thr=200)
        wn.save(fname_wn)

    # =========================================================================
    # 12. DECORACIONES CRIOLLAS DE PLAZA (v3.3.0 · 4 sprites 1x1)
    # =========================================================================
    # 12a. Farol de hierro forjado (decor_lamp.png · 48x56)
    lp = Canvas(48, 56)
    lp.ellipse(24, 47, 10, 4, (18, 28, 40, 62))
    # Pedestal y poste de hierro forjado
    lp.poly([(19, 46), (29, 46), (27, 41), (21, 41)], hex_rgba("2c323d"))
    lp.line(21, 42, 26, 42, hex_rgba("5c6678"))
    lp.rect(22, 16, 4, 26, hex_rgba("252a33"))
    lp.line(23, 16, 23, 41, hex_rgba("505969"))
    lp.rect(20, 29, 8, 2, hex_rgba("3b4352"))
    # Cabeza del farol con cristal ámbar brillante y capuchón
    lp.rect(19, 8, 10, 9, hex_rgba("2b303a"))
    lp.rect(20, 9, 8, 7, hex_rgba("ffd257"))
    lp.rect(21, 10, 4, 5, hex_rgba("fff5b8"))
    lp.poly([(17, 9), (31, 9), (24, 3)], hex_rgba("252a33"))
    lp.line(19, 8, 24, 4, hex_rgba("5c6678"))
    lp.p(24, 2, hex_rgba("f6b94b"))
    lp.sel_out(dark_factor=0.40, alpha_thr=200)
    lp.save("decor_lamp.png")

    # 12b. Banco de plaza criollo (decor_bench.png · 48x48)
    bn = Canvas(48, 48)
    bn.ellipse(24, 38, 15, 6, (18, 28, 40, 58))
    # Patas de hierro forjado
    for px, py in [(12, 33), (20, 37), (28, 28), (36, 32)]:
        bn.rect(px, py - 5, 2, 7, hex_rgba("262b33"))
    # Respaldo inclinado de listones de madera
    bn.poly([(11, 24), (29, 15), (30, 21), (12, 30)], hex_rgba("a86834"))
    bn.line(12, 24, 29, 15, hex_rgba("de9e62"))
    bn.line(12, 27, 29, 18, hex_rgba("6e3e1c"))
    # Asiento de listones cálidos
    bn.poly([(12, 31), (30, 22), (37, 26), (19, 35)], hex_rgba("c48045"))
    bn.line(14, 32, 32, 23, hex_rgba("ebb275"))
    bn.line(17, 34, 35, 25, hex_rgba("784620"))
    bn.sel_out(dark_factor=0.40, alpha_thr=200)
    bn.save("decor_bench.png")

    # 12c. Pérgola rústica con parra de uvas (decor_pergola.png · 64x64)
    pg = Canvas(64, 64)
    pg.ellipse(32, 53, 21, 9, (18, 28, 40, 58))
    # 4 postes de madera torneada
    for px, py in [(16, 48), (32, 56), (48, 48), (32, 40)]:
        pg.rect(px - 2, py - 27, 4, 27, hex_rgba("6e4120"))
        pg.line(px - 1, py - 27, px - 1, py - 1, hex_rgba("a86b3a"))
    # Emparrillado superior isométrico
    pg.poly([(32, 11), (53, 22), (32, 33), (11, 22)], hex_rgba("824d26"))
    for k in range(1, 4):
        t_k = k / 4.0
        x1, y1 = int(32 - 21 * t_k), int(11 + 11 * t_k)
        x2, y2 = int(53 - 21 * t_k), int(22 + 11 * t_k)
        pg.line(x1, y1, x2, y2, hex_rgba("b57943"))
    # Follaje de parra orgánica + racimos Malbec
    pal_pg = (
        hex_rgba("1c4720"),
        hex_rgba("30732a"),
        hex_rgba("52a638"),
        hex_rgba("82d44e"),
        hex_rgba("c2f279"),
    )
    for idx_p, (lx, ly) in enumerate([(23, 19), (33, 15), (43, 20), (32, 24), (20, 24)]):
        pg.leaf_cluster(lx, ly, 7.0, 4.8, pal_pg, seed=130 + idx_p, density=1.25)
    for ux, uy in [(22, 27), (33, 30), (42, 26)]:
        pg.circle(ux, uy, 2, hex_rgba("5e1a4a"))
        pg.p(ux - 1, uy - 1, hex_rgba("b85296"))
    pg.sel_out(dark_factor=0.40, alpha_thr=200)
    pg.save("decor_pergola.png")

    # 12d. Fuente de piedra patagónica con agua (decor_fountain.png · 56x56)
    ft = Canvas(56, 56)
    ft.ellipse(28, 43, 20, 9, (18, 28, 40, 62))
    # Borde exterior de piedra esculpida
    ft.ellipse(28, 39, 19, 9, hex_rgba("6e665c"))
    ft.ellipse(28, 36, 19, 9, hex_rgba("9e9487"))
    ft.ellipse(28, 35, 18, 8, hex_rgba("cfc6b8"))
    # Espejo de agua turquesa
    ft.ellipse(28, 36, 14, 6, hex_rgba("1d94b8"))
    ft.ellipse(27, 35, 11, 4, hex_rgba("4cd4ed"))
    ft.ellipse(28, 36, 7, 2, hex_rgba("a8f4ff"))
    # Pedestal central y taza superior con chorrito de agua
    ft.rect(25, 22, 6, 14, hex_rgba("8c8275"))
    ft.line(26, 22, 26, 35, hex_rgba("cfc6b8"))
    ft.ellipse(28, 22, 8, 4, hex_rgba("a89e90"))
    ft.ellipse(28, 21, 6, 2, hex_rgba("4cd4ed"))
    # Chorrito arqueado de agua cristalina
    ft.line(28, 12, 28, 21, hex_rgba("e6fbff"))
    ft.line(28, 13, 23, 20, hex_rgba("7ee8fa"))
    ft.line(28, 13, 33, 20, hex_rgba("7ee8fa"))
    ft.circle(28, 12, 2, hex_rgba("ffffff"))
    ft.sel_out(dark_factor=0.40, alpha_thr=200)
    ft.save("decor_fountain.png")

    # 12e. Sauce llorón ribereño con mesita de mate (decor_willow.png · 64x72 · v3.4.0)
    wl = Canvas(64, 72)
    wl.ellipse(32, 61, 22, 9, (18, 28, 40, 60))
    # Tronco nudoso de sauce
    wl.poly([(28, 59), (36, 59), (35, 34), (29, 34)], hex_rgba("5e3d24"))
    wl.line(30, 35, 30, 58, hex_rgba("8f633e"))
    wl.line(35, 35, 35, 58, hex_rgba("3d2616"))
    # Mesita chiquita con termo y mate al pie del sauce
    wl.rect(40, 53, 8, 5, hex_rgba("8a552b"))
    wl.rect(39, 52, 10, 2, hex_rgba("c98b52"))
    wl.rect(42, 48, 2, 4, hex_rgba("2e7a8c"))  # termo
    wl.rect(45, 50, 2, 2, hex_rgba("6e3e1c"))  # mate
    # Copa frondosa verde sauce con ramas caídas (llorón)
    pal_wl = (
        hex_rgba("244f28"),
        hex_rgba("3b7a38"),
        hex_rgba("62ab48"),
        hex_rgba("93d65e"),
        hex_rgba("ccf28a"),
    )
    for idx_w, (wx, wy, rx, ry) in enumerate([
        (32, 22, 16, 11), (20, 29, 11, 10), (44, 29, 11, 10), (32, 14, 12, 8)
    ]):
        wl.leaf_cluster(wx, wy, rx, ry, pal_wl, seed=150 + idx_w, density=1.2)
    # Ramitas colgantes finas del sauce llorón
    for rx_c, h_c in [(14, 18), (19, 22), (25, 20), (39, 20), (45, 21), (50, 16)]:
        wl.line(rx_c, 30, rx_c, 30 + h_c, hex_rgba("4f9440"))
        wl.line(rx_c + 1, 31, rx_c + 1, 29 + h_c, hex_rgba("88cc58"))
    wl.sel_out(dark_factor=0.40, alpha_thr=200)
    wl.save("decor_willow.png")

    # 12f. Cantero de flores del Alto Valle (decor_flowerbox.png · 48x44 · v3.4.0)
    fb = Canvas(48, 44)
    fb.ellipse(24, 34, 17, 7, (18, 28, 40, 56))
    # Cajón isométrico de madera con tierra rica
    fb.poly([(10, 27), (24, 35), (24, 28), (10, 20)], hex_rgba("a86b38"))
    fb.poly([(24, 35), (38, 27), (38, 20), (24, 28)], hex_rgba("7d4b23"))
    fb.poly([(24, 14), (38, 20), (24, 28), (10, 20)], hex_rgba("4f331d"))
    fb.line(10, 20, 24, 28, hex_rgba("de9e62"))
    fb.line(24, 28, 38, 20, hex_rgba("bf8048"))
    # Follaje y flores (malvones rojos, lavandas violetas y margaritas crema)
    pal_fl = (hex_rgba("1e4f24"), hex_rgba("347d32"), hex_rgba("5ab346"), hex_rgba("8cd962"), hex_rgba("c9f58c"))
    fb.leaf_cluster(20, 19, 7.0, 4.5, pal_fl, seed=171, density=1.2)
    fb.leaf_cluster(28, 19, 7.0, 4.5, pal_fl, seed=173, density=1.2)
    for fx, fy, col_f in [
        (16, 17, "e64538"), (21, 14, "9e5cd6"), (25, 19, "fff5c2"),
        (29, 15, "e64538"), (33, 18, "b073e6"), (23, 22, "ffd24c"),
    ]:
        fb.circle(fx, fy, 2, hex_rgba(col_f))
        fb.p(fx, fy, hex_rgba("ffffff"))
    fb.sel_out(dark_factor=0.40, alpha_thr=200)
    fb.save("decor_flowerbox.png")
