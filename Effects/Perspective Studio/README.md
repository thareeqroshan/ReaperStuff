# Distance Maker

**An interactive 2D spatial-context, distance/occlusion simulator and post-production worldizer for REAPER — drag sources behind walls, audition in mix context, and export curves to Wwise & FMOD.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.4](https://img.shields.io/badge/version-1.4-3ec6b8?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Dragging a sound source from a clear line of sight, round a concrete wall's edge, to behind the wall in Distance Maker" width="100%">
</p>

**JS: Distance Maker** puts an acoustic stage directly in REAPER. Drag the **Sound Source**, rotate the **Listener**, and position a **Wall / Door** obstacle while distance rolloff, air absorption, edge diffraction, material occlusion, distance-driven FDN space, head shadow/ITD, and 8 worldizer color profiles respond smoothly in real time.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Distance Maker?

- **Real-Time Ray-Wall Occlusion & Diffraction** — The sound's path turns **green** (clear line of sight), **amber** (bending round the wall's edge) or **rose** (through the wall) as you drag, across 7 wall materials with body resonance. The header says the same in words.
- **4 Distance Rolloff Curves + Distance-Driven Space** — Switch between `Logarithmic`, `Linear`, `S-Curve`, and `Custom Exponential` curves while early reflections + 4-line Hadamard FDN wet/dry balance grows naturally with distance.
- **8 One-Click Perspective Scenes + Audition Bar** — Jump between *Intimate*, *Mid Room*, *Next Room*, *Hallway*, *Exterior*, *Car Cabin*, *Helmet*, and *Underwater*, and stress-test assets against built-in test sounds (**Play**, with **Repeat**) and non-spatialized **game beds** (*Room Tone*, *Battle Rumble*, *Crowd Walla*).
- **Try Things Freely** — **Dice** rolls a new perspective, every change is undoable (`Ctrl+Z` / `Ctrl+Shift+Z`, or Undo and Redo), and **A/B** keeps two whole perspectives side by side.
- **Picture-Cut Automation & Middleware Export** — Snap square-step Scene automation straight to timeline markers/regions, or export Wwise/FMOD-ready attenuation breakpoint tables (TSV, CSV, Markdown).

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Distance Maker`**, and click **Apply**.

<details>
<summary>What gets installed & optional ReaImGui note</summary>

- **JS: Distance Maker** — the spatial/occlusion simulator & worldizer in REAPER's FX Browser.
- **Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua** — reads timeline markers/regions and writes square-step `Perspective Scene` automation on the selected track.
- **Script: tRoshan_Distance Maker - Export attenuation table.lua** — exports the active distance/LPF/reverb curve as a Wwise/FMOD breakpoint table (clipboard TSV/CSV/Markdown + CSV file).
- **Functions/Perspective Studio helper.lua** — shared helper library (`@noindex`).
- **ReaImGui (optional):** Both companion actions open clean ReaImGui dialogs when ReaImGui is installed, and fall back to direct execution / clipboard + console output without it.

</details>

### 2. Explore Scenes & Drag the Stage
1. Add **JS: Distance Maker** to a dialogue, SFX, or foley track — or click **`Play`** in the Audition panel (or press **`Space`**) to hear a built-in voice through it straight away.
2. Click any of the **8 scenes** to recall a complete room/wall/space/worldizer setup, or click **`Dice`** (top-right) to roll random ones. `Ctrl+Z` takes any of it back:

<p align="center">
  <img src="docs/media/demo-scenes-walkthrough.gif" alt="Stepping through all 8 Perspective Scenes from Intimate to Underwater" width="100%">
</p>

<p align="center">
  <img src="docs/media/demo-dice-undo.gif" alt="Rolling Dice, undoing it, and comparing two perspectives with A/B" width="100%">
</p>

### 3. Automate Picture Cuts or Export to Wwise / FMOD
- **Snap to scene cuts:** Add project markers or regions (e.g., from **Video Scene Detect**), select your track, and run **`Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua`**.
- **Export attenuation curve:** Run **`Script: tRoshan_Distance Maker - Export attenuation table.lua`** to copy a Wwise/FMOD-ready TSV table straight to your clipboard or save `Perspective_Studio_Attenuation.csv`.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Distance Maker interface layout with numbered sections 1 to 8" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Header** | What the sound is doing right now (*Clear line of sight*, *Around the wall's edge*, *Through the wall*) and how far away it is, **`Dice`**, **Undo / Redo**, **A/B**, and the output meter. |
| **2** | **Stage** | Top-down view: drag the **source**, the **listener** (drag its ring to turn the head) and the **wall** (drag its ends to stretch and turn it). The path shows green, amber or rose, the distance sits in a pill tag by the source, and a violet **Worldizer** badge appears top-left when one is on; the wheel or `-` / `+` zooms. |
| **3** | **Readouts** | Five raised tiles: distance, direct level, the tone filter from air and walls, how much the wall blocks, how much room you hear. Each has a colour dot matching what it measures: the path colour for distance, teal for level and blue for tone (the two graph lines), the wall's material colour, violet for room. |
| **4** | **Audition** | **`Play`** a test sound (`Voice`, `Click`, `Pink`), **`Repeat`** it while you drag, and a non-spatialized **game bed** (`Room`, `Battle`, `Crowd`) with its level. |
| **5** | **Scene** | 8 one-click scenes (`Intimate` through `Underwater`), **`Custom`** and **`Save`**; *edited* shows when you've changed the picked scene. |
| **6** | **Wall** | 7 materials (`Open` to `Water`), **Block** (force the wall to block) and **Length**. |
| **7** | **Distance** | 4 curves (`Log`, `Linear`, `S`, `Exp`), a level (teal, filled) / air-tone (blue) graph you can click to set the distance, with the current value of each in a small pill label, and `Min`, `Max`, `Drop`, `Air` (or `Exp`) pills. |
| **8** | **Space** | **Room** and **Worldizer** menus, and `Room`, `Shadow`, `Mix`, `Narrow`, `Wet`, `Out` pills. |

The look follows the Maker Kit 3 family: dark teal-tinted panels, rounded pill buttons and segments (the picked one is a lifted teal pill with dark text; wall materials light up in their own colour), and sliders with a white thumb. The hint bar along the bottom always says what the control under the mouse does.

---

## Acoustic Ray States & Companion Workflows

| Feature | What It Does | Deep Dive |
| --- | --- | --- |
| **Clear / Diffracted / Occluded Rays** | Smooth physical transition across line-of-sight, wall-edge grazing diffraction, and material transmission | [Stage & Occlusion guide](docs/TUTORIAL.md#1-the-stage--ray-wall-acoustics) |
| **8 Scenes & Worldizer** | Instant recalls (`Intimate` to `Underwater`) plus 8 color profiles (`Small Speaker`, `Phone/Radio`, `Helmet Comms`, `Megaphone`, `Underwater`…) | [Scenes & Worldizer guide](docs/TUTORIAL.md#3-perspective-scenes-space--worldizer) |
| **Snap to Scene Cuts** | Maps timeline markers/regions to scenes `0..8` and writes square-step automation on `Perspective Scene` | [Scene-Cut Automation guide](docs/TUTORIAL.md#4-companion-actions--wwisefmod-export) |
| **Export Attenuation Table** | Exports exact `Distance`, `Gain dB`, `Air LPF Hz`, `Wwise LPF %`, `Reverb Wet %`, and `FMOD Linear Gain` | [Middleware Export guide](docs/TUTORIAL.md#4-companion-actions--wwisefmod-export) |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Visual walkthroughs of the stage, occlusion/diffraction states, distance curves, scenes & worldizer, audition beds, companion scripts, and recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/modifier cheat sheet, full parameter ranges & defaults, all 7 wall materials, 8 spaces, 8 worldizers, 8 scenes, keyword-matching rules, and troubleshooting |
| **[Developer Notes](dev/README.md)** | Geometry & ray-wall math, rolloff & ER/FDN equations, `sync_shared.py` workflow, memory map, `gmem` protocol, Lua parity notes, and sandbox tests |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
