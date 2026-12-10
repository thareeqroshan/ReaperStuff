# MIDI Maker — Tutorial & Sound Design Guide

> [← Back to README](../README.md) · **[Controls, Parameters & FAQ](REFERENCE.md)** · **[Developer Notes](../dev/README.md)**

This guide starts on the **Play** page, then walks through every page under **More**, from one held note to a moving, harmonised, glitching part, then gives recipes for common jobs. Everything is live: you hear each change on the next note, and nothing renders until you render.

---

## 1. Setting up

1. Put **JS: MIDI Maker** on an instrument track, **above** the instrument (any synth or sampler, Variation Maker, Resonance Maker in MIDI mode...). MIDI Maker changes MIDI only; audio passes through it untouched.
2. Give it a note, any of three ways:
   - **A MIDI keyboard**: record-arm the track, set its input to your keyboard (or *All MIDI inputs*) and turn monitoring on. Hold a key.
   - **A MIDI item** on the track: draw one long note (or a chord) and press play. A held note in an item works exactly like a held key, so an item can "conduct" MIDI Maker: a C for four bars, then an F for four bars.
   - **The window's keyboard**: click a key. Turn on **Latch** (More › Notes) first, so it keeps going after you let go.
3. Pick a **mood** on the **Play** page to start from a sound, or keep the defaults (*Melody*).

> **Tip:** the window works at any size. Drag its edge and every control and line of text is redrawn bigger and sharp.

### The Play page
The window opens on **Play**, the one page you need while you play. Everything on it is also somewhere under **More**; Play just puts the important controls in one place.

- **Mood**: ten starting points, each with a small picture of how it plays (a rising line, sparse dots, stacked chords, gated blocks...). Each one sets every page at once (shape, harmony, rhythm, steps, dynamics, glitch, CC Out); your key, your seed, Latch and the out channel stay (a latched note keeps playing while you try moods), and **Ctrl+Z** takes the whole mood back in one step. The mood you picked stays lit; once you change something it turns to an outline (*shaped by you* in the line above the moods), and clicking it again starts over from the mood.
- **Plays from**: **One note** (a line from the key around the note you hold) or **Your chord** (only the notes you hold).
- **Repeat**: **Endless** never repeats; **1**, **2**, **4** or **8** bars loops the same random line exactly.
- **Notes**: from one note to the whole chord. Raising it from one note turns Harmony on for you. With Harmony off it reads *1 note*.
- **Density**: how many notes play; the rest are rests (generator rhythm; greyed out when Steps run the rhythm).
- **Range**: 1 to 4 octaves for the line to travel.
- **Swing**: off-beats come late; 100% is a full triplet feel (the Rhythm page calls it Shuffle).
- **Length**: how long each note rings, 5% to 200% of its value.
- **Lock** (under each knob): a held knob keeps its value when you pick a mood or roll. You can still turn it yourself. Click again to let go.
- **New idea**: a new seed, so the same settings play a different line. It shows the seed.
- **Roll knobs**: new values for Notes, Density, Range, Swing and Length, skipping the held ones, within musical ranges (Density 45 to 100%, Range 1 to 3 octaves, Length 30 to 150%...). One Ctrl+Z takes a roll back.

The line next to **More** tells you which detail pages are also shaping the sound (`Also shaping under More: Harmony, Glitch`). Key **0** comes back to Play; keys **1** to **7** open the pages under More, and **More** itself reopens the last one you used.

### How a note is made
Every time the rhythm says "now" (the **Rhythm** generator or the **Steps** grid), MIDI Maker:

