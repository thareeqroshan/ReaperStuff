# LFO Maker

**An 8-lane visual modulator for REAPER — drive EQs, delays, synths, and other LFOs with exact timeline lock.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.4](https://img.shields.io/badge/version-1.5-ee74b0?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="LFO Maker controlling ReaEQ and ReaDelay live in REAPER" width="100%">
</p>

**JS: LFO Maker** puts eight independent LFOs (`Out 1`–`Out 8`) in one clean window. Modulate any plugin parameter on the same track in a single click — or route LFOs into each other — with zero-delay timing and deterministic renders.

It wears the **Maker Kit** look of the other tRoshan Makers: its own rose-tinted device surfaces, pill buttons, chunky knobs and large, high-contrast text in your system's UI font (Segoe UI on Windows), while every lane keeps its own colour.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why LFO Maker?

- **6 Modes per Lane** — `Whoosh`, `Random`, `Envelope` (with shared presets), `Wave`, `Steps` (1–32 steps), and `Follow` (moves with the level of the track or a sidechain).
- **1-Click FX Linking** — Touch any plugin knob on the track, click **Add**, and dial in **Depth** & **Base** in real plugin units (`Hz`, `dB`, `ms`).
- **Exact Timeline Lock** — Playback from any bar, seeks, loops, and offline renders always match — even with cross-LFO rate modulation.
- **Cross-LFO Modulation** — Modulate another LFO's **Rate**, **Depth**, or **Offset** directly inside the plugin (no helper script needed).

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`LFO Maker`**, and click **Apply**.

<details>
<summary>What gets installed & updating notes</summary>

- **JS: LFO Maker** — the 8-lane modulation plugin in REAPER's FX Browser.
- **Script: tRoshan_Maker Service.lua** — one quiet background helper for every Maker: it runs LFO Maker's link service (and Macro Maker's, if installed). The first time you run it, it asks once whether to start with REAPER.
- **Script: tRoshan_Maker Service - Start with REAPER.lua** — turns starting the Maker Service with REAPER on or off.
- **Script: tRoshan_LFO Maker - Link service.lua** — the LFO Maker part (linking parameters from the window and managing Envelope presets). Run as an action, it starts the Maker Service.
- **Script: tRoshan_LFO Maker - Start link service with REAPER.lua** — the older auto-start toggle; it still works (its startup entry now starts the Maker Service).

**Updating:** If the Link service is already running when you update via ReaPack, click **Stop** in LFO Maker (or run its action twice) so the new version starts.

</details>

### 2. Insert Above Your FX & Start the Link Service
1. Add **JS: LFO Maker** to your track — place it **above** the plugins you want to modulate (like `ReaEQ` or `ReaDelay`) for zero-block delay.
2. Open **Actions › Show action list** (`?`), search **`maker service`**, and run **`tRoshan_Maker Service`** (the window's hint, **`LFO Maker - Link service.lua`**, does the same: it starts the Maker Service). Say **Yes** when it asks to start with REAPER and you never have to do this again.

<details>
<summary>About the Link service (stopping, auto-start, or using without it)</summary>

<p align="center">
  <img src="docs/media/link-service-off.png" alt="Destinations callout when Link service is off" width="100%">
</p>

- **Stop anytime:** Click **Stop** in the Destinations header (or run **tRoshan_Maker Service** again). That stops the Maker Service for every Maker. All links you made are native REAPER Parameter Modulation and **keep working without the service**.
- **Auto-start with REAPER (optional):** Say Yes when the Maker Service first asks, or run **`Script: tRoshan_Maker Service - Start with REAPER.lua`** to toggle it (`Scripts/__startup.lua`); run again to turn off.
- **No-script linking:** You can always link manually via **Param › Parameter modulation › Link from MIDI or FX parameter › LFO Maker › Out 1..8**.

</details>

### 3. Link & Control Any FX Parameter
Touch a knob on a plugin on the same track (e.g., `ReaEQ › Freq-Band 2`), click **`+ Add`**, then adjust **Depth** and **Base** while watching the plugin respond live:

<p align="center">
  <img src="docs/media/demo-linking-workflow.gif" alt="Linking LFO Maker to ReaEQ Band 2 Frequency and adjusting Depth and Base live" width="100%">
</p>

One LFO can drive multiple parameters across different plugins on the same track (like sweeping an EQ band and a delay filter simultaneously), and **`+ Add LFO`** adds up to eight independent lanes:

<p align="center">
  <img src="docs/media/fx-control-side-by-side.png" alt="Four LFO Maker lanes controlling ReaEQ and ReaDelay side by side" width="100%">
</p>

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="LFO Maker interface layout with numbered sections 1 to 7" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Top Bar** | View (`One lane` / `All lanes`), the `LFO MAKER` badge (when there is room), lane `On/Off`, 5 `Modes`, tempo `Sync`, clock, and `Trigger` (`Free` / `Timeline` / `MIDI`). |
| **2** | **Lane Rail** | Active LFOs with mini-waveforms, power switches, right-click menu, and **`+ Add LFO`** (up to 8). |
| **3** | **Main Graph** | Scrolling waveform (dimmed future on right) or interactive **Envelope** / **Steps** editor, with linked plugin units on the right axis. |
| **4** | **Output Meter** | Live level bar, peak-hold tick, and `Low`–`High` range indicator. |
| **5** | **Destinations** | Linked FX rows (`Mute`, `Depth`, `Base`, `×`, one-click fixes), `Modulate LFO`, and Link service status/`Stop`. |
| **6** | **Settings** | `Range` (`Low`, `High`, `Slew`), active mode controls, and per-cycle `Variation` + `Seed` die. |
| **7** | **Hint Line** | Live hover help and modifier keys for whatever control you're pointing at. |

<details>
<summary>Preview: All-Lanes synchronized timeline view</summary>

Click **All lanes** (top-left) to view every active LFO full-width on one shared timeline. Click any row to edit its settings below; double-click to open its focus view.

<p align="center">
  <img src="docs/media/ui-all-lanes.png" alt="All-Lanes synchronized view across all five modes" width="100%">
</p>

</details>

---

## Five Generator Modes

Switching modes automatically **stashes** each mode's settings per lane, so you can experiment freely without losing edits.

| Mode | Great For | Deep Dive |
| --- | --- | --- |
| **Whoosh** | Pass-bys, swells, risers, double-peak sweeps with seeded variation | [Whoosh guide](docs/TUTORIAL.md#whoosh) |
| **Random** | Analog drift, tape warble, smooth glide or stepped Sample & Hold | [Random guide](docs/TUTORIAL.md#random) |
| **Envelope** | Custom 20-point curved shapes, one-shots, shared cross-project presets | [Envelope guide](docs/TUTORIAL.md#envelope--presets) |
| **Wave** | Sine, Triangle, Saw, Square with `Phase`, `Width`, and `Bend` morphing | [Wave guide](docs/TUTORIAL.md#wave) |
| **Steps** | Paintable 1–32 step modulation sequences with `Glide`, `Swing`, and `Skip` | [Steps guide](docs/TUTORIAL.md#steps) |
| **Follow** | Ducking, filters that open with the drums, anything that should move with a sound (track or sidechain level) | [Follow guide](docs/TUTORIAL.md#follow) |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Visual walkthroughs of FX linking, honest fixes, all 5 modes, cross-LFO modulation, and ready-to-use sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/modifier cheat sheet, full parameter range/default tables, tempo-sync divisions, file paths, and troubleshooting |
| **[Developer Notes](dev/README.md)** | Architecture, gmem protocol, EEL2/REAPER internals, and sandbox test suite |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
