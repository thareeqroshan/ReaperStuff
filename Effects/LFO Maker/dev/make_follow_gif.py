#!/usr/bin/env python3
"""Builds docs/media/demo-follow.gif and mode-follow.png from the shots of `reaper-sandbox --tests g_follow`.

Usage: make_follow_gif.py [shots_dir]
"""
import sys
from pathlib import Path

from PIL import Image

here = Path(__file__).resolve().parent
shots = Path(sys.argv[1]) if len(sys.argv) > 1 else here / "shots"
media = here.parent / "docs" / "media"
# the plugin window without REAPER's FX header and meters
BOX = (35, 29, 1035, 669)
W = 760


def load(p):
    im = Image.open(p).convert("RGB").crop(BOX)
    return im.resize((W, round(im.height * W / im.width)), Image.LANCZOS)


frames = [load(p) for p in sorted(shots.glob("gif_follow_*.png"))]
if not frames:
    sys.exit("no gif_follow_*.png shots in " + str(shots))
pal = [f.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for f in frames]
pal[0].save(media / "demo-follow.gif", save_all=True, append_images=pal[1:], duration=90, loop=0, optimize=True)
Image.open(shots / "mode-follow.png").convert("RGB").crop(BOX).save(media / "mode-follow.png", optimize=True)
print(f"demo-follow.gif: {len(frames)} frames; mode-follow.png")
