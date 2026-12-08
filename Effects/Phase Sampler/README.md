# Phase Sampler

**A 16-slot multi-sample and round-robin sampler for REAPER, built for game audio and sound design. Drop in variations, play them back without repeats, and shape them with drag-to-route modulators.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.3](https://img.shields.io/badge/version-1.3-38bdf8?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Phase Sampler going from an empty drop target to six loaded footstep variations, Key Map, Velocity lanes and Route Mode" width="100%">
</p>

**JS: Phase Sampler** turns a handful of recorded variations (footsteps, impacts, UI clicks, weapon foley) into one playable instrument. Each MIDI note picks a slot with **Shuffle**, **Round Robin**, **No-Repeat**, **Random**, **Velocity**, **Key Map** or **Stack**, so repeated triggers never sound like a machine gun. Seven modulators (Mod Env, LFO, per-voice Random, Velocity, Note, two Macros) route onto any knob by dragging their **`+`**.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Phase Sampler?

- **Variations without thinking about them.** Drop 2 to 16 files, or select trimmed Timeline items, and every note plays a different one. Shuffle deals all slots before it repeats.
- **The screen only shows what matters.** An empty plugin is one big drop target. The slot strip, Multi-Sample Mode and per-slot Gain/Tune/Root appear once there is something to control. The Key Map keyboard or Velocity lanes appear only in those modes.
- **Clear scope.** Per-slot controls sit on the slot row in that slot's colour. The **ALL SLOTS** knobs below change every slot.
- **Fast modulation.** Drag a modulator's **`+`** onto a knob to route it, then drag the ring for depth. One click on **Humanize** adds subtle per-hit pitch, start, gain, pan and cutoff variation.
- **Safe to explore.** Undo/Redo (Ctrl+Z / Ctrl+Shift+Z) covers knobs, routing and slot edits, including removed samples. Alt-click any value to type a number.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Phase Sampler`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: Phase Sampler**: the sampler, in REAPER's FX Browser (with its `phase_sampler_ui.jsfx-inc` and `phase_sampler_edit.jsfx-inc` helpers).
- **Script: tRoshan_Phase Sampler - Create from selection.lua**: makes a new MIDI-armed track with Phase Sampler and loads the selected Timeline items (trims, fades, gain, pan, pitch and reverse included) or Media Explorer files.
- **Script: tRoshan_Phase Sampler - Load selection into sampler.lua**: appends the selection into the next empty slots of the focused or selected track's Phase Sampler.
- **Functions/Phase Sampler loader.lua**: shared helper (not added to the Action List).
- Media Explorer selection needs the optional **js_ReaScriptAPI** extension. Timeline items work without it.

</details>

### 2. Load some variations
<p align="center">
  <img src="docs/media/empty-state.png" alt="Empty Phase Sampler showing one large drop target" width="80%">
</p>

1. Select a few takes on the Timeline (for example four footsteps) and run **`Phase Sampler - Create from selection`**. Or add **JS: Phase Sampler** to a track and drag audio files onto its window.
2. Play MIDI notes: each hit picks a different slot. Click **`> Audition`** to preview without a keyboard.
3. Click a slot tab to edit it. Drag the orange flags to trim, the amber dots for fades, and press **Space** (or the play button) to hear that slot.

### 3. Make it feel alive
- Click **`* Humanize`** for per-hit variation, or drag **RANDOM**'s **`+`** onto any knob for your own.
- Switch **Multi-Sample Mode** to **Key Map** to put slots on keys, or to **Velocity** to layer soft/hard hits.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Phase Sampler interface with numbered sections 1 to 6" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Top bar** | Macro 1 and 2 (each with a `+` to route), Undo/Redo, **Humanize**, **Audition**, output meter. |
| **2** | **Sample view** | Selected slot's name and format, Clear all, Multi-Sample Mode, Play Mode, Keytrack, polyphony. The waveform has trim flags, fade dots and a play button. Key Map shows a keyboard and Velocity shows lanes here. |
| **3** | **Slot strip** | One tab per loaded sample (LED = mute, hover `x` = remove, scrolls past the visible width). On the right are the selected slot's own **Gain / Tune / Root / Rev / Norm**, in its colour. |
| **4** | **ALL SLOTS** | Master Pitch, Start, Master Gain, Pan, filter type, Cutoff, Reso, Drive, Vel>Amp. These change every slot. |
| **5** | **Modulators** | Amp Env, Mod Env, LFO, Random, Velocity, Note. Drag a card's `+` onto a knob to route it. |
| **6** | **Hint bar** | Says what the control under the mouse does and how to use it. In Route Mode it shows the active source and a **Done** button. |

---

## Seven Multi-Sample Modes

| Mode | What a note plays | Best for | Deep dive |
| --- | --- | --- | --- |
| **Shuffle** *(default)* | Every slot once, in random order, then reshuffles (never the same slot twice in a row) | Footsteps, impacts, any variation set | [Variations](docs/TUTORIAL.md#2-variations-that-never-repeat) |
| **Round Robin** | Slots in order, 1 → 2 → 3 … | Predictable alternation, rolls | [Variations](docs/TUTORIAL.md#2-variations-that-never-repeat) |
| **No-Repeat** | A random slot, never the previous one | Large sets where order should not show | [Variations](docs/TUTORIAL.md#2-variations-that-never-repeat) |
| **Random** | Any slot, repeats allowed | Texture, granular-ish beds | [Variations](docs/TUTORIAL.md#2-variations-that-never-repeat) |
| **Velocity** | Slot by velocity lane (0–127 split evenly in slot order) | Soft/medium/hard hit layers | [Velocity](docs/TUTORIAL.md#4-velocity-layers) |
| **Key Map** | Slot by key: each slot owns the keys from its **Root** up to the next root. Slots sharing a root alternate as round-robin layers | Drum-kit style mapping, pitched one-shots | [Key Map](docs/TUTORIAL.md#3-key-map-put-slots-on-keys) |
| **Stack** | Every active slot at once | Layered hits, thick impacts | [Variations](docs/TUTORIAL.md#2-variations-that-never-repeat) |

---

## Documentation

| Guide | What's inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Loading from the Timeline, variation modes, Key Map roots, Velocity layers, modulation routing, Humanize, and sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/keyboard cheat sheet, every parameter with range and default, modulation targets, loader actions, and troubleshooting |
| **[Developer Notes](dev/README.md)** | File layout, memory map, `gmem` protocol, undo engine, headless screenshot harness, and EEL2 pitfalls |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
