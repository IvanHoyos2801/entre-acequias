"""Sprites artesanales de personajes (48x64) y retratos expresivos (48x48) (v2.9.0)."""
from __future__ import annotations

from pixel_engine import Canvas, darken_cool, hex_rgba, lighten_warm


def _dibujar_persona_full(
    piel: str,
    piel_s: str,
    pelo: str,
    camisa: str,
    camisa_s: str,
    pant: str,
    pant_s: str,
    panuelo: str,
    sombrero: str,
    espaldas: bool = False,
    perfil: int = 0,  # 0=frente/espalda, 1=derecha (e), -1=izquierda (o)
    paso: int = 0,
    accesorio: str = "",
    modo_anim: str = "",  # "", "idle_respira", "trabajo_1", "trabajo_2", "equipo_2"
) -> Canvas:
    """Construye un personaje 48x64 estilizado (estilo RPG cozy indie) con postura natural y sel-out."""
    c = Canvas(48, 64)
    # Sombra suave en el suelo (translúcida -> ignorada por sel_out)
    c.ellipse(24, 59, 9, 3, (16, 26, 38, 76))

    c_piel = hex_rgba(piel)
    c_piel_s = hex_rgba(piel_s)
    c_piel_l = lighten_warm(c_piel, 0.22)
    c_pelo = hex_rgba(pelo)
    c_pelo_l = lighten_warm(c_pelo, 0.24)
    c_cam = hex_rgba(camisa)
    c_cam_s = hex_rgba(camisa_s)
    c_cam_l = lighten_warm(c_cam, 0.22)
    c_pan = hex_rgba(pant)
    c_pan_s = hex_rgba(pant_s)
    c_pan_l = lighten_warm(c_pan, 0.16)
    c_bota = hex_rgba("693f22")
    c_bota_s = hex_rgba("452815")
    c_bota_l = hex_rgba("9c653c")

    # Cinemática de caminata, respiración, parpadeo y trabajo agrícola de 4 frames
    bob = -1 if paso in (1, 2) else (1 if modo_anim in ("idle_respira", "trabajo_2", "trabajo_3", "equipo_3") else (-1 if modo_anim in ("trabajo_1", "equipo_2") else 0))
    leg_l = -2 if paso == 1 else (2 if paso == 2 else 0)
    leg_r = 2 if paso == 1 else (-2 if paso == 2 else 0)
    arm_l = 2 if paso == 1 else (-2 if paso == 2 else (-3 if modo_anim == "trabajo_1" else (2 if modo_anim in ("trabajo_2", "trabajo_3") else (-1 if modo_anim == "trabajo_4" else 0))))
    arm_r = -2 if paso == 1 else (2 if paso == 2 else (-4 if modo_anim == "trabajo_1" else (3 if modo_anim in ("trabajo_2", "trabajo_3") else (-1 if modo_anim in ("trabajo_4", "equipo_4") else (-2 if modo_anim == "equipo_2" else 0)))))

    # --- PIERNAS Y BOTAS DE CAMPO ---
    if perfil == 0:
        # Pierna izquierda y derecha con pliegue natural
        for lx, ly_off, col_p, col_b in [
            (19, leg_l, c_pan, c_bota),
            (25, leg_r, c_pan_s, c_bota_s),
        ]:
            c.rect(lx, 41 + bob, 4, 11 + min(1, ly_off), col_p)
            c.line(lx, 42 + bob, lx, 51 + bob, c_pan_l if lx == 19 else c_pan)
            by = 52 + bob + max(-2, min(2, ly_off))
            c.rect(lx - 1, by, 5, 5, col_b)
            c.rect(lx - 1, by + 4, 5, 2, hex_rgba("2b180c"))  # suela
            c.p(lx, by + 1, c_bota_l)
        # Cadera / tiro del pantalón
        c.rect(19, 39 + bob, 10, 4, c_pan)
        c.line(24, 41 + bob, 24, 44 + bob, darken_cool(c_pan, 0.65))
        if espaldas:
            # Bolsillos traseros
            c.rect(20, 41 + bob, 3, 2, c_pan_s)
            c.rect(25, 41 + bob, 3, 2, darken_cool(c_pan_s, 0.8))
    else:
        # Perfil 3/4 con paso horizontal real
        dx_a = (3 if paso == 1 else (-3 if paso == 2 else 1)) * perfil
        dx_b = (-3 if paso == 1 else (3 if paso == 2 else -1)) * perfil
        # Pierna trasera (más oscura)
        bx = 23 + dx_b
        c.rect(bx - 2, 41 + bob, 4, 12, c_pan_s)
        c.rect(bx - 2, 52 + bob, 5, 5, c_bota_s)
        c.rect(bx - 2, 56 + bob, 5, 1, hex_rgba("26150a"))
        # Pierna delantera (iluminada)
        fx = 24 + dx_a
        c.rect(fx - 2, 41 + bob, 5, 12, c_pan)
        c.line(fx - 2 if perfil > 0 else fx + 2, 42 + bob, fx - 2 if perfil > 0 else fx + 2, 51 + bob, c_pan_l)
        c.rect(fx - 2 + (1 if perfil > 0 else -1), 52 + bob, 5, 5, c_bota)
        c.rect(fx - 2 + (1 if perfil > 0 else -1), 56 + bob, 5, 1, hex_rgba("2b180c"))
        c.p(fx, 53 + bob, c_bota_l)

    # --- TORSO, CAMISA, CINTURÓN Y PAÑUELO ---
    ty = 27 + bob
    if perfil == 0:
        # Torso con hombros redondeados (silueta orgánica)
        c.rect(18, ty + 1, 12, 12, c_cam)
        c.rect(19, ty, 10, 13, c_cam)
        # Luz izquierda + sombra derecha + pliegue de cintura
        c.rect(18, ty + 2, 3, 10, c_cam_l)
        c.rect(26, ty + 1, 4, 12, c_cam_s)
        if not espaldas:
            # Tapeta central de camisa con 2 botoncitos
            c.line(24, ty + 2, 24, ty + 11, darken_cool(c_cam, 0.72))
            c.p(24, ty + 5, hex_rgba("fff5db"))
            c.p(24, ty + 8, hex_rgba("fff5db"))
        # Cinturón criollo con hebilla dorada
        c.rect(18, ty + 11, 12, 2, hex_rgba("4f2e18"))
        if not espaldas:
            c.rect(22, ty + 11, 4, 2, hex_rgba("f6b94b"))
            c.p(23, ty + 11, hex_rgba("fff5b8"))
        # Pañuelo al cuello (frente en V o nudo trasero)
        if panuelo:
            cpn = hex_rgba(panuelo)
            cpn_l = lighten_warm(cpn, 0.25)
            cpn_s = darken_cool(cpn, 0.72)
            if not espaldas:
                c.poly([(19, ty), (29, ty), (24, ty + 5)], cpn)
                c.line(20, ty + 1, 24, ty + 4, cpn_l)
                c.line(24, ty + 4, 28, ty + 1, cpn_s)
            else:
                c.rect(20, ty, 8, 2, cpn)
                c.rect(23, ty + 1, 2, 4, cpn_s)
    else:
        # Torso en 3/4 con pecho hacia adelante
        off_p = 1 if perfil > 0 else -1
        c.rect(20, ty, 9, 13, c_cam)
        c.rect(20 if perfil < 0 else 25, ty + 1, 4, 11, c_cam_s)
        c.line(20 if perfil > 0 else 28, ty + 1, 20 if perfil > 0 else 28, ty + 11, c_cam_l)
        c.rect(20, ty + 11, 9, 2, hex_rgba("4f2e18"))
        c.rect(23 + off_p * 2, ty + 11, 2, 2, hex_rgba("f6b94b"))
        if panuelo:
            cpn = hex_rgba(panuelo)
            c.poly([(21, ty), (28, ty), (24 + off_p * 2, ty + 5)], cpn)

    # --- DELANTALES / CHALECOS DE EQUIPO ---
    if accesorio == "delantal_verde":
        c.rect(20, ty + 3, 8, 13, hex_rgba("3c782c"))
        c.rect(21, ty + 4, 6, 11, hex_rgba("5ea644"))
        c.line(21, ty + 9, 26, ty + 9, hex_rgba("2e6122"))  # bolsillo
    elif accesorio == "delantal_harina":
        c.rect(20, ty + 2, 8, 14, hex_rgba("e3d6be"))
        c.rect(21, ty + 3, 6, 12, hex_rgba("fff9eb"))
        c.line(21, ty + 8, 26, ty + 8, hex_rgba("c9ba9e"))
    elif accesorio == "chaleco_flete":
        c.rect(18, ty + 1, 4, 10, hex_rgba("b8442a"))
        c.rect(26, ty + 1, 4, 10, hex_rgba("8c2f1b"))
        c.line(19, ty + 2, 19, ty + 10, hex_rgba("e36b4b"))

    # --- BRAZOS CON MANGAS ARREMANGADAS Y MANOS ---
    if perfil == 0:
        # Brazo izquierdo
        ay_l = ty + 2 + arm_l
        c.rect(15, ay_l, 3, 6, c_cam)
        c.line(15, ay_l, 15, ay_l + 5, c_cam_l)
        c.rect(15, ay_l + 6, 3, 4, c_piel)
        c.p(15, ay_l + 6, c_piel_l)
        # Brazo derecho
        ay_r = ty + 2 + arm_r
        c.rect(30, ay_r, 3, 6, c_cam_s)
        c.rect(30, ay_r + 6, 3, 4, c_piel_s)
    else:
        # Brazo visible de costado con balanceo natural
        sw = (2 if paso == 1 else (-2 if paso == 2 else 0)) * perfil
        ax = 23 - perfil * 2 + sw
        c.rect(ax, ty + 2, 4, 6, c_cam_l if perfil > 0 else c_cam_s)
        c.rect(ax + (1 if perfil > 0 else 0), ty + 8, 3, 4, c_piel)

    # --- HERRAMIENTAS DE EQUIPO Y ACCIÓN AGRÍCOLA EN MANO ---
    if modo_anim == "trabajo_1":
        # Azadón criollo alzado preparándose para labrar/sembrar
        c.line(31, ty - 1, 41, ty - 11, hex_rgba("784b26"))
        c.line(31, ty - 2, 41, ty - 12, hex_rgba("c28e5b"))
        c.poly([(39, ty - 12), (44, ty - 8), (42, ty - 5), (38, ty - 9)], hex_rgba("9bb0bf"))
        c.line(40, ty - 11, 43, ty - 8, hex_rgba("eef7fc"))
    elif modo_anim == "trabajo_2":
        # Azadón bajando hacia la tierra con chispita de suelo/riego
        c.line(31, ty + 8, 41, ty + 20, hex_rgba("784b26"))
        c.line(32, ty + 8, 42, ty + 20, hex_rgba("c28e5b"))
        c.poly([(38, ty + 19), (44, ty + 18), (43, ty + 23), (38, ty + 22)], hex_rgba("869ba8"))
        c.p(43, ty + 17, hex_rgba("8cd94e"))
        c.p(40, ty + 15, hex_rgba("59dcf2"))
    elif modo_anim == "trabajo_3":
        # Azadón clavado en el suelo con ráfaga brillante de tierra y gotas
        c.line(31, ty + 9, 40, ty + 22, hex_rgba("784b26"))
        c.line(32, ty + 9, 41, ty + 22, hex_rgba("c28e5b"))
        c.poly([(37, ty + 21), (43, ty + 20), (42, ty + 25), (37, ty + 24)], hex_rgba("869ba8"))
        c.p(44, ty + 16, hex_rgba("8cd94e"))
        c.p(41, ty + 13, hex_rgba("59dcf2"))
        c.p(37, ty + 15, hex_rgba("f6b94b"))
        c.p(45, ty + 19, hex_rgba("d4f9ff"))
    elif modo_anim == "trabajo_4":
        # Recuperación suave con el azadón a media altura
        c.line(31, ty + 4, 42, ty + 2, hex_rgba("784b26"))
        c.line(31, ty + 3, 42, ty + 1, hex_rgba("c28e5b"))
        c.poly([(40, ty + 0), (45, ty + 2), (43, ty + 6), (39, ty + 4)], hex_rgba("9bb0bf"))
    elif accesorio == "delantal_verde":
        # Regadera galvanizada en mano derecha (en equipo_2 inclinada con gotitas turquesa!)
        dy_reg = -2 if modo_anim == "equipo_2" else 0
        c.rect(33, ty + 8 + dy_reg, 6, 5, hex_rgba("8fa3b3"))
        c.line(33, ty + 8 + dy_reg, 33, ty + 12 + dy_reg, hex_rgba("dcecf7"))
        c.line(39, ty + 10 + dy_reg, 42, ty + (12 if modo_anim == "equipo_2" else 7) + dy_reg, hex_rgba("bed0de"))
        c.p(43, ty + (12 if modo_anim == "equipo_2" else 6) + dy_reg, hex_rgba("e8f6ff"))
        if modo_anim == "equipo_2":
            c.p(44, ty + 15, hex_rgba("59dcf2"))
            c.p(42, ty + 18, hex_rgba("c9f7ff"))
            c.p(45, ty + 19, hex_rgba("22b0d1"))
    elif accesorio == "delantal_harina":
        # Pala de panadero de madera (en equipo_2 levantada con un pancito recién horneado!)
        dy_pa = -4 if modo_anim == "equipo_2" else 0
        c.line(35, ty - 6 + dy_pa, 35, ty + 22 + dy_pa, hex_rgba("8a5a32"))
        c.line(36, ty - 6 + dy_pa, 36, ty + 22 + dy_pa, hex_rgba("c28e5b"))
        c.rect(32, ty - 10 + dy_pa, 7, 5, hex_rgba("cfa068"))
        c.line(33, ty - 9 + dy_pa, 37, ty - 9 + dy_pa, hex_rgba("f0cc97"))
        if modo_anim == "equipo_2":
            c.ellipse(35, ty - 11 + dy_pa, 3, 2, hex_rgba("d98634"))
            c.p(34, ty - 12 + dy_pa, hex_rgba("ffe399"))
    elif accesorio == "chaleco_flete":
        # Cajón de manzanas al frente-izquierda (en equipo_2 lo levanta 2 px al paso)
        dy_cj = -2 if modo_anim == "equipo_2" else 0
        c.rect(11, ty + 7 + dy_cj, 11, 7, hex_rgba("9c6638"))
        c.rect(12, ty + 8 + dy_cj, 9, 5, hex_rgba("c48a54"))
        c.line(11, ty + 10 + dy_cj, 21, ty + 10 + dy_cj, hex_rgba("5e3a1c"))
        c.circle(14, ty + 6 + dy_cj, 2, hex_rgba("e63e2e"))
        c.circle(18, ty + 6 + dy_cj, 2, hex_rgba("82d44e"))
        c.p(13, ty + 5 + dy_cj, hex_rgba("ff9e85"))
    elif accesorio == "mate_luz":
        # Matecito con bombilla en mano izquierda (en equipo_2 lo alza con vaporcito cálido!)
        dy_m = -3 if modo_anim == "equipo_2" else 0
        c.circle(13, ty + 9 + dy_m, 2, hex_rgba("784622"))
        c.p(12, ty + 8 + dy_m, hex_rgba("bd804d"))
        c.line(13, ty + 7 + dy_m, 15, ty + 4 + dy_m, hex_rgba("dcecf7"))
        if modo_anim == "equipo_2":
            c.p(12, ty + 3 + dy_m, hex_rgba("f2f7fa"))
            c.p(13, ty + 1 + dy_m, hex_rgba("ffffff"))

    # --- CUELLO Y CABEZA EXPRESIVA ---
    hy = 13 + bob
    c.rect(22, hy + 11, 4, 3, c_piel_s)  # cuello
    # Óvalo facial bien formado (13x12)
    c.ellipse(24, hy + 6, 6, 6, c_piel)
    c.rect(19, hy + 2, 10, 9, c_piel)
    # Sombra lateral suave en la mejilla derecha (o trasera en perfil)
    if not espaldas:
        if perfil >= 0:
            c.rect(28, hy + 4, 1, 6, c_piel_s)
            c.rect(20, hy + 10, 8, 2, c_piel_s)
        else:
            c.rect(19, hy + 4, 1, 6, c_piel_s)
            c.rect(20, hy + 10, 8, 2, c_piel_s)
        # Sombra sutil de 1 px bajo el sombrero (deja los ojos limpios y luminosos)
        c.rect(19, hy + 2, 10, 1, c_piel_s)
        # Cabello a los costados / patillas suaves (sin tapar los ojos)
        c.rect(18, hy + 2, 1, 5, c_pelo)
        c.rect(29, hy + 2, 1, 5, c_pelo)
        if perfil == 0:
            c.p(18, hy + 3, c_pelo_l)
        elif perfil > 0:
            c.rect(18, hy + 2, 3, 6, c_pelo)
            c.p(19, hy + 3, c_pelo_l)
        else:
            c.rect(27, hy + 2, 3, 6, c_pelo)
            c.p(28, hy + 3, c_pelo_l)
        # Ojos expresivos 2x3 con pupila oscura y brillo blanco (o parpadeo cálido en idle_blink / equipo_3)
        ojos_cerrados = modo_anim in ("idle_blink", "equipo_3")
        if perfil == 0:
            if ojos_cerrados:
                c.line(20, hy + 6, 21, hy + 6, hex_rgba("3b2418"))
                c.line(26, hy + 6, 27, hy + 6, hex_rgba("3b2418"))
            else:
                for ex in (20, 26):
                    c.rect(ex, hy + 5, 2, 3, hex_rgba("241812"))
                    c.p(ex, hy + 5, hex_rgba("ffffff"))
            c.p(19, hy + 8, (235, 128, 114, 145))
            c.p(28, hy + 8, (235, 128, 114, 145))
            c.line(22, hy + 9, 25, hy + 9, hex_rgba("ad5b45"))
        else:
            # Rostro 3/4 limpio mirando hacia el lado de marcha
            e1 = 23 if perfil > 0 else 20
            e2 = 27 if perfil > 0 else 24
            for ex in (e1, e2):
                c.rect(ex, hy + 5, 2, 3, hex_rgba("241812"))
                c.p(ex, hy + 5, hex_rgba("ffffff"))
            c.p(25 if perfil > 0 else 22, hy + 8, (235, 128, 114, 140))
            c.line(24 if perfil > 0 else 21, hy + 9, 26 if perfil > 0 else 23, hy + 9, hex_rgba("ad5b45"))
    else:
        # Espaldas: cabellera completa con brillo
        c.ellipse(24, hy + 6, 6, 6, c_pelo)
        c.rect(19, hy + 3, 10, 9, c_pelo)
        c.line(20, hy + 5, 25, hy + 5, c_pelo_l)
        c.line(21, hy + 8, 26, hy + 8, darken_cool(c_pelo, 0.72))

    # --- SOMBRERO / BOINA / GORRA / PAÑUELO DE CABEZA ---
    if sombrero in ("paja_roja", "paja_verde"):
        cinta = hex_rgba("b53421" if sombrero == "paja_roja" else "3b8a2e")
        cinta_l = lighten_warm(cinta, 0.25)
        # Ala curva con sombreado de paja tejida
        c.ellipse(24, hy + 1, 12, 3, hex_rgba("c99a3e"))
        c.ellipse(24, hy, 11, 2, hex_rgba("f5d67a"))
        c.line(15, hy, 25, hy, hex_rgba("fff0ab"))
        # Copa redondeada con textura de paja y cinta
        c.ellipse(24, hy - 3, 7, 4, hex_rgba("d9aa4c"))
        c.ellipse(23, hy - 4, 5, 3, hex_rgba("fae294"))
        c.line(20, hy - 5, 25, hy - 5, hex_rgba("fff7cc"))
        c.rect(18, hy - 2, 12, 2, cinta)
        c.line(19, hy - 2, 24, hy - 2, cinta_l)
    elif sombrero == "panuelo_luz":
        # Cabello recogido oscuro + vincha/pañuelo verde petróleo + florcita dorada
        c.ellipse(24, hy + 1, 8, 4, c_pelo)
        c.line(19, hy, 25, hy, c_pelo_l)
        c.rect(17, hy, 14, 3, hex_rgba("006e63"))
        c.line(18, hy, 26, hy, hex_rgba("2ac4b3"))
        c.circle(31, hy + 1, 3, hex_rgba("f6b94b"))
        c.p(30, hy, hex_rgba("fff5b8"))
    elif sombrero == "boina":
        c.ellipse(24, hy - 1, 9, 4, hex_rgba("223a57"))
        c.ellipse(23, hy - 2, 7, 3, hex_rgba("365982"))
        c.line(19, hy - 3, 25, hy - 3, hex_rgba("5e8bbd"))
        c.rect(23, hy - 6, 2, 2, hex_rgba("1b2c42"))
    elif sombrero == "gorra":
        c.ellipse(24, hy - 1, 7, 4, hex_rgba("005950"))
        c.ellipse(23, hy - 2, 6, 3, hex_rgba("0d8a7d"))
        c.rect(22, hy - 1, 11, 2, hex_rgba("00423b"))
        c.rect(21, hy - 3, 4, 2, hex_rgba("f6b94b"))

    # Contorno coloreado selectivo profesional (define al personaje sobre cualquier terreno)
    c.sel_out(dark_factor=0.38, alpha_thr=200)
    return c


