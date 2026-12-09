# MIDI Maker — Tutorial & Sound Design Guide

> [← Back to README](../README.md) · **[Controls, Shortcuts & FAQ](REFERENCE.md)** · **[Developer Notes](../dev/README.md)**

This guide walks through MIDI Maker module by module, from a single note to a moving, human-sounding part, then gives recipes for common jobs. Everything is live: you hear each change on the next note or step, and nothing renders until you render.

---

## 1. Setting up

1. Put **JS: MIDI Maker** on an instrument track, **above** the instrument (synth, sampler, Variation Maker, Resonance Maker in MIDI mode...). MIDI Maker changes MIDI only; audio passes through it untouched.
2. Give it notes, any of three ways:
   - **A MIDI keyboard**: record-arm the track, set its input to your keyboard (or *All MIDI inputs*) and turn monitoring on.
   - **A MIDI item** on the track: press play. Held notes in the item feed the chord and the arp exactly like held keys.
   - **The window's keyboard**: click a key to play it, drag across keys to glide from note to note. Lower on the key is louder.
3. The header shows the key and the chain. A module whose name is lit is on; click a module's **On** switch to bypass it.

> **Tip:** MIDI Maker's window works at any size. Drag the window edge and every control and line of text is redrawn bigger and sharp.

### Where the notes go
Notes flow left to right: **Key** fixes them, **Chord** stacks them, **Arp** plays them one by one in time (or, with Arp off, they play straight through), and **Feel** shapes every note that comes out. The little arrows between the modules show that order.

Anything that isn't a note (pitch bend, mod wheel, sustain, other CCs) passes straight through, on the **Out channel** if you set one.

---

## 2. Key: one scale for everything

Pick a **Root** (the 12 buttons) and a **Scale** from the menu (or hover the menu and use the wheel). The keyboard greys out every key outside the scale and marks each root with a coloured tab and its name. The notes of the scale are listed at the bottom of the panel.

<p align="center">
  <img src="media/demo-key.gif" alt="Wrong notes passing with Key off, snapping to C major with Key on, then A minor pentatonic with Near and Drop" width="100%">
</p>

### Notes not in the key
With **Key** on, a note outside the scale is:

| Option | What happens | Good for |
| --- | --- | --- |
| **Near** | moves to the closest scale note (an exact tie goes down) | playing freely without wrong notes |
| **Up** | moves up to the next scale note | keeping melodies rising, rolls on black keys |
| **Down** | moves down to the scale note below | |
| **Drop** | is not played | turning the black keys off in C major, so mashing the keyboard always sounds right |

**Key off** lets every note through unchanged. The scale is still used by Chord, the Pitch lane and Wander, so you can play chromatically and still get scale chords.

### Fifteen scales
Major, Minor, Dorian, Phrygian, Lydian, Mixolydian, Locrian, Harmonic Minor, Melodic Minor, Major Pentatonic, Minor Pentatonic, Blues, Phrygian Dominant, Whole Tone and Chromatic. Pentatonic and blues scales make it almost impossible to play a sour note; Phrygian Dominant and Harmonic Minor give quick tension for cinematic cues; **Chromatic** turns the scale off (every note is in key, and chords use fixed major shapes).

---

## 3. Chord: stacks from the scale

Turn **Chord** on (picking any shape turns it on too) and play single notes. Each note becomes a chord built by stacking notes **of the scale**, so the quality follows the key: in C major, C gives C major, D gives D minor, B gives B diminished. The top right of the keyboard names the chord as a numeral (`I`, `ii7`, `vii°`) with its notes.

<p align="center">
  <img src="media/demo-chord.gif" alt="Playing a C F G A progression with one finger as triads, then as 7th chords, open voicing, first inversion and strum" width="100%">
</p>

| Shape | Notes (scale steps above the played note) |
| --- | --- |
| **Triad** | 1 3 5 |
| **7th** | 1 3 5 7 |
| **9th** | 1 3 5 7 9 |
| **6th** | 1 3 5 6 |
| **Sus2** | 1 2 5 |
| **Sus4** | 1 4 5 |
| **4ths** | 1 4 7 (stacked fourths: open, modern) |
| **Power** | root, fifth, octave (always a perfect fifth, in every scale) |

In 5- and 6-note scales the "3rd" and "5th" are the 3rd and 5th notes of that scale, which gives open, pentatonic-flavoured chords.

