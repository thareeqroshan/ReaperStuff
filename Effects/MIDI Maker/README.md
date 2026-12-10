# MIDI Maker

**Hold one note and MIDI Maker plays an endless, ever-changing line from it: in key, in time with the project, with chords, grooves, glitches and CC movement you shape on seven small pages.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 2.1](https://img.shields.io/badge/version-2.1-8d8cf7?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/demo-hero.gif" alt="Holding one note, switching the shape to Waterfall and Random, a new idea, turning on Harmony and sweeping Notes from one note to the whole chord, then Glitch, while the note trail scrolls" width="100%">
</p>

**JS: MIDI Maker** is a MIDI generator. It sits on an instrument track, before the synth or sampler. Hold a single key (or a chord) and it keeps writing: it picks notes from the scale around that key, walks through them in a shape you choose, decides how long each one is from note values you weight, stacks harmonies, moves to other chords of the key, varies velocity and length, throws in stutters, and sends CCs to your synth so the sound moves too. Nothing is AI and nothing is a loop of fixed patterns: every choice comes from your settings and a seed, so you can let it wander forever or make it **repeat** a bar you like.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Parameters & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Why MIDI Maker?

- **One note is enough** — In **One note** mode the note you hold becomes the home of a melody drawn from the scale around it, over 1 to 4 octaves (up, down or around the note). In **Your chord** mode the chord you hold becomes the notes in play, repeated over the range, for an arpeggio that never plays the same way twice.
- **Shapes, not just up and down** — Eight shapes (**Line**, **Leap**, **Fork**, **Waterfall**, **Pedal low**, **Pedal high**, **Spiral**, **Random**) and four directions (**Up**, **Down**, **Bounce**, **Flip**). **Home** brings the line back to the note you hold, **Stray** leaves the shape for a random note, **Jump** throws in octave leaps.
- **Harmony from the key** — Stack 1 to 5 voices in **3rds**, **4ths**, **5ths**, **2nds**, **6ths**, **octaves** or a **mix**. **Notes** is one control from a single note to the whole chord (every note of the chord you hold, or all the voices): automate it or modulate it with an LFO to open and close the chord; **Spread** opens voicings, **Flux** re-voices them now and then, **Scatter** loosens their timing. **Chord changes** move the whole line to I, IV, V, vi, ii or iii every half bar to 4 bars, at the chance you set.
- **A rhythm generator** — Weight **1/4**, **1/8**, **1/16** and **1/32** notes and **Triplets**; MIDI Maker picks every note value so it always lands on the grid. **Density** leaves rests, **Shuffle** swings, **Humanize** loosens.
- **Or a step grid** — 16 steps at 1/4 to 1/32 (straight or triplet), each with **Chance**, **Velocity**, **Pitch** in scale steps and **Repeat** (ratchets of 2 to 4), ties, and a **Fill** slider that rewrites the rhythm in one move, strong beats first.
- **Endless or repeating** — **Repeat** off, it never plays the same bar twice. Set it to 1, 2, 4 or 8 bars and the same random line loops exactly, even after you seek. **New idea** rolls another seed.
- **Movement** — Velocity and note length each have a level, a random amount and a tempo-synced **LFO** (sine, triangle, ramps, square, random) from 1/8 note to 8 bars.
- **Glitch** — Notes turn into fast bursts: **Stutter**, **Fade**, **Octaves**, **Reverse**, **Spray** or a **Mix**, at 1/32, 1/64 or triplet sizes, on the grid or loose.
- **CC Out** — Four slots send velocity, length, pitch, randomness, either LFO, a bar ramp, chord changes or glitches to any CC, pitch bend or aftertouch, scaled into the range you drag.
- **41 scales and a key that follows** — From Major to Hirajoshi to a **Custom** scale you click together. **Fixed** keeps one key and moves the notes you hold into it, so nothing can be out of key; **Follow** makes the note you hold the root.
- **See it play** — A note trail shows the last two bars (single notes, chords and glitches in their own colours, rows of the key shaded); a live keyboard shows what you hold and what comes out; the Notes page lights the notes in play as they sound.
- **Safe to explore** — Undo/redo for every control and step edit, **A/B**, **Recipes** that keep your key, **Panic**. It only makes live MIDI: nothing renders or writes files for you.

### What a JSFX can't do

MIDI Maker matches a full-featured generator plugin feature for feature where a REAPER JSFX can. A few things belong to REAPER rather than to a JSFX:

- **Hosting your synth inside the plugin**: a JSFX can't load other plugins. Put your instrument after MIDI Maker in the FX chain instead; it works the same.
- **Dragging MIDI out of the window**: a JSFX can't start a drag-and-drop. Record the result instead (see [Recording the result](docs/TUTORIAL.md#9-recording-the-result)): REAPER's *Record: output (MIDI)* captures exactly what MIDI Maker plays.
- **Bundled synth presets or a sampler**: MIDI Maker makes MIDI only. For a sampler, see **Variation Maker** in this repository.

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
- Version 2.0 is a new plugin under the same name: a project saved with 1.x opens with 2.0's defaults.

</details>

### 2. Put it before your instrument and hold a note
1. On an instrument track, add **JS: MIDI Maker** **above** the synth or sampler in the FX chain.
2. Record-arm the track with monitoring on and hold a key, or put a long note in a MIDI item and press play, or click a key in MIDI Maker's window (turn on **Latch** on the Notes page so it keeps going after you let go).
3. Pick a **Recipe** in the header to hear what it can do, then change anything.

### 3. Notes: what it picks
On the **Notes** page choose where the notes come from, the **Range**, a **Shape** and a **Direction**. Raise **Home** for a line that keeps returning to your note, **Stray** for surprises, **Jump** for octave leaps.

<p align="center">
  <img src="docs/media/demo-notes.gif" alt="Clicking through the Leap, Fork, Pedal low and Spiral shapes while a line plays, then Down and Flip, three octaves, Home and Stray" width="100%">
</p>

### 4. Harmony: chords from one note
Turn on **Harmony**, pick the **Voices** and what to **Stack in**, set **Notes** anywhere from one note to the whole chord, and turn on **Chord changes** to move through the key.

<p align="center">
  <img src="docs/media/demo-harmony.gif" alt="Turning Harmony on, two voices in 5ths and 3rds, four voices, sweeping Notes from one note to the whole chord, Spread and Flux, then Chord changes every bar" width="100%">
</p>

### 5. Rhythm: how long each note is
Drag the **note value** bars on the **Rhythm** page, lower **Density** for rests, raise **Shuffle** for swing. Set **Repeat** to loop the line you have; **New idea** gives another.

<p align="center">
  <img src="docs/media/demo-rhythm.gif" alt="Raising the 1/8, 1/32 and triplet weights, lowering Density, adding Shuffle, then Repeat 1 bar and New idea" width="100%">
</p>

### 6. Steps: a grid when you want control
On the **Steps** page, turn on **Steps** and drag **Fill**: steps appear and disappear, strong beats first. **Roll** gives new chances, accents, pitches and repeats; paint any lane by hand.

<p align="center">
  <img src="docs/media/demo-steps.gif" alt="Turning Steps on, dragging Fill down and up, Roll, painting velocity, pitch and a ratchet" width="100%">
</p>

### 7. Dynamics, Glitch and CC Out
Give velocity and length an **LFO**, let notes **Glitch** into bursts, and send the movement to your synth as **CC**.

<p align="center">
  <img src="docs/media/demo-dynamics.gif" alt="Raising the velocity LFO depth, trying ramp, random and 1/4 rate, then a triangle LFO on length" width="100%">
</p>

<p align="center">
  <img src="docs/media/demo-glitch.gif" alt="Raising Glitch and trying the Stutter, Fade, Octaves, Reverse and Spray styles, then loose bursts" width="100%">
</p>

<p align="center">
  <img src="docs/media/demo-cc.gif" alt="Sending the velocity LFO to CC 74 in slot 1 with a raised From, and velocity in slot 2" width="100%">
</p>

### 8. The key
**Fixed** keeps one key; **Follow** makes the note you hold the root. Click a note chip to add or remove it from the scale (a **Custom** scale).

<p align="center">
  <img src="docs/media/demo-key.gif" alt="Fixed C major, then Follow playing D and G scales, back to Fixed in A minor, then adding a note to make a custom scale" width="100%">
</p>

Nothing is ever rendered for you: play, try ideas and audition live, then record the MIDI or render the instrument when you like what you hear.

---

## Interface at a Glance

| Section | Role |
| --- | --- |
| **Header** | The device name, the key (`C Major`) and where the notes and rhythm come from (`from one note · generator · repeating`), **Recipes**, **New idea** (a new seed), **Undo** / **Redo**, **A/B**, **Panic**. |
| **Playing** | The note trail: the last two bars of what came out, scrolling left. Bright blocks are single notes, light blocks chords, amber blocks glitches; rows in the key are shaded, the root rows tinted. Top right: the recent chord changes (`I › IV › vi`) and how many notes are in play. With nothing held it says what to do. |
| **Key** | **Follow** / **Fixed**, the 12 roots, the scale menu (41 scales), and 12 note chips that show the scale from its root: click one to add or remove it (a Custom scale). |
| **Keyboard** | Five octaves: grey keys are outside the key, a tab and name mark each root, amber dots are notes you hold, lit keys are notes coming out. Click to play into MIDI Maker; wheel to change octave. |
| **Tabs** | **Notes**, **Harmony**, **Rhythm**, **Steps**, **Dynamics**, **Glitch**, **CC Out**. A tab's dot is lit when that page is changing the sound (Harmony on, Glitch above 0, a CC slot in use...). Keys **1** to **7** switch pages. |
| **Hint line** | What the control under the mouse does; on the right, how many notes are sounding. |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Setting up, each page in depth, repeating and seeds, recording the result, and sound-design recipes |
| **[Controls, Parameters & FAQ](docs/REFERENCE.md)** | Mouse and keyboard cheat sheet, all 68 parameters with ranges and defaults, scales, shapes, how a note is made, timing details, troubleshooting |
| **[Developer Notes](dev/README.md)** | Architecture, the generator and its seeded random stream, the output queue, memory map, UI test and GIF tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
