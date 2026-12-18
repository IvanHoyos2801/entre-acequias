"""Sprites artesanales de árboles, flora, fauna patagónica, props e íconos HUD (v2.9.0)."""
from __future__ import annotations

from pixel_engine import Canvas, hash2, hex_rgba


def gen_arboles_y_flora() -> None:
    # =========================================================================
    # 1. ÁLAMOS COLUMNARES DEL ALTO VALLE (8 sprites: 32x64 estándar + 32x72 esbelto)
    #    Usan leaf_cluster orgánico (cero bolitas geométricas apiladas) + sel-out
    # =========================================================================
    copa_cols = {
        "primavera": ("1f4f24", "3b802c", "63b83c", "98de52", "daf786"),
        "verano":    ("18421f", "2d6e28", "4d9e34", "78c944", "abe66a"),
        "otono":     ("6b3210", "a85414", "de8c1e", "fac439", "fff08a"),
        "invierno":  ("45362c", "6b5647", "8f7a6a", "b8cad6", "ebf6fc"),
    }
    for est, hexes in copa_cols.items():
        pal5 = tuple(hex_rgba(h) for h in hexes)  # type: ignore[assignment]
        for variante, alto, clusters in [
            ("", 64, [(36, 9.0, 7.2, 0), (28, 9.2, 7.0, 0), (20, 8.2, 6.5, -1), (13, 6.5, 5.5, 0), (7, 4.4, 4.0, 0)]),
            ("_b", 72, [(44, 8.6, 7.2, -1), (36, 9.0, 7.0, 1), (27, 8.2, 6.6, -1), (19, 7.0, 5.8, 1), (12, 5.5, 4.8, 0), (6, 3.8, 3.5, 0)]),
        ]:
            tr = Canvas(32, alto)
            base_y = alto - 6
            tr.ellipse(17, base_y + 1, 10, 4, (16, 28, 38, 62))
            # Tronco con corteza gris-marrón, nudos y raíces
            tr.poly([(13, base_y), (19, base_y), (18, base_y - 22), (14, base_y - 22)], hex_rgba("543824"))
            tr.line(14, base_y - 21, 14, base_y, hex_rgba("8c6345"))
            tr.line(15, base_y - 18, 15, base_y - 2, hex_rgba("734e34"))
            tr.p(12, base_y, hex_rgba("543824"))
            tr.p(20, base_y, hex_rgba("3d2718"))

            if est == "invierno":
                # Ramaje fino ascendente con escarcha cristalina
                ramas = [
                    (8, base_y - 30), (24, base_y - 32), (9, base_y - 40),
                    (23, base_y - 42), (11, base_y - 48), (21, base_y - 49), (16, 6),
                ]
                for bx, by in ramas:
                    tr.line(16, base_y - 18, bx, by, pal5[1])
                    tr.line(15, base_y - 19, bx, by - 1, pal5[2])
                    tr.circle(bx, by, 1, pal5[4])
                    tr.p(bx, by - 1, hex_rgba("ffffff"))
            else:
                for idx, (cy, rx, ry, ox) in enumerate(clusters):
                    tr.leaf_cluster(16 + ox, cy, rx, ry, pal5, seed=101 + idx * 7 + (0 if not variante else 50), density=1.1)
            tr.sel_out(dark_factor=0.40, alpha_thr=200)
            tr.save(f"tree_{est}{variante}.png")

    # =========================================================================
    # 2. MANZANOS / PERALES ESTACIONALES DEL ALTO VALLE (48x56)
    # =========================================================================
    paletas_frutal = {
        "primavera": (("1d4a22", "367d2e", "5eb33e", "94de58", "cef582"), "fff2f5", "ffadc2"),
        "verano":    (("18421f", "2d6e28", "4d9e34", "7bc948", "b5eb6e"), "d92b24", "ff8a73"),
        "otono":     (("612b10", "9e4a18", "d68222", "f5bc42", "ffe680"), "f08c24", "fff099"),
        "invierno":  (("453429", "695142", "8a7262", "b8cad6", "ebf6fc"), "e8f4fc", "ffffff"),
    }
    for est, (hexes, det1, det2) in paletas_frutal.items():
        pal5 = tuple(hex_rgba(h) for h in hexes)  # type: ignore[assignment]
        fr = Canvas(48, 56)
        fr.ellipse(25, 50, 15, 5, (16, 28, 38, 64))
        # Tronco nudoso con horqueta y raíces
        fr.poly([(20, 50), (28, 50), (26, 29), (22, 29)], hex_rgba("573620"))
        fr.line(22, 49, 22, 30, hex_rgba("8f5f3a"))
        fr.line(23, 48, 23, 31, hex_rgba("754b2c"))
        fr.line(24, 33, 14, 24, hex_rgba("573620"))
        fr.line(24, 32, 15, 24, hex_rgba("825533"))
        fr.line(24, 33, 34, 23, hex_rgba("4a2d19"))
        fr.line(24, 30, 24, 19, hex_rgba("4a2d19"))
        if est == "invierno":
            for a, b in [
                ((14, 24), (9, 18)), ((14, 24), (18, 16)),
                ((34, 23), (39, 17)), ((34, 23), (29, 15)),
                ((24, 19), (19, 12)), ((24, 19), (29, 11)),
            ]:
                fr.line(a[0], a[1], b[0], b[1], pal5[1])
                fr.rect(b[0] - 1, b[1] - 1, 3, 2, hex_rgba(det1))
                fr.p(b[0], b[1] - 1, hex_rgba(det2))
        else:
            for idx, (cx, cy, rx, ry) in enumerate([
                (15, 25, 9.5, 8.0), (33, 24, 9.5, 8.0),
                (24, 26, 10.5, 7.5), (19, 18, 9.0, 8.0),
                (29, 18, 9.0, 8.0), (24, 14, 9.5, 7.5),
            ]):
                fr.leaf_cluster(cx, cy, rx, ry, pal5, seed=210 + idx * 11, density=1.2)
            # Flores de manzano (primavera) / Manzanas rojas con brillito (verano) / Hojas doradas (otoño)
            for fx, fy in [(13, 23), (20, 14), (28, 17), (34, 23), (23, 25), (17, 19), (26, 11), (31, 14)]:
                if est == "verano":
                    fr.circle(fx, fy, 2, hex_rgba(det1))
                    fr.p(fx - 1, fy - 1, hex_rgba(det2))
                    fr.p(fx, fy - 2, hex_rgba("367d2e"))
                else:
                    fr.p(fx, fy, hex_rgba(det1))
                    fr.p(fx + 1, fy, hex_rgba(det1))
                    fr.p(fx, fy - 1, hex_rgba(det2))
        fr.sel_out(dark_factor=0.40, alpha_thr=200)
        fr.save(f"apple_tree_{est}.png")

    # =========================================================================
    # 3. FLORA DEL VALLE, ROCAS Y ORILLA DE ACEQUIA
    # =========================================================================
    pal_arb = (hex_rgba("1d4a22"), hex_rgba("34782a"), hex_rgba("5cb03a"), hex_rgba("92db52"), hex_rgba("cef582"))

    # Arbusto tupido (36x32)
    sh = Canvas(36, 32)
    sh.ellipse(19, 26, 13, 5, (16, 30, 38, 64))
    sh.leaf_cluster(12, 20, 7.5, 6.2, pal_arb, seed=301)
    sh.leaf_cluster(24, 20, 7.5, 6.2, pal_arb, seed=307)
    sh.leaf_cluster(18, 16, 8.5, 7.0, pal_arb, seed=313)
    for fx, fy in [(11, 16), (17, 11), (23, 17), (15, 20), (21, 14)]:
        sh.p(fx, fy, hex_rgba("ffe052"))
        sh.p(fx + 1, fy, hex_rgba("fff7c2"))
    sh.sel_out(dark_factor=0.42, alpha_thr=200)
    sh.save("shrub_valley.png")

    # Matita decorativa de lavandas y margaritas (32x24)
    bf = Canvas(32, 24)
    bf.ellipse(16, 18, 10, 4, (20, 48, 20, 70))
    bf.leaf_cluster(16, 15, 8.5, 4.5, pal_arb, seed=321)
    for fx, fy, col in [(11, 11, "b88ce8"), (12, 9, "e2c7ff"), (16, 10, "fffdf2"), (17, 11, "ffd24c"), (21, 12, "fffdf2"), (22, 13, "ffd24c")]:
        bf.p(fx, fy, hex_rgba(col))
        bf.p(fx + 1, fy, hex_rgba(col))
    bf.sel_out(dark_factor=0.44, alpha_thr=200)
    bf.save("bush_flowers.png")

    # Lavanda patagónica orgánica en abanico (28x32 · v4.2.0 rediseñada sin forma cuadrada)
    lv = Canvas(28, 32)
    lv.ellipse(14, 27, 9, 3, (18, 30, 38, 52))
    lv.leaf_cluster(14, 24, 7.5, 4.0, [hex_rgba("264f28"), hex_rgba("356936"), hex_rgba("4f8a4b"), hex_rgba("74ad68"), hex_rgba("96c985")], seed=707)
    espigas = [(-7, 11, -3), (-4, 15, -2), (-1, 17, 0), (2, 16, 1), (5, 13, 3), (7, 10, 4)]
    for ox, h_s, inclin in espigas:
        bx, by = 14 + ox // 2, 24
        tx, ty = 14 + ox + inclin, 24 - h_s
        lv.line(bx, by, tx, ty + 4, hex_rgba("447a42"))
        # Racimo floral en punta arqueada con 3 tonos de lavanda
        for k_f in range(5):
            fx = tx - (inclin * k_f) // 10
            fy = ty + k_f * 2
            col_f = hex_rgba("f0dcff") if k_f == 0 else (hex_rgba("ba87ed") if k_f < 3 else hex_rgba("7d48b8"))
            lv.p(fx, fy, col_f)
            if k_f in (1, 2, 3):
                lv.p(fx + (1 if k_f % 2 == 0 else -1), fy, hex_rgba("9c64d6"))
    lv.sel_out(dark_factor=0.52, alpha_thr=210)
    lv.save("lavender_clump.png")

    # Margaritas blancas (32x24)
    ds = Canvas(32, 24)
    ds.ellipse(16, 18, 11, 4, (18, 32, 28, 50))
    ds.leaf_cluster(16, 16, 9.0, 4.2, pal_arb, seed=331)
    for fx, fy in [(9, 12), (14, 10), (19, 11), (23, 14), (13, 15), (18, 16)]:
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            ds.p(fx + dx, fy + dy, hex_rgba("fffef7"))
        ds.p(fx, fy, hex_rgba("f6b94b"))
    ds.sel_out(dark_factor=0.46, alpha_thr=200)
    ds.save("daisy_patch.png")

    # Roca patagónica facetada con grietas y musgo (32x24)
    rk = Canvas(32, 24)
    rk.ellipse(17, 19, 11, 4, (18, 28, 38, 60))
    rk.poly([(6, 18), (11, 10), (20, 9), (26, 16), (22, 20), (10, 20)], hex_rgba("6e675e"))
    rk.poly([(8, 17), (12, 10), (19, 10), (22, 15), (14, 18)], hex_rgba("9c9488"))
    rk.poly([(11, 11), (18, 10), (19, 13), (12, 14)], hex_rgba("cfcabf"))
    rk.line(15, 13, 18, 18, hex_rgba("575049"))
    rk.circle(10, 17, 2, hex_rgba("45822b"))
    rk.p(10, 16, hex_rgba("8cd450"))
    rk.p(12, 18, hex_rgba("5ca338"))
    rk.sel_out(dark_factor=0.42, alpha_thr=200)
    rk.save("rock_valley.png")

    # Juncos y totoras de acequia (28x28)
    rd = Canvas(28, 28)
    for ox, h in [(-8, 14), (-5, 19), (-2, 16), (1, 20), (4, 15), (7, 18)]:
        tilt = -2 if ox < 0 else 2
        rd.line(14 + ox, 24, 14 + ox + tilt, 24 - h, hex_rgba("286124"))
        rd.line(14 + ox + 1, 24, 14 + ox + tilt + 1, 24 - h + 2, hex_rgba("5cb03c"))
        if abs(ox) in (5, 1, 7):
            rd.rect(14 + ox + tilt - 1, 24 - h + 1, 3, 6, hex_rgba("693a1d"))
            rd.line(14 + ox + tilt - 1, 24 - h + 2, 14 + ox + tilt - 1, 24 - h + 5, hex_rgba("ad6e3e"))
    rd.sel_out(dark_factor=0.45, alpha_thr=200)
    rd.save("reeds_bank.png")

    # =========================================================================
    # 4. PROPS DE CHACRA (leña+hacha, fardos, bebedero)
    # =========================================================================
    # Pila de leña y tocón con hacha (44x32)
    wp = Canvas(44, 32)
    wp.ellipse(23, 26, 17, 5, (18, 28, 38, 62))
    for row in range(3):
        for col in range(4 - row):
            lx = 9 + col * 6 + row * 3
            ly = 23 - row * 4
            wp.rect(lx, ly - 3, 7, 4, hex_rgba("694020"))
            wp.line(lx, ly - 3, lx + 6, ly - 3, hex_rgba("a66e3d"))
            wp.circle(lx + 7, ly - 1, 2, hex_rgba("e6c18c"))
            wp.p(lx + 7, ly - 1, hex_rgba("9c6a38"))
    # Tocón con corteza y hacha brillante clavada
    wp.rect(31, 18, 8, 8, hex_rgba("6e4422"))
    wp.line(32, 19, 32, 25, hex_rgba("9c6a3d"))
    wp.ellipse(35, 18, 4, 2, hex_rgba("f0d4a5"))
    wp.line(35, 17, 41, 8, hex_rgba("9c6838"))
    wp.line(34, 17, 40, 8, hex_rgba("cfa068"))
    wp.poly([(33, 14), (37, 12), (38, 17), (34, 18)], hex_rgba("788996"))
    wp.line(34, 17, 37, 16, hex_rgba("eef7fc"))  # filo brillante
    wp.sel_out(dark_factor=0.42, alpha_thr=200)
    wp.save("woodpile_bench.png")

    # Fardos de alfalfa/heno dorados (44x30)
    hb = Canvas(44, 30)
    hb.ellipse(23, 25, 17, 5, (18, 28, 38, 60))

    def _fardo(fx: int, fy: int) -> None:
        hb.dither_poly([(fx, fy), (fx + 12, fy - 6), (fx + 20, fy - 2), (fx + 8, fy + 4)], hex_rgba("f5cc54"), hex_rgba("deb037"), 0.34)
        hb.dither_poly([(fx, fy), (fx + 8, fy + 4), (fx + 8, fy + 10), (fx, fy + 6)], hex_rgba("c99626"), hex_rgba("ad7c1a"), 0.30)
        hb.dither_poly([(fx + 8, fy + 4), (fx + 20, fy - 2), (fx + 20, fy + 4), (fx + 8, fy + 10)], hex_rgba("9c6c16"), hex_rgba("825710"), 0.30)
        hb.line(fx + 1, fy, fx + 12, fy - 5, hex_rgba("fff099"))
        # Piolas dobles de atado
        for off in (4, 8):
            hb.line(fx + off, fy - off // 2, fx + off + 8, fy + 4 - off // 2, hex_rgba("69421e"))
            hb.line(fx + off + 8, fy + 4 - off // 2, fx + off + 8, fy + 10 - off // 2, hex_rgba("4a2d13"))

    _fardo(6, 17)
    _fardo(18, 19)
    _fardo(12, 11)
    hb.sel_out(dark_factor=0.42, alpha_thr=200)
    hb.save("hay_bales.png")

    # Bebedero rústico con reflejo cristalino (36x24)
    wt = Canvas(36, 24)
    wt.ellipse(19, 19, 13, 4, (18, 28, 38, 56))
    wt.poly([(6, 14), (18, 20), (30, 14), (30, 19), (18, 23), (6, 19)], hex_rgba("634022"))
    wt.poly([(6, 14), (18, 20), (18, 23), (6, 19)], hex_rgba("8f5f38"))
    wt.poly([(6, 14), (18, 8), (30, 14), (18, 20)], hex_rgba("b37d4c"))
    wt.poly([(9, 14), (18, 10), (27, 14), (18, 18)], hex_rgba("1eaed1"))
    wt.line(13, 13, 21, 13, hex_rgba("9ef0ff"))
    wt.p(16, 15, hex_rgba("ffffff"))
    wt.sel_out(dark_factor=0.42, alpha_thr=200)
    wt.save("water_trough.png")


def gen_fauna_patagonica() -> None:
    # =========================================================================
    # 1. TERO DEL CAMINO ANIMADO EN 2 FRAMES (fauna_tero.png + fauna_tero_2.png · 32x32)
    # =========================================================================
    tero_grid_1 = [
        "....KK...........",
        ".....KK..........",
        "......KK.GGG.....",
        ".......GGRGG.....",
        ".......GGGGGPPKK.",
        "......GGGGWW.....",
        ".....KGGGWW......",
        "....KKGGWWW......",
        "...KKKKGWWWW.....",
        "..GGKKKWWWWW.....",
        ".GGGKKWWWWWW.....",
        ".GGGGWWWWWW......",
        "..GGGGWWWW.......",
        "....WWWWW........",
        ".....R..R........",
        ".....R..R........",
        "....R....R.......",
        "....R....R.......",
        "...RR...RR.......",
    ]
    tero_grid_2 = [
        "...KK............",
        "....KK...........",
        ".....KK..GGG.....",
        ".......GGRGG.....",
        ".......GGGGGPPKK.",
        "......GGGGWW.....",
        ".....KGGGWW......",
        "....KKGGWWW......",
        "...KKKKGWWWW.....",
        "..GGKKKWWWWW.....",
        ".GGGKKWWWWWW.....",
        ".GGGGWWWWWW......",
        "..GGGGWWWW.......",
        "....WWWWW........",
        "....R...R........",
        "...R.....R.......",
        "..R......R.......",
        ".RR......R.......",
        "........RR.......",
    ]
    pal_tero = {
        "K": hex_rgba("202429"),
        "G": hex_rgba("9da6ad"),
        "W": hex_rgba("faf7f0"),
        "R": hex_rgba("d94a3d"),
        "P": hex_rgba("f07356"),
    }
    for fname_t, grid_t, oy_t in [("fauna_tero.png", tero_grid_1, 7), ("fauna_tero_2.png", tero_grid_2, 6)]:
        tr = Canvas(32, 32)
        tr.ellipse(16, 26, 7, 3, (16, 28, 38, 56))
        tr.pixel_grid(grid_t, pal_tero, ox=8, oy=oy_t)
        tr.p(17, oy_t + 3, hex_rgba("ff4033"))
        tr.line(10, oy_t + 10, 13, oy_t + 10, hex_rgba("cbd3d9"))
        tr.sel_out(dark_factor=0.42, alpha_thr=200)
        tr.save(fname_t)

    # =========================================================================
    # 2. HORNEROS EN 2 FRAMES (fauna_hornero.png + fauna_hornero_2.png cantando · 36x44)
    # =========================================================================
    hornero_g1 = [
        "..RR..",
        ".RKKP.",
        "RRRR..",
        ".RWW..",
        "..L...",
    ]
    hornero_g2 = [
        "R.RR..",
        "RRKKP.",
        ".RRR..",
        ".RWW..",
        "..L...",
    ]
    pal_h = {
        "R": hex_rgba("bd6631"),
        "K": hex_rgba("241a14"),
        "P": hex_rgba("6e4a32"),
        "W": hex_rgba("e8cfb0"),
        "L": hex_rgba("543824"),
    }
    for fname_h, gh in [("fauna_hornero.png", hornero_g1), ("fauna_hornero_2.png", hornero_g2)]:
        ho = Canvas(36, 44)
        ho.ellipse(18, 38, 8, 3, (16, 28, 38, 56))
        ho.rect(16, 18, 4, 21, hex_rgba("5e3b1f"))
        ho.line(16, 18, 16, 38, hex_rgba("96643a"))
        ho.line(19, 18, 19, 38, hex_rgba("3d2412"))
        for y in range(6, 21):
            for x in range(11, 26):
                dx = (x - 18) / 7.2
                dy = (y - 13) / 7.2
                if dx * dx + dy * dy <= 1.0:
                    luz = -dx * 0.6 - dy * 0.7
                    h = (hash2(x, y, 41) % 6) / 30.0
                    v = luz + h
                    col = hex_rgba("8f562e") if v < -0.2 else (hex_rgba("bd7846") if v < 0.25 else hex_rgba("e0a06c"))
                    ho.p(x, y, col)
        ho.ellipse(21, 14, 3, 4, hex_rgba("2e1a0d"))
        ho.line(19, 11, 22, 11, hex_rgba("e8b282"))
        ho.pixel_grid(gh, pal_h, ox=6, oy=12, flip_x=True)
        ho.pixel_grid(gh, pal_h, ox=24, oy=12, flip_x=False)
        ho.sel_out(dark_factor=0.42, alpha_thr=200)
        ho.save(fname_h)

    # =========================================================================
    # 3. PAREJA DE CHOIQUES EN 2 FRAMES (fauna_choique.png + fauna_choique_2.png · 44x36)
    # =========================================================================
    choique_g1 = [
        "........BBB.",
        ".......BBKP.",
        ".......BB...",
        "......BB....",
        "......BB....",
        "..GGGGGB....",
        ".GGWGGWGG...",
        "GGGWGGGGGG..",
        ".GGGGGGGG...",
        "..GGGGG.....",
        "...L..L.....",
        "...L..L.....",
        "..L....L....",
        "..L....L....",
    ]
    choique_g2 = [
        "............",
        "............",
        ".........BBB",
        "........BBKP",
        ".......BB...",
        "..GGGGGBB...",
        ".GGWGGWGG...",
        "GGGWGGGGGG..",
        ".GGGGGGGG...",
        "..GGGGG.....",
        "...L..L.....",
        "..L....L....",
        "..L....L....",
        ".L......L...",
    ]
    pal_ch = {
        "B": hex_rgba("b8b09e"),
        "G": hex_rgba("8a8375"),
        "W": hex_rgba("e3ddd0"),
        "K": hex_rgba("201b16"),
        "P": hex_rgba("5e5244"),
        "L": hex_rgba("6e6253"),
    }
    for fname_c, g_a, g_b in [
        ("fauna_choique.png", choique_g1, choique_g1),
        ("fauna_choique_2.png", choique_g2, choique_g1),
    ]:
        ch = Canvas(44, 36)
        ch.ellipse(14, 29, 6, 2, (16, 28, 38, 48))
        ch.ellipse(29, 27, 6, 2, (16, 28, 38, 48))
        ch.pixel_grid(g_a, pal_ch, ox=8, oy=16, flip_x=False)
        ch.pixel_grid(g_b, pal_ch, ox=23, oy=14, flip_x=False)
        ch.sel_out(dark_factor=0.42, alpha_thr=200)
        ch.save(fname_c)

    # =========================================================================
    # 4. ZORRO GRIS PATAGÓNICO (fauna_zorro.png + fauna_zorro_2.png · 36x32)
    # =========================================================================
    zorro_g1 = [
        "...........O.O..",
        "..........OOGO..",
        "..........GGKGO.",
        ".........GGWWWK.",
        "..WW....GGGGWW..",
        ".WWWW..GGGGGGG..",
        "WWGGWWGGGGGGGG..",
        ".GGGGGGGGGGGGG..",
        "..GGGGGGGGGGG...",
        "....GG....GG....",
        "....OO....OO....",
        "....KK....KK....",
    ]
    zorro_g2 = [
        "...........O.O..",
        "..........OOGO..",
        "..........GGKGO.",
        ".........GGWWWK.",
        "...WW...GGGGWW..",
        "..WWWW.GGGGGGG..",
        ".WWGGWGGGGGGGG..",
        "..GGGGGGGGGGGG..",
        "...GGGGGGGGGG...",
        "....GG....GG....",
        "...OO......OO...",
        "...KK......KK...",
    ]
    pal_zo = {
        "G": hex_rgba("8f9499"),
        "O": hex_rgba("c98448"),
        "W": hex_rgba("f2ece0"),
        "K": hex_rgba("1e2126"),
    }
    for fname_z, gz, oy_z in [("fauna_zorro.png", zorro_g1, 13), ("fauna_zorro_2.png", zorro_g2, 12)]:
        zr = Canvas(36, 32)
        zr.ellipse(18, 26, 10, 3, (16, 28, 38, 56))
        zr.pixel_grid(gz, pal_zo, ox=10, oy=oy_z)
        zr.sel_out(dark_factor=0.42, alpha_thr=200)
        zr.save(fname_z)

    # =========================================================================
    # 5. CARPINTERO PATAGÓNICO (fauna_carpintero.png + fauna_carpintero_2.png · 32x36)
    # =========================================================================
    carp_g1 = [
        "....RRR...",
        "...RRRR...",
        "...RRKKPP.",
        "....KKKK..",
        "...KKWWK..",
        "...KKKWK..",
        "..KKKKKK..",
        "..KK..KK..",
        "..KK......",
    ]
    carp_g2 = [
        ".....RRR..",
        "....RRRR..",
        "....RRKKPP",
        "....KKKK..",
        "...KKWWK..",
        "...KKKWK..",
        "..KKKKKK..",
        "..KK..KK..",
        "..KK......",
    ]
    pal_cp = {
        "R": hex_rgba("e03c2d"),
        "K": hex_rgba("22262e"),
        "W": hex_rgba("f7f4eb"),
        "P": hex_rgba("d4b679"),
    }
    for fname_cp, gcp in [("fauna_carpintero.png", carp_g1), ("fauna_carpintero_2.png", carp_g2)]:
        cp = Canvas(32, 36)
        # Tronquito de álamo donde repiquetea el carpintero
        cp.ellipse(16, 31, 7, 2, (16, 28, 38, 50))
        cp.rect(18, 8, 6, 23, hex_rgba("6e4a2b"))
        cp.line(19, 9, 19, 30, hex_rgba("9c6e44"))
        cp.line(22, 10, 22, 29, hex_rgba("4d311a"))
        cp.pixel_grid(gcp, pal_cp, ox=9, oy=11)
        if fname_cp.endswith("_2.png"):
            cp.p(20, 13, hex_rgba("fff0b8"))
            cp.p(21, 11, hex_rgba("ffe082"))
        cp.sel_out(dark_factor=0.42, alpha_thr=200)
        cp.save(fname_cp)


def gen_iconos_y_emblemas() -> None:
    # --- 14 Íconos HUD 20x20 con contorno limpio y alto contraste ---
    # 1. Flor de manzano (icon_blossom)
    # 0. Cámara Postal (icon_camera · 20x20 · v4.1.0 Modo Postal)
    icam = Canvas(20, 20)
    icam.rect(3, 6, 14, 10, hex_rgba("343a44"))
    icam.rect(4, 7, 12, 8, hex_rgba("525c6b"))
    icam.rect(7, 4, 6, 3, hex_rgba("3e4652"))
    icam.circle(10, 11, 3, hex_rgba("1b222b"))
    icam.circle(10, 11, 2, hex_rgba("38b2d6"))
    icam.p(9, 10, hex_rgba("d4f8ff"))
    icam.rect(13, 8, 2, 1, hex_rgba("f6b94b"))
    icam.sel_out(dark_factor=0.38, alpha_thr=210)
    icam.save("icon_camera.png")

    ib = Canvas(20, 20)
    ib.line(4, 16, 15, 6, hex_rgba("6e4422"))
    ib.line(5, 16, 15, 7, hex_rgba("ad7544"))
    ib.ellipse(13, 13, 3, 2, hex_rgba("4ca336"))
    ib.ellipse(6, 9, 2, 2, hex_rgba("78cc4e"))
    for dx, dy in [(0, -3), (3, -1), (2, 3), (-2, 3), (-3, -1)]:
        ib.circle(10 + dx, 9 + dy, 2, hex_rgba("fff7eb"))
        ib.p(10 + dx, 9 + dy, hex_rgba("ffd1dc"))
    ib.circle(10, 9, 2, hex_rgba("f6b94b"))
    ib.p(9, 8, hex_rgba("fff6b8"))
    ib.sel_out(dark_factor=0.38, alpha_thr=210)
    ib.save("icon_blossom.png")

    # 2. Moneda Peso Rural (icon_coin)
    ic = Canvas(20, 20)
    ic.circle(10, 10, 7, hex_rgba("de9720"))
    ic.circle(9, 9, 5, hex_rgba("ffd652"))
    ic.circle(8, 8, 2, hex_rgba("fff8c4"))
    ic.rect(9, 6, 2, 8, hex_rgba("8f5610"))
    ic.rect(7, 8, 6, 1, hex_rgba("8f5610"))
    ic.rect(7, 11, 6, 1, hex_rgba("8f5610"))
    ic.sel_out(dark_factor=0.36, alpha_thr=210)
    ic.save("icon_coin.png")

    # 3. Gota de acequia (icon_water)
    iw = Canvas(20, 20)
    iw.poly([(10, 2), (16, 11), (10, 17), (4, 11)], hex_rgba("147394"))
    iw.circle(10, 12, 5, hex_rgba("22b4d6"))
    iw.poly([(10, 4), (14, 11), (10, 15), (6, 11)], hex_rgba("45d4f2"))
    iw.circle(8, 11, 2, hex_rgba("c2f5ff"))
    iw.p(8, 9, hex_rgba("ffffff"))
    iw.sel_out(dark_factor=0.36, alpha_thr=210)
    iw.save("icon_water.png")

    # 4. Cajón de fruta (icon_crate)
    ik = Canvas(20, 20)
    ik.rect(3, 6, 14, 11, hex_rgba("472b14"))
    ik.rect(4, 7, 12, 9, hex_rgba("ba8049"))
    ik.line(4, 10, 15, 10, hex_rgba("694120"))
    ik.line(4, 13, 15, 13, hex_rgba("694120"))
    ik.rect(5, 7, 10, 1, hex_rgba("e6b880"))
    for fx, col in [(6, "e64533"), (10, "92de52"), (13, "ffd24c")]:
        ik.circle(fx, 6, 2, hex_rgba(col))
        ik.p(fx - 1, 5, hex_rgba("ffffff"))
    ik.sel_out(dark_factor=0.38, alpha_thr=210)
    ik.save("icon_crate.png")

    # 5. Espiga / Semilla (icon_seed)
    isd = Canvas(20, 20)
    isd.line(6, 16, 14, 4, hex_rgba("8c5a18"))
    for ox, oy in [(13, 5), (11, 7), (13, 8), (9, 10), (11, 11), (8, 13)]:
        isd.circle(ox, oy, 2, hex_rgba("f5c742"))
        isd.p(ox, oy - 1, hex_rgba("fff6b8"))
    isd.sel_out(dark_factor=0.38, alpha_thr=210)
    isd.save("icon_seed.png")

    # 6. Martillo (icon_hammer)
    ih = Canvas(20, 20)
    ih.line(5, 16, 13, 8, hex_rgba("6b4222"))
    ih.line(6, 16, 14, 8, hex_rgba("c28952"))
    ih.poly([(9, 5), (15, 3), (17, 7), (13, 10)], hex_rgba("61717d"))
    ih.poly([(10, 5), (15, 4), (16, 6), (12, 8)], hex_rgba("cfe0ed"))
    ih.sel_out(dark_factor=0.38, alpha_thr=210)
    ih.save("icon_hammer.png")

    # 7. Reloj de bolsillo (icon_clock)
    ick = Canvas(20, 20)
    ick.rect(8, 2, 4, 2, hex_rgba("c48424"))
    ick.circle(10, 11, 6, hex_rgba("ebac34"))
    ick.circle(10, 11, 5, hex_rgba("fff7e0"))
    ick.line(10, 11, 10, 7, hex_rgba("26211e"))
    ick.line(10, 11, 13, 12, hex_rgba("cf492e"))
    ick.p(10, 11, hex_rgba("26211e"))
    ick.sel_out(dark_factor=0.36, alpha_thr=210)
    ick.save("icon_clock.png")

    # 8. Llave inglesa / Taller (icon_wrench)
    iwc = Canvas(20, 20)
    iwc.line(5, 15, 13, 7, hex_rgba("596975"))
    iwc.line(6, 15, 14, 7, hex_rgba("c4d6e3"))
    iwc.circle(14, 6, 3, hex_rgba("96a8b5"))
    iwc.rect(14, 4, 3, 2, hex_rgba("e6f2fa"))
    iwc.circle(5, 15, 2, hex_rgba("96a8b5"))
    iwc.sel_out(dark_factor=0.36, alpha_thr=210)
    iwc.save("icon_wrench.png")

    # 9. Mapa desplegado (icon_map)
    imp = Canvas(20, 20)
    imp.poly([(3, 5), (8, 3), (8, 15), (3, 17)], hex_rgba("eddcb8"))
    imp.poly([(8, 3), (12, 5), (12, 17), (8, 15)], hex_rgba("d1ba90"))
    imp.poly([(12, 5), (17, 3), (17, 15), (12, 17)], hex_rgba("f7e8ca"))
    imp.line(5, 10, 10, 8, hex_rgba("2ca3c7"))
    imp.line(10, 8, 15, 11, hex_rgba("2ca3c7"))
    imp.circle(14, 7, 2, hex_rgba("de4331"))
    imp.sel_out(dark_factor=0.38, alpha_thr=210)
    imp.save("icon_map.png")

    # 10. Balanza / Bolsa D2 (icon_market)
    imk = Canvas(20, 20)
    imk.line(10, 4, 10, 16, hex_rgba("c48424"))
    imk.rect(6, 16, 8, 2, hex_rgba("855416"))
    imk.line(4, 6, 16, 6, hex_rgba("ffd24c"))
    imk.line(5, 6, 4, 11, hex_rgba("dfd0ad"))
    imk.line(5, 6, 7, 11, hex_rgba("dfd0ad"))
    imk.line(15, 6, 13, 11, hex_rgba("dfd0ad"))
    imk.line(15, 6, 16, 11, hex_rgba("dfd0ad"))
    imk.rect(3, 11, 5, 2, hex_rgba("f5c742"))
    imk.rect(12, 11, 5, 2, hex_rgba("f5c742"))
    imk.sel_out(dark_factor=0.38, alpha_thr=210)
    imk.save("icon_market.png")

    # 11-14. Emblemas estacionales 20x20
    esp = Canvas(20, 20)
    esp.line(4, 16, 15, 6, hex_rgba("6e4422"))
    esp.ellipse(13, 13, 3, 2, hex_rgba("52a838"))
    for dx, dy in [(0, -3), (3, -1), (2, 3), (-2, 3), (-3, -1)]:
        esp.circle(10 + dx, 9 + dy, 2, hex_rgba("fff5f7"))
        esp.p(10 + dx, 9 + dy, hex_rgba("ffbdd0"))
    esp.circle(10, 9, 2, hex_rgba("f6b94b"))
    esp.sel_out(dark_factor=0.38, alpha_thr=210)
    esp.save("icon_spring.png")

    esv = Canvas(20, 20)
    for dx, dy in [(0, -7), (0, 7), (-7, 0), (7, 0), (-5, -5), (5, -5), (-5, 5), (5, 5)]:
        esv.line(10, 10, 10 + dx, 10 + dy, hex_rgba("f6b94b"))
    esv.circle(10, 10, 5, hex_rgba("eb8c1c"))
    esv.circle(10, 10, 4, hex_rgba("ffdc4d"))
    esv.circle(9, 9, 2, hex_rgba("fff9cc"))
    esv.sel_out(dark_factor=0.38, alpha_thr=210)
    esv.save("icon_summer.png")

    eso = Canvas(20, 20)
    eso.poly([(10, 2), (16, 9), (14, 15), (10, 14), (6, 15), (4, 9)], hex_rgba("c94e1c"))
    eso.poly([(10, 3), (14, 9), (13, 13), (10, 12), (7, 13), (6, 9)], hex_rgba("f59f29"))
    eso.line(10, 4, 10, 17, hex_rgba("6e2d10"))
    eso.line(10, 9, 7, 7, hex_rgba("ffe378"))
    eso.line(10, 10, 13, 8, hex_rgba("ffe378"))
    eso.sel_out(dark_factor=0.38, alpha_thr=210)
    eso.save("icon_autumn.png")

    esi = Canvas(20, 20)
    for a, b in [((10, 2), (10, 18)), ((2, 10), (18, 10)), ((4, 4), (16, 16)), ((16, 4), (4, 16))]:
        esi.line(a[0], a[1], b[0], b[1], hex_rgba("70d4f5"))
    for px, py in [(10, 4), (10, 16), (4, 10), (16, 10)]:
        esi.circle(px, py, 1, hex_rgba("dcf7ff"))
    esi.circle(10, 10, 3, hex_rgba("bdf2ff"))
    esi.p(10, 10, hex_rgba("ffffff"))
    esi.sel_out(dark_factor=0.36, alpha_thr=210)
    esi.save("icon_winter.png")

    # --- Medallas 24x24, Escudo oficial 64x64 y Destello 16x16 ---
    tg = Canvas(24, 24)
    tg.rect(7, 19, 10, 3, hex_rgba("5e3a18"))
    tg.rect(8, 18, 8, 2, hex_rgba("a66b28"))
    tg.rect(10, 14, 4, 5, hex_rgba("cf8f1e"))
    tg.poly([(5, 4), (19, 4), (17, 13), (12, 16), (7, 13)], hex_rgba("965f12"))
    tg.poly([(6, 5), (18, 5), (16, 12), (12, 15), (8, 12)], hex_rgba("f5b92a"))
    tg.poly([(7, 6), (13, 6), (12, 13), (9, 11)], hex_rgba("ffe66e"))
    tg.line(4, 6, 4, 10, hex_rgba("de9e1e"))
    tg.line(5, 11, 7, 11, hex_rgba("de9e1e"))
    tg.line(19, 6, 19, 10, hex_rgba("de9e1e"))
    tg.line(17, 11, 19, 11, hex_rgba("de9e1e"))
    tg.p(9, 7, hex_rgba("ffffff"))
    tg.sel_out(dark_factor=0.36, alpha_thr=210)
    tg.save("badge_trophy_gold.png")

    tl = Canvas(24, 24)
    tl.rect(7, 19, 10, 3, hex_rgba("2c2f36"))
    tl.rect(10, 14, 4, 5, hex_rgba("3c404a"))
    tl.poly([(5, 4), (19, 4), (17, 13), (12, 16), (7, 13)], hex_rgba("2e3138"))
    tl.poly([(6, 5), (18, 5), (16, 12), (12, 15), (8, 12)], hex_rgba("525761"))
    tl.poly([(7, 6), (12, 6), (11, 12), (9, 10)], hex_rgba("6e7685"))
    tl.sel_out(dark_factor=0.38, alpha_thr=210)
    tl.save("badge_trophy_locked.png")

    bf2 = Canvas(24, 24)
    bf2.line(5, 19, 18, 5, hex_rgba("ebdec8"))
    bf2.poly([(7, 16), (12, 8), (19, 4), (17, 11), (10, 17)], hex_rgba("329c8a"))
    bf2.poly([(9, 14), (13, 8), (18, 5), (16, 10)], hex_rgba("6edbc7"))
    bf2.line(6, 18, 17, 6, hex_rgba("fff7e3"))
    bf2.sel_out(dark_factor=0.38, alpha_thr=210)
    bf2.save("badge_feather.png")

    bc = Canvas(24, 24)
    bc.circle(12, 12, 8, hex_rgba("de9f33"))
    bc.circle(12, 12, 6, hex_rgba("fff6db"))
    bc.poly([(12, 6), (14, 12), (12, 12), (10, 12)], hex_rgba("cf472d"))
    bc.poly([(12, 18), (14, 12), (12, 12), (10, 12)], hex_rgba("28688c"))
    bc.circle(12, 12, 1, hex_rgba("ffd24c"))
    bc.sel_out(dark_factor=0.36, alpha_thr=210)
    bc.save("badge_compass.png")

    em = Canvas(64, 64)
    esc_ext = [(10, 8), (54, 8), (54, 34), (44, 50), (32, 58), (20, 50), (10, 34)]
    esc_int = [(13, 11), (51, 11), (51, 33), (42, 47), (32, 54), (22, 47), (13, 33)]
    em.poly(esc_ext, hex_rgba("6e4516"))
    em.dither_poly(esc_int, hex_rgba("8cd4ed"), hex_rgba("bae8f7"), 0.30)
    em.circle(32, 22, 10, hex_rgba("ffe073", 125))
    em.circle(32, 22, 6, hex_rgba("ffd64f"))
    em.circle(31, 21, 3, hex_rgba("fff9d1"))
    em.poly([(13, 32), (24, 24), (40, 24), (51, 30), (51, 36), (13, 36)], hex_rgba("c98d5b"))
    em.poly([(13, 34), (28, 28), (51, 32), (51, 38), (13, 38)], hex_rgba("9c653a"))
    em.dither_poly([(13, 34), (51, 34), (42, 47), (32, 54), (22, 47)], hex_rgba("62ab38"), hex_rgba("4c8f2e"), 0.32)
    em.poly([(30, 34), (35, 34), (38, 48), (32, 54), (26, 48)], hex_rgba("1ca3c7"))
    em.line(31, 36, 33, 50, hex_rgba("9cf0ff"))
    for sx, dir_x in [(18, 1), (46, -1)]:
        em.line(sx, 44, sx + dir_x * 4, 18, hex_rgba("b87b18"))
        for gy in range(20, 39, 4):
            em.circle(sx + dir_x * (4 - (gy - 20) // 6), gy, 2, hex_rgba("ffd64f"))
            em.p(sx + dir_x * (4 - (gy - 20) // 6), gy - 1, hex_rgba("fff6b8"))
    for i in range(len(esc_ext)):
        p1, p2 = esc_ext[i], esc_ext[(i + 1) % len(esc_ext)]
        em.line(p1[0], p1[1], p2[0], p2[1], hex_rgba("ffd24c"))
    em.sel_out(dark_factor=0.36, alpha_thr=210)
    em.save("emblem_valley.png")

    sp = Canvas(16, 16)
    sp.line(8, 2, 8, 14, hex_rgba("ffd24c"))
    sp.line(2, 8, 14, 8, hex_rgba("ffd24c"))
    sp.line(5, 5, 11, 11, hex_rgba("fff099"))
    sp.line(11, 5, 5, 11, hex_rgba("fff099"))
    sp.circle(8, 8, 2, hex_rgba("ffffff"))
    sp.save("sparkle_harvest.png")

    # --- 2 nuevos íconos v3.1.0 (20x20): Frasco de Dulce Artesanal y Pergamino de Relatos/Misiones ---
    ij = Canvas(20, 20)
    ij.rect(5, 7, 10, 10, hex_rgba("e68a1e"))
    ij.rect(6, 8, 8, 8, hex_rgba("f5b133"))
    ij.rect(6, 8, 3, 7, hex_rgba("ffe073"))
    ij.rect(6, 10, 8, 4, hex_rgba("fff5db"))
    ij.line(7, 12, 12, 12, hex_rgba("b55228"))
    ij.rect(4, 4, 12, 3, hex_rgba("d94534"))
    ij.rect(6, 4, 2, 3, hex_rgba("fff6e0"))
    ij.rect(10, 4, 2, 3, hex_rgba("fff6e0"))
    ij.line(5, 7, 14, 7, hex_rgba("f6b94b"))
    ij.sel_out(dark_factor=0.38, alpha_thr=210)
    ij.save("icon_jam.png")

    isc = Canvas(20, 20)
    isc.rect(4, 3, 12, 14, hex_rgba("f2e0b6"))
    isc.rect(13, 3, 3, 14, hex_rgba("d1ba88"))
    isc.rect(3, 3, 14, 2, hex_rgba("c99234"))
    isc.rect(3, 15, 14, 2, hex_rgba("a67120"))
    isc.line(6, 7, 12, 7, hex_rgba("6e4422"))
    isc.line(6, 10, 13, 10, hex_rgba("8f5c30"))
    isc.line(6, 13, 11, 13, hex_rgba("8f5c30"))
    isc.circle(14, 14, 2, hex_rgba("cf422b"))
    isc.sel_out(dark_factor=0.38, alpha_thr=210)
    isc.save("icon_scroll.png")

    # --- 2 nuevos íconos v3.2.0 (20x20): Botella Malbec de Cuyo y Mate con Yerba del Litoral ---
    iw = Canvas(20, 20)
    iw.rect(8, 2, 4, 4, hex_rgba("591438"))
    iw.rect(8, 2, 4, 2, hex_rgba("c99234"))
    iw.rect(6, 6, 8, 12, hex_rgba("45102c"))
    iw.rect(7, 7, 2, 10, hex_rgba("8f295d"))
    iw.rect(7, 10, 6, 5, hex_rgba("fff3d4"))
    iw.line(8, 12, 11, 12, hex_rgba("781a46"))
    iw.sel_out(dark_factor=0.38, alpha_thr=210)
    iw.save("icon_wine.png")

    im = Canvas(20, 20)
    # Bombilla plateada inclinada
    im.line(12, 8, 16, 3, hex_rgba("dce6ed"))
    im.line(13, 8, 17, 3, hex_rgba("8e9fa8"))
    # Calabaza del mate con virola dorada y yerba verde
    im.ellipse(10, 13, 6, 5, hex_rgba("8c4d26"))
    im.ellipse(9, 12, 4, 3, hex_rgba("bd7442"))
    im.rect(6, 7, 8, 2, hex_rgba("deaa40"))
    im.ellipse(10, 7, 4, 2, hex_rgba("4e9936"))
    im.p(8, 6, hex_rgba("84cf57"))
    im.p(11, 7, hex_rgba("2e6620"))
    im.sel_out(dark_factor=0.38, alpha_thr=210)
    im.save("icon_mate.png")

    # --- Perro Ovejero Criollo "Pampa" en perfil 3/4 (2 frames animados · 36x36 · v3.4.0) ---
    pampa_g1 = [
        "....BB............",
        "...BTTB...........",
        "..BTTTBB..........",
        ".NTTKTTB..........",
        "..BTTTTB........B.",
        "...BTTCC.......BB.",
        "....CCSCBBBBB.BB..",
        "....BTTTTTTTTBB...",
        "....BTTTTTTTTB....",
        "....BTTWWWWTTB....",
        "....BTT....TTB....",
        "....BT.....TB.....",
        "...BWW....BWW.....",
    ]
    pampa_g2 = [
        "....BB............",
        "...BTTB...........",
        "..BTTTBB........B.",
        ".NTTKTTB.......BB.",
        "..BTTTTB......BB..",
        "...BTTCC.....BB...",
        "....CCSCBBBBBB....",
        "....BTTTTTTTTB....",
        "....BTTTTTTTTB....",
        "....BTTWWWWTTB....",
        "...BTT......TTB...",
        "..BWW........WWB..",
        "..................",
    ]
    pal_pampa = {
        "B": hex_rgba("54351e"),
        "T": hex_rgba("c98e52"),
        "W": hex_rgba("f7eed7"),
        "K": hex_rgba("1d2026"),
        "N": hex_rgba("211d1c"),
        "C": hex_rgba("3db8e8"),
        "S": hex_rgba("fff6d6"),
    }
    pampa_g3 = [
        "....BB............",
        "...BTTB...........",
        "..BTTTBB..........",
        ".NTTBTTB..........",
        "..BTTTTB.......B..",
        "...BTTCC......BB..",
        "....CCSCBBBBBBB...",
        "....BTTTTTTTTBB...",
        "....BTTTTTTTTB....",
        "....BTTWWWWTTB....",
        "....BTT....TTB....",
        "....BT.....TB.....",
        "...BWW....BWW.....",
    ]
    pampa_g4 = [
        "....BB............",
        "...BTTB...........",
        "..BTTTBB..........",
        ".NTTKTTB..........",
        "..BTTTTB.........B",
        "...BTTCC........BB",
        "....CCSCBBBBB..BB.",
        "....BTTTTTTTTBBB..",
        "....BTTTTTTTTB....",
        "....BTTWWWWTTB....",
        "....BTT....TTB....",
        "....BWW....BWW....",
        "..................",
    ]
    for fname_pm, grid_pm in [("pet_pampa.png", pampa_g1), ("pet_pampa_2.png", pampa_g2), ("pet_pampa_3.png", pampa_g3), ("pet_pampa_4.png", pampa_g4)]:
        pm = Canvas(36, 36)
        pm.ellipse(18, 29, 10, 4, (18, 28, 40, 62))
        pm.pixel_grid(grid_pm, pal_pampa, ox=9, oy=16)
        pm.sel_out(dark_factor=0.40, alpha_thr=200)
        pm.save(fname_pm)
