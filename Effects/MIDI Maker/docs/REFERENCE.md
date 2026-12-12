# MIDI Maker — Controls, Parameters & FAQ

> [← Back to README](../README.md) · **[Tutorial & Recipes](TUTORIAL.md)** · **[Developer Notes](../dev/README.md)**

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Steps** | Click in the generator header | Open the direct editor. **Generator** returns to the previous generator page |
| Direct grid | Select a step, then tap a key or type C–B | Write that pitch to the selected step. Left / Right moves the selection |
| Direct grid | Tap an empty step | Add a note with the stored pitch |
| Direct grid | Tap the selected step again, press Space or Delete, or right-click | Toggle note / rest |
| Selected step | **Note**, **Tie** or **Rest** | Play, extend the preceding note or stay silent |
| **Velocity**, **Chance**, **Gate** | Click / drag, Shift-drag, double-click, Alt-click | Set, fine-tune, reset or type a value |
| **Transpose** | Play an on-screen key | Shift the whole pattern by the distance from C4. **Write** returns to note entry |
| **Hold C4** | Hold while stopped | Hear the bar through a downstream instrument. Release to stop, or use **Panic** if latched |
| Generator keyboard | Click / hold | Play that note into MIDI Maker (lower on the key = louder) |
| | Drag across keys | Move the held note |
| | Wheel | Shift the view an octave (it also follows the notes you play) |
| **Play** / **More** | Click, or key **0** for Play | Play: the main page. More: the detail pages, back to the last one you used |
| Page tabs (under More) | Click, or keys **1** to **7** | Switch page (Notes, Harmony, Rhythm, Grid, Dynamics, Glitch, CC Out); keys work from Play too |
| **Mood** buttons (Play) | Click | Apply the mood to untouched settings while keeping your edits |
| **Notes** knob (Play) | Drag up/down | One note → the whole chord; raising it from one note turns Harmony on |
| **Lock** (under each Play knob) | Click | Hold that knob: moods and Roll knobs leave it alone; click again to let go |
| **Roll knobs** (Play) | Click | New values for the five Play knobs, skipping held ones |
| Segmented buttons, shape and style cards | Click | Choose (acts on mouse-down). Picking a Stack or Voices turns Harmony on; picking an Every turns Chord changes on; picking a Glitch style with Glitch at 0 sets it to 25% |
| Knobs | Drag up/down | Change (Shift = fine) |
| | Wheel | Nudge |
| | Double-click | Default |
| | Alt-click | Type a value |
| Note value bars (Rhythm) | Drag up/down | Set the weight; double-click resets |
| **Seed**, **Steps**, CC number pills | Drag up/down / wheel / double-click / Alt-click | Change / nudge / default / type |
| **Fill** slider | Drag / click / wheel / double-click | Rewrite the Rhythm row / jump / nudge / 75% |
| Root buttons | Click | Set the root (and switch the key to Fixed) |
| Scale menu | Click / wheel | Pick a scale (*More scales ›* pages through all 41) / step through them |
| Note chips | Click | Add or remove that note: the scale becomes Custom |
| Rhythm lane | Click / drag | Note ↔ rest / paint |
| | Shift-click or right-click | Tie to the step before (again: back to a note) |
| Chance lane | Drag sideways | Set; double-click = 100% |
| Velocity lane | Drag | Set and paint; double-click = 100% |
| Pitch lane | Drag | Set and paint in scale steps (±7); double-click = 0 |
| Repeat lane | Click / drag up-down | Cycle 1 → 4 / set; double-click = 1 |
| CC range bar | Drag an end | Set From (teal) or To (bright); double-click = 0 to 127 |
| **Roll** | Click | New step order, velocities, chances, pitches and repeats |
| **New idea** (Play, Rhythm) | Click | A new random seed |
| **A/B** | Click / right-click | Switch setup / copy this setup to the other slot |
| **Panic** | Click | All notes off; forget held and latched notes |
| Anywhere | Ctrl+Z / Ctrl+Shift+Z (or Ctrl+Y) | Undo / redo |
| | Esc | Close a menu |
| **Window edge** | Drag to resize | Zoom the whole interface; everything is redrawn sharp |

