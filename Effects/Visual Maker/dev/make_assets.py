#!/usr/bin/env python3
"""Make the test song and the three test clips (all synthetic, nothing licensed). usage: make_assets.py OUTDIR"""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
SR, BPM, DUR = 48000, 120, 8
beat = 60 / BPM
rng = np.random.default_rng(4)
n = SR * DUR
L = np.zeros(n); R = np.zeros(n)

def add(t, x, pan=0.0, g=1.0):
    i = int(round(t * SR)); m = min(len(x), n - i)
    if m > 0:
        L[i:i + m] += x[:m] * g * (1 - max(pan, 0)); R[i:i + m] += x[:m] * g * (1 + min(pan, 0))

def ts(d): return np.arange(int(d * SR)) / SR
t = ts(.35); kick = np.sin(2 * np.pi * (48 * t + 22 * (1 - np.exp(-t * 32)) / 3.2)) * np.exp(-t * 11)
t = ts(.22); nz = rng.standard_normal(len(t)); snare = (nz - np.convolve(nz, np.ones(9) / 9, 'same') * .5) * np.exp(-t * 24) * .5 + np.sin(2 * np.pi * 210 * t) * np.exp(-t * 30) * .6
t = ts(.07); nz = rng.standard_normal(len(t)); hat = np.diff(nz, 2, prepend=[0, 0]) * np.exp(-t * 75) * .16
kicks, snares, hats, notes = [], [], [], []
for b in range(int(DUR / beat)):
    T = b * beat
    kicks.append(T); add(T, kick, 0, .85)
    if b % 8 == 7: kicks.append(T + beat * .75); add(T + beat * .75, kick, 0, .7)
    if b % 2 == 1: snares.append(T); add(T, snare, 0, .55)
    hats.append(T + beat / 2); add(T + beat / 2, hat, .3, .8)
