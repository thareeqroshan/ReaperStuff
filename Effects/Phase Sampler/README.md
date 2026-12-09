# Variation Maker

**A 16-slot multi-sample and round-robin sampler for REAPER, built for game audio and sound design. Drop in your variations, play them back without repeats, and shape every hit with drag-to-route modulators.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.5](https://img.shields.io/badge/version-1.7-38bdf8?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/hero-overview.gif" alt="Variation Maker going from an empty drop target to six loaded variations, Key Map, Velocity lanes and Route Mode" width="100%">
</p>

**JS: Variation Maker** turns a handful of recorded variations (footsteps, impacts, cloth, UI clicks, weapon foley) into one playable instrument. Each MIDI note picks a slot with **Shuffle**, **Round Robin**, **No-Repeat**, **Random**, **Velocity**, **Key Map** or **Stack**, so repeated triggers never sound like a machine gun. Seven modulators (Mod Env, LFO, per-note Random, Velocity, Note, two Macros) route onto any knob when you drag their **`+`**.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

> **Formerly "Phase Sampler".** Version 1.4 renamed it. It is the same plugin file, so projects that already use it keep loading, and ReaPack updates it in place. Only the loader actions have new names, so re-assign any shortcuts or toolbar buttons you made for them.

---

## What's new in 1.7: the Maker Kit 3 look

- **A blue-tinted device.** Panels, wells and menus take a deep tint from Variation Maker's sky-blue accent, so it reads as its own colourful device next to the other Makers. The top bar carries the name in a blue badge.
- **Slot tabs are pills.** The selected slot's tab lights up in that slot's colour with dark text, the slot number beside the file name is a matching pill, and a hit flashes its tab. The selected slot's Gain / Tune / Root / Rev / Norm sit in a recessed pill tray tinted with its colour.
- **Rounder, bigger visuals.** The waveform, Key Map keyboard, Velocity lanes and modulator graphs sit in sunken rounded wells. Keys are rounded and the selected slot's root gets a thicker marker; Velocity lanes are pills (the selected one lit); Random bars, the Velocity bar and the Note marker are rounded.
- **Tactile controls.** The ALL SLOTS knobs are larger, with a thick value ring, a raised cap and a soft glow on hover. Every modulator `+` is a round button that glows in its source colour and lights up while you route; the card being routed glows too.
- **Friendlier drop zone.** The empty plugin shows a rounded, softly pulsing drop zone with a breathing waveform badge.
- Same controls, same sounds, same layout: projects and automation are unchanged.

---

## Why Variation Maker?

- **Variations without thinking about them.** Drop 2 to 16 files, or select trimmed Timeline items, and every note plays a different one. Shuffle deals every slot once before it repeats, and never plays the same slot twice in a row.
- **The screen only shows what matters.** An empty plugin is one big drop target. The slot strip, Slot Mode and per-slot Gain/Tune/Root appear once there is something to control. The Key Map keyboard or Velocity lanes appear only in those modes, and controls that do nothing right now are dimmed.
- **Clear scope.** Per-slot controls sit on the slot row in that slot's colour. The **ALL SLOTS** knobs below change every slot. The hint bar at the bottom always says what the control under your mouse does.
- **Modulation in one drag.** Drag a modulator's **`+`** onto a knob to route it, then drag the coloured ring for depth. One click on **Humanize** adds subtle per-hit pitch, start, gain, pan and cutoff variation.
- **Safe to explore.** Undo/Redo (Ctrl+Z / Ctrl+Shift+Z) covers knobs, routing and slot edits, including removed samples. Alt-click any value to type an exact number.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Variation Maker`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: Variation Maker**: the sampler, in REAPER's FX Browser (file `Effects/Phase Sampler/phase_sampler.jsfx`, with its `phase_sampler_ui.jsfx-inc` and `phase_sampler_edit.jsfx-inc` helpers).
- **Script: tRoshan_Variation Maker - Create from selection.lua**: makes a new MIDI-armed track with Variation Maker and loads the selected Timeline items or Media Explorer files.
- **Script: tRoshan_Variation Maker - Load selection into sampler.lua**: appends the selection into the next empty slots of the focused or selected track's Variation Maker.
- **Functions/Variation Maker loader.lua**: shared helper (not added to the Action List).
- Loading from the Media Explorer needs the optional **js_ReaScriptAPI** extension. Timeline items work without it.

</details>

### 2. Load your variations

<p align="center">
  <img src="docs/media/demo-load.gif" alt="An empty Variation Maker receiving six variations, then Audition cycling through them with the slot tabs flashing" width="100%">
</p>

1. Select a few takes on the Timeline (for example four footsteps) and run **`Variation Maker - Create from selection`**. Or add **JS: Variation Maker** to a track and drag audio files onto its window.
2. Play MIDI notes: each hit picks a different slot and its tab flashes. Click **`> Audition`** to preview without a keyboard.
3. Click a slot tab to edit it: drag the flags to trim, drag the amber dots for fades, and press **Space** to hear that slot.

### 3. Make it feel alive
- Click **`* Humanize`** for per-hit variation, or drag **RANDOM**'s **`+`** onto any knob for your own.
- Switch **Slot Mode** to **Key Map** to put slots on keys, or to **Velocity** to layer soft and hard hits.

---

## Interface at a Glance

<p align="center">
  <img src="docs/media/ui-anatomy-labeled.png" alt="Variation Maker interface with numbered sections 1 to 6" width="100%">
</p>

| # | Section | Role |
| :-: | --- | --- |
| **1** | **Top bar** | Name badge, Macro 1 and 2 (each with a `+` to route), Undo/Redo, **Humanize**, **Audition**, output meter. |
| **2** | **Sample view** | Selected slot's name and format, **Clear all**, **Slot Mode**, **Play Mode**, **Keytrack**, polyphony. The waveform has trim flags, fade dots, loop flags (Loop modes) and a play button. Key Map shows a keyboard and Velocity shows lanes under it. |
| **3** | **Slot strip** | One pill tab per loaded sample (the selected one lit in its colour): LED = mute, hover `x` = remove, scrolls past the visible width. On the right, in a tray tinted with its colour, are the selected slot's own **Gain / Tune / Root / Rev / Norm**. |
| **4** | **ALL SLOTS** | Master Pitch, Start, Master Gain, Pan, filter type, Cutoff, Reso, Drive, Vel>Amp. These change every slot. |
| **5** | **Modulators** | Amp Env, Mod Env, LFO, Random, Velocity, Note. Drag a card's round `+` onto a knob to route it; the card glows in its colour while it routes. |
| **6** | **Hint bar** | What the control under the mouse does and how to use it. In Route Mode it names the active source and shows a **Done** button. |

<details>
<summary>Preview: 16 samples in the scrolling slot strip</summary>

<p align="center">
  <img src="docs/media/slot-strip-16.png" alt="Sixteen loaded samples with scroll chevrons on the slot strip" width="100%">
</p>

</details>

---

## Seven Slot Modes

| Mode | What a note plays | Best for | Deep dive |
| --- | --- | --- | --- |
| **Shuffle** *(default)* | Every slot once in random order, then a new order. Never the same slot twice in a row | Footsteps, impacts, any variation set | [Slot Modes](docs/TUTORIAL.md#3-slot-modes-variations-that-never-repeat) |
| **Round Robin** | Slots in order, 1 → 2 → 3 … | Predictable alternation, rolls | [Slot Modes](docs/TUTORIAL.md#3-slot-modes-variations-that-never-repeat) |
| **No-Repeat** | A random slot, never the previous one | Large sets where order should not show | [Slot Modes](docs/TUTORIAL.md#3-slot-modes-variations-that-never-repeat) |
| **Random** | Any slot, repeats allowed | Beds and textures | [Slot Modes](docs/TUTORIAL.md#3-slot-modes-variations-that-never-repeat) |
| **Velocity** | Slot by velocity lane (1–127 split evenly in slot order) | Soft/medium/hard hit layers | [Velocity](docs/TUTORIAL.md#5-velocity-layers) |
| **Key Map** | Slot by key: each slot owns the keys from its **Root** up to the next root. Slots sharing a root alternate as round-robin layers | Drum-kit style mapping, pitched one-shots | [Key Map](docs/TUTORIAL.md#4-key-map-put-slots-on-keys) |
| **Stack** | Every active slot at once | Layered transient + body + tail | [Slot Modes](docs/TUTORIAL.md#3-slot-modes-variations-that-never-repeat) |

---

## Documentation

| Guide | What's inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Animated walkthroughs of loading, trimming and fades, every Slot Mode, Key Map roots, Velocity layers, drag-to-route modulation, Humanize, undo and typed values, plus six sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse/keyboard cheat sheet, every parameter with range and default, modulation sources/targets and depth scales, slot settings, loader actions, installed files, and troubleshooting |
| **[Developer Notes](dev/README.md)** | File layout, memory map, `gmem` protocol, undo engine, headless screenshot and GIF harness, and EEL2 pitfalls |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