---

## Detailed Reference

### Parameters

The **Play** page includes Plays From (4), Range (7), Notes (16), Density (29), Swing (30), Repeat (32), Seed (33) and Length (40). Moods keep manual edits, including changes made through host automation or the parameters panel. Notes, Harmony On and Voices stay together when you adjust Notes. The key, Latch, seed and output channel always stay in place. A manually edited generator grid also survives Gated and Ratchet.

**Undo** restores both values and the choice of which controls a mood can change. When you reopen a project, values that differ from their factory defaults are treated as edits. **Lock** also protects a knob during **Roll knobs** and is saved with the project.

Parameter 23 still uses the original automation labels **Generator** and **Steps**. Those correspond to **Weighted** and **Grid rhythm** within Generator. Use the top **Steps** tab to enter exact pitches.

All 69 parameters are automatable and part of undo, A/B and REAPER presets (the step grid and the custom scale are saved with the project, presets and A/B too). Param index = slider − 1.

| # | Parameter | Range | Default | Page |
| --- | --- | --- | --- | --- |
| 1 | Root | C … B | C | Key |
| 2 | Scale | 41 scales (see below) | Major | Key |
| 3 | Key Mode | Follow note, Fixed | Fixed | Key |
| 4 | Plays From | One note, Chord | One note | Notes |
| 5 | Shape | Line, Leap, Fork, Waterfall, Pedal Low, Pedal High, Spiral, Random | Line | Notes |
| 6 | Direction | Up, Down, Bounce, Flip | Bounce | Notes |
| 7 | Range | 1 – 4 octaves | 2 | Notes |
| 8 | Octave Direction | Up, Down, Around | Up | Notes |
| 9 | Home | 0 – 100 % | 20 | Notes |
| 10 | Stray | 0 – 100 % | 15 | Notes |
| 11 | Jump | 0 – 100 % | 0 | Notes |
| 12 | Latch | Off, On | Off | Notes |
| 13 | Harmony On | Off, On | Off | Harmony |
| 14 | Stack | 3rds, 4ths, 5ths, 2nds, 6ths, Octaves, Mixed | 3rds | Harmony |
| 15 | Voices (One note: size of the whole chord) | 1 – 5 | 3 | Harmony |
| 16 | Notes | 0 – 100 % (1 note → the whole chord) | 100 | Harmony |
| 17 | Spread | 0 – 100 % | 0 | Harmony |
| 18 | Flux | 0 – 100 % | 0 | Harmony |
| 19 | Scatter | 0 – 120 ms | 0 | Harmony |
| 20 | Chord Changes | Off, On | Off | Harmony |
| 21 | Change Every | ½ bar, 1 bar, 2 bars, 4 bars | 1 bar | Harmony |
| 22 | Change Chance | 0 – 100 % | 60 | Harmony |
| 23 | Rhythm From | Generator, Steps | Generator | Rhythm / Grid |
| 24 – 27 | Weight 1/4, 1/8, 1/16, 1/32 | 0 – 100 | 10, 40, 70, 5 | Rhythm |
| 28 | Triplets | 0 – 100 % | 0 | Rhythm |
| 29 | Density | 0 – 100 % | 85 | Rhythm |
| 30 | Shuffle | 0 – 100 % | 0 | Rhythm |
| 31 | Humanize | 0 – 40 ms (0.5 steps) | 0 | Rhythm |
| 32 | Repeat | Endless, 1, 2, 4, 8 bars | Endless | Rhythm |
| 33 | Seed | 0 – 9999 | 1 | Rhythm |
| 34 | Step Rate | 1/4, 1/8, 1/16, 1/32, 1/8T, 1/16T | 1/16 | Grid |
| 35 | Steps | 1 – 16 | 16 | Grid |
| 36 | Fill | 0 – 100 % | 75 | Grid |
| 37 | Velocity | 1 – 127 | 100 | Dynamics |
| 38 | Velocity Random | 0 – 100 % (of ±64) | 20 | Dynamics |
| 39 | Velocity Follows Playing | Off, On | Off | Dynamics |
| 40 | Length | 5 – 200 % | 70 | Dynamics |
| 41 | Length Random | 0 – 100 % | 20 | Dynamics |
| 42 / 45 | Velocity / Length LFO Depth | −100 – +100 | 0 | Dynamics |
| 43 / 46 | Velocity / Length LFO Rate | 1/8, 1/4, 1/2, 1, 2, 4, 8 bars | 1 bar / 2 bars | Dynamics |
| 44 / 47 | Velocity / Length LFO Shape | Sine, Triangle, Ramp Up, Ramp Down, Square, Random | Sine | Dynamics |
| 48 | Glitch | 0 – 100 % | 0 | Glitch |
| 49 | Glitch Style | Stutter, Fade, Octaves, Reverse, Spray, Mix | Mix | Glitch |
| 50 | Glitch Size | 1/32, 1/64, 1/16T, 1/32T | 1/32 | Glitch |
| 51 | Glitch On Grid | Off, On | On | Glitch |
| 52, 56, 60, 64 | CC1–4 Source | Off, Velocity, Length, Pitch, Random, Velocity LFO, Length LFO, Bar Ramp, Chord Change, Glitch | Off | CC Out |
| 53, 57, 61, 65 | CC1–4 Number | 0 – 127, 128 = pitch bend, 129 = aftertouch | 74, 1, 71, 10 | CC Out |
| 54, 58, 62, 66 | CC1–4 From | 0 – 127 | 0 | CC Out |
| 55, 59, 63, 67 | CC1–4 To | 0 – 127 | 127 | CC Out |
| 68 | Out Channel | Same, 1 – 16 | Same | CC Out |
| 69 | Editor | Generator, Direct steps | Generator | Header |

