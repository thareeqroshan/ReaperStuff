# Resonance Maker

**A 28-mode tactile physical-modeling resonator for REAPER — morph surfaces, strike or rub in real time, sculpt every partial, and capture real recordings via FFT.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.0](https://img.shields.io/badge/version-1.0-e0522b?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Resonance Maker live mallet strikes morphing across materials with animated Chladni sand patterns and Modal Harp" width="100%">
</p>

**JS: Resonance Maker** turns dry footsteps, impacts, hits, foley, or its own built-in mallet & rub exciters into resonant wood, metal, glass, stone, bells, and sci-fi surfaces. Twenty-eight unconditionally stable complex oscillators drive a living Chladni sand surface and a paintable 28-bar Modal Harp.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Resonance Maker?

- **Unconditionally Stable 28-Mode Bank** — Complex oscillators ramp convexly inside the unit circle, so aggressive morphing, extreme inharmonicity, and live sculpting never blow up.
- **Playable Strike & Rub Surface** — Click anywhere to hit with **Hard**, **Soft**, **Metal**, or **Wood** mallets (`X` = strike position, `Y` = velocity), or drag across the plate for continuous stick-slip friction — even on an empty track.
- **4-Corner Material Morph + Sculptable Harp** — Bilinearly blend 4 assignable materials across 12 physical recipes + **Captured Custom** + procedural **Inspired**, then paint per-partial levels and decay times directly on the 28-bar **Modal Harp**.
- **FFT Material Capture & Surface Variations** — Extract real resonant partials from any timeline audio item in one action, or duplicate dry impacts onto four color-coded surface tracks (`Wood`, `Metal`, `Stone`, `Glass`).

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

- **JS: Resonance Maker** — the 28-mode physical-modeling resonator in REAPER's FX Browser.
- **Script: tRoshan_Resonance Maker - Capture material from selected item.lua** — analyzes the selected timeline audio item via 8192-point FFT + two-window T60 decay estimation and loads up to 28 partials into `Captured Custom`.
- **Script: tRoshan_Resonance Maker - Create surface variations.lua** — duplicates selected dry impact/footstep item(s) onto four pre-dialed tracks (`Surface - Wood`, `Surface - Metal`, `Surface - Stone`, `Surface - Glass`).
- **Functions/Modal Forge analyzer.lua** — pure-Lua FFT/T60 analyzer & preset library installed automatically (`@noindex`).

</details>

### 2. Play, Morph & Sculpt Immediately
1. Add **JS: Resonance Maker** to any audio track — or an empty track — and click the **Strike / Rub Surface** to audition hits (or drag across it to rub/scrape).
2. Drag the **Material Morph** puck to blend across the four assigned corners, or click **`INSPIRE`** (top-right) to generate fresh procedural materials on the fly:

<p align="center">
  <img src="docs/media/demo-morph-inspire.gif" alt="Clicking INSPIRE and striking Resonance Maker to explore procedural materials live" width="100%">
</p>

### 3. Capture a Real Recording or Create Surface Layers
- **Capture a sound:** Select any resonant audio item on the timeline (a bell, metal clang, pot hit, glass ping) and run **`Script: tRoshan_Resonance Maker - Capture material from selected item.lua`** to load its extracted modes into **Captured Custom** at exact pitch.
- **Build surface variations:** Select dry footsteps or impacts and run **`Script: tRoshan_Resonance Maker - Create surface variations.lua`** to create four layered surface tracks in one undo step.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Resonance Maker interface layout with numbered sections 1 to 6" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Header Bar** | Live LCD (`F0`, `T60`, dominant corner %), 4-way **Mallet** selector (`Hard`, `Soft`, `Metal`, `Wood`), **`INSPIRE`** procedural dice button, and 10-segment stereo LED meter. |
| **2** | **01 Strike / Rub Surface** | Interactive plate with real-time Chladni nodal sand visualization, expanding strike/rub ripples, and **Strike Position** bar (`Center` → `Edge`). |
| **3** | **02 Material Morph** | 4 clickable corner material chips (12 physical recipes + `Captured Custom` + `Inspired`) and a 2D bilinear morph pad (`Double-click` to center). |
| **4** | **03 Body Controls** | 6 knobs shaping the resonant body: `Pitch`, `Inharm`, `Decay`, `Tilt`, `Strike Pos`, and `Spread`. |
| **5** | **04 Exciter & Mix** | 6 knobs shaping the input & output stage: `Bright`, `Drive`, `Punch`, `Warmth`, `Body Mix`, and `Output`. |
| **6** | **05 Modal Harp** | 28-bar interactive spectrum showing static level (teal), live energy (vermilion), per-mode decay ticks (ochre), frequency labels, and **`FLAT`** reset pill. |

---

## Material Slots & Companion Tools

| Feature | Great For | Deep Dive |
| --- | --- | --- |
| **12 Physical Recipes** | Wood, Steel Plate, Crystal Glass, Sci-Fi Hull, Stone, Shattered Glass, Ceramic, Anvil, Tension Wire, Bronze Bell, Plastic, Sci-Fi Armor | [Morph & Materials guide](docs/TUTORIAL.md#2-4-corner-material-morph--14-material-slots) |
| **Modal Harp Sculpting** | Painting custom partial levels (`Left-drag`) and per-mode decay curves (`Right-drag` / `Shift-drag`) | [Modal Harp guide](docs/TUTORIAL.md#3-sculpting-the-28-bar-modal-harp) |
| **FFT Material Capture** | Extracting exact frequencies & decay times from any real recording into `Captured Custom` | [FFT Capture guide](docs/TUTORIAL.md#4-fft-material-capture--surface-variations) |
| **Create Surface Variations** | Turning one dry impact/footstep into 4 ready-to-render surface tracks (`Wood`, `Metal`, `Stone`, `Glass`) | [Surface Variations guide](docs/TUTORIAL.md#4-fft-material-capture--surface-variations) |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Visual walkthroughs of the Strike/Rub surface, 4-corner Morph & INSPIRE, Modal Harp sculpting, FFT Capture, surface variations, and sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/modifier cheat sheet, full parameter ranges & defaults, all 14 material recipes, surface presets, installed file paths, and troubleshooting |
| **[Developer Notes](dev/README.md)** | Complex resonator math, Chladni basis, memory map, `@serialize` format, `gmem` protocol, pure-Lua FFT analyzer, and EEL2/REAPER internals |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
