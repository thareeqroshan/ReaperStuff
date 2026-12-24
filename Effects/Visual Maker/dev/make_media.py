#!/usr/bin/env python3
"""Turn the renders of render_all.lua / ui_media.lua into the window's previews (video/*.jpg) and the docs GIFs.
usage: make_media.py RENDERDIR   (see dev/README.md for the render commands)"""
import subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ren, pkg = Path(sys.argv[1]), Path(__file__).resolve().parent.parent
media = pkg / 'docs/media'; media.mkdir(parents=True, exist_ok=True)
FX = 'punch glitch trails flash mirrors ripples glow cuts spectrum scope sparks notes'.split()
def ff(*a): subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, a)], check=True)
def gif(src, dst, ss, t, w, fps, colors=112):
    ff('-ss', ss, '-t', t, '-i', src, '-vf', f'fps={fps},scale={w}:-2:flags=lanczos,split[a][b];[a]palettegen=max_colors={colors}:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle', dst)
def preview(n):   # 16 frames over about two beats, starting just before a snare
    ff('-ss', 5.4334, '-i', ren / f'{n}.mp4', '-vf', 'fps=15,scale=360:202:flags=lanczos,tile=4x4', '-frames:v', 1, '-q:v', 5, pkg / f'video/{n}.jpg')
stage = sys.argv[2] if len(sys.argv) > 2 else 'all'
with ThreadPoolExecutor(4) as ex:
    jobs = []
    if stage in ('all', 'previews'): jobs += [ex.submit(preview, n) for n in FX]
    if stage in ('all', 'gifs'):
        jobs += [ex.submit(gif, ren / f'{n}.mp4', media / f'fx-{n}.gif', 3.0, 3, 420, 12, 96) for n in FX]
        jobs.append(ex.submit(gif, ren / 'cuts_punch_glow_spectrum_sparks.mp4', media / 'demo-hero.gif', 2.0, 5, 720, 15))
        jobs.append(ex.submit(gif, ren / 'ui_listener.mkv', media / 'demo-listener.gif', 0, 4.5, 760, 12, 64))
        jobs.append(ex.submit(gif, ren / 'ui_window.mkv', media / 'demo-window.gif', 0.5, 12.5, 900, 10, 96))
    for j in jobs: j.result()