- **Voicing**: **Close** packs the notes together; **Open** lifts the second note an octave (airier); **Wide** lifts every other note an octave (big, spread pads).
- **Inversion**: **1st**, **2nd**, **3rd** move the lowest notes up an octave. Use inversions so a progression moves less between chords.
- **+ Bass** adds the played note an octave below.
- **Strum** starts the chord's notes one after another, from the bottom, up to 120 ms apart. With Arp on, Strum is not used (the arp decides the timing).

---

## 4. Arp: held notes in time

Turn **Arp** on (picking a mode turns it on too) and hold a note or chord. The arp plays the held notes one at a time, on a grid.

<p align="center">
  <img src="media/demo-arp.gif" alt="A latched C major chord arpeggiated Up, Up-Down, Converge and Chord, then more octaves, a slower rate and swing" width="100%">
</p>

| Mode | Order |
| --- | --- |
| **Up** / **Down** | lowest to highest / highest to lowest |
| **Up-Down** / **Down-Up** | there and back, without repeating the top and bottom notes |
| **Played** | the order you pressed the keys |
| **Random** | any held note, never the same one twice in a row |
| **Converge** | outside in: lowest, highest, second lowest, second highest... |
| **Chord** | every held note together on each step: a rhythmic chord (with Octaves above 1, each step moves up an octave) |

- **Rate**: 1/1, 1/2, 1/4, 1/4T, 1/8, 1/8T, 1/16, 1/16T, 1/32 of a bar's quarter-note grid (T = triplet).
- **Gate**: how long each note lasts as a share of a step. Under 100% gives space between notes; over 100% makes them overlap (legato into the next note).
- **Swing**: delays every second step. 100% is a full triplet shuffle (the late step lands a third of a step late).
- **Octaves**: the held notes repeat 1 to 4 octaves up.
- **Latch**: keeps the arp playing after you let go. The next note or chord you press after letting go of everything replaces it. **Panic** (header) stops it.

### Timing and sync
- **Transport playing**: the steps lock to the project grid, so 1/16 steps fall on the 16ths of the bar and a pattern of 16 steps at 1/16 starts on every bar. A chord held from a MIDI item starts on the next step. Loops and jumps line the steps up again.
- **Transport stopped**: the arp runs on its own clock at the project tempo, starting the instant you press a key. The panel says *Free while stopped*.
- Starting or stopping the transport ends every note cleanly and forgets latched notes, so nothing hangs.

---

## 5. Pattern: rhythm, accents, melody

The pattern drives the arp, one column per step. The softly glowing column is the step playing now. In **Rhythm** a note is a raised lavender block, a rest a dark dent and a tie a slim bar that joins the step before.

<p align="center">
  <img src="media/demo-pattern.gif" alt="Painting rests, a tie, velocity accents and pitch steps into the pattern while the arp plays, then rolling velocity and pitch and shortening it to 13 steps" width="100%">
</p>

| Lane | What it does | How to edit |
| --- | --- | --- |
| **Rhythm** | Each step is a **note**, a **rest** or a **tie**. A rest plays nothing (the arp waits and continues with the next note after it); a tie holds the previous note through the step. | Click to switch note/rest, drag across to paint. **Shift-click** or **right-click** to tie a step to the one before. |
| **Velocity** | Scales the note's velocity, 5% to 100%. Use it for accents. | Drag up and down, across to paint. Double-click: 100%. |
| **Pitch** | Moves the note up or down **in scale steps**, ±7 (7 = an octave in 7-note scales). Because the steps follow the scale, a drawn melody stays in key on any chord. | Drag up and down, across to paint. Double-click or right-click: 0. |

- **Steps** (top right): the pattern length, 1 to 16. Odd lengths (5, 7, 13) drift against the beat and make long, evolving phrases.
- **Roll** on a lane writes a new musical pattern while it plays:
  - Rhythm: downbeats almost always play, offbeats less often, and a few rests become ties.
  - Velocity: strong accents on beats, softer in between, with variation.
  - Pitch: half the steps stay put; small steps up and down are common, octave leaps rare; step 1 always stays on the root.
- **Roll all** rolls the three lanes at once.
- Every Roll is one undo step: **Ctrl+Z** brings the previous pattern back, so roll freely.

