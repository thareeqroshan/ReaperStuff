#!/usr/bin/env python3
"""Measure clicks, dropouts, clipping and spectra of rendered Resonance Maker WAVs. @noindex
usage: analyze.py OUTDIR [--sheet sheet.png] [--compare OTHERDIR]"""
import sys, glob, os, json, argparse
import numpy as np
from scipy.io import wavfile
from scipy import signal

def load(p):
    sr, x = wavfile.read(p)
    if x.dtype.kind == "i": x = x.astype(np.float64) / 32768
    else: x = x.astype(np.float64)
    return sr, x

def metrics(sr, x):
    m = x.mean(axis=1)
    pk = np.abs(x).max()
    hot = float((np.abs(x) > 0.95).mean() * 100)
    # click score: 2nd-difference spikes vs local level
    d2 = np.abs(np.diff(m, 2))
    w = int(0.03 * sr)
    loc = np.sqrt(signal.convolve(d2 ** 2, np.ones(w) / w, mode="same")) + 1e-6
    lvl = np.sqrt(signal.convolve(m[2:] ** 2, np.ones(w) / w, mode="same"))
    spikes = (d2 > 8 * loc) & (lvl > 1e-3)
    # merge spikes within 5 ms
    idx = np.flatnonzero(spikes); clicks = 0; last = -10**9
    for i in idx:
        if i - last > 0.005 * sr: clicks += 1
        last = i
    # dropouts: 5 ms frame RMS drop > 18 dB in one frame from a loud frame
    f = int(0.005 * sr); n = len(m) // f
    r = np.sqrt((m[: n * f].reshape(n, f) ** 2).mean(axis=1)) + 1e-9
    db = 20 * np.log10(r)
    drops = int(((db[:-1] > -40) & (db[1:] - db[:-1] < -18)).sum())
    # roughness: frame-to-frame level jitter on sustained parts (stutter / pumping)
    sus = db[1:][(db[:-1] > -35)]
    jit = float(np.median(np.abs(np.diff(db)[(db[:-1] > -35)]))) if len(sus) > 10 else 0
    # spectral centroid and density (number of spectral peaks above -50 dB)
    F, P = signal.welch(m, sr, nperseg=8192)
    cen = float((F * P).sum() / (P.sum() + 1e-20))
    Pd = 10 * np.log10(P + 1e-20); Pd -= Pd.max()
    peaks, _ = signal.find_peaks(Pd, height=-50, prominence=6)
    return dict(peak=round(pk, 3), rms_db=round(float(20 * np.log10(np.sqrt((m ** 2).mean()) + 1e-9)), 1),
                hot_pct=round(hot, 2), clicks=clicks, drops=drops, jitter_db=round(jit, 2),
                centroid=round(cen), peaks=len(peaks))

def main():
    ap = argparse.ArgumentParser(); ap.add_argument("dir"); ap.add_argument("--sheet"); ap.add_argument("--compare")
    a = ap.parse_args()
    files = sorted(glob.glob(os.path.join(a.dir, "*.wav")))
    rows = {}
    for p in files:
        sr, x = load(p); rows[os.path.basename(p)[:-4]] = metrics(sr, x)
    cmp = {}
    if a.compare:
        for p in sorted(glob.glob(os.path.join(a.compare, "*.wav"))):
            sr, x = load(p); cmp[os.path.basename(p)[:-4]] = metrics(sr, x)
    keys = ["peak", "rms_db", "hot_pct", "clicks", "drops", "jitter_db", "centroid", "peaks"]
    print(f"{'scenario':16s} " + " ".join(f"{k:>10s}" for k in keys))
    for n, r in rows.items():
        print(f"{n:16s} " + " ".join(f"{r[k]!s:>10s}" for k in keys))
        if n in cmp: print(f"{'  (before)':16s} " + " ".join(f"{cmp[n][k]!s:>10s}" for k in keys))
    if a.sheet:
        import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
        names = list(rows); cols = 2 if a.compare else 1
        fig, axs = plt.subplots(len(names), cols * 2, figsize=(7 * cols * 2 / 2 + 4, 2.1 * len(names)), squeeze=False,
                                gridspec_kw=dict(width_ratios=[3, 1] * cols))
        for i, n in enumerate(names):
            srcs = [(a.dir, "after" if a.compare else "")] + ([(a.compare, "before")] if a.compare else [])
            for j, (d, lab) in enumerate(srcs):
                p = os.path.join(d, n + ".wav")
                if not os.path.exists(p): continue
                sr, x = load(p); m = x.mean(axis=1)
                ax = axs[i][j * 2]
                ax.specgram(m, NFFT=2048, Fs=sr, noverlap=1536, cmap="magma", vmin=-130, vmax=-20)
                ax.set_ylim(0, 8000); ax.set_title(f"{n} {lab}", fontsize=8); ax.tick_params(labelsize=6)
                ax2 = axs[i][j * 2 + 1]; t = np.arange(len(m)) / sr
                ax2.plot(t, x[:, 0], lw=0.3); ax2.set_ylim(-1, 1); ax2.tick_params(labelsize=6)
        fig.tight_layout(); fig.savefig(a.sheet, dpi=80)
    json.dump(rows, open(os.path.join(a.dir, "metrics.json"), "w"), indent=1)

main()