def _dibujar_retrato_hd(
    nombre: str,
    fondo1: str,
    fondo2: str,
    piel: str,
    piel_s: str,
    pelo: str,
    ropa1: str,
    ropa2: str,
    sombrero: str,
    panuelo: str = "fff4db",
    bigote: bool = False,
) -> None:
    """Retrato pixel art artesanal 48x48 estilo Stardew/RPG cozy con iluminación de 3 puntos."""
    r = Canvas(48, 48)
    # Marco biselado de madera oscura y bronce dorado con esquinas remachadas
    r.rect(0, 0, 48, 48, hex_rgba("241c16"))
    r.rect(1, 1, 46, 46, hex_rgba("c99234"))
    r.line(1, 1, 46, 1, hex_rgba("ffe085"))
    r.line(1, 1, 1, 46, hex_rgba("f0bd59"))
    r.line(1, 46, 46, 46, hex_rgba("785118"))
    r.line(46, 1, 46, 46, hex_rgba("785118"))
    r.rect(2, 2, 44, 44, hex_rgba("1c2026"))

    # Fondo atmosférico suave con luz detrás del personaje
    r.dither_poly([(3, 3), (44, 3), (44, 44), (3, 44)], hex_rgba(fondo1), hex_rgba(fondo2), 0.35)
    r.circle(24, 22, 16, lighten_warm(hex_rgba(fondo1), 0.14))
    r.circle(24, 20, 10, lighten_warm(hex_rgba(fondo1), 0.24))

    c_piel = hex_rgba(piel)
    c_piel_s = hex_rgba(piel_s)
    c_piel_d = darken_cool(c_piel_s, 0.72)
    c_piel_l = lighten_warm(c_piel, 0.24)
    c_pelo = hex_rgba(pelo)
    c_pelo_l = lighten_warm(c_pelo, 0.28)
    c_pelo_d = darken_cool(c_pelo, 0.58)
    c_r1 = hex_rgba(ropa1)
    c_r2 = hex_rgba(ropa2)
    c_rl = lighten_warm(c_r1, 0.22)

    # Hombros y camisa con volumen
    r.poly([(7, 44), (12, 33), (36, 33), (41, 44)], c_r1)
    r.poly([(24, 33), (36, 33), (41, 44), (24, 44)], c_r2)
    r.line(12, 34, 9, 43, c_rl)
    # Pañuelo / cuello de camisa
    cpn = hex_rgba(panuelo)
    r.poly([(17, 33), (31, 33), (24, 40)], cpn)
    r.line(18, 34, 24, 39, lighten_warm(cpn, 0.22))
    r.line(24, 39, 30, 34, darken_cool(cpn, 0.72))

    # Cuello con sombra del mentón
    r.rect(20, 29, 8, 6, c_piel_s)
    r.rect(21, 30, 4, 4, c_piel)
    r.rect(20, 29, 8, 2, c_piel_d)

    # Orejas
    r.ellipse(14, 22, 2, 3, c_piel)
    r.ellipse(34, 22, 2, 3, c_piel_s)

    # Cabello trasero
    r.ellipse(24, 19, 11, 11, c_pelo_d)
    r.ellipse(24, 18, 10, 10, c_pelo)

    # Rostro esculpido (óvalo más estilizado, no círculo plano)
    r.ellipse(24, 21, 9, 10, c_piel)
    # Luz en pómulo y frente izquierda
    r.ellipse(20, 20, 4, 5, c_piel_l)
    # Sombra suave en el borde derecho y mandíbula (sin invadir el ojo derecho)
    r.poly([(29, 15), (33, 18), (32, 27), (27, 30)], c_piel_s)
    r.line(19, 30, 29, 30, c_piel_d)
    # Sombra sutil bajo el sombrero/flequillo
    r.rect(16, 15, 16, 1, c_piel_s)

    # Mechones laterales de cabello redondeados y simétricos con brillo
    r.rect(14, 15, 2, 7, c_pelo)
    r.p(15, 22, c_pelo)
    r.rect(32, 15, 2, 7, c_pelo_d)
    r.p(32, 22, c_pelo_d)
    r.line(15, 16, 15, 21, c_pelo_l)
    r.poly([(15, 14), (22, 13), (29, 14), (33, 15), (31, 16), (23, 15), (16, 16)], c_pelo)
    r.line(18, 14, 25, 14, c_pelo_l)

    # Cejas con carácter
    r.line(17, 18, 21, 18, c_pelo_d)
    r.line(27, 18, 31, 18, c_pelo_d)

    # Ojos expresivos 3x3 con blanco escleral, iris cálido y brillo especular
    for ex in (18, 27):
        r.rect(ex, 20, 3, 3, hex_rgba("221712"))
        r.p(ex, 20, hex_rgba("ffffff"))
        r.p(ex + 2, 22, hex_rgba("6e4730"))
        r.p(ex + 2, 21, hex_rgba("fff5eb"))  # luz sutil

    # Nariz sugerida + rubor cálido + sonrisa amable (o bigote criollo para Ramiro)
    r.p(24, 23, c_piel_s)
    r.p(23, 24, c_piel_s)
    r.rect(16, 24, 3, 2, (238, 128, 114, 135))
    r.rect(29, 24, 3, 2, (238, 128, 114, 135))
    if bigote:
        r.rect(20, 25, 8, 2, c_pelo)
        r.line(21, 25, 26, 25, c_pelo_l)
        r.line(22, 27, 26, 27, hex_rgba("964534"))
    else:
        r.line(21, 27, 27, 27, hex_rgba("a34c38"))
        r.p(20, 26, hex_rgba("a34c38"))
        r.p(28, 26, hex_rgba("a34c38"))
        r.line(22, 28, 26, 28, c_piel_s)

    # Sombreros / pañuelos con volumen curvo y textura
    if sombrero in ("paja_roja", "paja_verde"):
        cinta = hex_rgba("c43d25" if sombrero == "paja_roja" else "3b8a2e")
        r.ellipse(24, 14, 16, 3, hex_rgba("9c7026"))
        r.ellipse(24, 13, 15, 2, hex_rgba("f5d273"))
        r.line(12, 13, 25, 13, hex_rgba("fff2b3"))
        r.ellipse(24, 9, 10, 5, hex_rgba("cfa042"))
        r.ellipse(23, 8, 8, 4, hex_rgba("fae294"))
        r.line(18, 6, 25, 6, hex_rgba("fff7cc"))
        r.rect(15, 10, 18, 2, cinta)
        r.line(16, 10, 24, 10, lighten_warm(cinta, 0.28))
    elif sombrero == "panuelo_luz":
        r.ellipse(24, 12, 11, 5, c_pelo)
        r.line(17, 10, 27, 10, c_pelo_l)
        r.rect(13, 11, 22, 4, hex_rgba("006e63"))
        r.line(14, 11, 30, 11, hex_rgba("30ccb9"))
        r.circle(34, 13, 3, hex_rgba("f6b94b"))
        r.p(33, 12, hex_rgba("fff6bd"))
    elif sombrero == "boina_azul":
        r.ellipse(24, 10, 13, 5, hex_rgba("1b2f47"))
        r.ellipse(24, 10, 12, 4, hex_rgba("2f4e73"))
        r.ellipse(21, 9, 8, 2, hex_rgba("527fb3"))
        r.rect(23, 5, 2, 2, hex_rgba("142233"))
    elif sombrero == "gorra_verde":
        r.ellipse(24, 10, 11, 5, hex_rgba("004d45"))
        r.ellipse(23, 9, 9, 4, hex_rgba("0d8578"))
        r.rect(21, 12, 16, 3, hex_rgba("003b34"))
        r.line(22, 12, 35, 12, hex_rgba("20a899"))
        r.rect(19, 8, 6, 3, hex_rgba("f6b94b"))
        r.p(20, 9, hex_rgba("fff2a6"))

    # Remaches dorados en las 4 esquinas del marco
    for rx, ry in [(3, 3), (44, 3), (3, 44), (44, 44)]:
        r.p(rx, ry, hex_rgba("ffe085"))
    r.save(nombre)


