#!/usr/bin/env python3
"""Synthesizes every sound effect and the background music from code (no third party audio).
Writes Ogg Vorbis files to assets/audio/sfx/ and assets/audio/music/."""
import os, subprocess, tempfile
import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 22050
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, r=0.2, sustain=1.0):
    e = np.ones(n) * sustain
    na = max(1, int(a * SR)); nr = max(1, min(n - na, int(r * SR)))
    e[:na] = np.linspace(0, sustain, na)
    e[-nr:] = np.linspace(sustain, 0, nr) ** 2
    return e
def tone(f, d, shape="sine", a=0.005, r=None, vol=1.0):
    x = t(d); r = d * 0.8 if r is None else r
    if callable(f): ph = 2 * np.pi * np.cumsum(f(x)) / SR
    else: ph = 2 * np.pi * f * x
    if shape == "sine": w = np.sin(ph)
    elif shape == "tri": w = 2 / np.pi * np.arcsin(np.sin(ph))
    elif shape == "bell": w = np.sin(ph) + 0.4 * np.sin(2.76 * ph) * np.exp(-x * 6) + 0.2 * np.sin(5.4 * ph) * np.exp(-x * 9)
    elif shape == "square": w = np.sign(np.sin(ph)) * 0.5
    return w * env(len(x), a, r) * vol
def seq(*parts, gap=0.0):
    out = []
    for p in parts:
        out.append(p); out.append(np.zeros(int(gap * SR)))
    return np.concatenate(out)
def mix(*xs):
    n = max(len(x) for x in xs); o = np.zeros(n)
    for x in xs: o[:len(x)] += x
    return o
def noise(d, lo=None, hi=None):
    x = rng.standard_normal(int(SR * d))
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    if lo: X[f < lo] = 0
    if hi: X[f > hi] = 0
    return np.fft.irfft(X, len(x))
def norm(x, peak=0.8):
    m = np.abs(x).max() or 1
    return x / m * peak
def note(n): return 440 * 2 ** ((n - 69) / 12)

SFX = {
    "correct": seq(tone(note(76), 0.09, "bell"), tone(note(81), 0.22, "bell"), gap=0.01),
    "wrong": tone(lambda x: 260 - 120 * x / 0.25, 0.25, "tri", r=0.15, vol=0.6),
    "pop": mix(tone(lambda x: 900 - 2600 * x, 0.07, "sine", r=0.06), noise(0.04, 1500, 6000) * env(int(0.04 * SR), 0.001, 0.035) * 0.5),
    "tap": tone(note(84), 0.05, "sine", r=0.045, vol=0.6),
    "whoosh": noise(0.35, 300, 3000) * np.sin(np.linspace(0, np.pi, int(0.35 * SR))) ** 2,
    "sparkle": mix(*[np.concatenate([np.zeros(int(i * 0.05 * SR)), tone(note(88 + (i * 5) % 12), 0.12, "bell", vol=0.5)]) for i in range(6)]),
    "star": seq(tone(note(84), 0.08, "bell"), tone(note(88), 0.08, "bell"), tone(note(91), 0.3, "bell")),
    "fanfare": seq(tone(note(72), 0.12, "tri"), tone(note(76), 0.12, "tri"), tone(note(79), 0.12, "tri"),
                   mix(tone(note(84), 0.5, "tri"), tone(note(79), 0.5, "tri", vol=0.6), tone(note(76), 0.5, "tri", vol=0.5))),
    "drum": mix(tone(lambda x: 140 * np.exp(-x * 10) + 50, 0.3, "sine", a=0.001, r=0.25), noise(0.05, 100, 2000) * 0.3 * env(int(0.05 * SR), 0.001, 0.04)),
    "flip": noise(0.09, 1200, 7000) * env(int(0.09 * SR), 0.002, 0.08) * 0.7,
    "splash": noise(0.5, 200, 5000) * np.exp(-t(0.5) * 7) * 0.9,
    "choo": seq(*[noise(0.14, 400, 4000) * env(int(0.14 * SR), 0.01, 0.1) * 0.6 for _ in range(2)], tone(note(79), 0.4, "tri", vol=0.5), gap=0.06),
    "snap": mix(tone(note(91), 0.04, "sine", r=0.035), noise(0.03, 2000, 8000) * 0.4 * env(int(0.03 * SR), 0.001, 0.025)),
    "ding": tone(note(93), 0.5, "bell", vol=0.7),
    "boing": tone(lambda x: 220 + 180 * np.sin(2 * np.pi * 12 * x) * np.exp(-x * 5), 0.4, "sine", r=0.3, vol=0.7),
    "page": noise(0.2, 800, 6000) * np.sin(np.linspace(0, np.pi, int(0.2 * SR))) * 0.5,
    "chomp": seq(*[mix(tone(lambda x: 180 - 90 * x / 0.09, 0.09, "tri", a=0.001, r=0.06, vol=0.8),
                        noise(0.07, 400, 3000) * env(int(0.07 * SR), 0.001, 0.06) * 0.5) for _ in range(2)], gap=0.07),
    "unlock": seq(tone(note(72), 0.1, "bell"), tone(note(79), 0.1, "bell"), tone(note(84), 0.1, "bell"), tone(note(91), 0.45, "bell")),
}

