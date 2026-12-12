# Distance Maker

Place a sound in a room. Move a wall between the source and listener to hear what gets through.

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.5](https://img.shields.io/badge/version-1.5-3ec6b8?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

Start in **Mid Room**. Press **Repeat** to hear a voice, then alternate between **Block path** and **No wall**. The distance stays at 4.5 m. Switch to **Wall** and compare glass with concrete.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Distance Maker?

- **Real-Time Ray-Wall Occlusion & Diffraction** — The sound's path turns **green** (clear line of sight), **amber** (bending round the wall's edge) or **rose** (through the wall) as you drag, across 7 wall materials with body resonance. The header says the same in words.
- **4 Distance Rolloff Curves + Distance-Driven Space** — Switch between `Logarithmic`, `Linear`, `S-Curve`, and `Custom Exponential` curves while early reflections + 4-line Hadamard FDN wet/dry balance grows naturally with distance.
- **8 One-Click Perspective Scenes + Audition Bar** — Jump between *Intimate*, *Mid Room*, *Next Room*, *Hallway*, *Exterior*, *Car Cabin*, *Helmet*, and *Underwater*, and stress-test assets against built-in test sounds (**Test**, with **Repeat**) and non-spatialized **game beds** (*Room Tone*, *Battle Rumble*, *Crowd Walla*).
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

### 2. Place the sound

1. Add **JS: Distance Maker** to a track. On an empty track, use **Test** or press **Space** to hear a voice.
2. Click the stage to place the source. Drag the listener to move it or drag its ring to turn.
3. Choose **Block path**. If the wall already crosses the path, it stays put. Otherwise it moves between the source and the listener. Drag either end to change the angle or length.
4. Choose **No wall** to hear the difference. Both buttons reset manual **Block** to zero. Undo restores the previous settings.

### 3. Automate Picture Cuts or Export to Wwise / FMOD
- **Snap to scene cuts:** Add project markers or regions (e.g., from **Video Scene Detect**), select your track, and run **`Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua`**.
- **Export attenuation curve:** Run **`Script: tRoshan_Distance Maker - Export attenuation table.lua`** to copy a Wwise/FMOD-ready TSV table straight to your clipboard or save `Perspective_Studio_Attenuation.csv`.

---

## Interface at a Glance

On a wide display the stage stays beside the controls. In a portrait window, select **Stage** to return to the map. Selecting a scene also takes you back to the map.

| Section | Controls |
| --- | --- |
| **Stage** | Place or drag the source, listener and wall. The shadow shows the area behind the wall from the listener’s position. Use **Fit**, the wheel or **− / +** to zoom. |
| **Readouts** | Select distance, level or tone to open **Distance**. Select the wall or room value to open its controls. |
| **Scenes** | Each map shows a preset’s source, listener and wall. **Save as custom** stores the current perspective. **Custom** recalls it. |
| **Wall** | Select a material, set the length or raise **Block** to add occlusion anywhere. |
| **Distance** | Click the graph to set distance. Adjust Min, Max, Drop and Air. Select Exp to reveal Exponent. |
| **Space** | Set the room and worldizer, then adjust the mix, head shadow, stereo width and output. |
| **Audition** | Test with Voice, Click or Pink. Add a background of Room, Battle or Crowd. |

**Undo** and **Redo** stay in the header. Find **Dice**, **A/B** and the meter in the header on wide screens or the Scenes tab in portrait.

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
