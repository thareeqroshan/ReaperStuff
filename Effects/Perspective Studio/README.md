# Perspective Studio

**An interactive 2D spatial-context, distance/occlusion simulator and post-production worldizer for REAPER — drag sources behind walls, audition in mix context, and export curves to Wwise & FMOD.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.0](https://img.shields.io/badge/version-1.0-2563eb?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Dragging a sound source from Clear LOS to Edge Diffraction and Solid Concrete Wall Occlusion in Perspective Studio" width="100%">
</p>

**JS: Perspective Studio** puts an architectural acoustic stage directly in REAPER. Drag the **Sound Source**, rotate the **Listener**, and position a **Wall / Door** obstacle while distance rolloff, air absorption, edge diffraction, material occlusion, distance-driven FDN space, head shadow/ITD, and 8 worldizer color profiles respond smoothly in real time.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Perspective Studio?

- **Real-Time Ray-Wall Occlusion & Diffraction** — Acoustic rays transition continuously across **Emerald** (Clear LOS), **Amber** (Edge Diffraction / Grazing), and **Coral** (Occluded Through Wall) across 7 wall materials with body resonance.
- **4 Distance Rolloff Curves + Distance-Driven Space** — Switch between `Logarithmic`, `Linear`, `S-Curve`, and `Custom Exponential` curves while early reflections + 4-line Hadamard FDN wet/dry balance grows naturally with distance.
- **8 One-Click Perspective Scenes + Audition Bar** — Jump between *Intimate*, *Mid Room*, *Next Room*, *Hallway*, *Exterior*, *Car Cabin*, *Helmet*, and *Underwater*, and stress-test assets against built-in **Test Burst**, **Voice Spam**, and non-spatialized **Background Beds** (*Room Tone*, *Battle Rumble*, *Crowd Walla*).
- **Picture-Cut Automation & Middleware Export** — Snap square-step Scene automation straight to timeline markers/regions, or export Wwise/FMOD-ready attenuation breakpoint tables (TSV, CSV, Markdown).

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Perspective Studio`**, and click **Apply**.

<details>
<summary>What gets installed & optional ReaImGui note</summary>

- **JS: Perspective Studio** — the spatial/occlusion simulator & worldizer in REAPER's FX Browser.
- **Script: tRoshan_Perspective Studio - Snap perspective to scene cuts.lua** — reads timeline markers/regions and writes square-step `Perspective Scene` automation on the selected track.
- **Script: tRoshan_Perspective Studio - Export attenuation table.lua** — exports the active distance/LPF/reverb curve as a Wwise/FMOD breakpoint table (clipboard TSV/CSV/Markdown + CSV file).
- **Functions/Perspective Studio helper.lua** — shared helper library (`@noindex`).
- **ReaImGui (optional):** Both companion actions open clean ReaImGui dialogs when ReaImGui is installed, and fall back to direct execution / clipboard + console output without it.

</details>

### 2. Explore Scenes & Drag the Stage
1. Add **JS: Perspective Studio** to a dialogue, SFX, or foley track — or click **`TEST BURST`** (bottom-left) to audition built-in speech/click signals immediately.
2. Click any of the **8 Perspective Scene** cards to recall a complete room/wall/space/worldizer setup, or click **`EXPLORE / DICE`** (top-right) to audition randomized setups:

<p align="center">
  <img src="docs/media/demo-scenes-walkthrough.gif" alt="Stepping through all 8 Perspective Scenes from Intimate to Underwater" width="100%">
</p>

### 3. Automate Picture Cuts or Export to Wwise / FMOD
- **Snap to scene cuts:** Add project markers or regions (e.g., from **Video Scene Detect**), select your track, and run **`Script: tRoshan_Perspective Studio - Snap perspective to scene cuts.lua`**.
- **Export attenuation curve:** Run **`Script: tRoshan_Perspective Studio - Export attenuation table.lua`** to copy a Wwise/FMOD-ready TSV table straight to your clipboard or save `Perspective_Studio_Attenuation.csv`.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Perspective Studio interface layout with numbered sections 1 to 8" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Header Bar** | Live `OUT` dB meter, **`STORE CUSTOM`** snapshot button (saves to `0: CUSTOM`), and **`EXPLORE / DICE`** randomizer. |
| **2** | **Acoustic Telemetry Ribbon** | Live ray state badge (`CLEAR LOS`, `DIFFRACTED`, `OCCLUDED`), `Distance`, `Direct Gain`, `Air / Occ LPF`, and `Occl / Wet %`. |
| **3** | **2D Blueprint Stage** | Top-down interactive stage: drag **Source**, **Listener** (outer ring rotates facing), and **Wall / Door** (ends resize/rotate); scroll wheel or `[-]`/`[+]` zooms `Stage View`. |
| **4** | **Perspective Scenes** | `0: CUSTOM` snapshot pill + 8 one-click scene cards (`Intimate` through `Underwater`). |
| **5** | **Obstacle & Wall Material** | 7 wall materials (`Open` to `Submerged`), manual `Occl Force` override, and `Wall Span` length slider. |
| **6** | **Distance & Air-LPF Curve** | 4 rolloff tabs (`Log`, `Lin`, `S-Crv`, `Exp`), scrubbable distance/LPF graph, and `Min` / `Max` / `Att` / `Air` (or `Exp`) sliders. |
| **7** | **Acoustic Space & Worldizer** | 8 Space types (`Space Send`, `Head Shadow`) and 8 Worldizer color profiles (`Worldizer Mix`, `Far Narrowing`). |
| **8** | **Bottom Audition Console** | `TEST BURST` trigger, `Test Signal` (`Off` / `Voice` / `Click` / `Pink`), `VOICE SPAM`, non-spatialized `Background Bed` (`Room` / `Battle` / `Crowd` + `Bed` level), `Mix`, and `Out`. |

---

## Acoustic Ray States & Companion Workflows

| Feature | What It Does | Deep Dive |
| --- | --- | --- |
| **Clear / Diffracted / Occluded Rays** | Smooth physical transition across line-of-sight, wall-edge grazing diffraction, and material transmission | [Blueprint & Occlusion guide](docs/TUTORIAL.md#1-the-2d-blueprint-stage--ray-wall-acoustics) |
| **8 Scenes & Worldizer** | Instant recalls (`Intimate` to `Underwater`) plus 8 color profiles (`Small Speaker`, `Phone/Radio`, `Helmet Comms`, `Megaphone`, `Underwater`…) | [Scenes & Worldizer guide](docs/TUTORIAL.md#3-perspective-scenes-space--worldizer) |
| **Snap to Scene Cuts** | Maps timeline markers/regions to scenes `0..8` and writes square-step automation on `Perspective Scene` | [Scene-Cut Automation guide](docs/TUTORIAL.md#4-companion-actions--wwisefmod-export) |
| **Export Attenuation Table** | Exports exact `Distance`, `Gain dB`, `Air LPF Hz`, `Wwise LPF %`, `Reverb Wet %`, and `FMOD Linear Gain` | [Middleware Export guide](docs/TUTORIAL.md#4-companion-actions--wwisefmod-export) |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Visual walkthroughs of the 2D blueprint stage, occlusion/diffraction states, distance curves, scenes & worldizer, audition beds, companion scripts, and recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/modifier cheat sheet, full parameter ranges & defaults, all 7 wall materials, 8 spaces, 8 worldizers, 8 scenes, keyword-matching rules, and troubleshooting |
| **[Developer Notes](dev/README.md)** | Geometry & ray-wall math, rolloff & ER/FDN equations, `sync_shared.py` workflow, memory map, `gmem` protocol, Lua parity notes, and sandbox tests |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
