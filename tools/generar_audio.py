"""Generador profesional de música ambiental estéreo argentina, paisajes sonoros
y SFX multicapa para Entre Acequias (v3.6.0 · Paisaje Sonoro del Alto Valle).
Inspirado en técnicas modernas de ingeniería de audio cozy/ambient y folclore
acústico cinematográfico argentino (Gustavo Santaolalla / ronroco, felt piano,
espacio negativo, imagen estéreo Mid/Side + Haas, micro-geografía natural).
Salida: godot_project/assets/audio/*.wav (21 archivos WAV estéreo 32 kHz 16-bit).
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
    canto_chingolo,
    celesta_campana,
    cello_drone_estereo,
    charango_nota,
    felt_piano,
    grillo_nocturno,
    guitarra_nylon,
    lecho_acequia_estereo,
    marimba_madera,
    nota_hz,
    pad_bandoneon,
    quena_flauta,
    ronroco_santaolalla,
    trino_pajaro,
)

OUT = ROOT_TOOLS.parent / "godot_project" / "assets" / "audio"


# =============================================================================
# COMPOSITOR AMBIENTAL ESTÉREO ARGENTINO (12 compases = 36.0 s con respiración)
# Estructura:
#   Compases 0..3: Apertura íntima (Ronroco/Guitarra + Cello drone + espacio)
#   Compases 4..7: Diálogo cálido (+ Felt Piano + Quena espaciada)
#   Compases 8..9: Ola emotiva (+ Bandoneón lejano / Bombo legüero muy suave)
#   Compases 10..11: Decantación y silencio cálido en reverb larga -> loop 0-clic
# =============================================================================

def _componer_suite_ambiental(
    nombre_archivo: str,
    progresion: list[dict],
    frases_quena: list[tuple[float, str, float]],
    frases_piano: list[tuple[float, str, float]],
    estilo: str = "ronroco_valle",
    amp_cello: float = 0.11,
    amp_bandoneon: float = 0.085,
    amp_bombo: float = 0.10,
    amp_quena: float = 0.145,
    amp_piano: float = 0.18,
    reverb_wet: float = 0.36,
    reverb_rt60: float = 2.15,
    ms_width: float = 1.28,
    calidez_lp: float = 0.22,
    seed: int = 1000,
) -> None:
    compas = 3.0
    corchea = compas / 6.0  # 0.50 s
    dur_total = compas * len(progresion)  # 36.0 s (12 compases)
    bus = BusEstereo(dur_total, circular=True)
    rng_h = RNG(seed + 777)

    parche = bombo_parche(amp_bombo)
    parche_suave = bombo_parche(amp_bombo * 0.58)
    aro = bombo_aro(amp_bombo * 0.45)

    for idx_c, ac in enumerate(progresion):
        t0 = idx_c * compas
        bajo1: str = ac["bajo"]
        bajo2: str = ac.get("bajo2", bajo1)
        arp: list[str] = ac["arp"]
        drone: list[str] = ac["drone"]
        es_decantacion = idx_c >= 10
        es_ola_emotiva = idx_c in (8, 9)

        # 1. Cama envolvente de Cello/Cuerdas en estéreo (Mid/Side cálido en todos los compases)
        if amp_cello > 0.0:
            c_amp = amp_cello * (0.78 if es_decantacion else (1.18 if es_ola_emotiva else 1.0))
            cL, cR = cello_drone_estereo(drone, compas * 1.18, amp=c_amp, seed=seed + idx_c * 19)
            bus.sumar_estereo(t0, cL, cR, 1.0)

        # 2. Bajo acústico cálido centrado en Mid (respira en compases finales)
        vel_b = 0.72 if es_decantacion else 1.0
        bus.sumar_mono(t0 + 0.0, bajo_criollo(nota_hz(bajo1), 2.35, 0.24 * vel_b), 1.0, pan=0.0)
        if not es_decantacion and idx_c % 2 == 0:
            bus.sumar_mono(t0 + 3.0 * corchea, bajo_criollo(nota_hz(bajo2), 1.45, 0.16), 1.0, pan=0.0)

        # 3. Ronroco estilo Santaolalla / Guitarra criolla fingerpicking con rubato humano + Haas
        #    Dejamos espacio negativo natural: algunas corcheas descansan para no sonar a metrónomo
        patron_pos = [0, 1, 2, 4, 5] if not es_decantacion else [0, 2, 4]
        for k_p in patron_pos:
            nom_n = arp[k_p % len(arp)]
            rubato = rng_h.next_f() * 0.014  # ±14 ms de humanización orgánica
            vel_h = (0.86 + 0.18 * (0.5 + 0.5 * rng_h.next_f())) * (0.76 if es_decantacion else 1.0)
            dur_n = 2.4 if (es_decantacion or k_p in (0, 2)) else 1.55
            if estilo == "invierno_camara":
                seg_r = guitarra_nylon(nota_hz(nom_n), dur_n, 0.17 * vel_h, brillo=0.40, seed=seed + idx_c * 41 + k_p)
            elif estilo == "otono_santaolalla":
                seg_r = ronroco_santaolalla(nota_hz(nom_n), dur_n, 0.21 * vel_h, con_octava=(k_p in (0, 2)), seed=seed + idx_c * 41 + k_p)
            else:
                # Alternancia orgánica entre guitarra criolla cálida y ronroco resonante
                if k_p in (0, 2):
                    seg_r = ronroco_santaolalla(nota_hz(nom_n), dur_n, 0.19 * vel_h, con_octava=True, seed=seed + idx_c * 41 + k_p)
                else:
                    seg_r = guitarra_nylon(nota_hz(nom_n), dur_n, 0.15 * vel_h, brillo=0.52, seed=seed + idx_c * 41 + k_p)
            bus.sumar_haas(t0 + k_p * corchea + rubato, seg_r, amp=1.0, pan=-0.28, retardo_ms=14.0)

        # 4. Bandoneón lejano aéreo (solo entra en la ola emotiva compases 6..9 para emocionar sin cansar!)
        if amp_bandoneon > 0.0 and idx_c in (6, 7, 8, 9):
            factor_b = 1.15 if es_ola_emotiva else 0.72
            seg_bd = pad_bandoneon(drone, compas * 1.15, amp=amp_bandoneon * factor_b)
            bus.sumar_haas(t0 + 0.12, seg_bd, amp=1.0, pan=0.22, retardo_ms=18.0)

        # 5. Bombo legüero súper sutil y orgánico (solo entra en compases centrales 4..9, nunca invasivo)
        if amp_bombo > 0.0 and 4 <= idx_c <= 9:
            bus.sumar_mono(t0 + 0.0, parche, 1.0, pan=0.04)
            if estilo == "verano_siesta":
                bus.sumar_mono(t0 + 2.0 * corchea, aro, 0.80, pan=0.14)
                bus.sumar_mono(t0 + 4.0 * corchea, parche_suave, 0.90, pan=0.04)
            else:
                bus.sumar_mono(t0 + 3.0 * corchea, parche_suave, 0.75, pan=0.04)

    # 6. Felt Piano íntimo en diálogo espaciado (paneado a derecha con efecto Haas soñador)
    for k_fp, (pos_c, nom_fp, dur_c) in enumerate(frases_piano):
        rub = rng_h.next_f() * 0.015
        vel = 0.85 + 0.15 * (0.5 + 0.5 * rng_h.next_f())
        seg_fp = felt_piano(nota_hz(nom_fp), dur_c * corchea * 1.35, amp=amp_piano * vel, seed=seed + 1500 + k_fp * 23)
        bus.sumar_haas(pos_c * corchea + rub, seg_fp, amp=1.0, pan=0.30, retardo_ms=13.0)
        if estilo == "invierno_camara" and k_fp % 2 == 0:
            bus.sumar_haas(pos_c * corchea + 0.02, celesta_campana(nota_hz(nom_fp) * 2.0, 2.2, 0.075), 1.0, pan=0.42, retardo_ms=16.0)

    # 7. Quena / Flauta aérea evocadora con MUCHO espacio negativo entre frases
    for k_q, (pos_c, nom_q, dur_c) in enumerate(frases_quena):
        t_q = pos_c * corchea
        dur_q = dur_c * corchea * 1.02
        seg_q = quena_flauta(nota_hz(nom_q), dur_q, amp=amp_quena, vibrato_prof=0.0075, seed=seed + 2200 + k_q * 31)
        bus.sumar_haas(t_q, seg_q, amp=1.0, pan=0.12, retardo_ms=12.0)

    # 8. Reverb espacial larga y sedosa + Imagen Estéreo Mid/Side + Calidez de cinta analógica
    bus.aplicar_reverb_schroeder(mezcla_wet=reverb_wet, rt60=reverb_rt60)
    bus.aplicar_amplitud_ms(width=ms_width, calidez_lp=calidez_lp)
    bus.masterizar_y_guardar(OUT / nombre_archivo, pico_objetivo=0.80)


def gen_banda_sonora() -> None:
    # -------------------------------------------------------------------------
    # 1. PRIMAVERA · "Deshielo en La Vuelta" (Sol Mayor / Mi menor · 36 s)
    # -------------------------------------------------------------------------
    prog_prim = [
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "A4", "G4", "D4"], "drone": ["G3", "D4", "B3"]},
        {"bajo": "E2", "bajo2": "B2", "arp": ["E3", "B3", "G4", "F#4", "E4", "B3"], "drone": ["E3", "B3", "G3"]},
        {"bajo": "C2", "bajo2": "G2", "arp": ["C3", "G3", "E4", "D4", "C4", "G3"], "drone": ["C3", "G3", "E4"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F#4", "E4", "D4", "A3"], "drone": ["D3", "A3", "F#3"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "D5", "B4", "G4"], "drone": ["G3", "B3", "D4"]},
        {"bajo": "B2", "bajo2": "F#2", "arp": ["B3", "D4", "F#4", "A4", "F#4", "D4"], "drone": ["B3", "D4", "F#4"]},
        {"bajo": "C2", "bajo2": "G2", "arp": ["C3", "G3", "E4", "G4", "E4", "C4"], "drone": ["C3", "E3", "G3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C5", "B4", "A4", "E4"], "drone": ["A3", "C4", "E4"]},
        {"bajo": "C2", "bajo2": "G2", "arp": ["C3", "G3", "D4", "E4", "G4", "E4"], "drone": ["C3", "G3", "D4"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F#4", "A4", "G4", "F#4"], "drone": ["D3", "A3", "F#4"]},
        {"bajo": "E2", "bajo2": "B2", "arp": ["E3", "B3", "G4", "D4", "B3", "G3"], "drone": ["E3", "B3", "G3"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "D4", "F#4", "D4", "A3"], "drone": ["D3", "A3", "D4"]},
    ]
    piano_prim = [
        # Entra suave en compás 2 y florece en 4..10
        (12.0, "G4", 3.0), (15.0, "E4", 3.0), (18.0, "F#4", 4.0),
        (24.0, "B4", 2.5), (27.0, "D5", 3.0), (30.0, "F#4", 3.0), (33.0, "A4", 2.5),
        (36.0, "G4", 2.5), (39.0, "E4", 3.0), (42.0, "C5", 3.0), (45.0, "B4", 2.5),
        (48.0, "G4", 3.0), (51.0, "D5", 2.5), (54.0, "F#4", 4.0),
        (60.0, "B4", 4.0), (66.0, "A4", 4.5),
    ]
    quena_prim = [
        # Frase 1 (compases 4..5, luego 2 compases de respiro!)
        (25.0, "B4", 2.5), (27.5, "D5", 1.5), (29.0, "G5", 3.0), (32.0, "F#5", 2.5),
        # Frase 2 (compases 8..9 — ola emotiva, luego 2 compases de decantación)
        (48.5, "E5", 2.0), (50.5, "G5", 2.5), (53.0, "F#5", 2.0), (55.0, "D5", 3.5),
    ]
    _componer_suite_ambiental(
        "musica_primavera.wav", prog_prim, quena_prim, piano_prim,
        estilo="ronroco_valle", amp_cello=0.105, amp_bandoneon=0.075, amp_bombo=0.095,
        amp_quena=0.14, amp_piano=0.18, reverb_wet=0.35, reverb_rt60=2.10, seed=1110,
    )

    # -------------------------------------------------------------------------
    # 2. VERANO · "Siesta en el Alto Valle" (Re Mayor / Si menor · 36 s)
    # -------------------------------------------------------------------------
    prog_ver = [
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F#4", "E4", "D4", "A3"], "drone": ["D3", "A3", "F#3"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "A4", "G4", "D4"], "drone": ["G3", "D4", "B3"]},
        {"bajo": "B2", "bajo2": "F#2", "arp": ["B3", "F#4", "D5", "A4", "F#4", "D4"], "drone": ["B3", "D4", "F#4"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C#5", "B4", "A4", "E4"], "drone": ["A3", "E4", "C#4"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F#4", "A4", "F#4", "D4"], "drone": ["D3", "F#3", "A3"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "D5", "B4", "G4"], "drone": ["G3", "B3", "D4"]},
        {"bajo": "E2", "bajo2": "B2", "arp": ["E3", "B3", "G4", "F#4", "E4", "B3"], "drone": ["E3", "G3", "B3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "G4", "F#4", "E4", "C#4"], "drone": ["A3", "C#4", "G4"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "A4", "B4", "D5", "B4"], "drone": ["G3", "D4", "A4"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C#5", "E5", "C#5", "A4"], "drone": ["A3", "E4", "C#4"]},
        {"bajo": "B2", "bajo2": "F#2", "arp": ["B3", "F#4", "D5", "A4", "F#4", "D4"], "drone": ["B3", "F#4", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "A4", "C#5", "A4", "E4"], "drone": ["A3", "E4", "A3"]},
    ]
    piano_ver = [
        (6.0, "B4", 3.5), (12.0, "F#4", 3.0), (18.0, "E4", 4.0),
        (24.0, "F#4", 2.5), (27.0, "A4", 3.0), (30.0, "B4", 3.0), (33.0, "D5", 2.5),
        (36.0, "G4", 3.0), (39.0, "B4", 2.5), (42.0, "C#5", 3.5),
        (48.0, "D5", 3.0), (51.0, "B4", 2.5), (54.0, "E5", 3.5), (57.0, "C#5", 2.5),
        (60.0, "D5", 4.0), (66.0, "A4", 4.5),
    ]
    quena_ver = [
        (24.5, "F#5", 2.0), (26.5, "E5", 1.5), (28.0, "D5", 3.0), (31.5, "B4", 3.0),
        (48.0, "A4", 1.5), (49.5, "B4", 1.5), (51.0, "D5", 2.5), (54.0, "E5", 3.5),
    ]
    _componer_suite_ambiental(
        "musica_verano.wav", prog_ver, quena_ver, piano_ver,
        estilo="verano_siesta", amp_cello=0.10, amp_bandoneon=0.070, amp_bombo=0.12,
        amp_quena=0.135, amp_piano=0.18, reverb_wet=0.33, reverb_rt60=1.95, seed=2220,
    )

    # -------------------------------------------------------------------------
    # 3. OTOÑO · "Álamos Dorados" (Re menor / Dórico · Homenaje Santaolalla · 36 s)
    # -------------------------------------------------------------------------
    prog_oto = [
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F4", "E4", "D4", "A3"], "drone": ["D3", "A3", "F3"]},
        {"bajo": "Bb2", "bajo2": "F2", "arp": ["Bb3", "F4", "D5", "C5", "Bb4", "F4"], "drone": ["Bb3", "F3", "D4"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "Bb4", "A4", "G4", "D4"], "drone": ["G3", "D4", "Bb3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C#5", "A4", "G4", "E4"], "drone": ["A3", "E4", "C#4"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "E4", "F4", "A4", "F4"], "drone": ["D3", "A3", "E4"]},
        {"bajo": "F2", "bajo2": "C3", "arp": ["F3", "C4", "A4", "G4", "F4", "C4"], "drone": ["F3", "C4", "A3"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "Bb4", "C5", "Bb4", "G4"], "drone": ["G3", "Bb3", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "G4", "C#5", "A4", "E4"], "drone": ["A3", "E4", "G4"]},
        {"bajo": "Bb2", "bajo2": "F2", "arp": ["Bb3", "F4", "A4", "D5", "C5", "A4"], "drone": ["Bb3", "F4", "A4"]},
        {"bajo": "C2", "bajo2": "G2", "arp": ["C3", "G3", "E4", "G4", "E4", "C4"], "drone": ["C3", "G3", "E4"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "A4", "G4", "F4", "D4"], "drone": ["G3", "D4", "A3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "A4", "G4", "E4", "A3"], "drone": ["A3", "E4", "A3"]},
    ]
    piano_oto = [
        (6.0, "D5", 4.0), (15.0, "A4", 3.5), (18.0, "G4", 4.0),
        (24.0, "F4", 3.0), (27.0, "A4", 3.0), (30.0, "C5", 3.5),
        (36.0, "Bb4", 3.0), (39.0, "A4", 2.5), (42.0, "G4", 4.0),
        (48.0, "A4", 3.0), (51.0, "D5", 3.0), (54.0, "C5", 3.5), (57.0, "G4", 2.5),
        (60.0, "F4", 4.5), (66.0, "E4", 5.0),
    ]
    quena_oto = [
        (25.0, "A4", 2.5), (27.5, "D5", 2.0), (30.0, "F5", 3.5), (33.5, "E5", 2.5),
        (48.5, "F5", 2.5), (51.0, "D5", 2.0), (53.5, "E5", 2.0), (55.5, "C5", 3.5),
    ]
    _componer_suite_ambiental(
        "musica_otono.wav", prog_oto, quena_oto, piano_oto,
        estilo="otono_santaolalla", amp_cello=0.125, amp_bandoneon=0.105, amp_bombo=0.075,
        amp_quena=0.145, amp_piano=0.175, reverb_wet=0.40, reverb_rt60=2.45,
        ms_width=1.34, calidez_lp=0.26, seed=3330,
    )

    # -------------------------------------------------------------------------
    # 4. INVIERNO · "Helada en la Barda" (La menor / Do maj7 · Cámara íntima · 36 s)
    # -------------------------------------------------------------------------
    prog_inv = [
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "B4", "C5", "E4", "A3"], "drone": ["A3", "E4", "C4"]},
        {"bajo": "F2", "bajo2": "C3", "arp": ["F3", "C4", "A4", "E4", "C4", "F3"], "drone": ["F3", "C4", "E4"]},
        {"bajo": "C2", "bajo2": "G2", "arp": ["C3", "G3", "E4", "B4", "G4", "C4"], "drone": ["C3", "G3", "B3"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "A4", "D4", "G3"], "drone": ["G3", "D4", "A3"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F4", "E4", "D4", "A3"], "drone": ["D3", "A3", "F3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C5", "B4", "A4", "E4"], "drone": ["A3", "E4", "C4"]},
        {"bajo": "F2", "bajo2": "C3", "arp": ["F3", "C4", "G4", "A4", "E4", "C4"], "drone": ["F3", "C4", "A3"]},
        {"bajo": "E2", "bajo2": "B2", "arp": ["E3", "B3", "G4", "F#4", "E4", "B3"], "drone": ["E3", "B3", "G3"]},
        {"bajo": "F2", "bajo2": "C3", "arp": ["F3", "C4", "A4", "C5", "G4", "E4"], "drone": ["F3", "C4", "A3"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "D5", "A4", "G4"], "drone": ["G3", "D4", "B3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "B4", "A4", "E4", "C4"], "drone": ["A3", "E4", "B3"]},
        {"bajo": "E2", "bajo2": "B2", "arp": ["E3", "B3", "E4", "G4", "E4", "B3"], "drone": ["E3", "B3", "E4"]},
    ]
    piano_inv = [
        (0.0, "E5", 4.5), (6.0, "C5", 4.5), (12.0, "B4", 4.5), (18.0, "A4", 4.5),
        (24.0, "F4", 3.5), (27.5, "A4", 2.5), (30.0, "C5", 4.0),
        (36.0, "G4", 3.5), (39.5, "A4", 2.5), (42.0, "B4", 4.5),
        (48.0, "C5", 3.5), (51.5, "E5", 2.5), (54.0, "D5", 4.0),
        (60.0, "C5", 4.5), (66.0, "B4", 5.0),
    ]
    quena_inv = [
        (30.0, "E5", 3.0), (33.0, "C5", 2.5), (36.0, "A4", 4.0),
        (54.0, "B4", 2.5), (56.5, "D5", 2.0), (59.0, "C5", 4.0),
    ]
    _componer_suite_ambiental(
        "musica_invierno.wav", prog_inv, quena_inv, piano_inv,
        estilo="invierno_camara", amp_cello=0.125, amp_bandoneon=0.090, amp_bombo=0.0,
        amp_quena=0.125, amp_piano=0.205, reverb_wet=0.44, reverb_rt60=2.65,
        ms_width=1.36, calidez_lp=0.28, seed=4440,
    )

    # -------------------------------------------------------------------------
    # 5. TEMA PRINCIPAL DEL MENÚ · "Horizonte de La Vuelta" (Re Mayor · 36 s)
    # -------------------------------------------------------------------------
    prog_valle = [
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F#4", "A4", "E4", "D4"], "drone": ["D3", "A3", "F#3"]},
        {"bajo": "B2", "bajo2": "F#2", "arp": ["B3", "F#4", "D5", "A4", "F#4", "D4"], "drone": ["B3", "F#4", "D4"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "A4", "G4", "D4"], "drone": ["G3", "D4", "B3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C#5", "A4", "E4", "A3"], "drone": ["A3", "E4", "C#4"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "F#4", "D5", "A4", "F#4"], "drone": ["D3", "F#3", "A3"]},
        {"bajo": "F#2", "bajo2": "C#3", "arp": ["F#3", "C#4", "A4", "F#4", "C#4", "A3"], "drone": ["F#3", "A3", "C#4"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "D5", "A4", "G4"], "drone": ["G3", "B3", "D4"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "C#5", "B4", "A4", "E4"], "drone": ["A3", "C#4", "E4"]},
        {"bajo": "B2", "bajo2": "F#2", "arp": ["B3", "F#4", "A4", "D5", "F#4", "D4"], "drone": ["B3", "F#4", "A4"]},
        {"bajo": "G2", "bajo2": "D3", "arp": ["G3", "D4", "B4", "A4", "G4", "D4"], "drone": ["G3", "D4", "B3"]},
        {"bajo": "D2", "bajo2": "A2", "arp": ["D3", "A3", "E4", "F#4", "D4", "A3"], "drone": ["D3", "A3", "F#3"]},
        {"bajo": "A2", "bajo2": "E3", "arp": ["A3", "E4", "A4", "E4", "C#4", "A3"], "drone": ["A3", "E4", "A3"]},
    ]
    piano_valle = [
        (6.0, "F#4", 4.0), (12.0, "B4", 3.5), (18.0, "A4", 4.0),
        (24.0, "A4", 2.5), (27.0, "D5", 3.0), (30.0, "C#5", 3.5),
        (36.0, "B4", 3.0), (39.0, "D5", 2.5), (42.0, "E5", 4.0),
        (48.0, "F#5", 3.0), (51.0, "D5", 3.0), (54.0, "B4", 3.5), (57.0, "A4", 2.5),
        (60.0, "F#4", 4.5), (66.0, "E4", 5.0),
    ]
    quena_valle = [
        (24.0, "A4", 2.0), (26.0, "D5", 2.0), (28.0, "F#5", 3.5), (31.5, "E5", 2.5),
        (48.0, "F#5", 2.5), (50.5, "A5", 2.0), (52.5, "G5", 2.0), (54.5, "F#5", 2.0), (56.5, "D5", 3.5),
    ]
    _componer_suite_ambiental(
        "musica_valle.wav", prog_valle, quena_valle, piano_valle,
        estilo="ronroco_valle", amp_cello=0.115, amp_bandoneon=0.095, amp_bombo=0.09,
        amp_quena=0.145, amp_piano=0.185, reverb_wet=0.38, reverb_rt60=2.30,
        ms_width=1.32, calidez_lp=0.22, seed=5550,
    )


# =============================================================================
# 3 PAISAJES SONOROS ESTÉREO CON MICRO-GEOGRAFÍA DE LA VUELTA
# =============================================================================

def gen_ambientes() -> None:
    # 1. DÍA EN LA VUELTA (18 s): Acequia paneada a la derecha (+0.35), brisa de álamos a la izquierda (-0.40),
    #    y cantos espacializados de aves argentinas (chingolo y hornero)
    dur_d = 18.0
    bus_d = BusEstereo(dur_d, circular=True)
    agL, agR = lecho_acequia_estereo(dur_d, amp=0.17, seed=6101)
    # Desplazar la acequia ligeramente a la derecha (como en el mapa de la chacra)
    for i in range(len(agL)):
        agL[i] *= 0.72
        agR[i] *= 1.18
    bus_d.sumar_estereo(0.0, agL, agR, 1.0)

    # Brisa cálida meciendo los álamos en el canal izquierdo
    rng_v = RNG(6202)
    n_d = bus_d.n
    v1 = v2 = 0.0
    viento = [0.0] * n_d
    for i in range(n_d):
        u = i / n_d
        r = rng_v.next_f()
        v1 = v1 * 0.94 + r * 0.06
        v2 = v2 * 0.985 + v1 * 0.015
        rafaga = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(2.0 * math.pi * u * 2.0 - 0.8))
        viento[i] = (v1 - v2) * rafaga * 0.22
    bus_d.sumar_mono(0.0, viento, 1.0, pan=-0.52)

    # Aves argentinas espaciadas (chingolo a izq, hornero a der, ave lejana)
    bus_d.sumar_mono(2.2, canto_chingolo(0.11), 1.0, pan=-0.58)
    bus_d.sumar_mono(7.4, trino_pajaro(1560.0, 2260.0, 0.14, 0.085), 1.0, pan=0.55)
    bus_d.sumar_mono(7.62, trino_pajaro(1760.0, 2480.0, 0.16, 0.080), 1.0, pan=0.52)
    bus_d.sumar_mono(13.6, canto_chingolo(0.085), 1.0, pan=0.44)
    bus_d.aplicar_reverb_schroeder(mezcla_wet=0.32, rt60=1.35)
    bus_d.aplicar_amplitud_ms(width=1.22, calidez_lp=0.18)
    bus_d.masterizar_y_guardar(OUT / "amb_valle_dia.wav", pico_objetivo=0.46)

    # 2. NOCHE PATAGÓNICA (18 s · NUEVO): Coro orgánico de grillos en estéreo + acequia serena + brisa nocturna
    dur_n = 18.0
    bus_n = BusEstereo(dur_n, circular=True)
    agNL, agNR = lecho_acequia_estereo(dur_n, amp=0.11, seed=6404)
    for i in range(len(agNL)):
        agNL[i] *= 0.70
        agNR[i] *= 1.10
    bus_n.sumar_estereo(0.0, agNL, agNR, 1.0)
    # 3 grillos con frecuencias y ritmos orgánicos distintos en estéreo
    for k_g in range(12):
        t_g1 = k_g * 1.50 + 0.15
        bus_n.sumar_mono(t_g1, grillo_nocturno(4080.0, 0.40, 4, 0.055), 1.0, pan=-0.65)
    for k_g in range(9):
        t_g2 = k_g * 2.00 + 0.85
        bus_n.sumar_mono(t_g2, grillo_nocturno(4420.0, 0.44, 5, 0.048), 1.0, pan=0.68)
    for k_g in range(6):
        t_g3 = k_g * 3.00 + 1.90
        bus_n.sumar_mono(t_g3, grillo_nocturno(3820.0, 0.36, 3, 0.036), 1.0, pan=-0.22)
    bus_n.aplicar_reverb_schroeder(mezcla_wet=0.28, rt60=1.25)
    bus_n.aplicar_amplitud_ms(width=1.30, calidez_lp=0.26)
    bus_n.masterizar_y_guardar(OUT / "amb_valle_noche.wav", pico_objetivo=0.42)

    # 3. LLUVIA MANSA EN LA CHACRA (14 s): Cortina estéreo + gotas sobre chapa del galpón (izq) y agua (der)
    dur_l = 14.0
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
        pL1 = pL1 * 0.74 + rL * 0.26
        pL2 = pL2 * 0.945 + pL1 * 0.055
        pR1 = pR1 * 0.74 + rR * 0.26
        pR2 = pR2 * 0.945 + pR1 * 0.055
        ola = 0.84 + 0.16 * math.sin(2.0 * math.pi * u * 2.0)
        cL[i] = (pL1 - pL2 * 0.65) * 0.26 * ola
        cR[i] = (pR1 - pR2 * 0.65) * 0.26 * ola
    bus_l.sumar_estereo(0.0, cL, cR, 1.0)
    rng_g = RNG(7333)
    for g_i in range(42):
        tg = (g_i / 42.0) * dur_l + abs(rng_g.next_f()) * 0.18
        if g_i % 2 == 0:
            # Gota sobre el agua de la acequia (derecha)
            fg = 540.0 + abs(rng_g.next_f()) * 560.0
            ng = int(SR * 0.07)
            gota = [math.sin(2.0 * math.pi * (fg + 420.0 * (k / SR)) * (k / SR)) * math.exp(-42.0 * (k / SR)) * 0.11 for k in range(ng)]
            bus_l.sumar_mono(tg, gota, 1.0, pan=0.25 + abs(rng_g.next_f()) * 0.55)
        else:
            # Gota cálida sobre chapa/techo del galpón (izquierda)
            fg = 950.0 + abs(rng_g.next_f()) * 420.0
            bus_l.sumar_mono(tg, marimba_madera(fg, 0.045, 0.065), 1.0, pan=-0.25 - abs(rng_g.next_f()) * 0.55)
    bus_l.aplicar_amplitud_ms(width=1.24, calidez_lp=0.22)
    bus_l.masterizar_y_guardar(OUT / "amb_lluvia.wav", pico_objetivo=0.50)


# =============================================================================
# 13 EFECTOS DE SONIDO (SFX) MULTICAPA ESTÉREO CON TRANSITORIOS SUAVES COZY
# =============================================================================

def gen_sfx() -> None:
    # 1. Sembrar: tierra mullida + gota + marimba cálida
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
    b.aplicar_reverb_schroeder(0.18, 0.50)
    b.aplicar_amplitud_ms(1.12, 0.16)
    b.masterizar_y_guardar(OUT / "sfx_sembrar.wav", 0.78)

    # 2. Moneda: tintineo cálido + ronroco agudo
    b = BusEstereo(0.48, circular=False)
    b.sumar_mono(0.00, celesta_campana(nota_hz("B5"), 0.24, 0.34), 1.0, -0.18)
    b.sumar_mono(0.075, celesta_campana(nota_hz("E6"), 0.34, 0.38), 1.0, 0.18)
    b.sumar_mono(0.02, ronroco_santaolalla(nota_hz("E5"), 0.28, 0.18, con_octava=False, seed=12), 1.0, 0.0)
    b.aplicar_reverb_schroeder(0.22, 0.70)
    b.aplicar_amplitud_ms(1.15, 0.14)
    b.masterizar_y_guardar(OUT / "sfx_moneda.wav", 0.80)

    # 3. Construir: madera firme (suavizada) + acorde cálido de ronroco
    b = BusEstereo(0.50, circular=False)
    b.sumar_mono(0.00, bombo_parche(0.30), 1.0, -0.12)
    b.sumar_mono(0.00, bombo_aro(0.38), 1.0, -0.18)
    b.sumar_mono(0.12, bombo_parche(0.24), 1.0, 0.12)
    b.sumar_mono(0.12, bombo_aro(0.42), 1.0, 0.18)
    acorde_rasgueado(b, 0.19, ["D4", "F#4", "A4"], 0.30, amp=0.18, pan=0.0, paso_strum=0.015, seed=44)
    b.aplicar_reverb_schroeder(0.20, 0.60)
    b.aplicar_amplitud_ms(1.12, 0.18)
    b.masterizar_y_guardar(OUT / "sfx_construir.wav", 0.82)

    # 4. Clic UI: toque de madera noble aterciopelado
    b = BusEstereo(0.09, circular=False)
    b.sumar_mono(0.0, marimba_madera(nota_hz("G5"), 0.075, 0.30), 1.0, 0.0)
    b.aplicar_amplitud_ms(1.0, 0.22)
    b.masterizar_y_guardar(OUT / "sfx_clic.wav", 0.58)

    # 5. Agua / riego: burbujas cristalinas + acequia
    b = BusEstereo(0.44, circular=False)
    agL, agR = lecho_acequia_estereo(0.36, amp=0.22, seed=9202)
    for k in range(len(agL)):
        env = math.exp(-7.2 * (k / SR))
        agL[k] *= env
        agR[k] *= env
    b.sumar_estereo(0.0, agL, agR, 1.0)
    for off, f0, pan_g in [(0.02, 460.0, -0.22), (0.09, 640.0, 0.12), (0.17, 860.0, 0.25)]:
        ng = int(SR * 0.12)
        gota = [math.sin(2.0 * math.pi * (f0 + 520.0 * (k / SR)) * (k / SR)) * math.exp(-24.0 * (k / SR)) * 0.32 for k in range(ng)]
        b.sumar_mono(off, gota, 1.0, pan_g)
    b.aplicar_reverb_schroeder(0.22, 0.60)
    b.masterizar_y_guardar(OUT / "sfx_agua.wav", 0.78)

    # 6. Éxito / entrega: ronroco + felt piano + celesta en Re mayor 9ª
    b = BusEstereo(1.00, circular=False)
    for off, nom, pan_n in [(0.00, "D4", -0.25), (0.07, "F#4", -0.10), (0.14, "A4", 0.10), (0.21, "E5", 0.22), (0.28, "F#5", 0.0)]:
        b.sumar_mono(off, ronroco_santaolalla(nota_hz(nom), 0.62, 0.22, con_octava=False, seed=55 + int(off * 100)), 1.0, pan_n)
        b.sumar_mono(off + 0.01, felt_piano(nota_hz(nom), 0.65, 0.18, seed=66 + int(off * 100)), 1.0, -pan_n)
    b.aplicar_reverb_schroeder(0.32, 1.15)
    b.aplicar_amplitud_ms(1.20, 0.18)
    b.masterizar_y_guardar(OUT / "sfx_exito.wav", 0.82)

    # 7. Ave del Alto Valle: chingolo auténtico + respuesta lejana
    b = BusEstereo(0.95, circular=False)
    b.sumar_mono(0.02, canto_chingolo(0.28), 1.0, -0.22)
    b.aplicar_reverb_schroeder(0.28, 0.90)
    b.masterizar_y_guardar(OUT / "sfx_ave.wav", 0.74)

    # 8. Lluvia: brisa húmeda + gotitas cristalinas
    b = BusEstereo(0.82, circular=False)
    rng = RNG(9303)
    lpL = lpR = 0.0
    mL = []
    mR = []
    for i in range(int(SR * 0.75)):
        t = i / SR
        lpL = lpL * 0.78 + rng.next_f() * 0.22
        lpR = lpR * 0.78 + rng.next_f() * 0.22
        env = min(1.0, t / 0.10) * math.exp(-2.8 * max(0.0, t - 0.15))
        mL.append(lpL * env * 0.36)
        mR.append(lpR * env * 0.36)
    b.sumar_estereo(0.0, mL, mR, 1.0)
    b.sumar_mono(0.18, felt_piano(nota_hz("A5"), 0.36, 0.16), 1.0, -0.25)
    b.sumar_mono(0.32, celesta_campana(nota_hz("E6"), 0.32, 0.12), 1.0, 0.25)
    b.masterizar_y_guardar(OUT / "sfx_lluvia.wav", 0.74)

    # 9. Cosecha: rasgado suave + charango y felt piano luminoso
    b = BusEstereo(0.58, circular=False)
    rng = RNG(9404)
    lp = 0.0
    hoja = []
    for i in range(int(SR * 0.14)):
        t = i / SR
        lp = lp * 0.65 + rng.next_f() * 0.35
        hoja.append(lp * math.sin(math.pi * t / 0.14) * 0.26)
    b.sumar_mono(0.0, hoja, 1.0, -0.15)
    for off, nom, pan_c in [(0.04, "G4", -0.20), (0.10, "B4", 0.0), (0.16, "D5", 0.20), (0.22, "G5", 0.0)]:
        b.sumar_mono(off, charango_nota(nota_hz(nom), 0.32, 0.22, seed=77 + int(off * 100)), 1.0, pan_c)
    b.sumar_mono(0.22, felt_piano(nota_hz("G5"), 0.35, 0.20), 1.0, 0.15)
    b.aplicar_reverb_schroeder(0.24, 0.75)
    b.masterizar_y_guardar(OUT / "sfx_cosecha.wav", 0.78)

    # 10. Diálogo: toque cálido de felt piano/marimba
    b = BusEstereo(0.16, circular=False)
    b.sumar_mono(0.00, marimba_madera(nota_hz("E5"), 0.08, 0.22), 1.0, -0.12)
    b.sumar_mono(0.045, felt_piano(nota_hz("A5"), 0.11, 0.20), 1.0, 0.12)
    b.aplicar_reverb_schroeder(0.18, 0.45)
    b.masterizar_y_guardar(OUT / "sfx_dialogo.wav", 0.64)

    # 11. Pampa: doble "¡guau!" cariñoso + campanita
    b = BusEstereo(0.56, circular=False)
    for off, f_ini, f_fin, pan_p in [(0.02, 260.0, 440.0, -0.10), (0.18, 290.0, 510.0, 0.10)]:
        dur_g = 0.13
        ng = int(SR * dur_g)
        fase = 0.0
        ladrido = []
        for k in range(ng):
            t = k / SR
            u = t / dur_g
            f = f_ini + (f_fin - f_ini) * math.sin(math.pi * (u ** 0.7))
            fase += 2.0 * math.pi * f / SR
            env = math.sin(math.pi * u) ** 0.8 * math.exp(-4.0 * u)
            voz = 0.72 * math.sin(fase) + 0.38 * math.sin(2.0 * fase) + 0.20 * math.sin(3.0 * fase)
            ladrido.append(voz * env * 0.36)
        b.sumar_mono(off, ladrido, 1.0, pan_p)
    b.sumar_mono(0.32, celesta_campana(nota_hz("D6"), 0.22, 0.18), 1.0, 0.18)
    b.aplicar_reverb_schroeder(0.20, 0.55)
    b.masterizar_y_guardar(OUT / "sfx_pampa.wav", 0.78)

    # 12. Página / modal: hoja de pergamino + nota suave de felt piano
    b = BusEstereo(0.20, circular=False)
    rng = RNG(9505)
    lp = 0.0
    papel = []
    for i in range(int(SR * 0.13)):
        t = i / SR
        lp = lp * 0.55 + rng.next_f() * 0.45
        papel.append(lp * math.sin(math.pi * t / 0.13) * 0.22)
    b.sumar_mono(0.0, papel, 1.0, -0.15)
    b.sumar_mono(0.03, felt_piano(nota_hz("D5"), 0.14, 0.18), 1.0, 0.15)
    b.masterizar_y_guardar(OUT / "sfx_pagina.wav", 0.62)

    # 13. Logro / Misión / Visita: fanfarria cinematográfica (cello + ronroco + felt piano + celesta)
    b = BusEstereo(1.35, circular=False)
    cL, cR = cello_drone_estereo(["D3", "A3", "F#4"], 1.25, amp=0.14)
    b.sumar_estereo(0.02, cL, cR, 1.0)
    notas_logro = [(0.00, "D4", -0.28), (0.09, "F#4", -0.14), (0.18, "A4", 0.06), (0.28, "D5", 0.20), (0.40, "F#5", 0.0)]
    for off, nom, pan_l in notas_logro:
        b.sumar_haas(off, ronroco_santaolalla(nota_hz(nom), 0.78, 0.22, con_octava=False, seed=88 + int(off * 100)), 1.0, pan_l, 12.0)
        b.sumar_haas(off + 0.015, felt_piano(nota_hz(nom), 0.85, 0.20, seed=99 + int(off * 100)), 1.0, -pan_l, 12.0)
        b.sumar_mono(off + 0.02, celesta_campana(nota_hz(nom) * 2.0, 0.70, 0.14), 1.0, -pan_l)
    b.aplicar_reverb_schroeder(0.36, 1.45)
    b.aplicar_amplitud_ms(1.24, 0.18)
    b.masterizar_y_guardar(OUT / "sfx_logro.wav", 0.84)


def comprimir_pistas_largas_ogg() -> None:
    """Comprime música y ambientes largos a OGG Vorbis (q=5) si ffmpeg está disponible."""
    import shutil, subprocess
    ff = shutil.which("ffmpeg")
    if not ff:
        return
    largas = [
        "musica_valle", "musica_primavera", "musica_verano", "musica_otono", "musica_invierno",
        "amb_valle_dia", "amb_valle_noche", "amb_lluvia",
    ]
    for base in largas:
        wav = OUT / f"{base}.wav"
        ogg = OUT / f"{base}.ogg"
        if wav.is_file():
            r = subprocess.run([ff, "-y", "-hide_banner", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5", str(ogg)])
            if r.returncode == 0 and ogg.is_file():
                wav.unlink()


if __name__ == "__main__":
    gen_banda_sonora()
    gen_ambientes()
    gen_sfx()
    comprimir_pistas_largas_ogg()
    archivos = sorted(list(OUT.glob("*.wav")) + list(OUT.glob("*.ogg")))
    total_kb = sum(p.stat().st_size for p in archivos) / 1024.0
    print(f"Paisaje sonoro ambiental estéreo generado: {len(archivos)} pistas ({total_kb:.1f} KB)")