### Direct steps

**Steps** opens 16 sixteenth notes, one bar in 4/4. The pattern always spans four quarter notes, even in a different time signature. Four notes start at velocity 80 with 75% gate, 100% chance and one strike each. Gate controls the length of each strike as a percentage of its subdivision. Following ties extend the available length before the step is split into one to four repeated strikes. Lowering chance uses the saved seed and repeats the same choices each loop.

The keyboard writes **absolute** pitches. The newest held input note moves the bar relative to C4, in addition to the on-screen transpose setting. An E4 written on step 5 sounds as F#4 with D4 held, even when the generator uses C minor. Output is limited to MIDI notes 0–127. **Latch** and **Out Channel** apply in both editors. **Generator** keeps the existing key, harmony, rhythm, movement, glitch and controller settings. Its **Grid** pitch lane continues to shift generated notes in scale degrees. Changing editors releases sounding notes.

### Scales

| # | Scale | Notes from the root (semitones) |
| --- | --- | --- |
| 0 | Major | 0 2 4 5 7 9 11 |
| 1 | Minor | 0 2 3 5 7 8 10 |
| 2 | Dorian | 0 2 3 5 7 9 10 |
| 3 | Phrygian | 0 1 3 5 7 8 10 |
| 4 | Lydian | 0 2 4 6 7 9 11 |
| 5 | Mixolydian | 0 2 4 5 7 9 10 |
| 6 | Locrian | 0 1 3 5 6 8 10 |
| 7 | Harmonic Minor | 0 2 3 5 7 8 11 |
| 8 | Melodic Minor | 0 2 3 5 7 9 11 |
| 9 | Major Pentatonic | 0 2 4 7 9 |
| 10 | Minor Pentatonic | 0 3 5 7 10 |
| 11 | Blues | 0 3 5 6 7 10 |
| 12 | Major Blues | 0 2 3 4 7 9 |
| 13 | Phrygian Dominant | 0 1 4 5 7 8 10 |
| 14 | Whole Tone | 0 2 4 6 8 10 |
| 15 | Diminished (whole-half) | 0 2 3 5 6 8 9 11 |
| 16 | Diminished (half-whole) | 0 1 3 4 6 7 9 10 |
| 17 | Hungarian Minor | 0 2 3 6 7 8 11 |
| 18 | Double Harmonic | 0 1 4 5 7 8 11 |
| 19 | Neapolitan Minor | 0 1 3 5 7 8 11 |
| 20 | Neapolitan Major | 0 1 3 5 7 9 11 |
| 21 | Lydian Dominant | 0 2 4 6 7 9 10 |
| 22 | Altered | 0 1 3 4 6 8 10 |
| 23 | Lydian Augmented | 0 2 4 6 8 9 11 |
| 24 | Harmonic Major | 0 2 4 5 7 8 11 |
| 25 | Bebop Dominant | 0 2 4 5 7 9 10 11 |
| 26 | Bebop Major | 0 2 4 5 7 8 9 11 |
| 27 | Hirajoshi | 0 2 3 7 8 |
| 28 | In Sen | 0 1 5 7 10 |
| 29 | Iwato | 0 1 5 6 10 |
| 30 | Kumoi | 0 2 3 7 9 |
| 31 | Pelog | 0 1 3 7 8 |
| 32 | Egyptian | 0 2 5 7 10 |
| 33 | Persian | 0 1 4 5 6 8 11 |
| 34 | Spanish 8-Tone | 0 1 3 4 5 6 8 10 |
| 35 | Enigmatic | 0 1 4 6 8 10 11 |
| 36 | Prometheus | 0 2 4 6 9 10 |
| 37 | Ukrainian Dorian | 0 2 3 6 7 9 10 |
| 38 | Mixolydian b6 | 0 2 4 5 7 8 10 |
| 39 | Chromatic | all 12 |
| 40 | Custom | the note chips you light (the root is always in) |