The pattern only applies when **Arp** is on (it's veiled while Arp is off).

---

## 6. Feel: make it human

<p align="center">
  <img src="media/demo-feel.gif" alt="Narrowing the velocity range on a running arp, lowering Chance, raising Wander and Timing" width="100%">
</p>

- **Velocity**: drag the two ends of the bar. Soft to hard input lands between them, so a 1–127 keyboard performance can become 70–110 for a gentle, even pad. Put both ends together to fix every velocity (the readout shows one number). Double-click for the full range.
- **Chance**: each note (with Arp on, each step) plays this often. 100% plays everything; 70% leaves gaps that change every pass.
- **Wander**: how often a note steps one or two scale notes up or down. Low amounts keep a riff recognisable but never quite the same.
- **Timing**: each note starts up to this many milliseconds late, at random (0–40 ms). 5–15 ms sounds like a person.
- **Vel ±**: each note's velocity varies by up to this much.
- **Out channel**: *Same* keeps each note's channel; or send everything (notes and controllers) to one channel, handy for multi-timbral instruments.

**Feel off** bypasses all of it except the Out channel: notes keep their own velocity and timing.

---

## 7. Undo, A/B, Recipes, Panic

- **Undo / Redo** (Ctrl+Z, Ctrl+Shift+Z or Ctrl+Y): every knob, switch, menu choice and pattern edit, including Roll and Recipes.
- **A/B**: two complete setups. Switch with A and B; right-click A/B to copy the current one to the other slot.
- **Recipes** set every module (except the key) to a starting point:

| Recipe | What it sets up |
| --- | --- |
| **Plain arp** | Arp Up at 1/16 with a soft accent on each beat |
| **Chord stabs** | Open 7th chords played as rhythmic stabs (Chord mode) on a syncopated rhythm |
| **Strummed chords** | Open triads with bass, a 35 ms strum and light humanize |
| **Rising melody** | Up-Down over 2 octaves with a scale-step melody in the Pitch lane |
| **Bass walker** | Played order at 1/8 with a walking line in the Pitch lane and some swing |
| **Human keys** | No arp: velocities squeezed to 45–112 with timing and velocity humanize |
| **Generative (latched)** | Random arp over 2 octaves with Chance 72%, Wander 30% and swing: press a chord and let it play |
| **Trance gate (latched)** | Triads with bass gated by a 16th rhythm in Chord mode |

- **Panic** stops every note now and forgets held and latched notes.

---

## 8. Recording the result

MIDI Maker plays live; nothing is written for you. To keep what it makes:

- **Render or freeze the instrument** after MIDI Maker as usual: the arp plays in renders exactly as you hear it (the transport is playing, so it's grid-locked).
- **Record its MIDI output**: route the MIDI Maker track to a second track (a send with MIDI only, or *Record: output (MIDI)* on the same track) and record there. You get the notes as MIDI to edit.
- Chance, Wander, Random mode and humanize roll new values every pass, so two renders differ. That's often the point; record a pass you like if you need it fixed.

---

## 9. Sound design recipes

- **UI blips and confirmations**: Key = C Major Pentatonic, Chord off, Arp Up at 1/32, Gate 30%, 2 octaves, 4 steps, Latch off. Tap one key: a quick four-note blip that is always consonant. Change Steps to 3 or 6 for variants.
- **Sci-fi computer chatter**: Arp Random at 1/16T, Octaves 3, Chance 60%, Wander 40%, Pitch lane rolled, Latch on, Whole Tone scale. Hold one note for endless "processing" sounds on a sine or FM synth.
- **Rising tension**: Phrygian Dominant, Chord 4ths Wide, Arp Up at 1/16, Octaves 3, Gate 110%, Rhythm all notes. Automate Rate from 1/8 to 1/32 over a riser.
- **Organic ambience (birds, drips, chimes)**: Major Pentatonic, Arp Random at 1/8, Chance 35%, Timing 40 ms, Vel ± 30, Wander 50%, Latch on, Steps 7. Feed a bell, plucked or water-drop sampler.
- **Creature or engine "rhythm" for layering**: Power chords, Arp Chord mode, Rate 1/16, Gate 40%, roll the Rhythm lane until it grooves, Steps 13.
- **Fast chord sketching**: Chord 7th Open, Key Drop, Arp off. Play white keys only to audition a whole progression, then record the MIDI output.
- **Humanize a stiff MIDI part**: everything off except Feel: Velocity 60–110, Timing 8 ms, Vel ± 8.

---

## 10. FAQ

See **[Controls, Shortcuts & FAQ](REFERENCE.md#faq)** for troubleshooting (no sound, notes doubling, latency, multiple channels).
