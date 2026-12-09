#!/usr/bin/env python3
"""Assemble the Doppler Maker docs GIFs and stills from frames recorded by gif_scenario.lua. @noindex

Usage: make_gifs.py MANIFEST SHOTS_DIR OUT_DIR [--width 820]

MANIFEST lines: `<frame name> <mx> <my> <mouse_cap> <hold>`, where the frame name is
`g_<demo>_<nnn>` and mx/my are @gfx pixels. Each frame has the REAPER FX header cropped
off and a mouse cursor drawn on it (with a ring while a button is down, because the
headless mouse hook has no visible pointer). `hold` multiplies the base frame time.
Writes `demo-<demo>.gif` per demo (`hero` is written as `hero-overview.gif`).
Stills `s_<name>.png` are cropped and saved as `<name>.png`; `s_ui-anatomy` is also saved
as `ui-anatomy-labeled.png` with the numbered sections in ANATOMY drawn on it.
"""
import argparse
from collections import OrderedDict
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HEADER = 29          # REAPER FX window chrome above the @gfx area
BASE_MS = 110        # time per frame before `hold`
ARROW = [(0, 0), (0, 17), (4, 13), (7, 20), (10, 19), (7, 12), (12, 12)]
ACCENT = (77, 181, 232)
# numbered sections for ui-anatomy-labeled.png: (x, y, w, h) in @gfx pixels, numbered in order
ANATOMY = [
    (12, 10, 956, 40),     # 1 header: mode, undo/redo, A/B, Mutate, Launch
    (12, 58, 600, 446),    # 2 flight path stage
    (624, 58, 344, 96),    # 3 flight presets
    (624, 162, 344, 186),  # 4 motion knobs
    (624, 356, 344, 148),  # 5 source and mix
    (12, 512, 600, 76),    # 6 readouts
    (624, 512, 344, 76),   # 7 pitch and level profile
]


def draw_cursor(img: Image.Image, x: int, y: int, cap: int) -> None:
    if x < 0 or y < 0:
        return
    d = ImageDraw.Draw(img, "RGBA")
    if cap & 3:
        col = (56, 189, 248, 150) if cap & 1 else (232, 90, 90, 150)
        d.ellipse([x - 13, y - 13, x + 13, y + 13], outline=col, width=3)
    pts = [(x + px, y + py) for px, py in ARROW]
    d.polygon(pts, fill=(255, 255, 255, 255), outline=(10, 12, 16, 255))
    if cap & 16:  # Alt held
        d.text((x + 14, y + 14), "Alt", fill=(255, 255, 255, 255))


def font(size: int):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(p, size)
        except OSError:
            pass
    return ImageFont.load_default()


def label(im: Image.Image) -> Image.Image:
    im = im.copy()
    d = ImageDraw.Draw(im, "RGBA")
    f = font(15)
    for i, (x, y, w, h) in enumerate(ANATOMY, 1):
        d.rounded_rectangle([x, y, x + w, y + h], radius=5, outline=ACCENT + (235,), width=2)
        cx, cy = x + 2, y + 2
        d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=ACCENT + (255,), outline=(16, 18, 22, 255), width=2)
        d.text((cx, cy), str(i), fill=(16, 18, 22, 255), font=f, anchor="mm")
    return im


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("manifest")
    ap.add_argument("shots")
    ap.add_argument("out")
    ap.add_argument("--width", type=int, default=820)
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
            imgs.append(im.quantize(colors=96, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))
            durs.append(BASE_MS * hold)
        if not imgs:
            continue
        durs[-1] = max(durs[-1], 1400)  # pause before looping
        dest = out / ("hero-overview.gif" if demo == "hero" else f"demo-{demo}.gif")
        imgs[0].save(dest, save_all=True, append_images=imgs[1:], duration=durs, loop=0, optimize=True)
        print(f"{dest} ({len(imgs)} frames, {dest.stat().st_size // 1024} KB)")
    for p in sorted(Path(a.shots).glob("s_*.png")):
        im = Image.open(p).convert("RGB")
        im = im.crop((0, HEADER, im.width, im.height))
        name = p.stem[2:]
        if name == "ui-anatomy":
            dest = out / "ui-anatomy-labeled.png"
            label(im).save(dest, optimize=True)
        else:
            dest = out / f"{name}.png"
            im.save(dest, optimize=True)
        print(dest)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
