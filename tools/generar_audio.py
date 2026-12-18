"""Generador profesional determinista de banda sonora polifónica estéreo, ambientes y SFX
para Entre Acequias (v3.5.0 · Edición Sinfonía del Valle).
Usa únicamente biblioteca estándar de Python + tools/dsp_audio.py (32 kHz, 16-bit PCM Estéreo).
Salida: godot_project/assets/audio/*.wav (20 archivos WAV estéreo con loops circulares sin clic).
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

ROOT_TOOLS = Path(__file__).resolve().parent
if str(ROOT_TOOLS) not in sys.path:
    sys.path.insert(0, str(ROOT_TOOLS))

from dsp_audio import (  # noqa: E402
    RNG,
    SR,
    BusEstereo,
    acorde_rasgueado,
    bajo_criollo,
    bombo_aro,
    bombo_parche,
    celesta_campana,
    charango_nota,
    guitarra_nylon,
    lecho_acequia_estereo,
    marimba_madera,
    nota_hz,
    pad_bandoneon,
    quena_flauta,
    trino_pajaro,
)

OUT = ROOT_TOOLS.parent / "godot_project" / "assets" / "audio"


# =============================================================================
# COMPOSITOR POLIFÓNICO DE FOLCLORE COZY DEL ALTO VALLE (8 compases = 24.0 s)
# =============================================================================

def _componer_pieza(
    nombre_archivo: str,
    progresion: list[dict],
    melodia: list[tuple[float, str, float]],
    contramelodia: list[tuple[float, str, float]],
    estilo: str = "zamba",
    amp_bombo: float = 0.20,
    amp_pad: float = 0.085,
    amp_flauta: float = 0.17,
    amp_charango: float = 0.12,
    amp_agua: float = 0.020,
    reverb_wet: float = 0.26,
    reverb_rt60: float = 1.25,
    seed: int = 1000,
) -> None:
    """Compone un loop estéreo polifónico de 8 compases (3.0 s por compás -> 24.0 s exactos).
    Cada compás se subdivide en 6 corcheas (6/8 folclórico: 0.50 s cada corchea, o 3/4 vals).
    """
    compas = 3.0
    corchea = compas / 6.0  # 0.50 s
    dur_total = compas * len(progresion)  # 24.0 s
    bus = BusEstereo(dur_total, circular=True)

    parche = bombo_parche(amp_bombo)
    parche_suave = bombo_parche(amp_bombo * 0.62)
    aro = bombo_aro(amp_bombo * 0.72)

    for idx_c, ac in enumerate(progresion):
        t0 = idx_c * compas
        bajo1: str = ac["bajo"]
        bajo2: str = ac.get("bajo2", bajo1)
        acorde: list[str] = ac["acorde"]
        arp: list[str] = ac["arp"]
        pad_n: list[str] = ac.get("pad", acorde[1:])

        # 1. Colchón cálido de bandoneón / acordeón (respira cada compás, centrado-abierto)
        if amp_pad > 0.0:
            seg_pad = pad_bandoneon(pad_n, compas * 1.05, amp=amp_pad)
            bus.sumar_mono(t0, seg_pad, 1.0, pan=0.06 if idx_c % 2 == 0 else -0.06)

        # 2. Bajo criollo / guitarrón (ancla armónica cálida)
        if estilo == "vals":
            bus.sumar_mono(t0 + 0.0, bajo_criollo(nota_hz(bajo1), 1.9, 0.30), 1.0, -0.05)
            bus.sumar_mono(t0 + 2.0, bajo_criollo(nota_hz(bajo2), 1.0, 0.22), 1.0, -0.05)
        elif estilo == "chacarera":
            bus.sumar_mono(t0 + 0.0, bajo_criollo(nota_hz(bajo1), 1.3, 0.30), 1.0, -0.04)
            bus.sumar_mono(t0 + 2.0 * corchea, bajo_criollo(nota_hz(bajo2), 0.9, 0.23), 1.0, -0.04)
            bus.sumar_mono(t0 + 4.0 * corchea, bajo_criollo(nota_hz(bajo1), 1.0, 0.27), 1.0, -0.04)
        else:  # zamba 6/8
            bus.sumar_mono(t0 + 0.0, bajo_criollo(nota_hz(bajo1), 1.7, 0.30), 1.0, -0.05)
            bus.sumar_mono(t0 + 3.0 * corchea, bajo_criollo(nota_hz(bajo2), 1.4, 0.24), 1.0, -0.05)

        # 3. Guitarra criolla de nylon (rasgueo folclórico + arpegio cálido a izquierda)
        if estilo == "vals":
            # Arpegio de cámara en 3/4 con rasgueo delicado en tiempos 2 y 3
            for k_a, nom_a in enumerate(arp):
                bus.sumar_mono(
                    t0 + k_a * corchea,
                    guitarra_nylon(nota_hz(nom_a), 1.35, 0.16, brillo=0.45, seed=seed + idx_c * 31 + k_a),
                    1.0,
                    -0.32,
                )
            acorde_rasgueado(bus, t0 + 2.0 * corchea, acorde[1:], 1.1, amp=0.095, pan=-0.28, brillo=0.42, seed=seed + idx_c * 5)
            acorde_rasgueado(bus, t0 + 4.0 * corchea, acorde[1:], 1.0, amp=0.085, pan=-0.28, hacia_abajo=False, brillo=0.40, seed=seed + idx_c * 7)
        elif estilo == "chacarera":
            acorde_rasgueado(bus, t0 + 0.0, acorde, 1.15, amp=0.145, pan=-0.34, brillo=0.58, seed=seed + idx_c * 11)
            acorde_rasgueado(bus, t0 + 2.0 * corchea, acorde[1:], 0.85, amp=0.115, pan=-0.30, hacia_abajo=False, brillo=0.60, seed=seed + idx_c * 13)
            acorde_rasgueado(bus, t0 + 3.0 * corchea, acorde, 1.05, amp=0.135, pan=-0.34, brillo=0.56, seed=seed + idx_c * 17)
            acorde_rasgueado(bus, t0 + 5.0 * corchea, acorde[1:], 0.70, amp=0.100, pan=-0.28, hacia_abajo=False, brillo=0.55, seed=seed + idx_c * 19)
        else:  # zamba luminosa o nostálgica
            acorde_rasgueado(bus, t0 + 0.0, acorde, 1.55, amp=0.14, pan=-0.36, brillo=0.50, paso_strum=0.020, seed=seed + idx_c * 11)
            acorde_rasgueado(bus, t0 + 2.5 * corchea, acorde[1:], 1.1, amp=0.095, pan=-0.32, hacia_abajo=False, brillo=0.46, seed=seed + idx_c * 13)
            acorde_rasgueado(bus, t0 + 4.0 * corchea, acorde, 1.2, amp=0.115, pan=-0.34, brillo=0.48, paso_strum=0.018, seed=seed + idx_c * 17)

        # 4. Charango / arpegio agudo cristalino (paneado a la derecha para apertura estéreo)
        if amp_charango > 0.0:
            for k_a, nom_a in enumerate(arp):
                t_a = t0 + k_a * corchea
                if estilo == "vals":
                    # Celesta delicada en vals de invierno
                    if k_a in (0, 2, 4):
                        bus.sumar_mono(t_a, celesta_campana(nota_hz(nom_a) * 2.0, 1.4, amp_charango * 0.75), 1.0, 0.36)
                else:
                    vel = 1.0 if k_a in (0, 3) else 0.74
                    bus.sumar_mono(
                        t_a,
                        charango_nota(nota_hz(nom_a), 0.95, amp_charango * vel, seed=seed + 500 + idx_c * 23 + k_a),
                        1.0,
                        0.38,
                    )

        # 5. Bombo legüero criollo (ritmo orgánico de zamba / chacarera mansa)
        if amp_bombo > 0.0:
            if estilo == "chacarera":
                bus.sumar_mono(t0 + 0.0 * corchea, aro, 1.0, 0.14)
                bus.sumar_mono(t0 + 2.0 * corchea, parche_suave, 1.0, 0.04)
                bus.sumar_mono(t0 + 3.0 * corchea, aro, 0.95, 0.14)
                bus.sumar_mono(t0 + 4.0 * corchea, parche, 1.0, 0.04)
                bus.sumar_mono(t0 + 5.0 * corchea, parche_suave, 0.85, 0.04)
            elif estilo == "zamba":
                bus.sumar_mono(t0 + 0.0 * corchea, parche, 1.0, 0.05)
                bus.sumar_mono(t0 + 2.0 * corchea, aro, 0.85, 0.16)
                bus.sumar_mono(t0 + 3.0 * corchea, parche_suave, 0.85, 0.05)
                bus.sumar_mono(t0 + 4.0 * corchea, parche, 0.92, 0.05)
                bus.sumar_mono(t0 + 5.0 * corchea, aro, 0.70, 0.16)

    # 6. Melodía principal cantable en Quena / Flauta dulce (con respiro, vibrato y fraseo A+B)
    for k_m, (pos_corchea, nom, dur_corcheas) in enumerate(melodia):
        t_m = pos_corchea * corchea
        dur_m = dur_corcheas * corchea * 0.98
        bus.sumar_mono(
            t_m,
            quena_flauta(nota_hz(nom), dur_m, amp=amp_flauta, vibrato_prof=0.008, seed=seed + 900 + k_m * 13),
            1.0,
            pan=0.14,
        )

    # 7. Contramelodía / respuesta en Guitarra solista o Celesta (paneada suave a izquierda)
    for k_cm, (pos_corchea, nom, dur_corcheas) in enumerate(contramelodia):
        t_cm = pos_corchea * corchea
        dur_cm = dur_corcheas * corchea
        if estilo == "vals":
            seg_cm = celesta_campana(nota_hz(nom), dur_cm * 1.15, amp=0.115)
        else:
            seg_cm = guitarra_nylon(nota_hz(nom), dur_cm * 1.2, amp=0.145, brillo=0.68, seed=seed + 1300 + k_cm * 17)
        bus.sumar_mono(t_cm, seg_cm, 1.0, pan=-0.18)

    # 8. Sutil lecho de acequia del Alto Valle integrado antes de reverb
    if amp_agua > 0.0:
        agL, agR = lecho_acequia_estereo(dur_total, amp=amp_agua, seed=seed + 77)
        bus.sumar_estereo(0.0, agL, agR, 1.0)

    # 9. Reverb estéreo de sala cálida (circular: 0 saltos al loopeear) + Masterización
    bus.aplicar_reverb_schroeder(mezcla_wet=reverb_wet, rt60=reverb_rt60)
    bus.masterizar_y_guardar(OUT / nombre_archivo, pico_objetivo=0.84)


def gen_banda_sonora() -> None:
    # -------------------------------------------------------------------------
    # 1. PRIMAVERA · Zamba luminosa en Sol Mayor (manzanos en flor, alegre y serena)
    # -------------------------------------------------------------------------
    prog_prim = [
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["G4", "B4", "D5", "B4", "G4", "D4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F#4"], "arp": ["F#4", "A4", "D5", "A4", "F#4", "D4"], "pad": ["D3", "F#3", "A3"]},
        {"bajo": "E2", "bajo2": "B2", "acorde": ["E3", "B3", "E4", "G4"], "arp": ["G4", "B4", "E5", "B4", "G4", "E4"], "pad": ["E3", "G3", "B3"]},
        {"bajo": "C2", "bajo2": "G2", "acorde": ["C3", "G3", "C4", "E4"], "arp": ["E4", "G4", "C5", "G4", "E4", "C4"], "pad": ["C3", "E3", "G3"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["B4", "D5", "G5", "D5", "B4", "G4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C4", "E4", "G4"], "arp": ["E4", "A4", "C5", "A4", "G4", "E4"], "pad": ["A3", "C4", "E4"]},
        {"bajo": "C2", "bajo2": "G2", "acorde": ["C3", "G3", "C4", "E4"], "arp": ["G4", "C5", "E5", "C5", "G4", "E4"], "pad": ["C3", "E3", "G3"]},
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "C4", "F#4"], "arp": ["A4", "D5", "F#5", "D5", "C5", "A4"], "pad": ["D3", "F#3", "C4"]},
    ]
    mel_prim = [
        # Frase A (compases 0..3)
        (0.0, "B4", 2.0), (2.0, "D5", 1.0), (3.0, "G5", 2.0), (5.0, "F#5", 1.0),
        (6.0, "F#5", 2.0), (8.0, "E5", 1.0), (9.0, "D5", 2.5),
        (12.0, "E5", 2.0), (14.0, "D5", 1.0), (15.0, "B4", 2.0), (17.0, "G4", 1.0),
        (18.0, "A4", 1.5), (19.5, "B4", 1.5), (21.0, "C5", 2.5),
        # Frase B (compases 4..7 — clímax dulce y resolución)
        (24.0, "D5", 2.0), (26.0, "G5", 1.0), (27.0, "A5", 2.0), (29.0, "G5", 1.0),
        (30.0, "E5", 2.0), (32.0, "C5", 1.0), (33.0, "D5", 2.0), (35.0, "E5", 1.0),
        (36.0, "G5", 2.0), (38.0, "E5", 1.0), (39.0, "D5", 1.5), (40.5, "C5", 1.5),
        (42.0, "B4", 1.5), (43.5, "A4", 1.5), (45.0, "A4", 2.5),
    ]
    contra_prim = [
        (3.0, "B4", 1.5), (10.5, "A4", 1.5), (15.0, "G4", 1.5), (22.5, "G4", 1.5),
        (27.0, "D5", 1.5), (34.5, "C5", 1.5), (40.5, "G4", 1.5), (46.5, "F#4", 1.5),
    ]
    _componer_pieza(
        "musica_primavera.wav", prog_prim, mel_prim, contra_prim,
        estilo="zamba", amp_bombo=0.19, amp_pad=0.085, amp_flauta=0.175,
        amp_charango=0.125, amp_agua=0.022, reverb_wet=0.25, reverb_rt60=1.20, seed=1101,
    )

    # -------------------------------------------------------------------------
    # 2. VERANO · Chacarera mansa soleada en Re Mayor (viva, cálida, rítmica)
    # -------------------------------------------------------------------------
    prog_ver = [
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F#4"], "arp": ["D4", "F#4", "A4", "D5", "A4", "F#4"], "pad": ["D3", "F#3", "A3"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C#4", "E4", "A4"], "arp": ["E4", "A4", "C#5", "E5", "C#5", "A4"], "pad": ["A3", "C#4", "E4"]},
        {"bajo": "B2", "bajo2": "F#2", "acorde": ["B3", "D4", "F#4", "B4"], "arp": ["F#4", "B4", "D5", "B4", "F#4", "D4"], "pad": ["B3", "D4", "F#4"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["G4", "B4", "D5", "G5", "D5", "B4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F#4"], "arp": ["F#4", "A4", "D5", "F#5", "D5", "A4"], "pad": ["D3", "F#3", "A3"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["G4", "B4", "D5", "B4", "G4", "D4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "E2", "bajo2": "B2", "acorde": ["E3", "G3", "B3", "E4"], "arp": ["G4", "B4", "E5", "B4", "G4", "E4"], "pad": ["E3", "G3", "B3"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C#4", "E4", "G4"], "arp": ["A4", "C#5", "E5", "G5", "E5", "C#5"], "pad": ["A3", "C#4", "G4"]},
    ]
    mel_ver = [
        (0.0, "F#5", 1.5), (1.5, "E5", 1.5), (3.0, "D5", 1.5), (4.5, "A4", 1.5),
        (6.0, "C#5", 2.0), (8.0, "E5", 1.0), (9.0, "A5", 2.5),
        (12.0, "F#5", 2.0), (14.0, "D5", 1.0), (15.0, "B4", 2.0), (17.0, "D5", 1.0),
        (18.0, "E5", 1.5), (19.5, "D5", 1.5), (21.0, "B4", 2.5),
        (24.0, "A4", 1.5), (25.5, "D5", 1.5), (27.0, "F#5", 2.0), (29.0, "A5", 1.0),
        (30.0, "G5", 2.0), (32.0, "F#5", 1.0), (33.0, "D5", 2.0), (35.0, "B4", 1.0),
        (36.0, "E5", 2.0), (38.0, "G5", 1.0), (39.0, "F#5", 1.5), (40.5, "E5", 1.5),
        (42.0, "E5", 2.0), (44.0, "C#5", 1.0), (45.0, "E5", 2.5),
    ]
    contra_ver = [
        (2.0, "A4", 1.5), (10.0, "E5", 1.5), (16.0, "F#4", 1.5), (22.0, "G4", 1.5),
        (28.0, "D5", 1.5), (34.0, "B4", 1.5), (40.0, "B4", 1.5), (46.0, "C#5", 1.5),
    ]
    _componer_pieza(
        "musica_verano.wav", prog_ver, mel_ver, contra_ver,
        estilo="chacarera", amp_bombo=0.23, amp_pad=0.075, amp_flauta=0.17,
        amp_charango=0.145, amp_agua=0.016, reverb_wet=0.22, reverb_rt60=1.05, seed=2202,
    )

    # -------------------------------------------------------------------------
    # 3. OTOÑO · Zamba nostálgica en Re menor (álamos dorados, bandoneón cálido)
    # -------------------------------------------------------------------------
    prog_oto = [
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F4"], "arp": ["D4", "F4", "A4", "D5", "A4", "F4"], "pad": ["D3", "F3", "A3"]},
        {"bajo": "F2", "bajo2": "C3", "acorde": ["F3", "C4", "F4", "A4"], "arp": ["F4", "A4", "C5", "A4", "F4", "C4"], "pad": ["F3", "A3", "C4"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "Bb3", "D4", "G4"], "arp": ["G4", "Bb4", "D5", "Bb4", "G4", "D4"], "pad": ["G3", "Bb3", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C#4", "E4", "G4"], "arp": ["E4", "A4", "C#5", "A4", "G4", "E4"], "pad": ["A3", "C#4", "G4"]},
        {"bajo": "Bb2", "bajo2": "F2", "acorde": ["Bb3", "D4", "F4", "A4"], "arp": ["F4", "Bb4", "D5", "Bb4", "F4", "D4"], "pad": ["Bb3", "D4", "F4"]},
        {"bajo": "F2", "bajo2": "C3", "acorde": ["F3", "A3", "C4", "F4"], "arp": ["A4", "C5", "F5", "C5", "A4", "F4"], "pad": ["F3", "A3", "C4"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "Bb3", "D4", "F4"], "arp": ["G4", "Bb4", "D5", "C5", "Bb4", "G4"], "pad": ["G3", "Bb3", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "E4", "G4", "C#5"], "arp": ["A4", "C#5", "E5", "C#5", "A4", "G4"], "pad": ["A3", "C#4", "E4"]},
    ]
    mel_oto = [
        (0.0, "A4", 2.0), (2.0, "D5", 1.0), (3.0, "F5", 2.0), (5.0, "E5", 1.0),
        (6.0, "C5", 2.5), (9.0, "A4", 2.5),
        (12.0, "Bb4", 2.0), (14.0, "D5", 1.0), (15.0, "G5", 2.0), (17.0, "F5", 1.0),
        (18.0, "E5", 3.0), (21.0, "C#5", 2.5),
        (24.0, "D5", 2.0), (26.0, "F5", 1.0), (27.0, "A5", 2.0), (29.0, "G5", 1.0),
        (30.0, "F5", 2.0), (32.0, "E5", 1.0), (33.0, "C5", 2.5),
        (36.0, "D5", 2.0), (38.0, "Bb4", 1.0), (39.0, "A4", 1.5), (40.5, "G4", 1.5),
        (42.0, "A4", 2.5), (45.0, "C#5", 2.5),
    ]
    contra_oto = [
        (3.0, "D5", 2.0), (9.0, "F4", 2.0), (15.0, "Bb4", 2.0), (21.0, "A4", 2.0),
        (27.0, "F5", 2.0), (33.0, "A4", 2.0), (39.0, "G4", 2.0), (45.0, "E4", 2.0),
    ]
    _componer_pieza(
        "musica_otono.wav", prog_oto, mel_oto, contra_oto,
        estilo="zamba", amp_bombo=0.16, amp_pad=0.125, amp_flauta=0.18,
        amp_charango=0.095, amp_agua=0.020, reverb_wet=0.30, reverb_rt60=1.40, seed=3303,
    )

    # -------------------------------------------------------------------------
    # 4. INVIERNO · Vals patagónico íntimo en La menor / Do (guitarra + celesta + fuelle)
    # -------------------------------------------------------------------------
    prog_inv = [
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C4", "E4", "A4"], "arp": ["A3", "E4", "A4", "C5", "E4", "A4"], "pad": ["A3", "C4", "E4"]},
        {"bajo": "F2", "bajo2": "C3", "acorde": ["F3", "A3", "C4", "E4"], "arp": ["F3", "C4", "F4", "A4", "E4", "C4"], "pad": ["F3", "A3", "E4"]},
        {"bajo": "C2", "bajo2": "G2", "acorde": ["C3", "G3", "C4", "E4"], "arp": ["C4", "G4", "C5", "E5", "G4", "C4"], "pad": ["C3", "E3", "G3"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["G3", "D4", "G4", "B4", "D4", "G4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F4"], "arp": ["D4", "A4", "D5", "F5", "A4", "D4"], "pad": ["D3", "F3", "A3"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C4", "E4", "G4"], "arp": ["A3", "E4", "A4", "C5", "G4", "E4"], "pad": ["A3", "C4", "G4"]},
        {"bajo": "F2", "bajo2": "C3", "acorde": ["F3", "A3", "C4", "E4"], "arp": ["F3", "C4", "A4", "C5", "A4", "C4"], "pad": ["F3", "A3", "C4"]},
        {"bajo": "E2", "bajo2": "B2", "acorde": ["E3", "G#3", "B3", "D4"], "arp": ["E3", "B3", "E4", "G#4", "B4", "E4"], "pad": ["E3", "G#3", "B3"]},
    ]
    mel_inv = [
        (0.0, "E5", 2.5), (3.0, "C5", 1.5), (4.5, "B4", 1.5),
        (6.0, "A4", 3.0), (9.0, "C5", 2.5),
        (12.0, "G5", 2.5), (15.0, "E5", 1.5), (16.5, "D5", 1.5),
        (18.0, "D5", 3.5),
        (24.0, "F5", 2.5), (27.0, "E5", 1.5), (28.5, "D5", 1.5),
        (30.0, "C5", 3.0), (33.0, "B4", 2.5),
        (36.0, "A4", 2.5), (39.0, "C5", 1.5), (40.5, "B4", 1.5),
        (42.0, "B4", 4.5),
    ]
    contra_inv = [
        (2.0, "A5", 2.0), (8.0, "E5", 2.0), (14.0, "C6", 2.0), (20.0, "B5", 2.0),
        (26.0, "A5", 2.0), (32.0, "G5", 2.0), (38.0, "F5", 2.0), (44.0, "E5", 2.0),
    ]
    _componer_pieza(
        "musica_invierno.wav", prog_inv, mel_inv, contra_inv,
        estilo="vals", amp_bombo=0.0, amp_pad=0.115, amp_flauta=0.155,
        amp_charango=0.12, amp_agua=0.012, reverb_wet=0.34, reverb_rt60=1.60, seed=4404,
    )

    # -------------------------------------------------------------------------
    # 5. TEMA PRINCIPAL DEL VALLE (Suite La Vuelta · Menú Showcase, Re Mayor)
    # -------------------------------------------------------------------------
    prog_valle = [
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F#4"], "arp": ["D4", "F#4", "A4", "D5", "A4", "F#4"], "pad": ["D3", "F#3", "A3"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["G4", "B4", "D5", "B4", "G4", "D4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C#4", "E4", "A4"], "arp": ["E4", "A4", "C#5", "A4", "E4", "C#4"], "pad": ["A3", "C#4", "E4"]},
        {"bajo": "D2", "bajo2": "A2", "acorde": ["D3", "A3", "D4", "F#4"], "arp": ["F#4", "A4", "D5", "A4", "F#4", "D4"], "pad": ["D3", "F#3", "A3"]},
        {"bajo": "B2", "bajo2": "F#2", "acorde": ["B3", "D4", "F#4", "B4"], "arp": ["F#4", "B4", "D5", "B4", "F#4", "D4"], "pad": ["B3", "D4", "F#4"]},
        {"bajo": "G2", "bajo2": "D3", "acorde": ["G3", "B3", "D4", "G4"], "arp": ["G4", "B4", "D5", "G5", "D5", "B4"], "pad": ["G3", "B3", "D4"]},
        {"bajo": "E2", "bajo2": "B2", "acorde": ["E3", "G3", "B3", "E4"], "arp": ["G4", "B4", "E5", "B4", "G4", "E4"], "pad": ["E3", "G3", "B3"]},
        {"bajo": "A2", "bajo2": "E3", "acorde": ["A3", "C#4", "E4", "G4"], "arp": ["A4", "C#5", "E5", "C#5", "A4", "G4"], "pad": ["A3", "C#4", "G4"]},
    ]
    mel_valle = [
        (0.0, "A4", 1.5), (1.5, "D5", 1.5), (3.0, "F#5", 2.5),
        (6.0, "G5", 2.0), (8.0, "F#5", 1.0), (9.0, "D5", 2.5),
        (12.0, "E5", 2.0), (14.0, "F#5", 1.0), (15.0, "E5", 1.5), (16.5, "C#5", 1.5),
        (18.0, "D5", 4.5),
        (24.0, "F#5", 2.0), (26.0, "A5", 1.0), (27.0, "B5", 2.0), (29.0, "A5", 1.0),
        (30.0, "G5", 2.0), (32.0, "F#5", 1.0), (33.0, "D5", 2.5),
        (36.0, "E5", 2.0), (38.0, "G5", 1.0), (39.0, "F#5", 1.5), (40.5, "D5", 1.5),
        (42.0, "E5", 4.5),
    ]
    contra_valle = [
        (3.0, "D5", 2.0), (9.0, "B4", 2.0), (15.0, "A4", 2.0), (21.0, "A4", 2.0),
        (27.0, "F#5", 2.0), (33.0, "B4", 2.0), (39.0, "B4", 2.0), (45.0, "C#5", 2.0),
    ]
    _componer_pieza(
        "musica_valle.wav", prog_valle, mel_valle, contra_valle,
        estilo="zamba", amp_bombo=0.20, amp_pad=0.105, amp_flauta=0.18,
        amp_charango=0.125, amp_agua=0.022, reverb_wet=0.28, reverb_rt60=1.30, seed=5505,
    )


# =============================================================================
# PAISAJES SONOROS NATURALES DE AMBIENTE (LOOPS ESTÉREO CIRCULARES)
# =============================================================================

def gen_ambientes() -> None:
    # 1. Ambiente de día en el Alto Valle (12 s): acequia cristalina + brisa + aves lejanas
    dur_d = 12.0
    bus_d = BusEstereo(dur_d, circular=True)
    agL, agR = lecho_acequia_estereo(dur_d, amp=0.18, seed=6101)
    bus_d.sumar_estereo(0.0, agL, agR, 1.0)
    # Cantos suaves y distantes de aves en estéreo
    bus_d.sumar_mono(1.4, trino_pajaro(1680.0, 2320.0, 0.14, 0.085), 1.0, -0.55)
    bus_d.sumar_mono(1.62, trino_pajaro(1850.0, 2550.0, 0.16, 0.075), 1.0, -0.52)
    bus_d.sumar_mono(6.2, trino_pajaro(1420.0, 1980.0, 0.15, 0.070), 1.0, 0.62)
    bus_d.sumar_mono(6.42, trino_pajaro(1600.0, 2240.0, 0.13, 0.065), 1.0, 0.58)
    bus_d.sumar_mono(9.8, trino_pajaro(1950.0, 2680.0, 0.12, 0.060), 1.0, -0.30)
    bus_d.aplicar_reverb_schroeder(mezcla_wet=0.30, rt60=1.1)
    bus_d.masterizar_y_guardar(OUT / "amb_valle_dia.wav", pico_objetivo=0.45)

    # 2. Lluvia mansa sobre la chacra (10 s): cortina de lluvia estéreo + gotitas orgánicas
    dur_l = 10.0
    bus_l = BusEstereo(dur_l, circular=True)
    rngL = RNG(7101)
    rngR = RNG(7207)
    n = bus_l.n
    pL1 = pL2 = pR1 = pR2 = 0.0
    cL = [0.0] * n
    cR = [0.0] * n
    for i in range(n):
        u = i / n
        rL = rngL.next_f()
        rR = rngR.next_f()
        pL1 = pL1 * 0.72 + rL * 0.28
        pL2 = pL2 * 0.94 + pL1 * 0.06
        pR1 = pR1 * 0.72 + rR * 0.28
        pR2 = pR2 * 0.94 + pR1 * 0.06
        ola = 0.85 + 0.15 * math.sin(2.0 * math.pi * u * 2.0)
        cL[i] = (pL1 - pL2 * 0.65) * 0.28 * ola
        cR[i] = (pR1 - pR2 * 0.65) * 0.28 * ola
    xf = int(SR * 0.35)
    for k in range(xf):
        t = k / xf
        cL[k] = cL[k] * t + cL[n - xf + k] * (1.0 - t)
        cR[k] = cR[k] * t + cR[n - xf + k] * (1.0 - t)
    bus_l.sumar_estereo(0.0, cL, cR, 1.0)
    # 28 gotitas aisladas cayendo sobre hojas/acequia
    rng_g = RNG(7333)
    for g_i in range(28):
        tg = (g_i / 28.0) * dur_l + abs(rng_g.next_f()) * 0.20
        fg = 580.0 + abs(rng_g.next_f()) * 640.0
        ng = int(SR * 0.07)
        gota = [math.sin(2.0 * math.pi * (fg + 420.0 * (k / SR)) * (k / SR)) * math.exp(-42.0 * (k / SR)) * 0.12 for k in range(ng)]
        bus_l.sumar_mono(tg, gota, 1.0, rng_g.next_f() * 0.8)
    bus_l.masterizar_y_guardar(OUT / "amb_lluvia.wav", pico_objetivo=0.52)


# =============================================================================
# 13 EFECTOS DE SONIDO (SFX) MULTICAPA ESTÉREO DE NIVEL PROFESIONAL
# =============================================================================

def gen_sfx() -> None:
    # 1. Sembrar: tierra removida + gotita + dos notas cálidas de marimba
    b = BusEstereo(0.36, circular=False)
    rng = RNG(9101)
    lp = 0.0
    tierra = []
    for i in range(int(SR * 0.18)):
        t = i / SR
        lp = lp * 0.80 + rng.next_f() * 0.20
        tierra.append(lp * min(1.0, t / 0.01) * math.exp(-16.0 * t) * 0.36)
    b.sumar_mono(0.0, tierra, 1.0, -0.1)
    b.sumar_mono(0.03, marimba_madera(nota_hz("D4"), 0.14, 0.28), 1.0, -0.15)
    b.sumar_mono(0.11, marimba_madera(nota_hz("A4"), 0.18, 0.30), 1.0, 0.15)
    b.aplicar_reverb_schroeder(0.16, 0.45)
    b.masterizar_y_guardar(OUT / "sfx_sembrar.wav", 0.80)

    # 2. Moneda: doble tintineo metálico cristalino + acorde agudo brillante
    b = BusEstereo(0.46, circular=False)
    b.sumar_mono(0.00, celesta_campana(nota_hz("B5"), 0.24, 0.38), 1.0, -0.18)
    b.sumar_mono(0.075, celesta_campana(nota_hz("E6"), 0.34, 0.42), 1.0, 0.18)
    b.sumar_mono(0.02, guitarra_nylon(nota_hz("E5"), 0.26, 0.18, brillo=0.80, seed=12), 1.0, 0.0)
    b.aplicar_reverb_schroeder(0.20, 0.65)
    b.masterizar_y_guardar(OUT / "sfx_moneda.wav", 0.82)

    # 3. Construir: doble golpe de martillo sobre madera firme + acorde de cierre cálido
    b = BusEstereo(0.48, circular=False)
    b.sumar_mono(0.00, bombo_parche(0.32), 1.0, -0.12)
    b.sumar_mono(0.00, bombo_aro(0.42), 1.0, -0.18)
    b.sumar_mono(0.12, bombo_parche(0.26), 1.0, 0.12)
    b.sumar_mono(0.12, bombo_aro(0.48), 1.0, 0.18)
    acorde_rasgueado(b, 0.19, ["D4", "F#4", "A4"], 0.28, amp=0.18, pan=0.0, paso_strum=0.014, seed=44)
    b.aplicar_reverb_schroeder(0.18, 0.55)
    b.masterizar_y_guardar(OUT / "sfx_construir.wav", 0.84)

    # 4. Clic UI: toque corto y elegante de madera noble (nada metálico ni invasivo)
    b = BusEstereo(0.09, circular=False)
    b.sumar_mono(0.0, marimba_madera(nota_hz("G5"), 0.075, 0.32), 1.0, 0.0)
    b.masterizar_y_guardar(OUT / "sfx_clic.wav", 0.62)

    # 5. Agua / riego: 3 burbujas ascendentes cristalinas + chapoteo suave
    b = BusEstereo(0.42, circular=False)
    agL, agR = lecho_acequia_estereo(0.34, amp=0.22, seed=9202)
    for k in range(len(agL)):
        env = math.exp(-7.5 * (k / SR))
        agL[k] *= env
        agR[k] *= env
    b.sumar_estereo(0.0, agL, agR, 1.0)
    for off, f0, pan_g in [(0.02, 460.0, -0.22), (0.09, 640.0, 0.12), (0.17, 860.0, 0.25)]:
        ng = int(SR * 0.12)
        gota = [math.sin(2.0 * math.pi * (f0 + 520.0 * (k / SR)) * (k / SR)) * math.exp(-24.0 * (k / SR)) * 0.34 for k in range(ng)]
        b.sumar_mono(off, gota, 1.0, pan_g)
    b.aplicar_reverb_schroeder(0.20, 0.55)
    b.masterizar_y_guardar(OUT / "sfx_agua.wav", 0.80)

    # 6. Éxito / entrega: arpegio cálido de guitarra + celesta en Re mayor 9ª
    b = BusEstereo(0.92, circular=False)
    for off, nom, pan_n in [(0.00, "D4", -0.25), (0.07, "F#4", -0.10), (0.14, "A4", 0.10), (0.21, "E5", 0.22), (0.28, "F#5", 0.0)]:
        b.sumar_mono(off, guitarra_nylon(nota_hz(nom), 0.58, 0.24, brillo=0.70, seed=55 + int(off * 100)), 1.0, pan_n)
        b.sumar_mono(off + 0.01, celesta_campana(nota_hz(nom) * 2.0, 0.52, 0.16), 1.0, -pan_n)
    b.aplicar_reverb_schroeder(0.28, 0.95)
    b.masterizar_y_guardar(OUT / "sfx_exito.wav", 0.84)

    # 7. Ave del Alto Valle: trino natural en 3 frases cristalinas con aire estéreo
    b = BusEstereo(0.58, circular=False)
    b.sumar_mono(0.02, trino_pajaro(1520.0, 2240.0, 0.13, 0.30), 1.0, -0.25)
    b.sumar_mono(0.17, trino_pajaro(1780.0, 2620.0, 0.15, 0.32), 1.0, 0.10)
    b.sumar_mono(0.35, trino_pajaro(1640.0, 2380.0, 0.14, 0.26), 1.0, 0.28)
    b.aplicar_reverb_schroeder(0.24, 0.75)
    b.masterizar_y_guardar(OUT / "sfx_ave.wav", 0.76)

    # 8. Lluvia: brisa húmeda + gotitas cristalinas al cambiar clima
    b = BusEstereo(0.80, circular=False)
    rng = RNG(9303)
    lpL = lpR = 0.0
    mL = []
    mR = []
    for i in range(int(SR * 0.75)):
        t = i / SR
        lpL = lpL * 0.78 + rng.next_f() * 0.22
        lpR = lpR * 0.78 + rng.next_f() * 0.22
        env = min(1.0, t / 0.10) * math.exp(-2.8 * max(0.0, t - 0.15))
        mL.append(lpL * env * 0.38)
        mR.append(lpR * env * 0.38)
    b.sumar_estereo(0.0, mL, mR, 1.0)
    b.sumar_mono(0.18, celesta_campana(nota_hz("A5"), 0.26, 0.14), 1.0, -0.25)
    b.sumar_mono(0.32, celesta_campana(nota_hz("E6"), 0.28, 0.12), 1.0, 0.25)
    b.masterizar_y_guardar(OUT / "sfx_lluvia.wav", 0.76)

    # 9. NUEVO · Cosecha: rasgado fresco + arpegio luminoso de charango y celesta
    b = BusEstereo(0.55, circular=False)
    rng = RNG(9404)
    lp = 0.0
    hoja = []
    for i in range(int(SR * 0.14)):
        t = i / SR
        lp = lp * 0.65 + rng.next_f() * 0.35
        hoja.append(lp * math.sin(math.pi * t / 0.14) * 0.28)
    b.sumar_mono(0.0, hoja, 1.0, -0.15)
    for off, nom, pan_c in [(0.04, "G4", -0.20), (0.10, "B4", 0.0), (0.16, "D5", 0.20), (0.22, "G5", 0.0)]:
        b.sumar_mono(off, charango_nota(nota_hz(nom), 0.30, 0.24, seed=77 + int(off * 100)), 1.0, pan_c)
    b.sumar_mono(0.22, celesta_campana(nota_hz("G5"), 0.30, 0.22), 1.0, 0.15)
    b.aplicar_reverb_schroeder(0.22, 0.65)
    b.masterizar_y_guardar(OUT / "sfx_cosecha.wav", 0.80)

    # 10. NUEVO · Diálogo: toquecito cálido de marimba/hoja al abrir o pasar página de relato
    b = BusEstereo(0.14, circular=False)
    b.sumar_mono(0.00, marimba_madera(nota_hz("E5"), 0.08, 0.24), 1.0, -0.12)
    b.sumar_mono(0.045, marimba_madera(nota_hz("A5"), 0.09, 0.20), 1.0, 0.12)
    b.aplicar_reverb_schroeder(0.15, 0.35)
    b.masterizar_y_guardar(OUT / "sfx_dialogo.wav", 0.68)

    # 11. NUEVO · Pampa (perro ovejero): doble "¡guau!" cariñoso + campanita alegre
    b = BusEstereo(0.56, circular=False)
    for off, f_ini, f_fin, pan_p in [(0.02, 260.0, 440.0, -0.10), (0.18, 290.0, 510.0, 0.10)]:
        dur_g = 0.13
        ng = int(SR * dur_g)
        fase = 0.0
        ladrido = []
        for k in range(ng):
            t = k / SR
            u = t / dur_g
            # Curva vocal amigable de ladrido corto (sube y cae rápido)
            f = f_ini + (f_fin - f_ini) * math.sin(math.pi * (u ** 0.7))
            fase += 2.0 * math.pi * f / SR
            env = math.sin(math.pi * u) ** 0.8 * math.exp(-4.0 * u)
            voz = 0.72 * math.sin(fase) + 0.38 * math.sin(2.0 * fase) + 0.20 * math.sin(3.0 * fase)
            ladrido.append(voz * env * 0.36)
        b.sumar_mono(off, ladrido, 1.0, pan_p)
    b.sumar_mono(0.32, celesta_campana(nota_hz("D6"), 0.22, 0.20), 1.0, 0.18)
    b.aplicar_reverb_schroeder(0.18, 0.50)
    b.masterizar_y_guardar(OUT / "sfx_pampa.wav", 0.80)

    # 12. NUEVO · Página / abrir modal: suave roce de papel/pergamino + nota cálida
    b = BusEstereo(0.18, circular=False)
    rng = RNG(9505)
    lp = 0.0
    papel = []
    for i in range(int(SR * 0.13)):
        t = i / SR
        lp = lp * 0.55 + rng.next_f() * 0.45
        papel.append(lp * math.sin(math.pi * t / 0.13) * 0.24)
    b.sumar_mono(0.0, papel, 1.0, -0.15)
    b.sumar_mono(0.03, marimba_madera(nota_hz("D5"), 0.11, 0.20), 1.0, 0.15)
    b.masterizar_y_guardar(OUT / "sfx_pagina.wav", 0.66)

    # 13. NUEVO · Logro / Misión / Visita: fanfarria gloriosa de guitarra + bandoneón + celesta
    b = BusEstereo(1.25, circular=False)
    b.sumar_mono(0.02, pad_bandoneon(["D4", "F#4", "A4", "D5"], 1.15, amp=0.14), 1.0, 0.0)
    notas_logro = [(0.00, "D4", -0.25), (0.09, "F#4", -0.12), (0.18, "A4", 0.05), (0.28, "D5", 0.18), (0.39, "F#5", 0.0)]
    for off, nom, pan_l in notas_logro:
        b.sumar_mono(off, guitarra_nylon(nota_hz(nom), 0.72, 0.24, brillo=0.72, seed=88 + int(off * 100)), 1.0, pan_l)
        b.sumar_mono(off + 0.015, celesta_campana(nota_hz(nom) * 2.0, 0.68, 0.20), 1.0, -pan_l)
    b.aplicar_reverb_schroeder(0.30, 1.15)
    b.masterizar_y_guardar(OUT / "sfx_logro.wav", 0.86)


if __name__ == "__main__":
    gen_banda_sonora()
    gen_ambientes()
    gen_sfx()
    archivos = sorted(OUT.glob("*.wav"))
    total_kb = sum(p.stat().st_size for p in archivos) / 1024.0
    print(f"Audios profesionales generados: {len(archivos)} WAV estéreo ({total_kb:.1f} KB)")
