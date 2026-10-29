#!/usr/bin/env python3
"""Procedural sound effects and music for GÁNH!.

Every sound in the game is synthesised by this script (no third-party samples), so the
team owns all audio. Run from the repo root:  python3 game/tools/gen_audio.py
Requires numpy. Output: game/assets/audio/*.wav (22.05 kHz, mono, 16-bit).
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(7)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.005, d=0.2, curve=4.0):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(a, 1e-4)) * np.exp(-curve * t / max(d, 1e-4))
    return e


def write(name, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = x / peak * gain
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def sine(f, dur, phase=0.0):
    return np.sin(2 * np.pi * f * t_axis(dur) + phase)


def pluck(freq, dur, bright=0.5, decay=0.996):
    """Karplus-Strong plucked string (zither / đàn tranh flavour)."""
    n = int(SR * dur)
    p = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, p) * (1 - bright) + np.sign(rng.uniform(-1, 1, p)) * bright
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = decay * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out * env(n, 0.001, dur, 1.5)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(x, alpha):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def woodblock(dur=0.12, f=900):
    n = int(SR * dur)
    return (sine(f, dur) * 0.7 + sine(f * 2.7, dur) * 0.3) * env(n, 0.001, 0.04, 6)


def pitch_sweep(f0, f1, dur, wave_fn=np.sin):
    t = t_axis(dur)
    f = np.linspace(f0, f1, t.size)
    return wave_fn(2 * np.pi * np.cumsum(f) / SR)


# ---------------------------------------------------------------- effects
def gen_effects():
    n = int(SR * 0.12)
    write("ui_click", woodblock(0.12, 1250) * 0.8, 0.6)

    d = 0.18
    write("pickup", pitch_sweep(420, 900, d) * env(int(SR * d), 0.002, 0.12, 3), 0.75)

    d = 0.7
    x = np.zeros(int(SR * d))
    for k, f in enumerate([1318.5, 1760.0, 2637.0]):
        s = int(SR * 0.07 * k)
        tone = (sine(f, d - 0.07 * k) + 0.4 * sine(f * 2.01, d - 0.07 * k)) * env(int(SR * (d - 0.07 * k)), 0.002, 0.35, 3)
        x[s:s + tone.size] += tone
    write("deliver", x, 0.75)

    d = 0.6
    clatter = np.zeros(int(SR * d))
    for _ in range(9):
        s = int(rng.uniform(0, 0.3) * SR)
        f = rng.uniform(500, 2400)
        hit = (sine(f, 0.12) * 0.6 + noise(0.12) * 0.4) * env(int(SR * 0.12), 0.001, 0.05, 5)
        clatter[s:s + hit.size] += hit * rng.uniform(0.4, 1.0)
    thud = sine(90, d) * env(int(SR * d), 0.002, 0.15, 5)
    write("spill", clatter + thud * 0.8, 0.85)

    d = 0.55
    t = t_axis(d)
    horn = np.sign(np.sin(2 * np.pi * 410 * t)) * 0.5 + np.sign(np.sin(2 * np.pi * 515 * t)) * 0.5
    horn = lowpass(horn, 0.25) * np.minimum(1, t / 0.02) * np.minimum(1, (d - t) / 0.05)
    write("honk", horn, 0.6)

    d = 0.9
    t = t_axis(d)
    trill = 1 + 0.5 * (np.sin(2 * np.pi * 28 * t) > 0)
    whistle = np.sin(2 * np.pi * np.cumsum(2900 + 120 * trill) / SR) * (0.8 + 0.2 * noise(d))
    whistle *= np.minimum(1, t / 0.03) * np.minimum(1, (d - t) / 0.08)
    write("whistle", whistle, 0.55)

    d = 0.8
    sad = pitch_sweep(440, 180, d, lambda p: np.sign(np.sin(p))) * env(int(SR * d), 0.01, 0.6, 2)
    write("caught", lowpass(sad, 0.2) + sine(70, d) * env(int(SR * d), 0.002, 0.2, 5), 0.7)

    d = 0.35
    bonk = pitch_sweep(320, 110, d) * env(int(SR * d), 0.001, 0.2, 4) + noise(d) * env(int(SR * d), 0.001, 0.03, 8) * 0.4
    write("bonk", bonk, 0.8)

    write("tick", woodblock(0.08, 1800), 0.5)

    d = 0.5
    ding = (sine(1975, d) + 0.5 * sine(2960, d) + 0.25 * sine(3950, d)) * env(int(SR * d), 0.001, 0.4, 3)
    write("order", ding, 0.5)

    d = 0.4
    crack = noise(d) * env(int(SR * d), 0.001, 0.08, 6) + sine(140, d) * env(int(SR * d), 0.001, 0.2, 5)
    write("tray_drop", crack, 0.85)

    d = 0.25
    write("hide", lowpass(noise(d), 0.08) * env(int(SR * d), 0.03, 0.2, 2), 0.5)

    write("win", phrase([("G4", 0.15), ("A4", 0.15), ("C5", 0.15), ("D5", 0.15), ("G5", 0.6)], 0.15), 0.8)
    write("lose", phrase([("D5", 0.25), ("C5", 0.25), ("A4", 0.25), ("G4", 0.8)], 0.25, decay=0.993), 0.8)


NOTE = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}


def hz(name):
    n, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[n] + 12 * (octave - 4)) / 12)


def phrase(notes, step, decay=0.996):
    total = sum(d for _, d in notes) + 1.2
    x = np.zeros(int(SR * total))
    pos = 0.0
    for name, dur in notes:
        tone = pluck(hz(name), dur + 1.0, 0.4, decay)
        s = int(pos * SR)
        x[s:s + tone.size] += tone
        pos += dur
    return x


# ---------------------------------------------------------------- music
def loop_track(name, bpm, scale, bass_root, melody_seed, bars=16, swing=0.0, night=False):
    beat = 60.0 / bpm
    length = bars * 4 * beat
    n = int(SR * length)
    x = np.zeros(n + SR * 2)
    r = np.random.default_rng(melody_seed)

    def place(sig, start):
        s = int(start * SR)
        x[s:s + sig.size] += sig

    # Melody: pentatonic random walk, phrase repeats every 4 bars with variation.
    motif = []
    idx = 2
    for _ in range(16):
        idx = int(np.clip(idx + r.choice([-2, -1, -1, 0, 1, 1, 2]), 0, len(scale) - 1))
        motif.append(idx if r.random() > 0.18 else None)
    for bar in range(bars):
        for k in range(4):
            beat_t = (bar * 4 + k) * beat
            # percussion: mõ (woodblock) on beats, light shaker on offbeats
            place(woodblock(0.1, 1000 if k % 2 == 0 else 760) * (0.45 if night else 0.55), beat_t)
            if not night:
                place(lowpass(noise(0.05), 0.6) * env(int(SR * 0.05), 0.001, 0.02, 5) * 0.12, beat_t + beat * (0.5 + swing))
        # bass: root / fifth
        root = bass_root * (1.5 if bar % 4 == 2 else 1.0)
        place(pluck(root, beat * 2 + 0.5, 0.2, 0.998) * 0.7, bar * 4 * beat)
        place(pluck(root * (1.5 if bar % 2 else 1.0), beat * 2 + 0.5, 0.2, 0.998) * 0.55, (bar * 4 + 2) * beat)
        phrase_bar = bar % 4
        for k in range(4):
            note = motif[(phrase_bar * 4 + k + (bar // 4) * (1 if bar % 8 >= 4 else 0)) % 16]
            if note is None:
                continue
            f = scale[note] * (2 if bar >= bars // 2 and k % 2 == 1 and not night else 1)
            place(pluck(f, beat * 1.5, 0.55, 0.995) * 0.6, (bar * 4 + k) * beat)
    # Wrap the reverb/decay tail to the start for a seamless loop.
    tail = x[n:]
    x = x[:n]
    x[:tail.size] += tail
    write(name, x, 0.7)


def gen_music():
    c_major_pent = [hz(n) for n in ["C4", "D4", "F4", "G4", "A4", "C5", "D5", "F5"]]
    a_minor_pent = [hz(n) for n in ["A3", "C4", "D4", "E4", "G4", "A4", "C5", "D5"]]
    loop_track("music_day", 104, c_major_pent, hz("C2") * 2, 11, swing=0.08)
    loop_track("music_night", 84, a_minor_pent, hz("A2"), 23, night=True)
    loop_track("music_menu", 92, c_major_pent, hz("F2") * 2, 5, bars=8)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    gen_effects()
    gen_music()
    print("wrote", sorted(os.listdir(OUT)))
