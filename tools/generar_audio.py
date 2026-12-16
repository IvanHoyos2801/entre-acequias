"""Generador determinista de audio WAV (16-bit PCM mono, 22050 Hz) para Entre Acequias.
Usa únicamente biblioteca estándar de Python (math, struct, wave).
Salida: godot_project/assets/audio/*.wav
"""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "godot_project" / "assets" / "audio"
SR = 22050


def guardar_wav(nombre: str, muestras: list[float]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    datos = bytearray()
    for s in muestras:
        v = max(-1.0, min(1.0, s))
        datos.extend(struct.pack("<h", int(v * 32767)))
    with wave.open(str(OUT / nombre), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(datos))


def nota_guitarra(freq: float, dur: float, amp: float = 0.28) -> list[float]:
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        ataque = min(1.0, t / 0.012)
        dec = math.exp(-3.4 * t)
        # Armónicos cálidos de cuerda pulsada (nylon)
        val = (
            1.00 * math.sin(2.0 * math.pi * freq * t)
            + 0.42 * math.sin(2.0 * math.pi * freq * 2.0 * t)
            + 0.16 * math.sin(2.0 * math.pi * freq * 3.0 * t)
            + 0.06 * math.sin(2.0 * math.pi * freq * 4.0 * t)
        )
        out.append(val * ataque * dec * amp * 0.65)
    return out


def gen_musica_valle() -> None:
    # Arpegio suave estilo zamba/chacarera lenta en Re menor / Fa mayor (loop limpio de 8 s)
    dur_total = 8.0
    total = int(SR * dur_total)
    mezcla = [0.0] * total
    # Notas en Hz: D3, A3, D4, F4, E4, C4, A3, G3, Bb3, D4, A3, C#4
    secuencia = [
        (0.00, 146.83, 1.4), (0.33, 220.00, 1.0), (0.66, 293.66, 1.0), (1.00, 349.23, 1.2),
        (1.33, 329.63, 0.9), (1.66, 293.66, 1.0),
        (2.00, 174.61, 1.4), (2.33, 261.63, 1.0), (2.66, 349.23, 1.0), (3.00, 440.00, 1.2),
        (3.33, 392.00, 0.9), (3.66, 349.23, 1.0),
        (4.00, 196.00, 1.4), (4.33, 293.66, 1.0), (4.66, 392.00, 1.0), (5.00, 466.16, 1.2),
        (5.33, 440.00, 0.9), (5.66, 392.00, 1.0),
        (6.00, 110.00, 1.5), (6.33, 220.00, 1.0), (6.66, 277.18, 1.0), (7.00, 329.63, 1.1),
        (7.33, 293.66, 0.8), (7.66, 220.00, 0.6),
    ]
    for inicio, freq, dur in secuencia:
        idx0 = int(inicio * SR)
        seg = nota_guitarra(freq, dur, 0.22)
        for k, v in enumerate(seg):
            pos = (idx0 + k) % total
            mezcla[pos] += v
    # Suave murmullo de agua de acequia en el fondo
    semilla = 1234567
    prev = 0.0
    for i in range(total):
        semilla = (1103515245 * semilla + 12345) & 0x7FFFFFFF
        ruido = (semilla / 0x7FFFFFFF) * 2.0 - 1.0
        prev = prev * 0.92 + ruido * 0.08
        env_agua = 0.018 * (0.7 + 0.3 * math.sin(2.0 * math.pi * (i / total) * 2.0))
        mezcla[i] += prev * env_agua
    guardar_wav("musica_valle.wav", mezcla)


def gen_musica_estaciones() -> None:
    # 4 variaciones sutiles de guitarra criolla por estación (loop de 8 s cada una)
    perfiles = {
        "primavera": (1.00, 0.018, [(0.0, 146.83), (0.5, 220.0), (1.0, 293.66), (1.5, 349.23), (2.0, 174.61), (2.5, 261.63), (3.0, 349.23), (3.5, 440.0), (4.0, 196.0), (4.5, 293.66), (5.0, 392.0), (5.5, 466.16), (6.0, 110.0), (6.5, 220.0), (7.0, 277.18), (7.5, 329.63)]),
        "verano": (1.12, 0.014, [(0.0, 196.0), (0.4, 246.94), (0.8, 293.66), (1.2, 392.0), (2.0, 164.81), (2.4, 246.94), (2.8, 329.63), (3.2, 392.0), (4.0, 130.81), (4.4, 196.0), (4.8, 261.63), (5.2, 329.63), (6.0, 146.83), (6.4, 220.0), (6.8, 293.66), (7.2, 369.99)]),
        "otono": (0.94, 0.022, [(0.0, 130.81), (0.66, 196.0), (1.33, 246.94), (2.0, 110.0), (2.66, 164.81), (3.33, 220.0), (4.0, 146.83), (4.66, 220.0), (5.33, 293.66), (6.0, 123.47), (6.66, 196.0), (7.33, 246.94)]),
        "invierno": (0.88, 0.012, [(0.0, 110.0), (0.8, 164.81), (1.6, 220.0), (2.4, 261.63), (4.0, 130.81), (4.8, 196.0), (5.6, 246.94), (6.4, 293.66)]),
    }
    total = int(SR * 8.0)
    for est, (brillo_amp, agua_amp, notas) in perfiles.items():
        mezcla = [0.0] * total
        for inicio, freq in notas:
            idx0 = int(inicio * SR)
            seg = nota_guitarra(freq, 1.35, 0.21 * brillo_amp)
            for k, v in enumerate(seg):
                mezcla[(idx0 + k) % total] += v
        sem = 44113 + len(est) * 97
        prev = 0.0
        for i in range(total):
            sem = (1103515245 * sem + 12345) & 0x7FFFFFFF
            ruido = (sem / 0x7FFFFFFF) * 2.0 - 1.0
            prev = prev * 0.93 + ruido * 0.07
            mezcla[i] += prev * agua_amp
        guardar_wav(f"musica_{est}.wav", mezcla)


def gen_sfx() -> None:
    # 1. Sembrar (toque de tierra + gota de agua)
    n = int(SR * 0.22)
    s_sem = []
    semilla = 98765
    prev = 0.0
    for i in range(n):
        t = i / SR
        semilla = (1103515245 * semilla + 12345) & 0x7FFFFFFF
        r = (semilla / 0x7FFFFFFF) * 2.0 - 1.0
        prev = prev * 0.85 + r * 0.15
        gota = math.sin(2.0 * math.pi * (420.0 + 380.0 * t) * t) * math.exp(-18.0 * t)
        s_sem.append(prev * math.exp(-14.0 * t) * 0.45 + gota * 0.30)
    guardar_wav("sfx_sembrar.wav", s_sem)

    # 2. Moneda / venta / entrega (doble campanita cálida)
    m = [0.0] * int(SR * 0.36)
    for off, freq in [(0.0, 587.33), (0.09, 880.00)]:
        seg = nota_guitarra(freq, 0.24, 0.40)
        i0 = int(off * SR)
        for k, v in enumerate(seg):
            if i0 + k < len(m):
                m[i0 + k] += v
    guardar_wav("sfx_moneda.wav", m)

    # 3. Construir / taller (golpe de madera firme)
    c = []
    for i in range(int(SR * 0.20)):
        t = i / SR
        golpe = math.sin(2.0 * math.pi * (150.0 * math.exp(-8.0 * t)) * t) * math.exp(-22.0 * t)
        clic = math.sin(2.0 * math.pi * 620.0 * t) * math.exp(-35.0 * t)
        c.append((golpe * 0.55 + clic * 0.20))
    guardar_wav("sfx_construir.wav", c)

    # 4. Clic suave de interfaz / selección
    u = []
    for i in range(int(SR * 0.07)):
        t = i / SR
        u.append(math.sin(2.0 * math.pi * 520.0 * t) * math.exp(-55.0 * t) * 0.28)
    guardar_wav("sfx_clic.wav", u)

    # 5. Agua / riego / ordeñe (borboteo cristalino de acequia)
    ag = []
    sem_a = 55123
    prev_a = 0.0
    for i in range(int(SR * 0.30)):
        t = i / SR
        sem_a = (1103515245 * sem_a + 12345) & 0x7FFFFFFF
        r = (sem_a / 0x7FFFFFFF) * 2.0 - 1.0
        prev_a = prev_a * 0.88 + r * 0.12
        gota1 = math.sin(2.0 * math.pi * (500.0 + 420.0 * t) * t) * math.exp(-15.0 * t)
        gota2 = math.sin(2.0 * math.pi * (680.0 + 300.0 * max(0.0, t - 0.1)) * max(0.0, t - 0.1)) * math.exp(-18.0 * max(0.0, t - 0.1)) if t >= 0.1 else 0.0
        ag.append(prev_a * 0.22 * math.exp(-6.0 * t) + (gota1 + gota2) * 0.28)
    guardar_wav("sfx_agua.wav", ag)

    # 6. Éxito / entrega al club / hito de Fiesta (acorde mayor arpegiado en guitarra)
    ex = [0.0] * int(SR * 0.65)
    for off, freq in [(0.00, 293.66), (0.08, 369.99), (0.16, 440.00), (0.24, 587.33)]:
        seg = nota_guitarra(freq, 0.38, 0.36)
        i0 = int(off * SR)
        for k, v in enumerate(seg):
            if i0 + k < len(ex):
                ex[i0 + k] += v
    guardar_wav("sfx_exito.wav", ex)

    # 7. Canto de ave del valle (trino suave al avistar fauna en la libreta · v2.1.0)
    av = [0.0] * int(SR * 0.42)
    for off, f0, f1, dur in [(0.00, 1480.0, 2120.0, 0.12), (0.15, 1760.0, 2480.0, 0.16)]:
        i0 = int(off * SR)
        m_len = int(dur * SR)
        for k in range(m_len):
            t = k / SR
            frac = t / max(0.001, dur)
            freq = f0 + (f1 - f0) * math.sin(math.pi * frac)
            env = math.sin(math.pi * frac) * math.exp(-3.5 * t)
            if i0 + k < len(av):
                av[i0 + k] += math.sin(2.0 * math.pi * freq * t) * env * 0.28
    guardar_wav("sfx_ave.wav", av)

    # 8. Lluvia mansa sobre la acequia (v2.1.0)
    ll = []
    sem_l = 77321
    prev_l = 0.0
    for i in range(int(SR * 0.65)):
        t = i / SR
        sem_l = (1103515245 * sem_l + 12345) & 0x7FFFFFFF
        r = (sem_l / 0x7FFFFFFF) * 2.0 - 1.0
        prev_l = prev_l * 0.80 + r * 0.20
        env = min(1.0, t / 0.08) * math.exp(-2.8 * max(0.0, t - 0.12))
        ll.append(prev_l * env * 0.30)
    guardar_wav("sfx_lluvia.wav", ll)


if __name__ == "__main__":
    gen_musica_valle()
    gen_musica_estaciones()
    gen_sfx()
    print("Audios generados:", len(list(OUT.glob("*.wav"))))
