# Resonance Maker

**Make any sound ring like wood, metal, glass or stone, or play the surface yourself. Morph between materials, strike or rub in real time, play it from MIDI, sculpt every partial, and capture real objects from a recording.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 2.0](https://img.shields.io/badge/version-2.1-e0522b?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Striking, morphing and rubbing Resonance Maker while the Chladni sand field and partials react" width="100%">
</p>

**JS: Resonance Maker** turns dry footsteps, impacts, drums, foley, or its own mallet and rub exciters into resonant wood, metal, glass, stone, bells and sci-fi surfaces. Its body is 28 modes, each a pair of twin resonators that can drift and beat against each other like a real bell, drawn live as a Chladni sand surface and a paintable 28-bar partials display.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## What's new in 2.1: Shape, Size and the Maker look

- **Shape.** Pick what the object *is*: **Bar**, **Plate**, **Shell**, **Drum** or **Tube**, or **Material** to keep each material's own partials. Click a shape, or drag across the strip to blend between neighbours. The material still decides how it rings and how bright it is.
- **Size.** One slider from **Tiny** to **Huge**: bigger objects sound lower (up to two octaves), ring longer and lose their highs sooner. Shape and Size glide like every other control, so you can sweep them while it rings.
- **Undo, Redo and A/B.** Every knob, pad, menu and sculpt is one undo step (**Ctrl+Z**, **Ctrl+Shift+Z**). **A/B** keeps two sounds to compare; right-click it to copy this sound to the other slot. Surface taps are auditions, so they never fill the undo list.
- **Type any value.** Alt-click a knob or the Size slider and type it (`250ms`, `-6`, `+12`).
- **Cleaner, faster screen.** The flat dark Maker look shared with Variation Maker: a hint line explains whatever is under the mouse, the header holds Mallet, Key Track, Undo, A/B and Inspire, and **Space** strikes again without the mouse.

<p align="center">
  <img src="docs/media/demo-shape-size.gif" alt="Striking while clicking through Bar, Plate, Shell, Drum and Tube, then dragging Size from small to huge" width="100%">
</p>

---

## What's new in 2.0: a smooth, dynamic engine

Version 1 ran its body more than 20 dB too hot into a hard limiter, so every hit came out at the same squashed level, sustained input pumped and distorted, and changes stepped once per audio buffer. 2.0 rebuilds the engine:

- **Dynamics are back.** Soft hits are quiet *and* darker, hard hits are loud and bright, like a real object. A transparent soft clip replaces the limiter, and a gentle leveler only steps in when sustained input makes the body run hot.
- **Everything glides.** Morphs, pitch, decay, material swaps, sculpting and **Inspire** are smoothed at a fixed 0.7 ms control rate, whatever your buffer size. Knobs are zipper-free.
- **Richer, wider body.** New **Shimmer** knob: each mode's twin resonators beat slowly against each other (0.3 to 3 Hz), with stereo width from the pairs.
- **New Tension knob.** Hard hits raise the pitch a little and it relaxes as the ring dies away, like a drum head, gong or metal sheet.
- **Play it from MIDI.** Note-ons strike the surface, sample-accurate, with velocity. **Key Track** makes notes set the pitch (C4 = the Pitch knob).
- **Smooth rubbing.** Dragging on the surface is a friction model whose grain follows your speed and pressure, no longer crackling with the screen frame rate.

<p align="center">
  <img src="docs/media/engine-before-after.png" alt="Spectrograms before and after: v1.1 slams every hit into the limiter, v2.0 keeps dynamics with clean decays and smooth morph glides" width="100%">
</p>

---

## Why Resonance Maker?

- **Playable surface** — Click anywhere to hit with a **Hard**, **Soft**, **Metal** or **Wood** mallet (`X` = strike position, `Y` = how hard), or drag across it to rub and scrape, even on an empty track with the transport stopped.
- **Play from MIDI** — Put a MIDI item or your keyboard on the track: every note-on strikes the surface with its velocity. Turn on **Key Track** to play melodies.
- **Material, Shape and Size** — Blend 4 materials from 12 physical recipes plus **Captured Custom** and procedural **Inspired**, choose a **Shape** (bar, plate, shell, drum, tube) and a **Size**, then paint per-partial levels and decays in **Partials**.
- **Safe to explore** — Undo/Redo for every edit, **A/B** compare, and typed values. Nothing renders for you.
- **Always stable** — Energy-preserving complex resonators stay stable through any morph, sweep or sculpt; nothing can blow up or self-oscillate.
- **Material capture and surface variations** — Pull the resonant partials out of any recording in one action, or spread dry impacts across four ready-made surface tracks (`Wood`, `Metal`, `Stone`, `Glass`).
- **Light on CPU when silent** — the body sleeps when nothing is ringing.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Resonance Maker`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: Resonance Maker** — the plugin, in REAPER's FX Browser, with its engine file `modal_forge_engine.jsfx-inc` and the shared Maker Kit UI files `maker_kit.jsfx-inc` and `maker_undo.jsfx-inc`.
- **Script: tRoshan_Resonance Maker - Capture material from selected item.lua** — analyzes the selected audio item (8192-point FFT and per-partial decay estimate) and loads up to 28 partials into `Captured Custom`.
- **Script: tRoshan_Resonance Maker - Create surface variations.lua** — duplicates selected dry impacts/footsteps onto four pre-dialed tracks (`Surface - Wood`, `Surface - Metal`, `Surface - Stone`, `Surface - Glass`).
- **Functions/Modal Forge analyzer.lua** — the shared analyzer and preset library (`@noindex`).

</details>

### 2. Strike, rub, audition
1. Add **JS: Resonance Maker** to any track, with or without audio, and click the **Strike** surface. Higher up hits harder; further right hits nearer the edge (brighter).

<p align="center">
  <img src="docs/media/demo-strike.gif" alt="Hard, medium and soft strikes: the soft hit is quieter and lights fewer partials" width="100%">
</p>

2. Drag across the surface to rub it. Faster strokes grind harder; higher strokes press harder.

<p align="center">
  <img src="docs/media/demo-rub.gif" alt="Rubbing the surface slowly then quickly, with the sand field lighting up" width="100%">
</p>

3. Drag the **Material** puck, or click **Inspire** to roll a fresh procedural material into the nearest corner. Keep striking while you move: every change glides.

<p align="center">
  <img src="docs/media/demo-morph-inspire.gif" alt="Dragging the morph puck around the pad while hitting, then rolling Inspire twice" width="100%">
</p>

4. Pick a **Shape** and drag **Size** in the Body panel while you strike: the same material becomes a bar, a plate, a bell, a drum or a tube, from tiny to huge.

5. Turn up **Shimmer** for slow beating and width, and **Tension** for pitch that drops as the ring dies away.

<p align="center">
  <img src="docs/media/demo-shimmer-tension.gif" alt="Turning Shimmer and Tension up between metal hits" width="100%">
</p>

### 3. Play it from MIDI
Draw a MIDI item on the track (or arm the track for your keyboard). Note-ons strike with their velocity. Click **Key Track** in the header so notes set the pitch, with C4 playing at the Pitch knob's setting.

<p align="center">
  <img src="docs/media/demo-midi.gif" alt="A MIDI melody playing a bronze bell, then Key Track switched on" width="100%">
</p>

### 4. Capture a real object or build surface layers
- **Capture:** select a resonant item on the timeline (a bell, a clang, a pot, a glass ping) and run **`tRoshan_Resonance Maker - Capture material from selected item`**. Its modes land in **Captured Custom** at the exact pitch.
- **Surface variations:** select dry footsteps or impacts and run **`tRoshan_Resonance Maker - Create surface variations`** to get four layered surface tracks in one undo step.

Nothing is ever rendered for you: audition, tweak and re-roll live, then render or record when you like what you hear.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Resonance Maker interface with numbered sections 1 to 6" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Header** | **Mallet** (`Hard`, `Soft`, `Metal`, `Wood`), MIDI **Key Track** (its dot flashes on incoming notes), **Undo** / **Redo**, **A/B**, **Inspire**, stereo output meter. |
| **2** | **Strike** | Hit or rub the surface; the sand field shows which partials are ringing, ripples show each hit, and the bottom guide shows **Strike Position** (`Centre` → `Edge`). |
| **3** | **Material** | 4 corner material menus and the 2D morph pad (double-click to centre). The line below names the material that dominates. |
| **4** | **Body** | **Shape** strip (`Material`, `Bar`, `Plate`, `Shell`, `Drum`, `Tube`), **Size** slider, and 8 knobs: `Pitch`, `Decay`, `Inharm`, `Tilt`, `Shimmer`, `Tension`, `Strike Pos`, `Spread`. |
| **5** | **Partials** | 28 bars: level (teal), ringing now (orange), decay ticks (amber), frequencies, and **Flat** to clear sculpting. |
| **6** | **Exciter** | 6 knobs for the input audio and mallet: `Bright`, `Punch`, `Warmth`, `Drive`, `Body Mix`, `Output`. |
| **7** | **Hint line** | What the control under the mouse does and how to use it; on the right, the body's pitch and ring time. |

---

## Material Slots & Companion Tools

| Feature | Great For | Deep Dive |
| --- | --- | --- |
| **12 Physical Recipes** | Wood, Steel Plate, Crystal Glass, Sci-Fi Hull, Stone, Shattered Glass, Ceramic, Anvil, Tension Wire, Bronze Bell, Plastic, Sci-Fi Armor | [Morph & Materials guide](docs/TUTORIAL.md#3-4-corner-material-morph--14-material-slots) |
| **Shimmer & Tension** | Living bells and plates, drum and gong pitch drops | [Body guide](docs/TUTORIAL.md#6-body--exciter-shaping) |
| **MIDI strikes & Key Track** | Sequenced impacts, tuned percussion, melodic bells | [MIDI guide](docs/TUTORIAL.md#2-playing-from-midi) |
| **Shape & Size** | One material as a bar, plate, bell, drum or tube, tiny to huge | [Shape & Size guide](docs/TUTORIAL.md#4-shape-and-size) |
| **Partials Sculpting** | Painting partial levels (`Left-drag`) and decays (`Right-drag` / `Shift-drag`) | [Partials guide](docs/TUTORIAL.md#5-sculpting-the-partials) |
| **Material Capture** | Exact frequencies and decay times from a real recording | [Capture guide](docs/TUTORIAL.md#7-material-capture--surface-variations) |
| **Surface Variations** | One dry impact → 4 surface tracks (`Wood`, `Metal`, `Stone`, `Glass`) | [Surface Variations guide](docs/TUTORIAL.md#7-material-capture--surface-variations) |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Strike and rub, MIDI and Key Track, morph and Inspire, Shape and Size, sculpting partials, Shimmer and Tension, undo and A/B, capture, surface variations, and sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse cheat sheet, all 25 parameters with ranges and defaults, the 14 materials, surface presets, installed files, troubleshooting |
| **[Developer Notes](dev/README.md)** | Maker Kit UI, undo/A-B, UI regression test, engine signal flow, control-rate smoothing, twin resonators, gain staging, memory map, `gmem` protocol, render/analysis harness, GIF tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
