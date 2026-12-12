# MIDI Maker

**Write a bar note by note in Steps, or hold one key in Generator to hear a melody grow around it. Choose a scale for each editor and inspect the decisions behind every note.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 2.4 pilot](https://img.shields.io/badge/version-2.4%20pilot-8d8cf7?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/demo-hero.gif" alt="On the Play page: holding one note, picking the Chordal mood, sweeping Notes from one note to the whole chord, then the Sparse and Glitchy moods, a new idea, Repeat every 2 bars, locking Density and rolling the other knobs, Swing and the Dreamy mood, while the note trail scrolls" width="100%">
</p>

**JS: MIDI Maker** is a MIDI generator. It sits on an instrument track, before the synth or sampler. Hold a single key (or a chord) and it keeps writing: it picks notes from the scale around that key, walks through them in a shape you choose, decides how long each one is from note values you weight, stacks harmonies, moves to other chords of the key, varies velocity and length, throws in stutters, and sends CCs to your synth so the sound moves too. The generator uses your settings and seed. Let it wander, **Repeat** a bar you like, or open **Steps** to write each note yourself.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Controls, Parameters & FAQ](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

The GIFs and [Tutorial](docs/TUTORIAL.md) show the earlier Generator layout. The pilot puts a full-width piano roll above both editors. **Play** is now **Moods**, the pages under **More** are always visible, and the old rhythm sequencer called **Steps** is **Generator → Grid**.

## Try the one-bar pilot

### Install the pilot alongside v2.3

1. In REAPER, choose **Options → Show REAPER resource path in explorer/finder** and open **Effects**.
2. Copy the standalone **MIDI-Maker-Pilot.jsfx** into that folder. It contains both Maker Kit libraries. [Build it from source](dev/README.md#standalone-pilot) if you have the repository.
3. Open the **Add FX** window and press **F5** to refresh the list. Add **JS: MIDI Maker 2.4 (Pilot)** before the instrument on a track.

The pilot has its own filename. Existing projects keep using their installed **JS: MIDI Maker**. Keep the pilot file installed for projects saved with it.

In **Generator**, switch between **Note** and **Chord** beside **Scale**. Play one note or hold a chord on a MIDI keyboard. The roll replaces the example with the notes sent to your instrument. Click a note to see which controls shaped it. The matching symbols above the roll and on the tabs mark melody, harmony and bursts.

### Write a bar

In the pilot build, choose **Steps** in the header. Four C4 notes sit on steps 1, 5, 9 and 13. Playback starts stopped. Put an instrument after MIDI Maker and hold **Hold C4** to hear the bar. For playback with REAPER's transport, add a sustained C4 to a MIDI item on that track.

1. Select **5** and play **E4** on the keyboard. The next bar goes C4, E4, C4, C4.
2. Select **13**, then choose **Rest** or tap 13 again. **Undo** brings back just the fourth note.
3. Choose **Transpose** and tap D4 to raise the whole bar by two semitones. C4 resets the shift. Switch back to **Write** to edit individual notes.
4. With transpose reset, open **Scale**, choose **C** and **Minor**, then **Done**. Hold C4 to hear the result. Step 5 still stores E4. You hear D#4 because E4 sits halfway between D#4 and F4 and the lower note wins. Choose **As written** to hear E4 again.

The selected step is purple and a teal line follows playback. An amber dot marks a held input key. Teal keys show the notes going to the instrument. **Panic** clears held notes and stops MIDI output. REAPER controls the project transport.

**Generator** returns to the previous page. Its **Grid** sets rhythm and shifts generated pitches in scale degrees. Both patterns and their keys are saved separately. New REAPER instances and v2.3 projects open in Generator. Parameters 1–68 keep their original numbers. The pilot adds **Editor** (69), **Step root** (70) and **Step scale** (71). Keep a copy of the original project for older builds, which cannot read the new bar.

To try a different mood, choose **Generator → Moods**. Moods change untouched settings and keep your manual changes. For example, set **Density** to 33% and switch from **Sparse** to **Dreamy**. Density stays at 33%. **Undo** returns to the previous mood. Undoing the Density edit itself returns that control to the mood.

### Read the piano roll

The roll shows one bar from left to right. Higher blocks mean higher pitches, wider blocks mean longer gates and taller bars in the **Vel** lane mean stronger hits. In **Steps**, the idle **Pattern** shows the bar at C4. Click a block to select its step. In **Generator**, the switch beside Scale selects **Note** (one block) or **Chord** (three stacked blocks). Note uses the scale around the key you hold. Chord uses the pitches you hold together. The idle **Example** illustrates a single key or a sample chord. Move Density to see gaps in the weighted rhythm. Play to see the actual **Live** notes and timing.

Look for the same symbols above the roll and on the tabs. Rising steps mark the melody, stacked blue blocks mark harmony and a row of short orange hits marks a burst. Underlines show active sections. Pin a note to see which rhythm source, chord and burst settings contributed. The corner icon expands the roll. Curved arrows undo and redo edits. A closed padlock keeps a knob in place when you roll new values.

To check the E4 edit above, choose C minor in **Steps**, play the bar and click the D#4 block in **Live** or **Last bar**. The roll pins that note in amber. If the bar is playing, the music continues. The line above the roll shows how step 5 went from E4 through C minor to D#4. **Resume** follows playback again.

- **I** pins the latest note or releases the pin. While pinned, Left selects an older note, Right selects a newer one, **R** refreshes the notes and **Esc** returns to playback.
- **V** expands or restores the roll. The keyboard stays available. Choosing a Generator tab also brings the controls back.
- **X** switches editors. **K** opens Scale. Use Left and Right for presets and `[` and `]` for the root. **Esc** closes Scale.

On the web, open **Parameters and browser controls** for keyboard and screen reader access to the editor, Generator pages, scales and pinned notes.

## What you can shape

- **Eight visible Generator tabs** — Choose **Moods** with **0**, or jump straight to **Notes**, **Harmony**, **Rhythm**, **Grid**, **Dynamics**, **Glitch** or **CC Out** with **1–7**. The filled tab shows your page. Small bars beneath tabs mark the controls shaping playback. In portrait, the same tabs wrap into two rows above the controls and a one-octave keyboard.
- **Ten moods** — Melody, Sparse, Rolling, Chordal, Dreamy, Groove, Glitchy, Sparkle, Gated and Ratchet adapt to your edits. Lock any of the five knobs to keep its setting when you roll the others.
- **One note is enough** — In **One note** mode the note you hold becomes the home of a melody drawn from the scale around it, over 1 to 4 octaves (up, down or around the note). In **Your chord** mode the chord you hold becomes the notes in play, repeated over the range, for an arpeggio that never plays the same way twice.
- **Melody shapes** — Eight shapes (**Line**, **Leap**, **Fork**, **Waterfall**, **Pedal low**, **Pedal high**, **Spiral**, **Random**) and four directions (**Up**, **Down**, **Bounce**, **Flip**). **Home** brings the line back to the note you hold, **Stray** leaves the shape for a random note, **Jump** throws in octave leaps.
- **Harmony from the key** — Stack 1 to 5 voices in **3rds**, **4ths**, **5ths**, **2nds**, **6ths**, **octaves** or a **mix**. **Notes** is one control from a single note to the whole chord (every note of the chord you hold, or all the voices): automate it or modulate it with an LFO to open and close the chord; **Spread** opens voicings, **Flux** re-voices them now and then, **Scatter** loosens their timing. **Chord changes** move the whole line to I, IV, V, vi, ii or iii every half bar to 4 bars, at the chance you set.
- **A rhythm generator** — Weight **1/4**, **1/8**, **1/16** and **1/32** notes and **Triplets**; MIDI Maker picks every note value so it always lands on the grid. **Density** leaves rests, **Shuffle** swings, **Humanize** loosens.
- **Or a step grid** — 16 steps at 1/4 to 1/32 (straight or triplet), each with **Chance**, **Velocity**, **Pitch** in scale steps and **Repeat** (ratchets of 2 to 4), ties, and a **Fill** slider that rewrites the rhythm in one move, strong beats first.
- **Endless or repeating** — **Repeat** off, it never plays the same bar twice. Set it to 1, 2, 4 or 8 bars and the same random line loops exactly, even after you seek. **New idea** rolls another seed.
- **Movement** — Velocity and note length each have a level, a random amount and a tempo-synced **LFO** (sine, triangle, ramps, square, random) from 1/8 note to 8 bars.
- **Glitch** — Notes turn into fast bursts: **Stutter**, **Fade**, **Octaves**, **Reverse**, **Spray** or a **Mix**, at 1/32, 1/64 or triplet sizes, on the grid or loose.
- **CC Out** — Four slots send velocity, length, pitch, randomness, either LFO, a bar ramp, chord changes or glitches to any CC, pitch bend or aftertouch, scaled into the range you drag.
- **A key for each editor** — Both editors offer 40 presets, from Major to Hirajoshi. Generator can follow the held note, keep a fixed root or use a custom scale. Steps leaves pitches **As written** by default. Choose a preset to hear the nearest in-scale pitch after transposition.
- **See it play** — The roll highlights sounding notes in teal. The keyboard shows held input and output, and the wide Notes page lights up the notes in play.
- **Safe to explore** — Undo/redo for every control and step edit, **A/B**, **moods** that keep your key, **Panic**. It only makes live MIDI: nothing renders or writes files for you.

### What a JSFX can't do

MIDI Maker matches a full-featured generator plugin feature for feature where a REAPER JSFX can. A few things belong to REAPER rather than to a JSFX:

- **Hosting your synth inside the plugin**: a JSFX can't load other plugins. Put your instrument after MIDI Maker in the FX chain instead; it works the same.
- **Dragging MIDI out of the window**: a JSFX can't start a drag-and-drop. Record the result instead (see [Recording the result](docs/TUTORIAL.md#9-recording-the-result)): REAPER's *Record: output (MIDI)* captures exactly what MIDI Maker plays.
- **Bundled synth presets or a sampler**: MIDI Maker makes MIDI only. For a sampler, see **Variation Maker** in this repository.

---

## Quick Start

### 1. Install via ReaPack
These instructions install the published package. The new editors and controls described above require the pilot build.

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
3. Pick a **mood** on **Generator → Moods** to hear what it can do, then shape it with the knobs below it.

### 3. Moods and the main knobs
**Notes** opens a single line into chords and back. Raising it turns Harmony on. **Density** thins the line, **Range** widens it, and **Swing** and **Length** set the feel. **Loop bars** repeats the phrase. **New idea** writes another one with the same settings. **Roll knobs** (**Roll** in portrait) changes the unlocked knobs. Select a padlock to keep that setting through rolls and moods.

### 4. Notes: what it picks
Choose **Note** or **Chord** beside **Scale**. On the **Notes** page choose the **Octaves**, a **Shape** and a **Direction**. Raise **Home** for a line that keeps returning to your note, **Stray** for surprises, **Jump** for octave leaps.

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
Choose **Generator → Grid** and set the rhythm source to **Grid**. In the wide layout, drag **Fill** to add and remove steps, strong beats first. **Roll grid** gives new chances, accents, pitches and repeats. In portrait, tap a cell and edit its **Shift**, **Chance**, **Vel** and **Hits** below the grid.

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
Open **Scale** in Generator. **Fixed root** keeps the key you choose. **Follow input** makes the note you hold the root. In either layout, tap the note chips at the bottom of **Scale** to build a **Custom** scale. The root stays selected.

<p align="center">
  <img src="docs/media/demo-key.gif" alt="Fixed C major, then Follow playing D and G scales, back to Fixed in A minor, then adding a note to make a custom scale" width="100%">
</p>

Nothing is ever rendered for you: play, try ideas and audition live, then record the MIDI or render the instrument when you like what you hear.

---

## Interface at a Glance

| Section | Role |
| --- | --- |
| **Header** | **Steps** and **Generator** stay in the same positions. Switch between them without losing your edits. Both have **Undo**, **Redo** and **Panic**. **A/B** is available on wide screens. |
| **Scale** | Choose a root and a preset for the open editor. Generator also lets you edit the notes in a custom scale here. |
| **Piano roll** | Read the pitches, beat positions and velocities. Click a played note to pin its bar. **Resume** follows the latest output. |
| **Expand roll** | Give the roll more space while keeping the keyboard. Choose **Restore** to return to editing. In a wide REAPER window, extra height goes to the roll. |
| **Keyboard** | In wide Generator, play across five octaves and use the wheel to shift the view. In Steps and portrait Generator, use **–** and **+** to move the single octave. |
| **Generator tabs** | An underline marks Notes, the active rhythm source, enabled Harmony, movement from a Dynamics LFO, a nonzero Glitch chance and assigned CC sources. |
| **Moods** | Ten presets and five lockable knobs. The wide view also shows **Plays from**, **Repeat** and the current seed. |
| **Hint line** | Hover over a wide control to learn what it does. Portrait detail pages show a short explanation above the controls. |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | Setting up, each page in depth, repeating and seeds, recording the result, and sound-design recipes |
| **[Controls, Parameters & FAQ](docs/REFERENCE.md)** | Mouse and keyboard cheat sheet, all 71 parameters with ranges and defaults, scales, shapes, how a note is made, timing details, troubleshooting |
| **[Developer Notes](dev/README.md)** | Architecture, the generator and its seeded random stream, the output queue, memory map, UI test and GIF tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