chords = [[57, 60, 64, 67], [53, 57, 60, 64], [48, 55, 60, 64], [55, 59, 62, 67]]
for s in range(int(DUR / (beat / 4))):
    if s % 8 in (0, 3, 6, 7) or s % 16 == 10:
        T = s * beat / 4; c = chords[(s // 16) % 4]; p = c[(s * 5) % 4] + (12 if s % 3 else 0); d = beat * (.45 if s % 8 != 0 else 1.4)
        notes.append((T, d, p, .6 + .4 * rng.random()))
        t = ts(d + .25); f = 440 * 2 ** ((p - 69) / 12)
        add(T, sum(np.sin(2 * np.pi * f * k * t) / k ** 1.6 for k in (1, 2, 3, 4)) * np.minimum(t * 200, 1) * np.exp(-t * 5), rng.uniform(-.5, .5), .16)
for b in range(0, 16, 2):
    c = chords[(b // 4) % 4]; t = ts(beat * 1.9); f = 440 * 2 ** ((c[0] - 24 - 69) / 12)
    add(b * beat, np.tanh(2 * np.sin(2 * np.pi * f * t)) * np.minimum(t * 100, 1) * np.minimum((t[-1] - t) * 40, 1), 0, .10)
x = np.stack([L, R], 1); x /= np.abs(x).max() * 1.1
with wave.open(str(out / 'song.wav'), 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
lua = lambda v: '{' + ','.join(f'{a:.5f}' for a in v) + '}'
(out / 'truth.lua').write_text('return {kicks=%s,snares=%s,hats=%s,notes={%s}}\n' % (lua(kicks), lua(snares), lua(hats),
    ','.join('{%.5f,%.5f,%d,%.3f}' % q for q in notes)))

W, H, FPS = 960, 540, 30
def enc(name):
    return subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
        '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '14', '-pix_fmt', 'yuv420p', str(out / name)], stdin=subprocess.PIPE)
def grad(stops):
    ys = np.linspace(0, 1, H); p = [s[0] for s in stops]
    return np.repeat(np.stack([np.interp(ys, p, [s[1][c] for s in stops]) for c in range(3)], 1)[:, None], W, 1).astype(np.uint8)

# city: a night skyline in three layers sliding past a big moon
sky = Image.fromarray(grad([(0, (18, 12, 48)), (.55, (98, 36, 110)), (.8, (238, 110, 96)), (1, (255, 180, 110))]))
d = ImageDraw.Draw(sky)
for _ in range(130): a, b = rng.integers(0, W), rng.integers(0, 260); d.point((int(a), int(b)), (255, 240, 230))
glow = Image.new('RGB', (W, H)); ImageDraw.Draw(glow).ellipse((600, 70, 800, 270), fill=(120, 80, 70)); glow = glow.resize((240, 135)).filter(ImageFilter.GaussianBlur(9)).resize((W, H))
sky = Image.fromarray(np.minimum(np.asarray(sky, np.uint16) + np.asarray(glow, np.uint16), 255).astype(np.uint8)); ImageDraw.Draw(sky).ellipse((630, 100, 770, 240), fill=(255, 236, 205))
def skyline(col, lo, hi, win, wmin, wmax):
    im = Image.new('RGBA', (W * 2, H)); dr = ImageDraw.Draw(im); X = 0
    while X < W * 2:
        w = int(rng.integers(wmin, wmax)); h = int(rng.integers(lo, hi)); dr.rectangle((X, H - h, X + w - 3, H), fill=col)
        if rng.random() < .3: dr.line((X + w // 2, H - h - 26, X + w // 2, H - h), fill=col, width=3)
        for yy in range(H - h + 12, H - 10, 16):
            for xx in range(X + 8, X + w - 14, 14):
                if rng.random() < win: dr.rectangle((xx, yy, xx + 6, yy + 8), fill=[(255, 214, 120, 255), (120, 230, 255, 255), (255, 130, 190, 255)][int(rng.integers(0, 3))])
        X += w
    return im
lay = [(skyline((70, 34, 96, 255), 130, 270, .10, 50, 100), 25), (skyline((38, 20, 66, 255), 90, 230, .28, 60, 120), 60), (skyline((14, 9, 32, 255), 40, 150, .4, 80, 170), 130)]
e = enc('city.mp4')
for f in range(DUR * FPS):
    im = sky.copy()
    for l, v in lay:
        o = int(f / FPS * v) % W; c = l.crop((o, 0, o + W, H)); im.paste(c, (0, 0), c)
    e.stdin.write(im.tobytes())
e.stdin.close(); e.wait()

# sea: sunset water with glittering bands
base = Image.fromarray(grad([(0, (12, 60, 96)), (.35, (240, 150, 90)), (.5, (255, 216, 140)), (.5001, (18, 92, 116)), (1, (4, 28, 52))])); ImageDraw.Draw(base).pieslice((390, 180, 570, 360), 180, 360, fill=(255, 246, 214))
g = [(int(rng.integers(272, 538)), rng.normal(0, 1), rng.uniform(0, 6.3), rng.uniform(1, 3)) for _ in range(420)]
e = enc('sea.mp4')
for f in range(DUR * FPS):
    im = base.copy(); dr = ImageDraw.Draw(im); T = f / FPS
    for y, q, ph, sp in g:
        dep = (y - 270) / 270; w = (10 + 60 * dep) * (0.55 + .45 * np.sin(ph + T * sp)); X = 480 + q * (40 + 260 * dep) + 14 * np.sin(T * sp * .7 + ph)
        k = max(0, 1 - abs(X - 480) / 420); dr.rectangle((X - w, y, X + w, y + 1 + 3 * dep), fill=(int(40 + 215 * k), int(120 + 100 * k), int(130 + 10 * k)))
    e.stdin.write(im.tobytes())
e.stdin.close(); e.wait()

# shapes: big flat paper shapes turning on a pale ground
e = enc('shapes.mp4'); cols = [(240, 84, 92), (250, 178, 60), (44, 166, 164), (62, 84, 172), (245, 236, 220)]
S = [(rng.uniform(0, W), rng.uniform(0, H), rng.uniform(60, 170), cols[i % 5], int(rng.integers(3, 7)), rng.uniform(-1, 1), rng.uniform(0, 6)) for i in range(16)]
for f in range(DUR * FPS):
    im = Image.new('RGB', (W * 2, H * 2), (28, 34, 64)); dr = ImageDraw.Draw(im); T = f / FPS   # twice the size, for smooth edges
    for X, Y, r, c, k, v, ph in S:
        X2, Y2 = 2 * (X + 60 * np.sin(T * v + ph)), 2 * (Y + 40 * np.cos(T * v * 1.3 + ph)); r *= 2
        dr.regular_polygon((X2, Y2, r), k, rotation=np.degrees(T * v + ph), fill=c); dr.ellipse((X2 - r * .3, Y2 - r * .3, X2 + r * .3, Y2 + r * .3), fill=(28, 34, 64))
    e.stdin.write(im.reduce(2).tobytes())
e.stdin.close(); e.wait()