def gen_personajes_y_retratos() -> None:
    # Protagonista (16 frames: avatar + s/n/e/o x 0/1/2 + idle respiración + trabajo 1 y 2)
    _dibujar_persona_full(
        "f5c9a1", "d99e75", "5c3820", "e05b38", "b53c20", "4578a3", "2e5678", "fff4db", "paja_roja"
    ).save("avatar.png")
    _dibujar_persona_full(
        "f5c9a1", "d99e75", "5c3820", "e05b38", "b53c20", "4578a3", "2e5678", "fff4db", "paja_roja",
        modo_anim="idle_respira",
    ).save("avatar_s_idle.png")
    _dibujar_persona_full(
        "f5c9a1", "d99e75", "5c3820", "e05b38", "b53c20", "4578a3", "2e5678", "fff4db", "paja_roja",
        modo_anim="idle_blink",
    ).save("avatar_s_blink.png")
    for w_i in (1, 2, 3, 4):
        _dibujar_persona_full(
            "f5c9a1", "d99e75", "5c3820", "e05b38", "b53c20", "4578a3", "2e5678", "fff4db", "paja_roja",
            modo_anim=f"trabajo_{w_i}",
        ).save(f"avatar_work_{w_i}.png")

    for sufijo, espaldas, perfil in [("s", False, 0), ("n", True, 0), ("e", False, 1), ("o", False, -1)]:
        for paso in (0, 1, 2):
            nombre = f"avatar_{sufijo}.png" if paso == 0 else f"avatar_{sufijo}_{paso}.png"
            _dibujar_persona_full(
                "f5c9a1", "d99e75", "5c3820", "e05b38", "b53c20", "4578a3", "2e5678", "fff4db", "paja_roja",
                espaldas=espaldas, perfil=perfil, paso=paso,
            ).save(nombre)

    # Equipo de La Vuelta (8 sprites: 2 frames animados para cada integrante)
    equipo_specs = [
        ("worker_luz",    ("ebb891", "cc936a", "332218", "fff5de", "decba8", "46637d", "30475c", "006e63", "panuelo_luz"), "mate_luz"),
        ("worker_malena", ("f5c9a4", "d9a17a", "5c341f", "ebdab8", "ccb48a", "4b5d73", "354457", "d4f0a8", "paja_verde"), "delantal_verde"),
        ("worker_ramiro", ("e6b38a", "c99167", "6b6058", "dce6ed", "b5c6d4", "5c4636", "403024", "c9b697", "boina"), "delantal_harina"),
        ("worker_nadia",  ("edb991", "cf976e", "241a16", "f2c459", "cf9e36", "384d63", "263747", "fff4db", "gorra"), "chaleco_flete"),
    ]
    for base_nom, params, acc in equipo_specs:
        _dibujar_persona_full(*params, accesorio=acc, modo_anim="").save(f"{base_nom}.png")
        _dibujar_persona_full(*params, accesorio=acc, modo_anim="equipo_2").save(f"{base_nom}_2.png")
        _dibujar_persona_full(*params, accesorio=acc, modo_anim="equipo_3").save(f"{base_nom}_3.png")
        _dibujar_persona_full(*params, accesorio=acc, modo_anim="equipo_4").save(f"{base_nom}_4.png")

    # 5 Retratos artesanales 48x48
    _dibujar_retrato_hd("portrait_granjero.png", "38633e", "24422c", "f5c9a1", "d99e75", "5c3820", "d95332", "a6361c", "paja_roja", "fff4db")
    _dibujar_retrato_hd("portrait_luz.png",      "225c66", "173e47", "ebb891", "cc936a", "2b1c14", "f2c852", "c99a28", "panuelo_luz", "006e63")
    _dibujar_retrato_hd("portrait_malena.png",   "376b37", "234a27", "f5c9a4", "d9a17a", "5c341f", "579c42", "3b732c", "paja_verde", "fff4db")
    _dibujar_retrato_hd("portrait_ramiro.png",   "5e4936", "3e2f22", "e6b38a", "c99167", "6e6259", "f5ebd6", "cfc1a7", "boina_azul", "d9c49c", bigote=True)
    _dibujar_retrato_hd("portrait_nadia.png",    "6e4230", "4a2b1f", "edb991", "cf976e", "241a16", "cc5233", "993820", "gorra_verde", "f6b94b")
