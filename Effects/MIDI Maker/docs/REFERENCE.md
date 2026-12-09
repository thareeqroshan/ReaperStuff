# MIDI Maker — Shortcuts, Reference & FAQ

> [← Back to README](../README.md) · **[Tutorial & Recipes](TUTORIAL.md)** · **[Developer Notes](../dev/README.md)**

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| Keyboard | Click / hold | Play that note through MIDI Maker (lower on the key = louder) |
| | Drag across keys | Glide from note to note |
| | Wheel | Shift the view an octave (it also follows the notes you play) |
| Module **On** | Click | Turn the module on or off (a module that's off is veiled but still editable) |
| Root buttons | Click | Set the root |
| Scale menu | Click / wheel | Pick a scale / step through them |
| Segmented buttons, shape and mode buttons | Click | Choose (acts on mouse-down). Picking a Chord shape or an Arp mode also turns that module on |
| Knobs (Rate, Gate, Swing, Octaves, Chance, Wander, Timing, Vel ±) | Drag up/down | Change (Shift = fine) |
| | Wheel | Nudge |
| | Double-click | Default |
| | Alt-click | Type a value |
| **Strum**, **Steps** pills | Drag up/down / wheel / double-click / Alt-click | Change / nudge / default (off, 16) / type |
| Velocity bar | Drag an end | Set the low or high end |
| | Double-click | Full range (1–127) |
| Rhythm lane | Click | Note ↔ rest; drag across steps to paint the same |
| | Shift-click or right-click | Tie the step to the one before (again: back to a note) |
| Velocity lane | Drag | Set and paint; double-click: 100% |
| Pitch lane | Drag | Set and paint in scale steps (±7); double-click or right-click: 0 |
| **Roll** (per lane) / **Roll all** | Click | New pattern for that lane / all three |
| **Recipes** | Click | Menu of starting points (your key stays) |
| **A/B** | Click / right-click | Switch setup / copy this setup to the other slot |
| **Panic** | Click | All notes off; forget held and latched notes |
| Keyboard keys | Ctrl+Z / Ctrl+Shift+Z (or Ctrl+Y) | Undo / redo |
| | Esc | Close a menu |
| **Window edge** | Drag to resize | Zoom the whole interface; everything is redrawn sharp |

---

## Detailed Reference

### Parameters
All parameters are hidden from REAPER's default slider view (MIDI Maker has its own window) but are normal, automatable REAPER parameters. Parameter index = slider − 1.

| Param | Name | Range | Default | Notes |
| --- | --- | --- | --- | --- |
| 0 | **Key On** | Off / On | On | Off: notes pass unchanged (the scale is still used by Chord, Pitch and Wander) |
| 1 | **Root** | C … B | C | |
| 2 | **Scale** | 15 scales | Major | See the table below |
| 3 | **Out-of-key Notes** | Nearest / Up / Down / Drop | Nearest | Nearest: an exact tie goes down |
| 4 | **Chord On** | Off / On | Off | |
| 5 | **Chord Type** | Triad, 7th, 9th, 6th, Sus2, Sus4, 4ths, Power | Triad | |
| 6 | **Voicing** | Close / Open / Wide | Close | Open: 2nd note +12; Wide: 2nd, 4th notes +12 |
| 7 | **Inversion** | Root / 1st / 2nd / 3rd | Root | Lowest note moved up an octave, once per inversion |
| 8 | **Add Bass** | Off / On | Off | The played note −12 |
| 9 | **Strum (ms)** | 0 – 120 | 0 | Delay between chord notes, low to high (Arp off only) |
| 10 | **Arp On** | Off / On | Off | |
| 11 | **Arp Mode** | Up, Down, Up-Down, Down-Up, Played, Random, Converge, Chord | Up | |
| 12 | **Arp Rate** | 1/1, 1/2, 1/4, 1/4T, 1/8, 1/8T, 1/16, 1/16T, 1/32 | 1/16 | Follows the project tempo |
| 13 | **Arp Gate (%)** | 5 – 200 | 60 | Of one step; > 100 overlaps |
| 14 | **Arp Swing (%)** | 0 – 100 | 0 | Odd steps late by swing × ⅓ step |
| 15 | **Arp Octaves** | 1 – 4 | 1 | |
| 16 | **Pattern Steps** | 1 – 16 | 16 | |
| 17 | **Latch** | Off / On | Off | |
| 18 | **Feel On** | Off / On | On | Off bypasses velocity range, Chance, Wander and humanize |
| 19 | **Velocity Low** | 1 – 127 | 1 | Input velocity 1 maps here |
| 20 | **Velocity High** | 1 – 127 | 127 | Input velocity 127 maps here |
| 21 | **Chance (%)** | 0 – 100 | 100 | Per note, or per arp step |
| 22 | **Wander (%)** | 0 – 100 | 0 | Chance of a ±1 (70%) or ±2 scale-step move |
| 23 | **Timing Humanize (ms)** | 0 – 40 | 0 | Random delay 0 … value |
| 24 | **Velocity Humanize** | 0 – 40 | 0 | Random ± value |
| 25 | **Out Channel** | Same, 1 – 16 | Same | Applies to notes and other channel messages |

The pattern (16 steps × Rhythm, Velocity, Pitch) is saved with the project and with presets, and is part of undo and A/B, but it is not a parameter.

### Scales

| Scale | Notes (semitones from the root) |
| --- | --- |
| Major | 0 2 4 5 7 9 11 |
| Minor | 0 2 3 5 7 8 10 |
| Dorian | 0 2 3 5 7 9 10 |
| Phrygian | 0 1 3 5 7 8 10 |
| Lydian | 0 2 4 6 7 9 11 |
| Mixolydian | 0 2 4 5 7 9 10 |
| Locrian | 0 1 3 5 6 8 10 |
| Harmonic Minor | 0 2 3 5 7 8 11 |
| Melodic Minor | 0 2 3 5 7 9 11 |
| Major Pentatonic | 0 2 4 7 9 |
| Minor Pentatonic | 0 3 5 7 10 |
| Blues | 0 3 5 6 7 10 |
| Phrygian Dominant | 0 1 4 5 7 8 10 |
| Whole Tone | 0 2 4 6 8 10 |
| Chromatic | all 12 |

### Chord shapes
Built in scale steps above the played (and snapped) note: Triad 0 2 4, 7th 0 2 4 6, 9th 0 2 4 6 8, 6th 0 2 4 5, Sus2 0 1 4, Sus4 0 3 4, 4ths 0 3 6. **Power** is always 0 7 12 semitones. With the **Chromatic** scale every shape uses fixed semitones: Triad 0 4 7, 7th 0 4 7 10, 9th 0 4 7 10 14, 6th 0 4 7 9, Sus2 0 2 7, Sus4 0 5 7, 4ths 0 5 10.

A played note outside the scale (Key off) builds its chord from the scale note below it and keeps its offset, so the shape is shifted by the same semitones.

### The order of processing
1. **Key** snaps or drops the note.
2. With **Arp off**: Chance, then Wander (on the played note), then **Chord**, then each chord note gets its velocity (range, Vel ±), timing (Timing, plus Strum per voice) and goes out.
3. With **Arp on**: Key and Chord make the held notes; on each step the arp picks the note(s), then Chance, Wander, the Pitch lane (scale steps), velocity (range × Velocity lane, Vel ±) and Timing.
4. Everything leaves through one output queue sorted by time, with note-offs before note-ons at the same moment. If two sources play the same pitch, the second retriggers it (an off, then the new on).

### Timing details
- Steps are computed in beats from the project's position while playing (`beat_position`), so they're sample-accurate within the audio block and line up with the grid. A loop or a jump re-aligns them.
- Stopped, the arp's clock starts at the first key and follows tempo changes.
- MIDI input and arp steps are handled in time order within each block; when a step and a note arrive at the same instant, the note is taken first, so a chord from a MIDI item on the grid is heard whole on that step.
- MIDI Maker adds no latency (no plugin delay compensation is needed).

---

## FAQ

**I hear nothing.**
- Is MIDI Maker **above** the instrument in the FX chain?
- With a MIDI keyboard: is the track armed, its input set to your keyboard, and monitoring on?
- **Chance** at 0%, **Key** on **Drop** with only out-of-key notes, or an all-rest **Rhythm** lane play nothing.
- The hint line says *Audio is stopped* when REAPER's audio engine isn't running.

**The arp doesn't start when I press play with a chord already held.**
Starting or stopping the transport ends every note and forgets held notes (so nothing hangs). Press the chord again, or let the MIDI item's next note start it.

**The arp keeps going after I let go.**
**Latch** is on. Press **Panic**, turn Latch off, or stop the transport.

**My chords sound "wrong" in a pentatonic scale.**
Chords are stacked from the scale's own notes, and pentatonic scales skip some degrees, so their "triads" are open shapes. Use Major/Minor for classic chords, or **Power**/**Sus** shapes.

**Notes double or cut each other off.**
Two held notes that produce the same pitch (for example, two chords sharing a note) retrigger it. Use fewer voices, a different voicing, or Arp mode **Chord**.

**Can I use it with several instruments?**
Set **Out channel** and use a multi-timbral instrument, or put one MIDI Maker per instrument track.

**Does it work in renders?**
Yes. It's a plain MIDI effect; renders play exactly what you hear while playing. Chance, Wander, Random and humanize differ on every pass by design.

**Where is my pattern stored?**
In the project (and in REAPER presets you save for MIDI Maker), together with the keyboard's octave.
