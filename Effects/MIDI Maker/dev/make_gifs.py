#!/usr/bin/env python3
"""Assemble MIDI Maker docs GIFs from frames recorded by gif_scenario.lua (same tool as Macro Maker). @noindex

Usage: make_gifs.py MANIFEST SHOTS_DIR OUT_DIR [--width 820] [--colors 64]

MANIFEST lines: `<frame name> <mx> <my> <mouse_cap> <hold>`, where the frame name is
`g_<demo>_<nnn>` and mx/my are @gfx pixels. Each frame has the REAPER FX header cropped
off and a mouse cursor drawn on it (with a ring while a button is down, because the
headless mouse hook has no visible pointer). `hold` multiplies the base frame time.
Writes `demo-<demo>.gif` per demo.
"""
import argparse
from collections import OrderedDict
from pathlib import Path

from PIL import Image, ImageDraw

HEADER = 29          # REAPER FX window chrome above the @gfx area
BASE_MS = 110        # time per frame before `hold`
ARROW = [(0, 0), (0, 17), (4, 13), (7, 20), (10, 19), (7, 12), (12, 12)]


def draw_cursor(img: Image.Image, x: int, y: int, cap: int) -> None:
    if x < 0 or y < 0:
        return
    d = ImageDraw.Draw(img, "RGBA")
    if cap & 3:
        col = (141, 140, 247, 170) if cap & 1 else (232, 90, 90, 150)
        d.ellipse([x - 13, y - 13, x + 13, y + 13], outline=col, width=3)
    pts = [(x + px, y + py) for px, py in ARROW]
    d.polygon(pts, fill=(255, 255, 255, 255), outline=(10, 12, 16, 255))
    if cap & 16:  # Alt held
        d.text((x + 14, y + 14), "Alt", fill=(255, 255, 255, 255))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("manifest")
    ap.add_argument("shots")
    ap.add_argument("out")
    ap.add_argument("--width", type=int, default=820)
    ap.add_argument("--colors", type=int, default=64)
    a = ap.parse_args()
    demos: "OrderedDict[str, list]" = OrderedDict()
    for line in Path(a.manifest).read_text().splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        name, mx, my, cap, hold = line.split()
        demo = name[2:].rsplit("_", 1)[0]
        demos.setdefault(demo, []).append((name, int(mx), int(my), int(cap), int(hold)))
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    for demo, frames in demos.items():
        imgs, durs = [], []
        for name, mx, my, cap, hold in frames:
            p = Path(a.shots) / f"{name}.png"
            if not p.exists():
                continue
            im = Image.open(p).convert("RGB")
            im = im.crop((0, HEADER, im.width, im.height))
            draw_cursor(im, mx, my, cap)
            if a.width and im.width != a.width:
                im = im.resize((a.width, round(im.height * a.width / im.width)), Image.LANCZOS)
            imgs.append(im.quantize(colors=a.colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))
            durs.append(BASE_MS * hold)
        if not imgs:
            continue
        durs[-1] = max(durs[-1], 1400)  # pause before looping
        dest = out / f"demo-{demo}.gif"
        imgs[0].save(dest, save_all=True, append_images=imgs[1:], duration=durs, loop=0, optimize=True)
        print(f"{dest} ({len(imgs)} frames, {dest.stat().st_size // 1024} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
