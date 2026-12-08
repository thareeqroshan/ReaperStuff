#!/usr/bin/env python3
"""Generate deterministic test inputs for the Resonance Maker render harness. @noindex"""
import sys, wave, numpy as np
SR = 44100
rng = np.random.default_rng(1234)

def save(path, x):
    x = np.atleast_2d(x)
    if x.shape[0] == 1: x = np.vstack([x, x])
    x = np.clip(x, -1, 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x.T * 32767).astype("<i2").tobytes())

def click(n=int(0.012 * SR)):
    t = np.arange(n) / SR
    return (0.75 * rng.uniform(-1, 1, n) + 0.4 * np.sin(2 * np.pi * 600 * t)) * np.exp(-t * 420)

def hits(dur, period, start=0.1, vel=None):
    x = np.zeros(int(dur * SR)); c = click(); i = 0; t = start
    while t < dur - 0.05:
        a = 1.0 if vel is None else vel[i % len(vel)]
        s = int(t * SR); x[s:s + len(c)] += a * c[: len(x) - s]; t += period; i += 1
    return x

def drums(dur, bpm=110):
    x = np.zeros(int(dur * SR)); step = 60 / bpm / 4; n = int(dur / step)
    for i in range(n):
        s = int(i * step * SR)
        if i % 8 in (0, 3) :  # kick
            m = int(0.25 * SR); t = np.arange(m) / SR
            k = np.sin(2 * np.pi * (50 + 120 * np.exp(-t * 30)) * t) * np.exp(-t * 9) * 0.9
            x[s:s + m] += k[: len(x) - s]
        if i % 8 == 4:  # snare
            m = int(0.2 * SR); t = np.arange(m) / SR
            sn = (rng.uniform(-1, 1, m) * 0.6 + 0.4 * np.sin(2 * np.pi * 190 * t)) * np.exp(-t * 22) * 0.8
            x[s:s + m] += sn[: len(x) - s]
        if i % 2 == 1:  # hat
            m = int(0.04 * SR); t = np.arange(m) / SR
            h = np.diff(rng.uniform(-1, 1, m + 1)) * np.exp(-t * 120) * 0.25
            x[s:s + m] += h[: len(x) - s]
    return x

def tone(dur):
    t = np.arange(int(dur * SR)) / SR
    env = np.minimum(1, t / 0.05) * np.minimum(1, (dur - t) / 0.05)
    return (0.5 * np.sin(2 * np.pi * 220 * t) + 0.2 * np.sin(2 * np.pi * 663 * t)) * env

def steps(dur):
    # footsteps-ish: soft thuds with grit, irregular timing
    x = np.zeros(int(dur * SR)); t = 0.15
    while t < dur - 0.3:
        m = int(0.08 * SR); tt = np.arange(m) / SR
        th = (np.sin(2 * np.pi * 90 * tt) * 0.7 + rng.uniform(-1, 1, m) * 0.35) * np.exp(-tt * 45)
        s = int(t * SR); x[s:s + m] += th * rng.uniform(0.6, 1.0)
        t += rng.uniform(0.42, 0.6)
    return x

def noise_scrape(dur):
    n = int(dur * SR); w = rng.uniform(-1, 1, n)
    lp = np.zeros(n); a = 0.0
    for i in range(n): a += (w[i] - a) * 0.15; lp[i] = a
    t = np.arange(n) / SR
    env = 0.5 * (1 - np.cos(2 * np.pi * np.clip(t / dur, 0, 1))) * (0.7 + 0.3 * np.sin(2 * np.pi * 3.1 * t))
    return lp * env * 1.6

out = sys.argv[1]
save(f"{out}/hits.wav", hits(6, 0.5))
save(f"{out}/hits_fast.wav", hits(8, 0.25, vel=[1, 0.4, 0.7, 0.3]))
save(f"{out}/drums.wav", drums(8))
save(f"{out}/tone.wav", tone(5))
save(f"{out}/steps.wav", steps(6))
save(f"{out}/scrape.wav", noise_scrape(5))
save(f"{out}/silence.wav", np.zeros(int(6 * SR)))
print("ok")