### How the notes in play are built

- **One note, Fixed**: the held note moves to the nearest note of the key (ties go down), then the chord change moves it by that many scale steps. The notes in play are the scale from there: `Range × notes per scale + 1` notes going up, down, or split around it (Around puts half the range below).
- **One note, Follow**: the same, but the held note is the root of the scale, so no snapping is needed.
- **Your chord**: the held notes (moved into the key when Fixed, then by the chord change), sorted, repeated once per octave of the range (Up: above, Down: below, Around: split), duplicates removed. With Follow, the lowest held note is the root.
- Up to 64 notes; notes outside 0 to 127 are left out. Home is the held note (One note) or the lowest held note (Your chord).

### Shapes in numbers

For step `i` over `n` notes in play (index 0 = lowest), in the Up direction:

| Shape | Index |
| --- | --- |
| Line | `i mod n` (Bounce: up and back over `2n − 2` steps) |
| Leap | `(⌊i/2⌋ + (i odd ? 2 : 0)) mod n` |
| Fork | home, home+1, home−1, home+2, home−2… (reflected at the ends) |
| Waterfall | runs of 4: `(j + 3 − (i mod 4)) mod n` with `j = ⌊i/4⌋` |
| Pedal low | even steps 0, odd steps `1 + (⌊i/2⌋ mod (n−1))` |
| Pedal high | even steps `n−1`, odd steps `⌊i/2⌋ mod (n−1)` |
| Spiral | 0, n−1, 1, n−2… |
| Random | uniform, never the same index twice in a row |

Down mirrors the index (`n − 1 − index`); Bounce mirrors every other cycle of `n` steps; Flip mirrors a cycle at random. Then Home (to home), else Stray (to a random index), then Jump (±12).

