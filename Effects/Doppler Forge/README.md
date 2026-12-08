# Doppler Maker

**An apex-locked physical Doppler & 2D kinetic motion processor for REAPER — draw flyby paths, hear physical wavefronts, and lock every pass to an exact frame.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.0](https://img.shields.io/badge/version-1.0-38bdf8?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Doppler Maker live flyby pass with wavefront rings, telemetry, and S-curve pitch scope" width="100%">
</p>

**JS: Doppler Maker** turns static sound effects, engines, whooshes, or its own built-in audition exciters into realistic 2D/3D pass-bys. Drag **Start `[S]`**, **Curve `[C]`**, **End `[E]`**, or the **Listener** on the vector radar while Hermite fractional-delay Doppler, inverse-square distance attenuation, air absorption, micro-ITD panning, and height-based ground bounce respond in real time.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Doppler Maker?

- **Exact Timeline Apex Lock** — Locks the trajectory's Closest Point of Approach (CPA) to `Apex Time`, so playback from any bar and offline renders always hit the exact picture frame.
- **Physical Acoustics, Not Just Pitch Bend** — Combines 4-point cubic Hermite fractional-delay Doppler (`c = 343 m/s`), inverse-square distance rolloff, distance + rear-head air absorption, binaural micro-ITD, and height-derived ground reflection bounce.
- **4 Motion Modes + Built-In Exciters** — Switch between `Timeline Apex`, `Loop / Free`, `One-Shot` (UI Launch or MIDI), and `Live Fly` (perform with your mouse), with built-in `Jet Noise`, `Eng Saw`, and `Sci-Fi` audition sources.
- **One-Click Timeline & Batch Companion Actions** — Pin `Apex Time` to an item's Snap Offset or Edit Cursor, or spawn staggered L↔R flyby variation tracks ready for batch rendering.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Doppler Maker`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: Doppler Maker** — the physical Doppler & kinetic motion processor in REAPER's FX Browser.
- **Script: tRoshan_Doppler Maker - Pin apex to cursor.lua** — inserts/reuses Doppler Maker, matches `Pass Duration` to the time selection or selected item span, and pins `Apex Time` to the item's Snap Offset or Edit Cursor.
- **Script: tRoshan_Doppler Maker - Create flyby variations.lua** — spawns randomized alternating L→R / R→L variation tracks for selected media item(s), each apex-locked to its item.
- **Functions/Doppler Forge helper.lua** — shared helper installed automatically (not added to the Action List).

</details>

### 2. Audition a Pass on Any Track
1. Add **JS: Doppler Maker** to a track with your source audio — or to an empty track and switch **Audition Exciter** to **`Jet Noise`**, **`Eng Saw`**, or **`Sci-Fi`**.
2. Click **`LAUNCH FLYBY`** (top-right) to preview the pass immediately, even while REAPER's transport is stopped.
3. Drag **`[S]`**, **`[C]`**, **`[E]`**, or the **Listener** on the radar, click any of the **8 Flight Presets**, or hit **`MUTATE`** to roll fresh trajectories:

<p align="center">
  <img src="docs/media/demo-presets-mutate.gif" alt="Cycling through Doppler Maker's 8 Flight Presets and rolling MUTATE trajectories" width="100%">
</p>

### 3. Frame-Lock to Picture or Spawn Variations
- **Pin to a frame:** Select your audio item (or track), place the item's **Snap Offset** or the **Edit Cursor** on the apex frame, and run **`Script: tRoshan_Doppler Maker - Pin apex to cursor.lua`**.
- **Generate variations:** Select one or more source items and run **`Script: tRoshan_Doppler Maker - Create flyby variations.lua`** to create staggered L↔R variation tracks ready for batch rendering.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Doppler Maker interface layout with numbered sections 1 to 7" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Top Mode & Launch Bar** | 4 **Motion Modes** (`Timeline Apex`, `Loop / Free`, `One-Shot`, `Live Fly`), **`MUTATE`** randomizer, and **`LAUNCH FLYBY`** preview/trigger button. |
| **2** | **2D Vector Radar** | Interactive top-down stage showing range rings (meters), listener FOV cone, draggable **`[S]`** / **`[C]`** / **`[E]`** / **Listener** handles, emerald **`APEX`** CPA reticle, and animated Doppler wavefront rings (`+Blue` approach / `-Red` recession). |
| **3** | **Flight Trajectory Presets** | 8 one-click trajectory shapes (`Flyby`, `Swoop-In`, `Orbit`, `Whip-Pan`, `Dive-Bomb`, `Ricochet`, `Spiral`, `Hover-Dart`). |
| **4** | **Apex Timing & Doppler Physics** | 8 rotary knobs: `Apex Time`, `Duration`, `Doppler`, `Span Rad`, `Rolloff`, `Air LPF`, `Height`, and `Bounce`. |
| **5** | **Audition Exciter & Spatial Mix** | Built-in exciter selector (`Pass In`, `Jet Noise`, `Eng Saw`, `Sci-Fi`), `Stereo Width`, `Speed Skew`, `Output Gain`, and L/R output meters. |
| **6** | **Live Telemetry Deck** | Real-time readouts for `Radial Velocity` (+ km/h), `Doppler Shift` (semitones & rate), `3D Range` (+ gain dB), `Air LPF & Azimuth`, and `Apex Sync @24F`. |
| **7** | **Doppler Pitch & Level Scope** | Full-pass preview of Doppler pitch (±9 st, cyan→amber), distance gain envelope (green), emerald CPA line, and white live playhead. |

---

## Four Motion Modes

| Mode | Behavior | Best For | Deep Dive |
| --- | --- | --- | --- |
| **Timeline Apex** *(default)* | Locks the path's Closest Point of Approach to `Apex Time` on REAPER's timeline; deterministic from any playhead position or render. | Picture sync, vehicle pass-bys, guaranteed matching renders. | [Timeline Apex guide](docs/TUTORIAL.md#1-timeline-apex--frame-accurate-sync) |
| **Loop / Free** | Cycles continuously from Start to End over `Pass Duration` with a glitch-free 18 ms wrap crossfade. | Live sculpting, dialing in physics and trajectories without transport. | [Motion Modes guide](docs/TUTORIAL.md#2-motion-modes--live-mouse-fly) |
| **One-Shot** | Fires one pass on **`LAUNCH FLYBY`** or incoming MIDI Note-On (pitch & velocity control built-in exciters). | Triggered whooshes, weapon swings, MIDI-performed passes. | [Motion Modes guide](docs/TUTORIAL.md#2-motion-modes--live-mouse-fly) |
| **Live Fly** | Drag the orb directly around the listener on the radar to generate real-time velocity-derived Doppler. | Performing organic flybys, erratic insect/drone motion, improvisation. | [Motion Modes guide](docs/TUTORIAL.md#2-motion-modes--live-mouse-fly) |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Visual walkthroughs of Timeline Apex locking, all 4 motion modes, the 8 flight presets, physics shaping, companion actions, and sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/modifier cheat sheet, full parameter ranges & defaults, all 8 flight preset coordinates, companion script hooks, installed paths, and troubleshooting |
| **[Developer Notes](dev/README.md)** | DSP math, trajectory kernels, CPA solver, memory map, `gmem` protocol, sandbox test suite, and EEL2/REAPER internals |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