def music():
    """A gentle 16 bar loop in C major: soft pad, plucked melody, light shaker."""
    bpm = 92; beat = 60 / bpm; bars = 16; total = int(bars * 4 * beat * SR)
    out = np.zeros(total)
    chords = [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]] * 4
    melody = [72, 74, 76, 79, 76, 74, 72, 74, 69, 72, 74, 76, 72, 71, 69, 71,
              65, 69, 72, 74, 72, 69, 67, 69, 67, 71, 74, 72, 71, 69, 67, 0] * 2
    for b, ch in enumerate(chords):
        start = int(b * 4 * beat * SR)
        for n in ch:
            pad = tone(note(n - 12), 4 * beat, "sine", a=0.3, r=1.0, vol=0.12)
            out[start:start + len(pad)] += pad[: total - start]
        bass = tone(note(ch[0] - 24), 2 * beat, "tri", a=0.01, r=0.6, vol=0.18)
        for k in (0, 2):
            s = start + int(k * beat * SR); out[s:s + len(bass)] += bass[: total - s]
    for i, n in enumerate(melody):
        if n == 0: continue
        s = int(i * 2 * beat / 1 * SR / 1) // 1
        s = int(i * beat * 2 * SR) // 1 if False else int(i * (beat) * SR)
        if s >= total: break
        pl = tone(note(n), beat * 0.9, "bell", a=0.004, r=beat * 0.8, vol=0.22)
        out[s:s + len(pl)] += pl[: total - s]
    for i in range(bars * 8):
        s = int(i * beat / 2 * SR)
        sh = noise(0.05, 4000, 9000) * env(int(0.05 * SR), 0.002, 0.04) * (0.05 if i % 2 else 0.08)
        out[s:s + len(sh)] += sh[: total - s]
    # crossfade the tail into the head so the loop is seamless
    xf = int(0.3 * SR)
    out[:xf] = out[:xf] * np.linspace(0, 1, xf) + out[-xf:] * np.linspace(1, 0, xf)
    return norm(out[:-xf], 0.6)

def write(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        sf.write(f.name, x.astype(np.float32), SR)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "3", path], check=True)
        os.unlink(f.name)

for name, x in SFX.items():
    pad = np.zeros(int(0.01 * SR))
    write(os.path.join(ROOT, "assets", "audio", "sfx", name + ".ogg"), norm(np.concatenate([pad, x, pad])))
write(os.path.join(ROOT, "assets", "audio", "music", "meadow_loop.ogg"), music())
print("wrote", len(SFX), "effects and 1 music loop")