### Notes (note count)

Notes per step = `1 + Notes% × (whole − 1)`, where *whole* is Voices (One note) or the number of different notes in the chord you hold (Your chord). The whole part always plays; the fraction is the chance of one more note, drawn from the seeded stream (so Repeat still repeats). In Your chord mode the extra notes are the chord's notes above the picked note, in order, wrapping into the next octave. The control is read on every step, so automation and parameter modulation take effect on the next note; every note still has its own note-off.

### Timing details

- **Grid**: playing, the clock is REAPER's beat position, so every note value lines up with the project grid and loops/seeks realign at once. Stopped, MIDI Maker runs on its own clock, started so the first note plays the moment you press a key; it follows tempo changes.
- **Starting**: a note pressed within 0.04 beats after a 1/16 grid line (or after a step in Grid rhythm) plays right away on that line, so a chord played slightly late still starts on the beat; otherwise it waits for the next one.
- **Generator values**: a value can be picked only where it starts on its own grid. A triplet needs a start on the grid of twice its value. With Repeat on, nothing crosses the loop boundary.
- **Shuffle**: delays notes that start on an odd 16th (values up to 1/16) or an odd 8th (longer values) by `shuffle × grid / 3`. Grid rhythm applies it to odd steps at straight rates up to 1/8.
- **Repeat**: at the start of each block of `Repeat` bars the random stream restarts from the seed, along with the shape position and chord changes. Bars are counted from the project start (`ts_num × 4 / ts_denom` beats). Seeking into the middle of a block replays the block silently up to that point, so you hear what that bar plays every time.
- **Notes never hang**: every note goes through one time-sorted queue with a serial per note; a note-off only ends the note it belongs to, a retrigger ends the previous one first, and Panic, transport stop and CC 123 / 120 end everything.
- **Transport**: starting or stopping ends sounding notes and realigns the clock; on stop, notes held by an item are forgotten (latched notes stay).

---

## FAQ

**Why doesn't the line change when I change a knob?** It does, on the next note. With Repeat on, a change can also change which random numbers go where, so the loop becomes a different (repeating) loop.

**My synth ignores the CC slots.** MIDI-learn the parameter in the synth while the slot sends, or set the CC number in the slot to what the synth listens to. Make sure the synth receives on the channel MIDI Maker sends on (Out channel).

**Can I use it on a drum track?** Yes: set Home to 100% (one pitch) for rhythms on one drum, or use Your chord with several drum keys held (or in an item) and Random.

**Can I modulate the number of notes?** Yes: **Notes** (*Notes (%)*, slider 16) goes from one note to the whole chord. Link it to LFO Maker, REAPER's parameter modulation, or automation.

**What happened to Key / Chord / Arp / Feel from 1.x?** 2.0 is a rebuild as a generator. Scale snapping (Fixed key), scale chords (Harmony), the arpeggiator (Your chord + Line/Spiral + a 1/16 rhythm) and humanize/velocity range (Dynamics and Rhythm) all have a place in it. A 1.x project opens with 2.0's defaults.

**Where did the Recipes menu go?** It became the ten **moods** on the Play page. *Endless melody* is now **Melody**, *Drifting pads* and *Moving filter* became **Dreamy**, *Glitch keys* is **Glitchy**, *Lazy groove* is **Groove**, *Gated chords* is **Gated**, *Ratchet steps* is **Ratchet**; **Sparse** and **Chordal** are new. *Chord shuffle* and *Two-bar riff* are now one click from any mood (Your chord, Repeat 2): see the Tutorial, section 11.

**Does it use the GPU?** No. JSFX draws with REAPER's software renderer; the window is kept light (the UI test checks the frame time).

**It stops when I stop the transport.** Only notes held by an item are released on stop. Turn on Latch, or hold a key: MIDI Maker keeps running on its own clock while stopped.
