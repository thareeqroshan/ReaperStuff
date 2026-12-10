#!/usr/bin/env python3
"""Builds the docs' pictures in docs/media from the shots of the g_media recorder. The README's:
link-service-off.png, ui-anatomy-labeled.png, ui-all-lanes.png, fx-control-side-by-side.png, hero-overview.gif and
demo-linking-workflow.gif. The tutorial's and reference's: mode-{whoosh,random,envelope,wave,steps}.png,
lane-context-menu.png, envelope-presets-menu.png, modulate-lfo-panel.png, modulate-lfo-chips.png,
destinations-warnings-fixes.png, demo-steps-painting.gif, demo-envelope-editing.gif, demo-all-lanes-sync.gif and
demo-cross-lfo-mod.gif (these GIFs play at real-time speed: each frame lasts as long as passed until the next shot).
A picture whose shots are missing is skipped (the recorder's parts can be run alone: MEDIA_PARTS, see g_media.lua).

  SANDBOX_SCREEN=2700x1400x24 reaper-sandbox --tests g_media --shots-dir /tmp/media --timeout 800
  python3 "Effects/LFO Maker/dev/make_media.py" /tmp/media
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
shots = Path(sys.argv[1]) if len(sys.argv) > 1 else here / "shots"
media = here.parent / "docs" / "media"
BOX = (35, 29, 1035, 669)       # the LFO Maker window without REAPER's FX header and meters
BG = (24, 20, 24)                # behind the side column (close to the device's K_BG)
COL = 520                        # width of the ReaEQ / ReaDelay column


def lfo(name):
    return Image.open(shots / f"{name}.png").convert("RGB").crop(BOX)


def native(name):
    im = Image.open(shots / f"{name}.png").convert("RGB")
    return im.crop((0, 29, im.width, im.height))  # without REAPER's FX header


def fit_w(im, w):
    return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


def side(lfo_im, eq, dly=None):
    """The LFO Maker with ReaEQ (and ReaDelay below it) in a column on the right."""
    out = Image.new("RGB", (lfo_im.width + COL, lfo_im.height), BG)
    out.paste(lfo_im, (0, 0))
    e = fit_w(eq, COL)
    if dly is None:
        out.paste(e, (lfo_im.width, (lfo_im.height - e.height) // 2))
    else:
        d = fit_w(dly, COL)
        out.paste(e, (lfo_im.width, 0))
        out.paste(d, (lfo_im.width, min(e.height, lfo_im.height - d.height)))
    return out


def realtime(paths):
    """Each frame's duration in ms: the time from its shot to the next one (the shots' file times)."""
    t = [p.stat().st_mtime for p in paths]
    d = [round((b - a) * 100) * 10 for a, b in zip(t, t[1:])]
    d.append(d[-1] if d else 250)
    return [min(max(x, 40), 1500) for x in d]


def gif(frames, path, w, ms):
    fr = [fit_w(f, w) for f in frames]
    # one palette for every frame (from a strip of a few of them), so the lane colours stay true and steady
    pick = fr[:: max(1, len(fr) // 6)]
    strip = Image.new("RGB", (w, sum(f.height for f in pick)))
    y = 0
    for f in pick:
        strip.paste(f, (0, y))
        y += f.height
    pal = strip.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    q = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in fr]
    q[0].save(path, save_all=True, append_images=q[1:], duration=ms, loop=0, optimize=True)
    total = ms * len(q) if isinstance(ms, int) else sum(ms)
    print(f"{path.name}: {len(q)} frames, {total / 1000:.1f} s")


def font(size):
    for f in ("DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


if (shots / "m_service_off.png").exists():
    lfo("m_service_off").save(media / "link-service-off.png", optimize=True)
    lfo("m_all").save(media / "ui-all-lanes.png", optimize=True)
    side(lfo("m_anatomy"), native("m_eq"), native("m_dly")).save(media / "fx-control-side-by-side.png", optimize=True)

    # anatomy: numbered badges on the parts the README's table names
    im = lfo("m_anatomy")
    d = ImageDraw.Draw(im)
    f = font(13)
    marks = [(1, 728, 17, (114, 164, 196)), (2, 186, 521, (196, 160, 114)), (3, 560, 96, (127, 176, 149)),
             (4, 962, 70, (192, 138, 156)), (5, 345, 426, (181, 171, 122)), (6, 150, 547, (149, 153, 196)),
             (7, 960, 630, (111, 169, 166))]
    for n, x, y, c in marks:
        d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=c, outline=(20, 16, 20), width=2)
        d.text((x, y), str(n), fill=(20, 16, 20), font=f, anchor="mm")
    im.save(media / "ui-anatomy-labeled.png", optimize=True)

    hero = sorted(shots.glob("hero_*_lfo.png"))
    gif([side(lfo(p.stem), native(p.stem[:-3] + "eq"), native(p.stem[:-3] + "dly")) for p in hero],
        media / "hero-overview.gif", 940, 160)
    link = [p for p in sorted(shots.glob("link_*_lfo.png")) if (shots / (p.stem[:-3] + "eq.png")).exists()]
    gif([side(lfo(p.stem), native(p.stem[:-3] + "eq")) for p in link], media / "demo-linking-workflow.gif", 940, 160)

# the tutorial's and reference's stills: the window alone
for shot, name in [("d_mode_whoosh", "mode-whoosh"), ("d_mode_random", "mode-random"), ("d_mode_envelope", "mode-envelope"),
                   ("d_mode_wave", "mode-wave"), ("d_mode_steps", "mode-steps"), ("d_lane_menu", "lane-context-menu"),
                   ("d_env_presets", "envelope-presets-menu"), ("d_mod_panel", "modulate-lfo-panel"),
                   ("d_mod_chips", "modulate-lfo-chips"), ("d_warnings", "destinations-warnings-fixes")]:
    if (shots / f"{shot}.png").exists():
        lfo(shot).save(media / f"{name}.png", optimize=True)
        print(f"{name}.png")
# and their GIFs, at real-time speed
for prefix, name in [("steps", "demo-steps-painting"), ("env", "demo-envelope-editing"), ("sync", "demo-all-lanes-sync"),
                     ("cross", "demo-cross-lfo-mod")]:
    fr = sorted(shots.glob(f"{prefix}_[0-9][0-9][0-9].png"))
    if fr:
        gif([lfo(p.stem) for p in fr], media / f"{name}.gif", 840, realtime(fr))
