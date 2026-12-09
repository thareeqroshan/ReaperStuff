# MIDI Maker

**Four MIDI tools in one device: Key, Chord, Arp and Feel, chained left to right and all sharing one key and scale, so nothing you play can land on a wrong note.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.1](https://img.shields.io/badge/version-1.1-8d8cf7?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/demo-hero.gif" alt="Picking a recipe, latching an A minor chord into the arp, rolling the pitch lane and the rhythm while it plays, switching modes" width="100%">
</p>

**JS: MIDI Maker** sits on an instrument track, before the synth or sampler. Play one note and it can become a chord built from your scale, an arpeggio locked to the project grid, a melody drawn in scale steps, and a performance with human timing and dynamics. Every module knows the key, so the chord on the 2nd degree of C major is D minor, the arp's Pitch lane walks up the scale rather than in semitones, and Wander nudges notes to their neighbours in the key.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why MIDI Maker?

- **One key for everything** — Set the root and scale once in **Key**. Chords are stacked from that scale, the Pitch lane moves in scale steps, Wander steps to neighbouring scale notes, and wrong notes from your keyboard move to the nearest, upper or lower scale note, or are dropped.
- **Chords from the scale** — **Triad**, **7th**, **9th**, **6th**, **Sus2**, **Sus4**, **4ths** and **Power**, with **Close / Open / Wide** voicing, inversions, an added bass note and **Strum**. One finger plays a whole diatonic progression; the keyboard names each chord as you play it (`ii7`, `V`, `vi`...).
- **An arp with a melody in it** — Eight modes (**Up**, **Down**, **Up-Down**, **Down-Up**, **Played**, **Random**, **Converge**, **Chord**), nine rates from 1/1 to 1/32 including triplets, **Gate**, **Swing**, **Octaves** and **Latch**. It locks to the project grid while playing and runs on its own clock when stopped.
- **A 16-step pattern you can see** — Three lanes drive the arp: **Rhythm** (note, rest, tie), **Velocity** (accents) and **Pitch** (scale steps up or down). Paint them by dragging, set any length from 1 to 16 steps, and watch the playhead.
- **Roll it while it plays** — Every lane has a **Roll** button that writes a new musical pattern (strong beats favoured, small melodic steps more likely than leaps) without stopping. Don't like it? **Ctrl+Z** brings the last one back.
- **Feel** — Squeeze velocities into a range (or fix them), add timing and velocity humanize, let **Chance** drop notes for patterns that never repeat exactly, and let **Wander** move notes up and down the scale.
- **See what happens** — A live keyboard shows the scale (keys outside it are greyed), the notes you play (amber dots) and the notes that come out (keys lit in a bright lavender). Click it to play without a MIDI keyboard.
- **A device of its own** — Built on Maker Kit 3: the whole window is tinted in MIDI Maker's lavender, with pill-shaped buttons and switches, chunky knobs with a glow while you turn them, soft raised panels and rounded piano keys in a recessed bed.
- **Start from a recipe** — **Plain arp**, **Chord stabs**, **Strummed chords**, **Rising melody**, **Bass walker**, **Human keys**, **Generative** and **Trance gate** set up every module in one click and keep your key.
- **Safe to explore** — Undo/redo for every knob, switch and pattern edit (Roll included), **A/B** compare, **Panic**. Every module has its own **On** switch. It only makes live MIDI: nothing renders or writes files for you.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`MIDI Maker`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: MIDI Maker** — the plugin, in REAPER's FX Browser, with the shared Maker Kit files `maker_kit.jsfx-inc` and `maker_undo.jsfx-inc`. No scripts and no background service: it's a self-contained MIDI effect.

</details>

### 2. Put it before your instrument
1. On an instrument track, add **JS: MIDI Maker** **above** the synth or sampler in the FX chain (it changes the MIDI the instrument receives).
2. Record-arm the track with monitoring on and play your MIDI keyboard, or play a MIDI item, or just click the keys in MIDI Maker's window.
3. Pick a **Recipe** in the header to hear what it can do, then change anything.

### 3. Set the key
Pick the **Root** and **Scale**. Keys outside the scale go grey on the keyboard. With **Key** on, a wrong note moves to a scale note (**Near**, **Up**, **Down**) or is not played (**Drop**).

<p align="center">
  <img src="docs/media/demo-key.gif" alt="Wrong notes passing with Key off, snapping to C major with Key on, then A minor pentatonic with Near and Drop" width="100%">
</p>

### 4. Make chords
Turn **Chord** on and play single notes: each becomes a chord built from the scale. The keyboard shows the chord's numeral and notes. Try **7th**, **Open** voicing and an inversion for smoother changes, and drag **Strum** for a guitar-like roll.

<p align="center">
  <img src="docs/media/demo-chord.gif" alt="Playing a C F G A progression with one finger as triads, then as 7th chords, open voicing, first inversion and strum" width="100%">
</p>

### 5. Arpeggiate
Turn **Arp** on (or pick any mode) and hold a note or chord. Turn on **Latch** to keep it going when you let go. **Rate** follows the project tempo; **Octaves**, **Gate** and **Swing** shape it.

<p align="center">
  <img src="docs/media/demo-arp.gif" alt="A latched C major chord arpeggiated Up, Up-Down, Converge and Chord, then more octaves, a slower rate and swing" width="100%">
</p>

### 6. Draw the pattern
Click steps in **Rhythm** for rests (Shift-click or right-click to tie a step to the one before), drag across **Velocity** for accents and across **Pitch** for a melody in scale steps. Press **Roll** on any lane for a new idea while it plays.

<p align="center">
  <img src="docs/media/demo-pattern.gif" alt="Painting rests, a tie, velocity accents and pitch steps into the pattern while the arp plays, then rolling velocity and pitch and shortening it to 13 steps" width="100%">
</p>

### 7. Give it feel
Squeeze the **Velocity** range, lower **Chance** for gaps that change every pass, raise **Wander** so the line drifts through the scale, and add **Timing** for a looser, played feel.

<p align="center">
  <img src="docs/media/demo-feel.gif" alt="Narrowing the velocity range on a running arp, lowering Chance, raising Wander and Timing" width="100%">
</p>

Nothing is ever rendered for you: play, roll and audition live, then record the MIDI or render the instrument when you like what you hear.

---

## Interface at a Glance

| Section | Role |
| --- | --- |
| **Header** | The device name on a lavender badge, the key (`C Major`), the chain with the modules that are on lit up (`Key › Chord › Arp › Feel`), **Recipes**, **Undo** / **Redo**, the **A/B** pill, **Panic**. |
| **Keyboard** | Five octaves of rounded keys in a recessed bed that follow what you play: grey keys are outside the scale, a lavender tab and the note name mark each root, amber dots are notes you hold, keys lit in lavender are notes coming out (their root tab and name turn dark so they stay readable). The legend chips above the keys repeat these colours. Top right: the last chord's numeral and notes. Click or drag on it to play; wheel to change octave. |
| **Modules** | Each module (Key, Chord, Arp, Feel) has a caption with a dot that is lavender when it's on and grey when it's off, an **On** pill switch with a light, and a round connector to the next module that lights up while the module is on. A module that is off is veiled but stays editable. Groups of choices (Root, Shape, Mode, Voicing...) are lit pills in a recessed track. |
| **Key** | Root (12 buttons), Scale menu, what happens to notes outside the key, and the notes of the scale. |
| **Chord** | Shape, Voicing, Inversion, **+ Bass**, **Strum**. |
| **Arp** | Mode, **Rate**, **Gate**, **Swing**, **Octaves**, **Latch**, and whether it is synced to the project or free-running. |
| **Feel** | Velocity range (a pill with two round handles over a soft-to-hard wedge), **Chance**, **Wander**, **Timing**, **Vel ±**, and the **Out channel**. |
| **Pattern** | Rhythm, Velocity and Pitch lanes with **Roll** buttons, **Roll all**, the length in steps, and the playhead. A note is a raised lavender block, a rest a dark dent, a tie a slim bar joining the step before; velocity and pitch are rounded bars (pitch in teal, above or below the centre line). Every other group of four steps is faintly shaded, the playing step glows as a soft column, and steps past the pattern length are dimmed. |
| **Hint line** | What the control under the mouse does; on the right, how many notes are sounding. |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Setting up with a keyboard or MIDI items, the key and scales, scale chords and voicings, the arp and its sync, drawing and rolling patterns, Feel, recording the result, and sound-design recipes |
| **[Controls, Shortcuts & FAQ](docs/REFERENCE.md)** | Mouse and keyboard cheat sheet, all 26 parameters with ranges and defaults, scales and chord shapes, timing details, troubleshooting |
| **[Developer Notes](dev/README.md)** | Architecture, the note pipeline and output queue, arp clock, memory map, UI test and GIF tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
