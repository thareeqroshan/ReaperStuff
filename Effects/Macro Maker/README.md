# Macro Maker

**Eight big knobs that each drive any number of parameters on the track. Map by touch, set a range per parameter, store variations, morph between them and randomize without fear.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.4](https://img.shields.io/badge/version-1.4-e8c14d?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/demo-hero.gif" alt="Turning a macro, rolling Rand, recalling a variation and circling the morph pad while every mapped parameter follows" width="100%">
</p>

**JS: Macro Maker** puts one hand on a whole chain. Press **Map**, move a knob in any plugin on the track, and the macro drives it. Do it a few times and one macro can open a filter, push a reverb, pull a sound into the distance and darken a resonance all at once. Store the macros as variations, put four of them on the corners of the morph pad and glide between whole sound designs with one drag.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why Macro Maker?

- **Shows you how** — The first time you open it, a 3-step guide walks you through starting the Maker Service, mapping a knob and turning the macro, and ticks each step off as you do it. Open it again any time with **?**.
- **Map by touch** — Press **+ Map**, move any knob of any plugin on the track, done. Keep touching knobs to add more; press **Done** (or **Esc**) when finished. A new mapping never makes the parameter jump, and an unnamed macro names itself after the first parameter it drives.
- **A range per target** — Every mapped parameter has a range bar in its own units (`1.8 s – 14 s`, `-12 dB – +3 dB`). Drag an end to set where the macro starts and stops, drag past the other end to invert, drag the middle to move the whole range, double-click for the full range.
- **Variations** — Eight slots. Click an empty slot to store the macros, click a stored one to recall it. Each slot shows its eight values as coloured bars, so you can see what changed at a glance.
- **Morph pad** — Put a variation on each corner and drag between them. The macros blend live, and **Morph X / Y** are automatable, so you can draw a whole sound design change as two automation lanes.
- **Rand with locks** — **Rand** rolls every unlocked macro by **Nudge**, **Vary** or **Wild**. Lock the macros you set by ear with their padlock and roll the rest. **Ctrl+Z** takes any roll back.
- **Glide** — Recalls, rolls and morphs move the targets smoothly over the time you set (0 to 2 s), so you can switch variations while the sound plays without clicks.
- **Safe to explore** — Undo/Redo for every edit, **A/B** compare, Alt-click to type any value. Nothing renders or writes files for you.
- **REAPER-native links** — Mappings are REAPER's own parameter links from Macro Maker's **Out 1–8**. They load with the project, play in renders, and keep working when the link service isn't running.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Macro Maker`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: Macro Maker** — the plugin, in REAPER's FX Browser, with the shared Maker Kit files `maker_kit.jsfx-inc`, `maker_undo.jsfx-inc` and `maker_bus.jsfx-inc`.
- **Script: tRoshan_Maker Service.lua** — one quiet background helper for every Maker (it runs Macro Maker's and LFO Maker's link services). It maps parameters by touch and lists them in the window. Run it from the Actions list; run it again (or right-click **Maker Service on** in the window) to stop it. The first time, it offers to start with REAPER from then on.
- **Script: tRoshan_Maker Service - Start with REAPER.lua** — turns starting the Maker Service with REAPER on or off (and starts it now when you turn it on).
- **Script: tRoshan_Macro Maker - Link service.lua** — the Macro Maker part of the Maker Service. Run as an action, it just starts the Maker Service.

</details>

### 2. Map
1. Add **JS: Macro Maker** to a track, **at the top of the FX chain** (a plugin above it follows one block late). The guide opens; it ticks off each step below as you do it.
2. Start the Maker Service: in REAPER press **?** (Show action list), type `maker service` and run **`tRoshan_Maker Service`**. Say **Yes** when it asks to start with REAPER, and you never have to do this again. The amber **Start the Maker Service** pill in the header turns into a green **Maker Service on**. (One service runs every Maker: if LFO Maker already started it, you're set.)
3. Press **+ Map**, then move a knob in any plugin on the track. It appears under the macro's name. Move another knob to add it too, then press **Done**.

<p align="center">
  <img src="docs/media/demo-guide.gif" alt="The first-run guide: closing it, reopening it from the amber Start the Maker Service pill, and step 1 ticking off when the service starts" width="100%">
</p>

Each knob you link pops up as a green **Linked** pill at the bottom of the target list, and its row flashes green. While mapping, the macro's card and its target list are outlined and lit in the macro's colour, and a ring pulses around its knob.

<p align="center">
  <img src="docs/media/demo-map.gif" alt="Pressing Map and touching three parameters, then mapping two more to Macro 2 and turning it" width="100%">
</p>

### 3. Shape each target's range
Each target has a rounded bar: the left pill handle is where it sits at **0%**, the notched handle where it sits at **100%**, the band between them is shaded in the macro's colour, and the white tick is where it is now. The text on the right gives both ends in the parameter's own units.

<p align="center">
  <img src="docs/media/demo-range.gif" alt="Dragging range ends, inverting a range by dragging one end past the other, then turning the macro" width="100%">
</p>

### 4. Store, recall, morph
- Click an empty **Variations** slot to store the eight macros there. **Rand**, then store again: now you have two sounds to flip between.
- Click a stored slot to recall it. Raise **Glide** to make the change a smooth move.

<p align="center">
  <img src="docs/media/demo-variations.gif" alt="Storing variation 1, rolling Rand and storing three more, then recalling them with a 350 ms glide" width="100%">
</p>

- Slots 1 to 4 sit on morph corners **A** to **D** (click a corner chip to choose another). Drag the puck: the macros blend between the corners.

<p align="center">
  <img src="docs/media/demo-morph.gif" alt="Dragging the morph puck to each corner and in a circle while the macros blend" width="100%">
</p>

### 5. Roll the dice
Lock what you like with a macro's padlock, pick **Nudge**, **Vary** or **Wild**, and press **Rand** until something surprises you. Store it in a slot when it does.

<p align="center">
  <img src="docs/media/demo-randlock.gif" alt="Locking the Decay macro, rolling Rand four times on Vary, then undoing the last roll" width="100%">
</p>

Nothing is ever rendered for you: audition, roll and morph live, then render or record when you like what you hear.

---

## Interface at a Glance

| Section | Role |
| --- | --- |
| **Header** | Maker Service state (green: on, amber: it can't see this plugin, grey: off), **Undo** / **Redo**, **A/B**, **Rand** and its amount (`Nudge`, `Vary`, `Wild`). |
| **Macros** | Eight rounded cards, one per macro, each in its own colour: name (double-click to rename), padlock (a locked macro shows it on a solid round chip in its colour), a big knob with the glide dot, and how many targets it drives as a pill. Click a card to show its targets; the selected card is tinted and edged in its colour, and its target pill turns solid. |
| **Targets** | The selected macro's mapped parameters: **+ Map** / **Done**, one row per target with its range bar, its range in the parameter's units and **×** to unlink. A dot marks a target that sits above Macro Maker in the chain. |
| **Variations** | Eight slots: stored ones are raised cards with a mini bar graph of the eight macros, empty ones are recessed wells with a **+**. The slot that matches the macros glows in the accent. Round **A**–**D** badges show the morph corners (solid while Morph is on), and **Glide** sits top right. |
| **Morph** | The XY pad with its puck (a white ring with an accent centre), four pill corner chips, and the **On** toggle. With Morph on, each corner's quarter of the pad lights up by how much it weighs in. |
| **Hint line** | What the control under the mouse does; on the right, how many parameters are mapped. |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Mapping by touch, ranges and inversion, variations, morphing, Rand and locks, Glide, undo and A/B, automating macros and the morph, working without the link service, and sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse and keyboard cheat sheet, all 29 parameters with ranges and defaults, the link service, installed files, troubleshooting |
| **[Developer Notes](dev/README.md)** | Architecture, the Maker Bus layout and command protocol, plink formula, memory map, UI test and GIF tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