1. builds the **notes in play** from what you hold, the key, the range and the current chord change;
2. lets the **shape** pick one of them (Home, Stray and Jump may change that pick);
3. adds the step's pitch (Steps only), then **harmony** (voices, chords, spread, flux, scatter);
4. sets **velocity** and **length** (level, random, LFO; a step's velocity on top);
5. maybe turns it into a **glitch** burst or a step **repeat**;
6. sends the **CC** slots that follow notes, then the notes, on the out channel.

Anything that isn't a note (pitch bend, mod wheel, sustain, other CCs) passes straight through, on the **Out channel** if you set one.

---

## 2. The key

The **Key** panel has three rows.

- **Follow / Fixed** (top right). **Fixed** keeps the key you set with **Root** and **Scale**. The note you hold is moved to the nearest note of that key first, so nothing MIDI Maker plays can be out of key, whatever you press. **Follow** makes the note you hold the root: hold D and you get D major, hold G and you get G major (with the same scale). Follow is the fastest way to "play" a generator with one finger; Fixed is what you want in a song.
- **Root** (12 buttons) and the **Scale** menu. There are 41 scales: the seven modes, harmonic and melodic minor, pentatonics and blues, diminished and whole-tone, bebop, Hungarian, double harmonic, Neapolitan, Lydian dominant, altered, Japanese and Indonesian pentatonics (Hirajoshi, In Sen, Iwato, Kumoi, Pelog), Persian, Spanish 8-tone, Enigmatic, Prometheus and more. The menu shows 20 at a time; **More scales ›** shows the rest. Hover the menu and use the wheel to step through them.
- **Note chips**: the 12 notes from the root, lit when they're in the scale. Click one to add or remove it: the scale becomes **Custom**, starting from the one you had. The root is always in.

The keyboard greys out keys outside the key and marks each root, so you can see the key at a glance. Rows of the key are shaded in the note trail too.

<p align="center">
  <img src="media/demo-key.gif" alt="Fixed C major, Follow playing D and G scales, then A minor and a custom note" width="100%">
</p>

---

## 3. Notes: what it picks

### Where the notes come from
- **One note**: the notes in play are the scale around the note you hold, over the **Range** (1 to 4 octaves). **Octaves go** sets which way: **Up** from your note, **Down** from it, or **Around** it (half below, half above). Your note is **home**.
- **Your chord**: the notes in play are the notes you hold, repeated in each octave of the range. The lowest held note is home. Add or lift fingers and the notes in play change on the next note.

The **Notes in play** box shows them low to high, with home underlined and the ones sounding lit, plus their span (`C4 to C6 · home C4`).

### Shapes
A shape is the path through the notes in play. Each card draws its path, and the drawing follows the Direction you choose.

| Shape | Path |
| --- | --- |
| **Line** | One note after another, low to high |
| **Leap** | Up a third, back a step: a climbing zigzag |
| **Fork** | Starts at home and branches out, one step further each side |
| **Waterfall** | Short falling runs of four, each starting a step higher |
| **Pedal low** | The lowest note between every other note (an Alberti-style bass) |
| **Pedal high** | The highest note between every other note |
| **Spiral** | Outside in: lowest, highest, next lowest, next highest... |
| **Random** | Any note in play, never the same twice in a row |

**Direction**: **Up** plays the shape as drawn, **Down** upside down, **Bounce** alternates the two each time round (Line bounces without repeating the top and bottom note), **Flip** picks up or upside down at random each time round.

### Variation
- **Home**: how often the line returns to home instead of following the shape. At 100% it plays only your note: pure rhythm, handy for drums or a one-note bass.
- **Stray**: how often it leaves the shape for a random note in play.
- **Jump**: how often a note jumps an octave, in the direction set by **Octaves go** (both ways for Around).

<p align="center">
  <img src="media/demo-notes.gif" alt="Shapes, directions, range, Home and Stray on a running line" width="100%">
</p>

**Latch** keeps playing after you let go. The next note (or chord) you press after letting go of everything replaces it; press more keys while one is down to add them. **Panic** stops it.

---

## 4. Harmony: chords from one note

Turn on **Harmony** (or click any Stack or Voices button, which turns it on).

- **Notes**: how many notes each step plays, from **one note** (0%) to **the whole chord** (100%). In One note mode the whole chord is all the **Voices**; in Your chord mode it is every note of the chord you hold, stacked up from the note the shape picked (so with C E G held you hear C E G, then E G C, then G C E as the line moves). Between two counts, the rest is the chance of one more note: at 50% of a 4-note chord each step plays 2 or 3 notes, half and half. Automate it, or modulate it with LFO Maker or REAPER's parameter modulation (*Notes (%)*), to open and close the chord while it plays.
- **Voices** (One note mode): how many notes the whole chord has, 1 to 5. With Notes at 100%, two voices make an interval harmony (a third or a fifth above every note), three or more a chord.
- **Stack in** (One note mode): the interval between voices, counted in scale steps so it stays in key: **3rds** (classic chords: C E G, then D F A...), **4ths**, **5ths**, **2nds** (clusters), **6ths**, **8ves** (doubling), or **Mix** (3rds, 4ths or 5ths, picked for every chord). In Your chord mode the chord you hold sets the notes, so Voices and Stack are greyed out.
- **Spread**: how often a chord voice jumps up an octave, for open voicings.
- **Flux**: how often a chord changes shape: the lowest note moves up an octave (an inversion), a voice drops out, or a voice moves a step.
- **Scatter**: chord notes start up to this many milliseconds apart, in a random order, like a loose strum.

**Last notes** shows the notes of the last step and whether it was a chord.

### Chord changes
Turn on **Chord changes** and the whole line moves to another chord of the key now and then: I, IV, V, vi, ii or iii (the first four more often), never the same twice in a row. **Every** sets how often a change can happen (½ bar to 4 bars), **Chance** how likely it is at each of those points. In One note mode the home moves to the new chord's root; in Your chord mode your chord moves up or down the scale. The current chord and the last few are shown on the page and in the note trail header (`Chords I › IV › vi`).

<p align="center">
  <img src="media/demo-harmony.gif" alt="Harmony voices, stacks, chords, spread, flux and chord changes" width="100%">
</p>

---

## 5. Rhythm: how long each note is

With **Rhythm from: Generator**, MIDI Maker picks each note's value from the five bars:

- **1/4**, **1/8**, **1/16**, **1/32**: how likely each value is. Only values that start on their own grid can be picked (a 1/4 only on a beat, a 1/8 only on an eighth...), so the line always lands on the grid even when it mixes values.
- **Triplets**: how often a value becomes a group of three in the time of two (for example three 1/8 triplets in a quarter).
- **Density**: how many generated notes play; the rest are rests.
- **Shuffle**: off-beat 8ths and 16ths come late. 100% is a full triplet swing. Also applies to Steps.
- **Humanize**: each note starts up to this many milliseconds late.

Drag a bar up or down; double-click resets it. **Last bar** shows the rhythm that just played: one block per note (taller is louder), a thin line for its length, amber for glitches.

### Repeat and seeds
Every random choice MIDI Maker makes comes from one stream of numbers that starts at the **Seed**.

- **Repeat: Endless** — the stream never restarts, so no two bars are the same.
- **Repeat: 1, 2, 4 or 8 bars** — the stream restarts at the start of every block of that many bars. With the same settings, you get the same line every time round: a written part from a generator. It stays in step with the project: start from the middle of a song and you hear what that bar would play.
- **New idea** (header or Rhythm page) picks a new seed. **Ctrl+Z** brings the last one back. You can also drag the **Seed** pill or Alt-click it to type one.

Changing settings changes what the same seed plays, so a good loop of yours is "these settings + this seed"; A/B and REAPER presets save both.

<p align="center">
  <img src="media/demo-rhythm.gif" alt="Note value weights, density, shuffle, Repeat 1 bar and New idea" width="100%">
</p>

---

## 6. Steps: a grid when you want control

Turn on **Steps** (on the Steps page or **Rhythm from: Steps**) and the grid decides when notes play; the Notes, Harmony, Dynamics and Glitch pages still decide what they are.

- **Rate**: 1/4, 1/8, 1/16, 1/32, 1/8T or 1/16T per step, locked to the project tempo.
- **Steps**: the pattern length, 1 to 16. Odd lengths drift against the bar for longer phrases.
- **Fill**: rewrites the Rhythm row in one move: at 0% every step rests, at 100% every step plays, and in between steps switch on in order of importance (beats, then 8ths, then the rest, shuffled a little). Drag it while it plays.
- **Roll**: a new fill order, velocities, chances, pitches and repeats, then Fill is applied again. **Ctrl+Z** undoes it.

The five lanes:

| Lane | What it does | Editing |
| --- | --- | --- |
| **Rhythm** | Note, rest or tie (a tie lengthens the note before it) | Click to toggle, drag to paint; Shift-click or right-click for a tie |
| **Chance** | How likely the step plays (100% = always) | Drag sideways; double-click = 100% |
| **Velocity** | The step's level, times the Dynamics velocity | Drag up and down, across to paint; double-click = 100% |
| **Pitch** | Scale steps added to the picked note (±7) | Drag, paint; double-click = 0 |
| **Repeat** | Plays the step 1 to 4 times in its length (a ratchet) | Click to cycle, or drag up and down; double-click = 1 |

The playing step glows while the steps run.

<p align="center">
  <img src="media/demo-steps.gif" alt="Steps on, Fill, Roll, painted velocity and pitch, a ratchet" width="100%">
</p>

---

## 7. Dynamics: velocity and length

The page has two matching halves.

- **Velocity**: **Level** (1 to 127), **Random** (± up to half the range), **LFO depth** (±), and **Follow playing**, which scales the level by how hard you play the held note.
- **Length**: **Length** (5% to 200% of the note's time; over 100% notes overlap for legato), **Random** (± a share of the length), **LFO depth**.

Each has its own LFO with a **rate** (1/8 note to 8 bars, locked to the project) and a **shape**: **Sine**, **Triangle**, **Ramp up**, **Ramp down**, **Square** or **Random** (a new level for every wave, the same every time round, so Repeat still repeats). The graph shows the next two bars: the line is where the LFO puts the level, the shaded band how far Random can push each note, the dot where you are now.

<p align="center">
  <img src="media/demo-dynamics.gif" alt="Velocity LFO depth, shapes and rate, then a length LFO" width="100%">
</p>

---

## 8. Glitch and CC Out

### Glitch
**Glitch** sets how often a note turns into a fast burst that fills its length. Pick a **Style**:

- **Stutter**: the note (or chord) repeats.
- **Fade**: repeats that die away, like a delay.
- **Octaves**: repeats that hop between the note and an octave up.
- **Reverse**: the last few notes played backwards.
- **Spray**: random notes from the notes in play.
- **Mix**: a different style every time.

**Hit size** sets how fast the hits come (1/32, 1/64, 1/16T, 1/32T). **On the grid** keeps hits exactly on that size; turn it off for uneven, looser bursts. The panel on the right shows the last two bars with glitches in amber.

<p align="center">
  <img src="media/demo-glitch.gif" alt="Glitch amount and the six styles" width="100%">
</p>

### CC Out
Four slots turn MIDI Maker's choices into synth movement. For each slot:

- **Send**: the source. **Velocity**, **Length**, **Pitch** (where the note sits in the notes in play), **Random** (a new value per note), **Chord change** (a new value per change) and **Glitch** are sent with every note, just before it. **Velocity LFO**, **Length LFO** and **Bar ramp** (rises over each bar) are sent continuously while MIDI Maker plays.
- **To**: a common destination from the menu (mod wheel, cutoff, resonance, expression, volume, pan, attack, release, reverb, chorus, breath, pitch bend, aftertouch) or any number in the pill next to it (0 to 127, 128 = pitch bend, 129 = aftertouch).
- **Range**: drag the teal end (**From**, the value at the source's minimum) and the bright end (**To**, at its maximum). Put To below From to flip it.

The number at the top right of a slot and the bar at its bottom show the last value sent. In your synth, MIDI-learn the parameter, or map the CC in its settings.

<p align="center">
  <img src="media/demo-cc.gif" alt="Velocity LFO to CC 74 and velocity to CC 1" width="100%">
</p>

**Out channel** (bottom of the CC Out page): **Same as played**, or one channel for everything (notes, CCs and pass-through MIDI).

---

## 9. Recording the result

MIDI Maker plays live. To keep what it played:

- **Record its output**: on the track, set *Record: output (MIDI)* (right-click the record-arm button › *Record: output*), arm it, and record. You get exactly the notes and CCs MIDI Maker sent. Use a second track if you want to keep the input too.
- **Render the instrument**: render or freeze the track when you like the sound.

With **Repeat** on, record one pass of the loop and you have a fixed part to edit in the MIDI editor.

---

## 10. Undo, A/B, Moods, Panic

- **Undo / Redo** (Ctrl+Z / Ctrl+Shift+Z or Ctrl+Y): every knob, switch, menu pick, step edit, Fill, Roll, New idea and mood. Playing notes doesn't fill the list.
- **A/B**: two complete setups. Click to switch, right-click to copy the current one to the other slot.
- **Moods** (Play page): set every page to a starting point. Your key (Root, Scale, Follow/Fixed) and your seed stay.
- **Panic**: stops every note and forgets held and latched notes.

---

## 11. Moods and sound design recipes

The ten moods on the Play page, and what each one sets:

| Mood | What it sets | Good for |
| --- | --- | --- |
| **Melody** | The defaults: one note, Line Bounce over 2 octaves, mostly 1/16 and 1/8 | A starting point; leads and plucks |
| **Sparse** | Random over 3 octaves, Stray 30%, Jump 20%, Density 45%, mostly 1/8 and 1/4, long notes, Humanize 6 ms | Space, ambient lines, piano doodles |
| **Rolling** | Pedal low, 1 octave down, 1/8 and 1/16, Swing 30% | Basslines that keep returning to the root |
| **Chordal** | Harmony 4 voices in 3rds, Notes 60%, Spread, Flux, Scatter, chord changes every bar | Keys and comping that open and close |
| **Dreamy** | Harmony 4 voices, Notes 100%, chord changes every 2 bars, long 1/4 notes, a slow velocity LFO sent to CC 74 | Evolving pads with a moving filter |
| **Groove** | Fork, Density 70%, Swing 60%, Humanize 12 ms, more randomness | Laid-back keys and guitars |
| **Glitchy** | Random, 2 voices in 4ths at Notes 50%, 1/16 and 1/32, Glitch 30% Mix | Glitchy plucks, IDM textures |
| **Sparkle** | Random over 3 octaves, Jump 30%, 1/16 and 1/32, velocity LFO | Bells, arps, sparkly top lines |
| **Gated** | Steps 1/16, 3-voice chords at Notes 100%, Home 100% | Trance-style gated chords |
| **Ratchet** | Steps with ratchets on 4 and 12 and chance on the off-beats | Techno and trap hats or plucks |

Starting points that are one or two clicks from a mood:

- **Chord shuffle**: Melody, then **Your chord** and Shape **Random** (More › Notes). Arpeggios from a held chord that never repeat.
- **Two-bar riff**: any mood, **Repeat 2**, then **New idea** until you like one.
- **Moving filter**: Dreamy already sends a slow velocity LFO to CC 74; on any mood, set it up in More › CC Out.

### More ideas
- **Drums from one note**: Home 100% on a drum sampler, generator rhythm, Glitch Stutter at 1/32 for rolls, CC Out Random to the sampler's pitch or decay.
- **Call and answer**: two tracks with MIDI Maker fed by the same item, one on Repeat 2 bars, one Endless.
- **Conducted harmony**: a MIDI item with one note per bar (the chord roots), Follow key, Harmony 3 voices, Notes 50%.
- **Breathing chords**: Your chord, Harmony on, and an LFO Maker (or REAPER parameter modulation) sine on *Notes (%)* over 2 bars: the part opens from single notes to full chords and closes again.
- **Ambient**: Range 4 Around, Random, 1/4 weights only, Density 50%, Length 180%, Scatter 80 ms, Chord changes every 4 bars.

---

## 12. FAQ

**It plays nothing.** Check that a note is held (amber dot on the keyboard) or Latch is on, that REAPER's audio is running (the hint line says so if not), and that Density or the step chances aren't at 0.

**The notes don't land on my grid when the transport is stopped.** Stopped, MIDI Maker runs on its own clock that starts at the first note you press. Press play and it locks to the project grid.

**Why do my settings play a different line after I change one?** Every setting can change which random numbers are used for what. Keep a loop you like with A/B or a REAPER preset (settings + seed), or record it.

**Can it follow a chord progression in my song?** Yes: put the chord roots (or the chords, in Your chord mode) in a MIDI item on the track, one per bar, and use Follow (one note) or Fixed (chords).
