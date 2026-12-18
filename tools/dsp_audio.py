"""Motor DSP polifónico estéreo en Python estándar (32 kHz, 16-bit PCM) para Entre Acequias.
Implementa síntesis física Karplus-Strong (guitarra criolla / charango), bajo acústico,
quena/flauta con vibrato y aire, bandoneón cálido, bombo legüero, celesta,
mezclador estéreo con panorámica constante, reverb estéreo Schroeder circular (loop sin clic)
y masterización suave con compresor/limitador analógico.
"""
from __future__ import annotations

import array
import math
import wave
from pathlib import Path

SR = 32000

# Tabla rápida de notas musicales (temperamento igual A4 = 440 Hz)
_SEMITONOS = {
    "C": -9, "C#": -8, "Db": -8, "D": -7, "D#": -6, "Eb": -6,
    "E": -5, "F": -4, "F#": -3, "Gb": -3, "G": -2, "G#": -1,
    "Ab": -1, "A": 0, "A#": 1, "Bb": 1, "B": 2,
}


def nota_hz(nombre: str) -> float:
    """Convierte 'D4', 'F#3', 'Bb4' a frecuencia en Hz."""
    if len(nombre) >= 3 and nombre[1] in ("#", "b"):
        pc = nombre[:2]
        octv = int(nombre[2:])
    else:
        pc = nombre[0]
        octv = int(nombre[1:])
    semi = _SEMITONOS[pc] + (octv - 4) * 12
    return 440.0 * (2.0 ** (semi / 12.0))


class RNG:
    """Generador pseudoaleatorio determinista rápido (LCG)."""
    __slots__ = ("s",)

    def __init__(self, semilla: int = 1234567) -> None:
        self.s = semilla & 0x7FFFFFFF

    def next_f(self) -> float:
        self.s = (1103515245 * self.s + 12345) & 0x7FFFFFFF
        return (self.s / 0x3FFFFFFF) - 1.0


