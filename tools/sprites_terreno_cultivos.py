"""Sprites artesanales de terrenos, agua, compuerta y cultivos (v2.9.0)."""
from __future__ import annotations

from pixel_engine import Canvas, draw_stone_wall_iso, en_rombo, hash2, hex_rgba


def _pasto_hue_shift(paleta: tuple[str, str, str, str, str], semilla: int, con_flores: bool = False) -> Canvas:
    """Prado sereno de bajo ruido (estándar comercial indie) con claros suaves y mechoncitos artesanales."""
    c = Canvas(64, 32)
    cols = [hex_rgba(h) for h in paleta]
    for y in range(32):
        for x in range(64):
            if en_rombo(x, y):
                gx, gy = (x + semilla * 3) // 3, (y + semilla * 2) // 2
                n = ((gx * 19 + gy * 37 + semilla * 11) ^ (gx * 7 - gy * 13)) % 16
                if n < 3:
                    c.p(x, y, cols[1])
                elif n < 13:
                    c.p(x, y, cols[2])
                else:
                    c.p(x, y, cols[3])
    # 3 mechoncitos delicados de pasto con sombrita y punta cálida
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
        fl_cols = [hex_rgba("fff9e6"), hex_rgba("ffe066"), hex_rgba("c9a3f5")]
        fx, fy = 26 + (semilla * 7) % 14, 13 + (semilla * 5) % 7
        c.p(fx, fy + 1, cols[0])
        c.p(fx, fy, fl_cols[semilla % 3])
        c.p(fx + 2, fy + 1, fl_cols[(semilla + 1) % 3])
        c.p(fx - 2, fy + 2, fl_cols[0])
    return c


