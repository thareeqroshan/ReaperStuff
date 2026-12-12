# MIDI Maker

**Hold one note and MIDI Maker plays an endless, ever-changing line from it: in key, in time with the project, with chords, grooves, glitches and CC movement you shape on seven small pages.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 2.4 pilot](https://img.shields.io/badge/version-2.4%20pilot-8d8cf7?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/demo-hero.gif" alt="On the Play page: holding one note, picking the Chordal mood, sweeping Notes from one note to the whole chord, then the Sparse and Glitchy moods, a new idea, Repeat every 2 bars, locking Density and rolling the other knobs, Swing and the Dreamy mood, while the note trail scrolls" width="100%">
</p>

**JS: MIDI Maker** is a MIDI generator. It sits on an instrument track, before the synth or sampler. Hold a single key (or a chord) and it keeps writing: it picks notes from the scale around that key, walks through them in a shape you choose, decides how long each one is from note values you weight, stacks harmonies, moves to other chords of the key, varies velocity and length, throws in stutters, and sends CCs to your synth so the sound moves too. The generator uses your settings and seed. Let it wander, **Repeat** a bar you like, or open **Steps** to write each note yourself.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Parameters & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## Try the one-bar pilot

In the pilot build, choose **Steps** in the header. Four C4 notes sit on steps 1, 5, 9 and 13. Playback starts stopped. Put an instrument after MIDI Maker and hold **Hold C4** to hear the bar. For playback with REAPER's transport, add a sustained C4 to a MIDI item on that track.

1. Select **5** and play **E4** on the keyboard. The next bar goes C4, E4, C4, C4.
2. Select **13**, then choose **Rest** or tap 13 again. **Undo** brings back just the fourth note.
3. Choose **Transpose** and tap D4 to raise the whole bar by two semitones. C4 resets the shift. Switch back to **Write** to edit individual notes.

The selected step is purple and a teal line follows playback. An amber dot marks a held input key. Teal keys show the notes going to the instrument. **Panic** clears held notes and stops MIDI output. REAPER controls the project transport.

**Generator** returns to the original instrument, including its **More → Grid** rhythm grid. The two patterns are saved separately. New installations and projects from v2.3 still open in the original editor by default. This pilot adds parameter 69 and leaves the first 68 in place. Keep an original project copy for use with older builds, which cannot read the new bar.

To try a different mood, choose **Generator**. Moods change untouched settings and keep your manual changes. For example, set **Density** to 33% and switch from **Sparse** to **Dreamy**. Density stays at 33%. **Undo** returns to the previous mood. Undoing the Density edit itself returns that control to the mood.

On a phone, **Generator → Play** shows all ten moods and the five main knobs above the keyboard. **More** gives access to root, scale, harmony, shape, rhythm source, voices, velocity, glitch, stray, seed and output channel. The wide layout exposes the full set of detail pages.

## Why MIDI Maker?

- **One page to play** — The window opens on **Play**: ten **moods** (Melody, Sparse, Rolling, Chordal, Dreamy, Groove, Glitchy, Sparkle, Gated, Ratchet) that adapt to your edits, plus the controls you play: **Plays from**, **Repeat**, **Notes**, **Density**, **Range**, **Swing**, **Length** and a big **New idea**. **Lock** any of the five knobs and moods and **Roll knobs** leave it alone, so you can keep the density you like while you try everything else. Every detail is still there, one click away under **More**.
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
- **Safe to explore** — Undo/redo for every control and step edit, **A/B**, **moods** that keep your key, **Panic**. It only makes live MIDI: nothing renders or writes files for you.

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
3. Pick a **mood** on the **Play** page to hear what it can do, then shape it with the knobs below it. **More** opens every detail page.

### 3. Play: moods and the main knobs
The **Play** page is all most parts need. Pick a **mood**, then shape the settings. Switching moods keeps your edits. **Notes** opens a single line into chords and back (it turns Harmony on for you), **Density** thins it out, **Range** widens it, **Swing** and **Length** set the feel. **Repeat** makes it loop like a written part, and **New idea** writes another one with the same settings. **Roll knobs** throws new values at the five knobs; click **Lock** under a knob to keep it through rolls and moods.

The hero GIF at the top shows it. The sections below are the pages under **More**, for when you want to go deeper.

### 4. Notes: what it picks
On the **Notes** page choose where the notes come from, the **Range**, a **Shape** and a **Direction**. Raise **Home** for a line that keeps returning to your note, **Stray** for surprises, **Jump** for octave leaps.

<p align="center">
  <img src="docs/media/demo-notes.gif" alt="Clicking through the Leap, Fork, Pedal low and Spiral shapes while a line plays, then Down and Flip, three octaves, Home and Stray" width="100%">
</p>

### 5. Harmony: chords from one note
Turn on **Harmony**, pick the **Voices** and what to **Stack in**, set **Notes** anywhere from one note to the whole chord, and turn on **Chord changes** to move through the key.

<p align="center">
  <img src="docs/media/demo-harmony.gif" alt="Turning Harmony on, two voices in 5ths and 3rds, four voices, sweeping Notes from one note to the whole chord, Spread and Flux, then Chord changes every bar" width="100%">
</p>

### 6. Rhythm: how long each note is
Drag the **note value** bars on the **Rhythm** page, lower **Density** for rests, raise **Shuffle** for swing. Set **Repeat** to loop the line you have; **New idea** gives another.

<p align="center">
  <img src="docs/media/demo-rhythm.gif" alt="Raising the 1/8, 1/32 and triplet weights, lowering Density, adding Shuffle, then Repeat 1 bar and New idea" width="100%">
</p>

### 7. Shape the generator rhythm
On **Generator → More → Grid**, turn on **Grid** and drag **Fill**. Steps appear and disappear, strong beats first. **Roll** gives new chances, accents, pitches and repeats; paint any lane by hand.

<p align="center">
  <img src="docs/media/demo-steps.gif" alt="Turning Steps on, dragging Fill down and up, Roll, painting velocity, pitch and a ratchet" width="100%">
</p>

### 8. Dynamics, Glitch and CC Out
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

### 9. The key
**Fixed** keeps one key; **Follow** makes the note you hold the root. Click a note chip to add or remove it from the scale (a **Custom** scale).

<p align="center">
  <img src="docs/media/demo-key.gif" alt="Fixed C major, then Follow playing D and G scales, back to Fixed in A minor, then adding a note to make a custom scale" width="100%">
</p>

Nothing is ever rendered for you: play, try ideas and audition live, then record the MIDI or render the instrument when you like what you hear.

---

## Interface at a Glance

| Section | Role |
| --- | --- |
| **Header** | **Steps** and **Generator** stay in the same positions. Switch between them without losing your edits. Both have **Undo**, **Redo** and **Panic**. **A/B** is available on wide screens. |
| **Playing** | The note trail: the last two bars of what came out, scrolling left. Bright blocks are single notes, light blocks chords, amber blocks glitches; rows in the key are shaded, the root rows tinted. Top right: the recent chord changes (`I › IV › vi`) and how many notes are in play. With nothing held it says what to do. |
| **Key** | **Follow** / **Fixed**, the 12 roots, the scale menu (41 scales), and 12 note chips that show the scale from its root: click one to add or remove it (a Custom scale). |
| **Keyboard** | Five octaves: grey keys are outside the key, a tab and name mark each root, amber dots are notes you hold, lit keys are notes coming out. Click to play into MIDI Maker; wheel to change octave. |
| **Play / More** | **Play** is the main page (key **0**). **More** opens the detail pages: **Notes**, **Harmony**, **Rhythm**, **Grid**, **Dynamics**, **Glitch**, **CC Out** (keys **1** to **7**); it comes back to the last one you used. A tab's dot is lit when that page is changing the sound; on Play, the line next to More names those pages (`Also shaping under More: Harmony, Glitch`). |
| **Play page** | **Mood** (ten buttons, each with a small picture of how it plays; the one you picked stays lit and turns to an outline once you've shaped it, and the line above says what it does), **Plays from** (One note / Your chord), **Repeat** (Endless, 1, 2, 4, 8 bars), knobs **Notes**, **Density**, **Range**, **Swing**, **Length**, each with a **Lock**, then **New idea** (with the current seed) and **Roll knobs**. |
| **Hint line** | What the control under the mouse does; on the right, how many notes are sounding. |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Setting up, each page in depth, repeating and seeds, recording the result, and sound-design recipes |
| **[Controls, Parameters & FAQ](docs/REFERENCE.md)** | Mouse and keyboard cheat sheet, all 69 parameters with ranges and defaults, scales, shapes, how a note is made, timing details, troubleshooting |
| **[Developer Notes](dev/README.md)** | Architecture, the generator and its seeded random stream, the output queue, memory map, UI test and GIF tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