class BusEstereo:
    """Mezclador estéreo con soporte de mezcla circular (loop perfecto sin cortes)."""

    def __init__(self, dur_seg: float, circular: bool = True) -> None:
        self.n = int(round(dur_seg * SR))
        self.circular = circular
        self.L = [0.0] * self.n
        self.R = [0.0] * self.n

    def sumar_mono(self, inicio_seg: float, muestras: list[float], amp: float = 1.0, pan: float = 0.0) -> None:
        """Suma un clip mono en posición inicio_seg con ley de potencia constante (-1 izq .. +1 der)."""
        p = max(-1.0, min(1.0, pan))
        ang = (p + 1.0) * (math.pi * 0.25)
        gL = math.cos(ang) * amp
        gR = math.sin(ang) * amp
        i0 = int(round(inicio_seg * SR))
        L = self.L
        R = self.R
        N = self.n
        if self.circular:
            for k, v in enumerate(muestras):
                idx = (i0 + k) % N
                L[idx] += v * gL
                R[idx] += v * gR
        else:
            for k, v in enumerate(muestras):
                idx = i0 + k
                if 0 <= idx < N:
                    L[idx] += v * gL
                    R[idx] += v * gR

    def sumar_estereo(self, inicio_seg: float, mL: list[float], mR: list[float], amp: float = 1.0) -> None:
        i0 = int(round(inicio_seg * SR))
        L = self.L
        R = self.R
        N = self.n
        if self.circular:
            for k in range(len(mL)):
                idx = (i0 + k) % N
                L[idx] += mL[k] * amp
                R[idx] += mR[k] * amp
        else:
            for k in range(len(mL)):
                idx = i0 + k
                if 0 <= idx < N:
                    L[idx] += mL[k] * amp
                    R[idx] += mR[k] * amp

    def aplicar_reverb_schroeder(self, mezcla_wet: float = 0.24, rt60: float = 1.15) -> None:
        """Reverb estéreo cálida estilo sala de madera (4 peines + 2 pasa-todo por canal).
        En modo circular pre-calienta los retardos usando el final del loop para cero salto en t=0.
        """
        N = self.n
        if N < 2048 or mezcla_wet <= 0.0:
            return
        # Retardos primos en muestras (a 32 kHz) ligeramente distintos en L y R para amplitud estéreo
        combs_L = [941, 1117, 1301, 1483]
        combs_R = [977, 1153, 1327, 1523]
        ap_L = [181, 67]
        ap_R = [197, 73]

        def procesar_canal(x: list[float], combs: list[int], aps: list[int]) -> list[float]:
            pre = min(N, int(SR * 0.9)) if self.circular else 0
            # Entrada extendida con pre-roll del final del loop para estado estacionario exacto
            total = pre + N
            acc = [0.0] * N
            for d in combs:
                # Ganancia de realimentación calculada desde rt60
                g = max(0.35, min(0.86, 10.0 ** (-3.0 * (d / SR) / max(0.25, rt60))))
                buf = [0.0] * d
                lp = 0.0
                bi = 0
                # Pasa-bajos dentro del lazo para calidez de madera (absorbe agudos ásperos)
                damp = 0.32
                for t in range(total):
                    src = x[(N - pre + t) % N] if self.circular else x[t]
                    y = buf[bi]
                    lp = y * (1.0 - damp) + lp * damp
                    buf[bi] = src + lp * g
                    bi += 1
                    if bi == d:
                        bi = 0
                    if t >= pre:
                        acc[t - pre] += y * 0.25
            # Dos filtros pasa-todo en serie para difusión sedosa
            sig = acc
            for d in aps:
                buf = [0.0] * d
                bi = 0
                g_ap = 0.5
                out = [0.0] * N
                # Pre-roll corto en circular
                if self.circular:
                    p2 = min(N, d * 4)
                    for t in range(p2):
                        s_in = sig[(N - p2 + t) % N]
                        b_out = buf[bi]
                        buf[bi] = s_in + b_out * g_ap
                        bi += 1
                        if bi == d:
                            bi = 0
                for t in range(N):
                    s_in = sig[t]
                    b_out = buf[bi]
                    y = -g_ap * s_in + b_out
                    buf[bi] = s_in + b_out * g_ap
                    out[t] = y
                    bi += 1
                    if bi == d:
                        bi = 0
                sig = out
            return sig

        wetL = procesar_canal(self.L, combs_L, ap_L)
        wetR = procesar_canal(self.R, combs_R, ap_R)
        dry = 1.0 - mezcla_wet * 0.34
        for i in range(N):
            self.L[i] = self.L[i] * dry + wetL[i] * mezcla_wet
            self.R[i] = self.R[i] * dry + wetR[i] * mezcla_wet

    def aplicar_amplitud_ms(self, width: float = 1.28, calidez_lp: float = 0.0) -> None:
        """Procesamiento Mid/Side (M/S) profesional + calidez opcional tipo cinta (low-pass suave).
        width > 1.0 abre el campo estéreo manteniendo graves/centro sólidos.
        """
        N = self.n
        L = self.L
        R = self.R
        # Suavizado de cinta suave (shaving de agudos metálicos duros)
        if calidez_lp > 0.0:
            a = max(0.0, min(0.65, calidez_lp))
            b = 1.0 - a
            pL = L[-1] if self.circular else 0.0
            pR = R[-1] if self.circular else 0.0
            for i in range(N):
                pL = L[i] * b + pL * a
                pR = R[i] * b + pR * a
                L[i] = pL
                R[i] = pR
        if abs(width - 1.0) > 0.01:
            for i in range(N):
                mid = (L[i] + R[i]) * 0.5
                side = (L[i] - R[i]) * 0.5 * width
                L[i] = mid + side
                R[i] = mid - side

    def sumar_haas(self, inicio_seg: float, muestras: list[float], amp: float = 1.0,
                   pan: float = 0.0, retardo_ms: float = 14.0) -> None:
        """Suma un sonido con efecto Haas sutil (micro-retardo 10-20 ms en canal opuesto)
        para lograr amplitud espacial orgánica y soñadora en guitarra/ronroco/felt piano.
        """
        p = max(-1.0, min(1.0, pan))
        ang = (p + 1.0) * (math.pi * 0.25)
        gL = math.cos(ang) * amp
        gR = math.sin(ang) * amp
        d_samp = int(round((retardo_ms / 1000.0) * SR))
        i0 = int(round(inicio_seg * SR))
        L = self.L
        R = self.R
        N = self.n
        offL = 0 if p <= 0.0 else d_samp
        offR = d_samp if p <= 0.0 else 0
        if self.circular:
            for k, v in enumerate(muestras):
                L[(i0 + k + offL) % N] += v * gL
                R[(i0 + k + offR) % N] += v * gR
        else:
            for k, v in enumerate(muestras):
                idxL = i0 + k + offL
                idxR = i0 + k + offR
                if 0 <= idxL < N:
                    L[idxL] += v * gL
                if 0 <= idxR < N:
                    R[idxR] += v * gR

    def masterizar_y_guardar(self, ruta: Path, pico_objetivo: float = 0.86, dc_block: bool = True) -> None:
        """Elimina DC offset, aplica saturación suave cálida (tanh), normaliza y escribe WAV estéreo 16-bit."""
        N = self.n
        L = self.L
        R = self.R
        if dc_block and N > 0:
            mL = sum(L) / N
            mR = sum(R) / N
            for i in range(N):
                L[i] -= mL
                R[i] -= mR

        # Compresión suave de picos (soft-clipping analógico musical)
        pico = 1e-6
        for i in range(N):
            a = abs(L[i])
            b = abs(R[i])
            if a > pico:
                pico = a
            if b > pico:
                pico = b

        # Ganancia previa moderada + tanh suave para calidez sin distorsión
        pre_gain = min(2.2, (pico_objetivo * 1.12) / pico)
        escala_final = pico_objetivo / math.tanh(pico * pre_gain) if pico * pre_gain > 0.01 else 1.0

        # En loops circulares: empatar los últimos 15 ms suavemente con la muestra t=0 para loop_jump ~ 0
        if self.circular and N > 1024:
            xf_c = min(N // 16, int(SR * 0.015))
            l0, r0 = L[0], R[0]
            for k in range(xf_c):
                w = (k + 1) / xf_c  # 0 -> 1 al llegar a N-1
                idx_fin = N - xf_c + k
                L[idx_fin] = L[idx_fin] * (1.0 - w) + l0 * w
                R[idx_fin] = R[idx_fin] * (1.0 - w) + r0 * w

        # Pequeño fade-in/out de 5 ms SOLO si no es circular (SFX) para cero clic
        fade_n = 0 if self.circular else min(N // 6, int(SR * 0.005))

        pcm = array.array("h")
        pcm_append = pcm.append
        for i in range(N):
            vL = math.tanh(L[i] * pre_gain) * escala_final
            vR = math.tanh(R[i] * pre_gain) * escala_final
            if fade_n > 0:
                if i < fade_n:
                    f = i / fade_n
                    vL *= f
                    vR *= f
                elif i >= N - fade_n:
                    f = (N - 1 - i) / fade_n
                    vL *= f
                    vR *= f
            sL = int(max(-1.0, min(1.0, vL)) * 32767.0)
            sR = int(max(-1.0, min(1.0, vR)) * 32767.0)
            pcm_append(sL)
            pcm_append(sR)

        ruta.parent.mkdir(parents=True, exist_ok=True)
        with wave.open(str(ruta), "wb") as wf:
            wf.setnchannels(2)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            wf.writeframes(pcm.tobytes())


# =============================================================================
# SINTETIZADORES DE INSTRUMENTOS ACÚSTICOS CRIOLLOS Y COZY
# =============================================================================

def guitarra_nylon(freq: float, dur: float, amp: float = 0.28, brillo: float = 0.52, seed: int = 101) -> list[float]:
    """Guitarra criolla con síntesis física Karplus-Strong + calidez de caja de madera."""
    n = max(1, int(dur * SR))
    periodo = max(4, int(round(SR / max(40.0, freq))))
    rng = RNG(seed + int(freq * 13))
    # Excitación de cuerda con yema (ruido filtrado suave + pulso triangular)
    buf = [0.0] * periodo
    prev_r = 0.0
    alpha_ex = 0.18 + 0.45 * max(0.0, min(1.0, brillo))
    for i in range(periodo):
        r = rng.next_f()
        prev_r = prev_r * (1.0 - alpha_ex) + r * alpha_ex
        tri = 1.0 - abs((i / periodo) * 2.0 - 1.0)
        buf[i] = prev_r * 0.72 + (tri - 0.5) * 0.45
    # Quitar DC del buffer inicial
    media = sum(buf) / periodo
    for i in range(periodo):
        buf[i] -= media

    # Factor de amortiguamiento realista según frecuencia
    dec_loop = 0.9965 if freq < 260.0 else (0.9948 if freq < 520.0 else 0.9922)
    peso_a = 0.52 + 0.20 * max(0.0, min(1.0, brillo))
    peso_b = 1.0 - peso_a

    out = [0.0] * n
    idx = 0
    prev_y = buf[-1]
    # Resonancia sutil de caja acústica (~110 Hz)
    cuerpo_lp = 0.0
    fade_out_n = min(n // 4, int(SR * 0.045))
    for i in range(n):
        y = buf[idx]
        nuevo = (y * peso_a + prev_y * peso_b) * dec_loop
        buf[idx] = nuevo
        prev_y = y
        idx += 1
        if idx == periodo:
            idx = 0
        # Realce cálido del cuerpo de madera
        cuerpo_lp = cuerpo_lp * 0.94 + y * 0.06
        muestra = (y * 0.84 + cuerpo_lp * 0.42) * amp
        if i < 64:
            muestra *= i / 64.0
        elif i >= n - fade_out_n and fade_out_n > 0:
            muestra *= (n - 1 - i) / fade_out_n
        out[i] = muestra
    return out


def acorde_rasgueado(bus: BusEstereo, inicio_seg: float, notas: list[str], dur: float,
                     amp: float = 0.16, pan: float = -0.25, hacia_abajo: bool = True,
                     brillo: float = 0.50, paso_strum: float = 0.017, seed: int = 200) -> None:
    """Rasgueo realista de guitarra criolla (cuerdas escalonadas en el tiempo)."""
    orden = notas if hacia_abajo else list(reversed(notas))
    for k, nom in enumerate(orden):
        hz = nota_hz(nom)
        acento = 1.0 - 0.07 * k if hacia_abajo else 0.85 + 0.04 * k
        seg = guitarra_nylon(hz, dur, amp * acento, brillo=brillo, seed=seed + k * 37)
        # Ligera dispersión estéreo de cada cuerda
        pan_c = max(-0.9, min(0.9, pan + (k - len(orden) * 0.5) * 0.05))
        bus.sumar_mono(inicio_seg + k * paso_strum, seg, 1.0, pan_c)


def charango_nota(freq: float, dur: float, amp: float = 0.15, seed: int = 303) -> list[float]:
    """Cuerda doble brillante de charango argentino (coro natural con ligero detune)."""
    s1 = guitarra_nylon(freq, dur, amp * 0.58, brillo=0.78, seed=seed)
    s2 = guitarra_nylon(freq * 1.0022, dur, amp * 0.48, brillo=0.72, seed=seed + 19)
    return [a + b for a, b in zip(s1, s2)]


def bajo_criollo(freq: float, dur: float, amp: float = 0.30) -> list[float]:
    """Bajo acústico / guitarrón cálido con ataque de yema y armónicos redondos."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    w = 2.0 * math.pi * freq / SR
    fade_out = min(n // 4, int(SR * 0.06))
    for i in range(n):
        t = i / SR
        atk = min(1.0, t / 0.018)
        env = math.exp(-1.9 * t) * atk
        if i >= n - fade_out and fade_out > 0:
            env *= (n - 1 - i) / fade_out
        # Fundamental + 2º armónico cálido + ligero 3º que muere rápido
        v = (
            1.00 * math.sin(w * i)
            + 0.38 * math.sin(w * 2.0 * i) * math.exp(-2.8 * t)
            + 0.12 * math.sin(w * 3.0 * i) * math.exp(-7.0 * t)
        )
        out[i] = v * env * amp * 0.78
    return out


def quena_flauta(freq: float, dur: float, amp: float = 0.19, vibrato_prof: float = 0.0085, seed: int = 404) -> list[float]:
    """Quena / flauta dulce criolla con ataque de soplo expresivo y vibrato retrasado."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    rng = RNG(seed + int(freq * 7))
    fase = 0.0
    bp1 = 0.0
    bp2 = 0.0
    atk_t = min(0.085, dur * 0.25)
    rel_t = min(0.14, dur * 0.32)
    for i in range(n):
        t = i / SR
        # Envolvente expresiva con legato suave
        if t < atk_t:
            env = math.sin((t / max(0.001, atk_t)) * math.pi * 0.5)
        elif t > dur - rel_t:
            env = math.cos(((t - (dur - rel_t)) / max(0.001, rel_t)) * math.pi * 0.5)
        else:
            # Pequeño arco dinámico natural de soplo
            u = (t - atk_t) / max(0.001, dur - atk_t - rel_t)
            env = 0.92 + 0.08 * math.sin(math.pi * u)

        # Vibrato que entra suavemente tras 0.16 s
        vib_env = max(0.0, min(1.0, (t - 0.14) / 0.22))
        vib = 1.0 + vibrato_prof * vib_env * math.sin(2.0 * math.pi * 5.2 * t)
        fase += 2.0 * math.pi * (freq * vib) / SR

        tono = (
            1.00 * math.sin(fase)
            + 0.24 * math.sin(2.0 * fase)
            + 0.08 * math.sin(3.0 * fase)
            + 0.03 * math.sin(4.0 * fase)
        )
        # Soplo de madera filtrado sutil (más presente en el ataque)
        r = rng.next_f()
        bp1 = bp1 * 0.86 + r * 0.14
        bp2 = bp2 * 0.92 + bp1 * 0.08
        aire = (bp1 - bp2) * (0.24 * math.exp(-10.0 * t) + 0.045)
        out[i] = (tono * 0.78 + aire) * env * amp
    return out


def pad_bandoneon(notas: list[str], dur: float, amp: float = 0.095) -> list[float]:
    """Acorde cálido de bandoneón / acordeón suave con respiración de fuelle y ligero chorus."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    freqs = [nota_hz(nom) for nom in notas]
    atk = min(0.45, dur * 0.28)
    rel = min(0.55, dur * 0.30)
    norm = 1.0 / max(1.0, math.sqrt(len(freqs)))
    # Precalcular velocidades angulares con dos lengüetas ligeramente desafinadas (±2.2 cents)
    pares = [(2.0 * math.pi * f / SR, 2.0 * math.pi * (f * 1.0013) / SR) for f in freqs]
    for i in range(n):
        t = i / SR
        if t < atk:
            env = math.sin((t / max(0.001, atk)) * math.pi * 0.5)
        elif t > dur - rel:
            env = math.cos(((t - (dur - rel)) / max(0.001, rel)) * math.pi * 0.5)
        else:
            env = 0.88 + 0.12 * math.sin(2.0 * math.pi * (t / max(0.2, dur)))
        suma = 0.0
        for w1, w2 in pares:
            p1 = w1 * i
            p2 = w2 * i
            # Timbre cálido de lengüeta suavizada (pasa-bajos implícito en pesos de armónicos)
            suma += (
                0.65 * math.sin(p1) + 0.55 * math.sin(p2)
                + 0.22 * math.sin(2.0 * p1) + 0.14 * math.sin(3.0 * p2)
                + 0.05 * math.sin(4.0 * p1)
            )
        out[i] = suma * norm * env * amp * 0.42
    return out


def celesta_campana(freq: float, dur: float, amp: float = 0.16) -> list[float]:
    """Celesta / campanita dulce de madera y metal para invierno, logros y cosechas."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    w = 2.0 * math.pi * freq / SR
    for i in range(n):
        t = i / SR
        atk = min(1.0, t / 0.006)
        v = (
            1.00 * math.sin(w * i) * math.exp(-3.1 * t)
            + 0.32 * math.sin(w * 2.0 * i) * math.exp(-6.2 * t)
            + 0.14 * math.sin(w * 3.98 * i) * math.exp(-11.0 * t)
            + 0.06 * math.sin(w * 6.02 * i) * math.exp(-18.0 * t)
        )
        out[i] = v * atk * amp * 0.72
    return out


def bombo_parche(amp: float = 0.24) -> list[float]:
    """Golpe grave y cálido en el parche de cuero del bombo legüero criollo."""
    dur = 0.32
    n = int(dur * SR)
    out = [0.0] * n
    fase = 0.0
    rng = RNG(808)
    lp = 0.0
    for i in range(n):
        t = i / SR
        freq = 54.0 + 46.0 * math.exp(-26.0 * t)
        fase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.004) * math.exp(-9.5 * t)
        r = rng.next_f()
        lp = lp * 0.85 + r * 0.15
        golpe_maza = lp * math.exp(-42.0 * t) * 0.25
        out[i] = (math.sin(fase) * 0.90 + 0.18 * math.sin(2.0 * fase) * math.exp(-18.0 * t) + golpe_maza) * env * amp
    return out


def bombo_aro(amp: float = 0.16) -> list[float]:
    """Golpe seco de palillo en el aro de madera del bombo legüero."""
    dur = 0.11
    n = int(dur * SR)
    out = [0.0] * n
    rng = RNG(909)
    lp = 0.0
    for i in range(n):
        t = i / SR
        r = rng.next_f()
        lp = lp * 0.60 + r * 0.40
        env = min(1.0, t / 0.0018) * math.exp(-38.0 * t)
        madera = (
            0.65 * math.sin(2.0 * math.pi * 680.0 * t)
            + 0.42 * math.sin(2.0 * math.pi * 1410.0 * t)
            + 0.25 * math.sin(2.0 * math.pi * 2380.0 * t)
            + 0.30 * lp
        )
        out[i] = madera * env * amp * 0.62
    return out


def marimba_madera(freq: float, dur: float = 0.16, amp: float = 0.28) -> list[float]:
    """Toque percusivo cálido de marimba / madera noble (ideal para UI y feedback táctil)."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    w = 2.0 * math.pi * freq / SR
    for i in range(n):
        t = i / SR
        atk = min(1.0, t / 0.0025)
        v = (
            1.00 * math.sin(w * i) * math.exp(-16.0 * t)
            + 0.28 * math.sin(w * 3.96 * i) * math.exp(-42.0 * t)
            + 0.08 * math.sin(w * 9.2 * i) * math.exp(-75.0 * t)
        )
        out[i] = v * atk * amp * 0.80
    return out


def lecho_acequia_estereo(dur: float, amp: float = 0.032, seed: int = 707) -> tuple[list[float], list[float]]:
    """Murmullo orgánico estéreo de agua corriendo por acequia de piedra (loop circular suave)."""
    n = int(round(dur * SR))
    rngL = RNG(seed)
    rngR = RNG(seed + 7919)
    L = [0.0] * n
    R = [0.0] * n
    aL1 = aL2 = aL3 = 0.0
    aR1 = aR2 = aR3 = 0.0
    # Pre-calentamiento para continuidad circular
    for _ in range(512):
        rL = rngL.next_f()
        aL1 = aL1 * 0.90 + rL * 0.10
        aL2 = aL2 * 0.97 + aL1 * 0.03
        rR = rngR.next_f()
        aR1 = aR1 * 0.90 + rR * 0.10
        aR2 = aR2 * 0.97 + aR1 * 0.03
    for i in range(n):
        u = i / n
        rL = rngL.next_f()
        rR = rngR.next_f()
        # Banda media-suave (corriente de agua) + ligera espuma aguda modulada
        aL1 = aL1 * 0.86 + rL * 0.14
        aL2 = aL2 * 0.965 + aL1 * 0.035
        aL3 = aL3 * 0.68 + rL * 0.32
        aR1 = aR1 * 0.86 + rR * 0.14
        aR2 = aR2 * 0.965 + aR1 * 0.035
        aR3 = aR3 * 0.68 + rR * 0.32
        modL = 0.78 + 0.22 * math.sin(2.0 * math.pi * (u * 3.0))
        modR = 0.78 + 0.22 * math.sin(2.0 * math.pi * (u * 3.0 + 0.31))
        L[i] = ((aL1 - aL2) * 1.4 + aL3 * 0.18) * modL * amp
        R[i] = ((aR1 - aR2) * 1.4 + aR3 * 0.18) * modR * amp
    # Crossfade circular en los últimos 0.35 s para unión imperceptible
    xf = min(n // 8, int(SR * 0.35))
    for k in range(xf):
        t = k / xf
        # Mezcla suave entre el extremo y el inicio
        L[k] = L[k] * t + L[n - xf + k] * (1.0 - t)
        R[k] = R[k] * t + R[n - xf + k] * (1.0 - t)
    return L, R


def trino_pajaro(f0: float, f1: float, dur: float, amp: float = 0.18) -> list[float]:
    """Frase natural de ave patagónica con deslizamiento melódico y segundo armónico suave."""
    n = max(1, int(dur * SR))
    out = [0.0] * n
    fase = 0.0
    for i in range(n):
        t = i / SR
        u = t / max(0.001, dur)
        freq = f0 + (f1 - f0) * math.sin(math.pi * u) + 65.0 * math.sin(2.0 * math.pi * 18.0 * t) * u
        fase += 2.0 * math.pi * freq / SR
        env = math.sin(math.pi * u) ** 1.3
        out[i] = (0.85 * math.sin(fase) + 0.15 * math.sin(2.0 * fase)) * env * amp
    return out


# =============================================================================
# INSTRUMENTOS AMBIENTALES ARGENTINOS (v3.6.0 · INSPIRACIÓN SANTAOLALLA & COZY)
# =============================================================================

def ronroco_santaolalla(freq: float, dur: float, amp: float = 0.24, con_octava: bool = True, seed: int = 601) -> list[float]:
    """Ronroco argentino de cuerdas dobles con timbre amaderado, micro-roce de dedo/traste
    y resonancia acampanada prolongada (inspirado en Gustavo Santaolalla).
    """
    s_a = guitarra_nylon(freq, dur, amp * 0.56, brillo=0.64, seed=seed)
    s_b = guitarra_nylon(freq * 1.0026, dur, amp * 0.44, brillo=0.58, seed=seed + 29)
    n = len(s_a)
    out = [s_a[i] + s_b[i] for i in range(n)]
    if con_octava and freq >= 180.0:
        s_oct = guitarra_nylon(freq * 0.5, dur, amp * 0.28, brillo=0.36, seed=seed + 53)
        for i in range(n):
            out[i] += s_oct[i]
    # Micro-textura táctil de yema y traste (primeros 18 ms) para intimidad acústica real
    rng = RNG(seed + 91)
    lp = 0.0
    n_tx = min(n, int(SR * 0.022))
    for i in range(n_tx):
        t = i / SR
        lp = lp * 0.72 + rng.next_f() * 0.28
        out[i] += lp * math.exp(-130.0 * t) * amp * 0.16
    return out


def felt_piano(freq: float, dur: float, amp: float = 0.22, seed: int = 701) -> list[float]:
    """Piano acústico con sordina de fieltro (Felt Piano): ataque aterciopelado,
    armónicos suaves con calidez íntima y golpe sutil de martillo de fieltro.
    """
    n = max(1, int(dur * SR))
    out = [0.0] * n
    w = 2.0 * math.pi * freq / SR
    w_det = 2.0 * math.pi * (freq * 1.0009) / SR
    rng = RNG(seed + int(freq))
    lp_f = 0.0
    fade_out = min(n // 4, int(SR * 0.09))
    # Decaimiento natural más largo en graves, más dulce en agudos
    dec_base = 0.85 if freq < 320.0 else (1.25 if freq < 640.0 else 1.85)
    for i in range(n):
        t = i / SR
        atk = min(1.0, t / 0.024)
        env = atk * math.exp(-dec_base * t)
        if i >= n - fade_out and fade_out > 0:
            env *= (n - 1 - i) / fade_out
        # Timbre cálido de fieltro: fundamental dominante, 2º dulce, 3º muy suave
        v = (
            0.70 * math.sin(w * i)
            + 0.45 * math.sin(w_det * i)
            + 0.22 * math.sin(w * 2.0 * i) * math.exp(-2.8 * t)
            + 0.06 * math.sin(w * 3.0 * i) * math.exp(-6.5 * t)
        )
        # Toque sutil del martillo de fieltro sobre la cuerda (primeros 25 ms)
        if i < 800:
            lp_f = lp_f * 0.88 + rng.next_f() * 0.12
            v += lp_f * math.exp(-95.0 * t) * 0.14
        out[i] = v * env * amp * 0.72
    return out


def cello_drone_estereo(notas: list[str], dur: float, amp: float = 0.11, seed: int = 801) -> tuple[list[float], list[float]]:
    """Colchón envolvente estéreo de cuerdas graves/cello frotado con respiración lenta
    y ligera diferencia de fase entre L y R para abrir los Sides sin ensuciar el centro.
    """
    n = max(1, int(dur * SR))
    L = [0.0] * n
    R = [0.0] * n
    freqs = [nota_hz(nom) for nom in notas]
    norm = 1.0 / max(1.0, math.sqrt(len(freqs)))
    atk = min(1.4, dur * 0.30)
    rel = min(1.6, dur * 0.32)
    # Dos voces por nota (L y R ligeramente desafinadas ±3 cents con LFO de arco opuesto)
    datos = [(f, 2.0 * math.pi * f / SR, 2.0 * math.pi * (f * 1.0017) / SR, 0.35 + k * 0.19) for k, f in enumerate(freqs)]
    for i in range(n):
        t = i / SR
        if t < atk:
            env = math.sin((t / max(0.001, atk)) * math.pi * 0.5)
        elif t > dur - rel:
            env = math.cos(((t - (dur - rel)) / max(0.001, rel)) * math.pi * 0.5)
        else:
            env = 0.90 + 0.10 * math.sin(2.0 * math.pi * 0.22 * t)
        sL = 0.0
        sR = 0.0
        for _f, wL, wR, ph in datos:
            vib = 1.0 + 0.003 * math.sin(2.0 * math.pi * 4.4 * t + ph)
            aL = wL * i * vib
            aR = wR * i * vib + ph
            sL += 0.72 * math.sin(aL) + 0.24 * math.sin(2.0 * aL) + 0.09 * math.sin(3.0 * aL) + 0.03 * math.sin(4.0 * aL)
            sR += 0.72 * math.sin(aR) + 0.24 * math.sin(2.0 * aR) + 0.09 * math.sin(3.0 * aR) + 0.03 * math.sin(4.0 * aR)
        g = norm * env * amp * 0.45
        L[i] = sL * g
        R[i] = sR * g
    return L, R


def canto_chingolo(amp: float = 0.12) -> list[float]:
    """Canto característico del chingolo argentino: 3 silbidos claros + trino descendente suave."""
    dur = 0.85
    n = int(SR * dur)
    out = [0.0] * n
    notas = [(0.00, 3100.0, 0.13), (0.17, 3450.0, 0.14), (0.35, 2950.0, 0.12), (0.50, 3300.0, 0.28)]
    for idx_n, (off, f0, d) in enumerate(notas):
        i0 = int(off * SR)
        m = int(d * SR)
        fase = 0.0
        for k in range(m):
            t = k / SR
            u = t / max(0.001, d)
            if idx_n == 3:
                # Trino rápido final típico del chingolo
                f = f0 - 480.0 * u + 190.0 * math.sin(2.0 * math.pi * 28.0 * t)
            else:
                f = f0 + 90.0 * math.sin(math.pi * u)
            fase += 2.0 * math.pi * f / SR
            env = math.sin(math.pi * u) ** 1.1
            if i0 + k < n:
                out[i0 + k] += math.sin(fase) * env * amp
    return out


def grillo_nocturno(freq: float = 4150.0, dur: float = 0.42, pulsos: int = 4, amp: float = 0.065) -> list[float]:
    """Chirrido suave y orgánico de grillo nocturno patagónico (sin estridencia)."""
    n = int(SR * dur)
    out = [0.0] * n
    w = 2.0 * math.pi * freq / SR
    for i in range(n):
        t = i / SR
        u = t / max(0.001, dur)
        pulso = max(0.0, math.sin(math.pi * pulsos * u)) ** 2.2
        env = math.sin(math.pi * u) * pulso
        out[i] = (0.85 * math.sin(w * i) + 0.15 * math.sin(w * 2.0 * i)) * env * amp
    return out