def gen_terrenos() -> None:
    pal_prim = ("4d8230", "6ca63d", "7ab344", "88bf4d", "a8d962")
    _pasto_hue_shift(pal_prim, 1, False).save("terrain_grass.png")
    _pasto_hue_shift(pal_prim, 2, True).save("terrain_grass_v2.png")
    _pasto_hue_shift(pal_prim, 3, False).save("terrain_grass_v3.png")

    for est, pal in {
        "verano": ("3f7524", "5c962f", "6ca837", "7cb842", "9ed457"),
        "otono": ("736924", "948630", "a69638", "baa642", "d9c159"),
        "invierno": ("475c4f", "62786a", "718a7b", "839c8d", "a5bdb0"),
    }.items():
        _pasto_hue_shift(pal, 5, False).save(f"terrain_grass_{est}.png")

    # Tierra labrada rica en relieve (seca y húmeda) con terrones orgánicos, humedad brillante y borde acolchado
    for fname, borde, sombra, base, cresta, brillo, humeda in [
        ("terrain_soil.png", "452a16", "633d22", "8a5836", "a87047", "c48d60", False),
        ("terrain_soil_wet.png", "26150a", "3b2111", "54321c", "6c4327", "855939", True),
    ]:
        s = Canvas(64, 32)
        cb, cs, cba, cc, cbr = hex_rgba(borde), hex_rgba(sombra), hex_rgba(base), hex_rgba(cresta), hex_rgba(brillo)
        br_agua = hex_rgba("5cc9e6", 150)
        for y in range(32):
            for x in range(64):
                if en_rombo(x, y, 32, 16, 30.5, 15.0):
                    d = abs(x - 32) / 30.5 + abs(y - 16) / 15.0
                    h = hash2(x, y, 13) % 7
                    if d > 0.89:
                        s.p(x, y, cb if h != 0 else cs)
                    else:
                        banda = (x // 2 + y) % 6
                        if banda == 0:
                            s.p(x, y, br_agua if (humeda and (x * 3 + y * 7) % 19 == 0) else cs)
                        elif banda == 1:
                            s.p(x, y, cb if h > 1 else cs)
                        elif banda in (2, 3):
                            s.p(x, y, cba if h != 0 else cs)
                        elif banda == 4:
                            s.p(x, y, cc)
                        else:
                            s.p(x, y, cbr if h < 3 else cc)
        s.save(fname)

    # Acequia turquesa animada en 2 frames (terrain_water.png y terrain_water_2.png · 64x32)
    or_os, or_cl = hex_rgba("574c3f"), hex_rgba("877968")
    piedra1, piedra2 = hex_rgba("bab09f"), hex_rgba("ded6c5")
    ag_prof, ag_med, ag_luz = hex_rgba("127394"), hex_rgba("20b0d4"), hex_rgba("59dcf2")
    esp = hex_rgba("d4f9ff")
    for fname_w, fase_w in [("terrain_water.png", 0), ("terrain_water_2.png", 2), ("terrain_water_3.png", 4), ("terrain_water_4.png", 6)]:
        w = Canvas(64, 32)
        for y in range(32):
            for x in range(64):
                if en_rombo(x, y):
                    u = abs((x - 32) / 32.0 + (y - 16) / 16.0)
                    if u < 0.54:
                        if u > 0.44:
                            w.p(x, y, ag_prof)
                        elif ((x + y * 2 + fase_w) % 9) < 2:
                            w.p(x, y, ag_luz)
                        else:
                            w.p(x, y, ag_med)
                    elif u < 0.77:
                        gx, gy = x // 2, y // 2
                        h = hash2(gx, gy, 29) % 9
                        if u > 0.68 and h in (2, 7):
                            w.p(x, y, hex_rgba("6ca63d"))
                        elif (x % 2 == 0 and y % 2 == 0) and h < 4:
                            w.p(x, y, piedra2)
                        elif h < 5:
                            w.p(x, y, piedra1)
                        elif h < 7:
                            w.p(x, y, or_cl)
                        else:
                            w.p(x, y, or_os)
                    else:
                        w.p(x, y, hex_rgba("6ca63d") if ((x // 2 + y) % 3 == 0) else hex_rgba("7ab344"))
        if fase_w == 0:
            w.line(39, 12, 27, 18, esp)
            w.line(35, 16, 25, 21, esp)
            w.p(33, 14, hex_rgba("ffffff"))
            w.p(28, 19, hex_rgba("ffffff"))
        else:
            w.line(36, 13, 24, 19, esp)
            w.line(40, 14, 30, 19, esp)
            w.p(37, 13, hex_rgba("ffffff"))
            w.p(26, 20, hex_rgba("ffffff"))
        w.save(fname_w)

    # Puente de madera con tablones veteados y postes torneados (64x32)
    b = Canvas(64, 32)
    m_luz, m_med, m_os, m_lin = hex_rgba("e0ad70"), hex_rgba("b57b43"), hex_rgba("784b24"), hex_rgba("3d2410")
    b.poly([(14, 15), (40, 28), (50, 23), (24, 10)], (8, 36, 52, 115))
    b.poly([(15, 11), (41, 24), (49, 20), (23, 7)], m_med)
    for i in range(7):
        tx = 17 + i * 4
        ty = 11 + i * 2
        b.line(tx, ty, tx + 8, ty - 4, m_lin)
        b.line(tx + 1, ty, tx + 9, ty - 4, m_luz if i % 2 == 0 else m_med)
    b.line(15, 11, 41, 24, m_lin)
    b.line(23, 7, 49, 20, m_lin)
    b.line(15, 12, 41, 25, m_os)
    # Barandas laterales sutiles + postes con remate brillante
    b.line(18, 6, 41, 17, m_luz)
    b.line(26, 2, 49, 13, m_os)
    for px, py in [(17, 10), (40, 21), (25, 6), (48, 17)]:
        b.rect(px, py - 6, 3, 7, m_os)
        b.rect(px, py - 6, 1, 6, m_luz)
        b.p(px + 1, py - 7, hex_rgba("f5cf98"))
    b.sel_out(dark_factor=0.42, alpha_thr=200)
    b.save("terrain_bridge.png")

    # Compuerta de la acequia en 2 frames animados (sluice_gate.png y sluice_gate_2.png · 64x48)
    for fname_sg, fase_sg in [("sluice_gate.png", 0), ("sluice_gate_2.png", 1)]:
        sg = Canvas(64, 48)
        for px, py in [(15, 18), (38, 28)]:
            draw_stone_wall_iso(
                sg,
                [(px, py - 8), (px + 10, py - 8), (px + 10, py + 6), (px, py + 6)],
                (hex_rgba("4f4840"), hex_rgba("786f63"), hex_rgba("a39889"), hex_rgba("d1c7b8")),
                seed=px,
            )
            sg.rect(px, py - 9, 10, 2, hex_rgba("ded6c5"))
        sg.line(19, 12, 43, 24, hex_rgba("4a2d15"))
        sg.line(19, 11, 43, 23, hex_rgba("a66e3c"))
        sg.line(19, 10, 43, 22, hex_rgba("dba870"))
        sg.rect(29, 7, 4, 15, hex_rgba("4a5661"))
        sg.line(30, 7, 30, 21, hex_rgba("a6b9c7"))
        sg.rect(25, 5, 12, 3, hex_rgba("784b26"))
        sg.line(26, 5, 35, 5, hex_rgba("e6bc80"))
        sg.poly([(24, 18), (38, 25), (38, 33), (24, 26)], hex_rgba("5e3a1c"))
        for fx in range(25 + fase_sg, 38, 2):
            fy = 26 + (fx - 25) // 2
            largo = 7 if (fx + fase_sg) % 4 == 0 else 5
            sg.line(fx, fy, fx - 2, fy + largo, hex_rgba("cff6ff"))
            sg.p(fx - 2, fy + largo + 1, hex_rgba("ffffff"))
            if fase_sg == 1 and fx % 4 == 1:
                sg.p(fx - 3, fy + largo + 2, hex_rgba("8cecff"))
        sg.sel_out(dark_factor=0.42, alpha_thr=200)
        sg.save(fname_sg)


def gen_cultivos() -> None:
    # =========================================================================
    # TRIGO 3 FASES (64x64, pivote 32,48) — brotes arqueados en V y espigas densas
    # =========================================================================
    # Fase 1: brotes tiernos naturales en V con hojitas curvadas (¡sin palitos repetitivos!)
    w1 = Canvas(64, 64)
    c_s, c_m, c_l, c_h = hex_rgba("2e6622"), hex_rgba("52a634"), hex_rgba("8cd94e"), hex_rgba("cef582")
    for sx in range(-2, 3):
        for sy in range(-2, 3):
            px = 32 + (sx - sy) * 6 + ((hash2(sx, sy, 3) % 3) - 1)
            py = 47 + (sx + sy) * 3 + ((hash2(sx, sy, 5) % 3) - 1)
            if not en_rombo(px, py - 31, 32, 16, 26.5, 13.0):
                continue
            h_ef = 6 + (hash2(sx, sy, 7) % 4)
            # Sombra en la tierra
            w1.ellipse(px, py + 1, 2, 1, (22, 36, 18, 95))
            # Dos hojitas arqueadas en V + brote central
            w1.line(px, py, px - 2, py - h_ef + 1, c_m)
            w1.p(px - 3, py - h_ef + 2, c_l)
            w1.line(px, py, px + 2, py - h_ef + 2, c_s)
            w1.p(px + 3, py - h_ef + 3, c_m)
            w1.line(px, py, px, py - h_ef, c_l)
            w1.p(px, py - h_ef - 1, c_h)
    w1.sel_out(dark_factor=0.46, alpha_thr=210)
    w1.save("crop_wheat_1.png")

    # Fase 2: matas verdes altas con hojas cayendo y espiga joven
    w2 = Canvas(64, 64)
    c2_s, c2_m, c2_l, c2_h = hex_rgba("285e20"), hex_rgba("4ca332"), hex_rgba("82cf48"), hex_rgba("c6f279")
    for sx in range(-3, 4):
        for sy in range(-2, 3):
            px = 32 + (sx - sy) * 5 + ((hash2(sx, sy, 9) % 3) - 1)
            py = 47 + (sx + sy) * 2 + ((hash2(sx, sy, 11) % 3) - 1)
            if not en_rombo(px, py - 31, 32, 16, 27.5, 13.5):
                continue
            h_ef = 13 + (hash2(sx, sy, 13) % 4)
            tilt = -1 if (sx + sy) % 2 == 0 else 1
            w2.line(px, py, px + tilt, py - h_ef, c2_m)
            w2.line(px + 1, py, px + 1, py - h_ef // 2, c2_s)
            w2.line(px, py - 5, px - 3, py - 9, c2_l)
            w2.line(px, py - 6, px + 3, py - 10, c2_s)
            # Espiga tierna
            w2.rect(px + tilt - 1, py - h_ef - 3, 2, 4, c2_l)
            w2.p(px + tilt, py - h_ef - 4, c2_h)
    w2.sel_out(dark_factor=0.45, alpha_thr=210)
    w2.save("crop_wheat_2.png")

    # Fase 3: mar denso de espigas doradas arqueadas con granos y barbas luminosas
    w3 = Canvas(64, 64)
    g_s, g_m, g_l, g_h = hex_rgba("7d4c10"), hex_rgba("c98b20"), hex_rgba("f2c444"), hex_rgba("fff4a8")
    for sx in range(-3, 4):
        for sy in range(-3, 4):
            px = 32 + (sx - sy) * 4 + ((hash2(sx, sy, 17) % 3) - 1)
            py = 47 + (sx + sy) * 2 + ((hash2(sx, sy, 19) % 3) - 1)
            if not en_rombo(px, py - 31, 32, 16, 28.0, 14.0):
                continue
            h_ef = 18 + (hash2(sx, sy, 23) % 5)
            tilt = 1 if (sx * 3 + sy) % 3 != 0 else -1
            w3.line(px, py, px + tilt, py - h_ef + 2, g_s)
            w3.line(px - 1, py - 2, px + tilt - 1, py - h_ef + 2, g_m)
            # Espiga esculpida con granos escalonados
            ex, ey = px + tilt, py - h_ef
            w3.rect(ex - 1, ey - 3, 3, 5, g_l)
            w3.p(ex - 1, ey - 2, g_h)
            w3.p(ex, ey - 4, g_h)
            w3.p(ex + 1, ey, g_m)
            w3.p(ex + tilt, ey - 5, g_h)  # barba dorada
    w3.sel_out(dark_factor=0.45, alpha_thr=210)
    w3.save("crop_wheat_3.png")

    # =========================================================================
    # ARVEJA CON TUTORES DE CAÑA, FLORES Y VAINAS (64x64)
    # =========================================================================
    p = Canvas(64, 64)
    cana, cana_l, cana_s = hex_rgba("8f6338"), hex_rgba("cc9a64"), hex_rgba("5c3d1e")
    v0, v1, v2, v3 = hex_rgba("215720"), hex_rgba("3c8c30"), hex_rgba("68bd44"), hex_rgba("a6e665")
    for sy in (-1, 0, 1):
        x_a, y_a = 32 + (-2 - sy) * 6, 46 + (-2 + sy) * 3 - 11
        x_b, y_b = 32 + (2 - sy) * 6, 46 + (2 + sy) * 3 - 11
        p.line(x_a, y_a, x_b, y_b, cana)
        p.line(x_a, y_a - 1, x_b, y_b - 1, cana_l)
        for sx in range(-2, 3):
            px = 32 + (sx - sy) * 6
            py = 46 + (sx + sy) * 3
            p.line(px, py, px, py - 18, cana_s)
            p.line(px - 1, py, px - 1, py - 17, cana_l)
            p.circle(px, py - 7, 3, v0)
            p.circle(px - 1, py - 9, 3, v1)
            p.circle(px + 1, py - 12, 2, v2)
            p.p(px - 1, py - 11, v3)
            # Vaina verde brillante colgando + florcita blanca
            p.line(px + 2, py - 8, px + 2, py - 5, v3)
            p.p(px, py - 14, hex_rgba("fffaf0"))
            p.p(px + 1, py - 13, hex_rgba("ffe8a3"))
    p.sel_out(dark_factor=0.45, alpha_thr=210)
    p.save("crop_pea.png")

    # =========================================================================
    # GIRASOL CON PÉTALOS RECORTADOS EN ESTRELLA (64x64)
    # =========================================================================
    g = Canvas(64, 64)
    for sx in (-1, 0, 1):
        for sy in (-1, 0, 1):
            px = 32 + (sx - sy) * 8 + ((sx + sy) % 2)
            py = 47 + (sx + sy) * 4
            g.ellipse(px, py + 1, 3, 1, (20, 34, 18, 85))
            g.line(px, py, px, py - 20, hex_rgba("2c6922"))
            g.line(px - 1, py - 1, px - 1, py - 19, hex_rgba("52a838"))
            # Hojas anchas acorazonadas
            g.ellipse(px - 4, py - 8, 3, 2, hex_rgba("3c872c"))
            g.p(px - 5, py - 9, hex_rgba("82d44e"))
            g.ellipse(px + 4, py - 12, 3, 2, hex_rgba("4ca336"))
            g.p(px + 3, py - 13, hex_rgba("96e05c"))
            # Pétalos dorados recortados en 8 puntas (no círculo liso)
            fx, fy = px, py - 21
            for dx, dy in [(-5, 0), (5, 0), (0, -5), (0, 5), (-4, -4), (4, -4), (-4, 4), (4, 4)]:
                g.line(fx, fy, fx + dx, fy + dy, hex_rgba("e69d17"))
            for dx, dy in [(-4, -1), (4, -1), (-1, -4), (1, -4), (-3, -3), (3, -3), (-3, 3), (3, 3)]:
                g.p(fx + dx, fy + dy, hex_rgba("ffe052"))
            g.circle(fx, fy, 3, hex_rgba("472610"))
            g.p(fx - 1, fy - 1, hex_rgba("875228"))
            g.p(fx + 1, fy, hex_rgba("6e3f1d"))
    g.sel_out(dark_factor=0.44, alpha_thr=210)
    g.save("crop_sunflower.png")

    # =========================================================================
    # ZAPALLO ANCO Y CRIOLLO CON GAJOS Y ZARCILOS (64x64)
    # =========================================================================
    z = Canvas(64, 64)
    for sx in (-1, 0, 1):
        for sy in (-1, 0, 1):
            px = 32 + (sx - sy) * 8
            py = 47 + (sx + sy) * 4
            # Hojas anchas lobuladas con nervadura
            z.ellipse(px, py - 1, 7, 3, hex_rgba("22591e"))
            z.ellipse(px - 2, py - 3, 5, 3, hex_rgba("459932"))
            z.ellipse(px + 3, py - 2, 4, 2, hex_rgba("66bd44"))
            z.line(px - 4, py - 3, px, py - 3, hex_rgba("9be060"))
            # Zapallo con gajos marcados, luz cálida y cabito
            z.ellipse(px, py - 5, 5, 4, hex_rgba("b54c12"))
            z.ellipse(px - 1, py - 6, 4, 3, hex_rgba("eb7e24"))
            z.line(px - 2, py - 8, px - 2, py - 2, hex_rgba("c95e18"))
            z.line(px + 2, py - 8, px + 2, py - 2, hex_rgba("9c3e0d"))
            z.circle(px - 2, py - 7, 1, hex_rgba("ffd275"))
            z.rect(px - 1, py - 10, 2, 2, hex_rgba("3a7024"))
            z.p(px, py - 11, hex_rgba("6bc445"))
    z.sel_out(dark_factor=0.44, alpha_thr=210)
    z.save("crop_pumpkin.png")
