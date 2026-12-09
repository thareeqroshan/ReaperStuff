# Variation Maker: Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts, Reference & FAQ →](REFERENCE.md)

Hands-on walkthroughs for **Variation Maker v1.7**, from the first drop to finished, playable variation sets. Each section stands on its own, and the animations show the exact gestures. The pointer ring means a mouse button is held.

---

## 1. Loading Samples

<p align="center">
  <img src="media/demo-load.gif" alt="An empty Variation Maker receiving six variations, then Audition cycling through them" width="100%">
</p>

An empty Variation Maker is one big drop target. There are three ways to fill its 16 slots:

| From | How | What carries over |
| --- | --- | --- |
| **Timeline items** | Select items, run **`Variation Maker - Create from selection`** (new track) or **`Load selection into sampler`** (append to the selected track's sampler) | Item trim (start offset and length), fades, item × take volume, pan, take pitch, reverse |
| **Media Explorer** | Select files, run either action *(needs js_ReaScriptAPI)* | Whole files |
| **Drag and drop** | Drop audio files onto the plugin window | Whole files, appended to the next empty slots |

**Create from selection** also names the track after the first sample (`Sampler: Kick_Thump (6)`), arms it for all MIDI inputs and opens the plugin, so you can play straight away.

<details>
<summary>Loading details: slices, formats and limits</summary>

- **Trimmed slices are separate slots.** Cut one long recording into hits on the Timeline (split, trim, fade) and load the slices: each keeps its own start and end inside the same file, so you only store the file once.
- **Formats:** the loaders accept WAV, AIFF, FLAC, OGG, Opus, MP3, WavPack, CAF and M4A. WAV is the safest choice for every platform.
- **Limits:** up to 16 slots, up to 30 s per sample, and about 3 minutes of audio in total (44.1 kHz stereo) per instance.
- **Order:** slots fill in the order of the selection. Loading more appends into empty slots, and **Clear all** (click twice) starts over.
- **Undo:** loads from the actions or a drop are not undo steps. Edits you make in the window are.

</details>

---

## 2. Editing a Slot: Trim, Fades and Per-Slot Controls

<p align="center">
  <img src="media/demo-trim.gif" alt="Dragging the start and end flags to trim, then the amber fade dots, with value bubbles, then pressing the play button" width="100%">
</p>

1. Click a **slot tab** to select it. The tab lights up in the slot's colour, which also tints the waveform and the slot row.
2. Drag the **start / end lines** anywhere on the waveform to trim. A bubble shows the exact time.
3. Drag the **amber dots** at the top to set the fade in and fade out.
4. Press **Space**, double-click the waveform or click the **▶ button** to hear the slot at its root. A single click on the waveform never plays, so trimming stays quiet.

<details>
<summary>The slot row: Gain, Tune, Root, Rev, Norm, mute and remove</summary>

| Control | What it does |
| --- | --- |
| **Gain** | This slot's level, −24 … +12 dB. Balance a quiet take against the rest. *(2+ samples)* |
| **Tune** | This slot's pitch, ±24 semitones. Match variations recorded at different pitches. *(2+ samples)* |
| **Root** | The key that plays this slot at original pitch. Shown when Keytrack is on or in Key Map. Double-click resets to C4 |
| **Rev** | Plays the slot backwards |
| **Norm** | Normalises the slot's peak to −1 dBFS |
| **LED** on the tab | Mute or unmute the slot. Muted slots leave the rotation, the lanes and the key map |
| **`x`** on a hovered tab | Remove the slot. With one sample loaded, a **Remove** button sits on the slot row instead |

Pills accept drag, mouse wheel, double-click to reset and Alt-click to type. With one sample, Gain and Tune are hidden because the **ALL SLOTS** knobs already do that job.

</details>

<details>
<summary>Loop flags (Loop and Ping-Pong play modes)</summary>

Switch **Play Mode** to **Loop** or **Ping-Pong** and two flags appear at the bottom of the waveform. Drag them to set the loop region inside the trim. The voice loops until note-off, then plays its Amp Env release.

</details>

---

## 3. Slot Modes: Variations That Never Repeat

<p align="center">
  <img src="media/slot-strip-16.png" alt="Sixteen variations loaded in the scrolling slot strip" width="100%">
</p>

Pick a **Slot Mode** from the dropdown in the sample header. It only appears once two or more samples are loaded.

| Mode | Behaviour | Use it when |
| --- | --- | --- |
| **Shuffle** | Plays every active slot once in random order, then deals a new order. The first slot of a new round is never the last slot of the previous one | Default for footsteps, impacts, cloth and UI ticks |
| **Round Robin** | 1, 2, 3 … in slot order, then wraps | You want a fixed, predictable alternation |
| **No-Repeat** | Random slot, never the one that just played | Big sets where a full Shuffle round would feel patterned |
| **Random** | Pure random, repeats allowed | Beds and textures where repeats do not matter |
| **Velocity** | Slot by velocity lane | Soft/hard layers ([section 5](#5-velocity-layers)) |
| **Key Map** | Slot by key | Kits and pitched sets ([section 4](#4-key-map-put-slots-on-keys)) |
| **Stack** | All active slots at once | Layering a transient, a body and a tail into one hit |

### Working with many slots

<p align="center">
  <img src="media/demo-slots.gif" alt="Scrolling the 16-slot strip with the chevrons, selecting a tab, and muting slots with their LEDs" width="100%">
</p>

When the tabs don't fit, chevrons appear at both ends and a dot shows which side has hidden tabs. Scroll with the chevrons or the mouse wheel over the strip, or step slots with **Left/Right** (or `[` `]`). The selected tab always scrolls into view. Tab names drop the file extension and keep take numbers visible, for example `Footst.._02`.

<details>
<summary>Play Mode and voices</summary>

| Play Mode | Note-off behaviour |
| --- | --- |
| **One-Shot** | Plays the whole trimmed slot, whatever the note length. Amp **Release** is dimmed because it has no effect |
| **Gate** | Enters the Amp Env release on note-off |
| **Loop** | Loops the loop region until note-off, then releases |
| **Ping-Pong** | Loops back and forth until note-off, then releases |

**Polyphony** (1–16, default 12) caps simultaneous voices. When it is full, the oldest voice fades out in 3 ms to make room.

</details>

---

## 4. Key Map: Put Slots on Keys

<p align="center">
  <img src="media/demo-keymap.gif" alt="Spreading roots from C4, dragging a root marker down the keyboard, selecting slot 6 and right-clicking a key to move its root, then hovering keys" width="100%">
</p>

In **Key Map** mode a keyboard appears under the waveform. Every slot has a **Root** note:

- A slot plays at original pitch on its root and **owns every key up to the next root**. Notes below the lowest root use the lowest slot, so every key plays something.
- **Slots that share a root** become round-robin layers of that zone. The marker shows the first slot number followed by `+`.
- **Drag a numbered root marker** to move the selected slot's root. **Right-click any key** to make it the root of the selected slot. **Click a key** to play it and select its slot.
- Hover a key to read which slot it plays in the hint bar.

<details>
<summary>Fresh loads, Spread roots and Keytrack</summary>

<p align="center">
  <img src="media/key-map-legacy.png" alt="All slots on C4: implicit C4, C#4, D4 layout with faint wrapped repeats and the Spread roots button" width="100%">
</p>

Freshly loaded samples all sit on C4. In that case the map lays them out as C4, C#4, D4 … in slot order, and the keys outside that run repeat the pattern (drawn faint). **`Spread roots from C4`** turns that layout into real roots in one click, so you can move each one.

Turn **Keytrack** off and every key plays its slot at original pitch, like a drum kit. Leave it on to pitch each slot relative to its root.

</details>

---

## 5. Velocity Layers

<p align="center">
  <img src="media/demo-velocity.gif" alt="Hovering across six velocity lanes to read their ranges, then clicking one to play it" width="100%">
</p>

**Velocity** mode splits 1–127 evenly across the active slots, in slot order: slot 1 is the softest layer. The lanes under the waveform show each split, and a marker follows incoming velocity.

- Hover a lane to read its range, for example `Velocity 43-63 plays slot 3`.
- Click a lane to play that layer and select its slot.
- Order your slots soft to hard, or mute a slot to remove its lane. The others widen to fill the range.
- **Vel>Amp** (ALL SLOTS) still scales loudness inside each lane. Lower it if the layers already carry the dynamics.

---

## 6. Modulation: Drag to Route

<p align="center">
  <img src="media/demo-route.gif" alt="Dragging Random's plus onto Cutoff and Pan, then clicking it for Route Mode, dragging Reso for depth and pressing Done" width="100%">
</p>

Seven sources can modulate knobs:

| Source | Value | Typical use |
| --- | --- | --- |
| **Mod Env** | ADSR per voice, 0…1 | Filter sweeps, pitch drops on impacts |
| **LFO** | Sine, Tri, Saw, Square or S&H, free or tempo-synced | Wobble, tremolo, auto-pan |
| **Random** | A new value per note, bipolar (−1…+1) or unipolar (0…1) | Per-hit variation (Humanize) |
| **Velocity** | Note velocity, 0…1 | Brighter or longer hard hits |
| **Note** | Key distance from the slot's root, ±3 octaves → −1…+1 | Brighter high notes |
| **Macro 1 / 2** | The top-bar knobs, 0…1 | One knob for several targets, automation |

1. **Drag** a source's **`+`** and drop it on a knob or value. It is routed straight away, and the hint bar says what you are about to modulate.
2. Or **click** the `+` to enter **Route Mode**: every routable control glows. Drag a control to set its depth, and repeat for as many targets as you like. Press **Done**, press **Esc**, or click the waveform to leave.
3. Coloured rings around a knob show its routes. Drag a ring for depth, Alt-click to type a depth, double-click or right-click to clear it.

<details>
<summary>Targets and what 100 % depth means</summary>

| Target | Full-scale depth |
| --- | --- |
| Master Pitch | ±24 semitones |
| Start | +100 % of the trimmed length (set at note start) |
| Master Gain, Pan, Cutoff, Reso, Drive | The control's full range |
| Amp Attack / Decay / Release, Mod Env Decay | The control's full range |
| LFO Rate, LFO Depth | The control's full range |

Depth is bipolar: drag down for negative amounts. Several sources on one target add up.

</details>

### Humanize in one click

<p align="center">
  <img src="media/demo-humanize.gif" alt="Clicking Humanize, then repeated hits showing new Random values and moving modulation arcs" width="100%">
</p>

**Humanize** routes Random to Pitch (±1.5 st), Start (+3 %), Gain (±1.5 dB), Pan (±14 %) and Cutoff (±12 %). Every hit then sounds slightly different, and the Random card shows the history of rolls. Click it again to remove those routes. Your own routes stay.

---

## 7. Undo, Typed Values and the Adaptive Screen

<p align="center">
  <img src="media/demo-undo.gif" alt="Dragging Cutoff and Drive, then Undo twice and Redo once" width="100%">
</p>

- **Undo / Redo** (buttons, **Ctrl+Z**, **Ctrl+Shift+Z** or **Ctrl+Y**) cover knob moves, routing and slot edits, up to 24 steps. Undoing a removed slot reloads its sample from disk. Hover Undo to see how many steps are left.

<p align="center">
  <img src="media/demo-typein.gif" alt="Alt-clicking the Cutoff knob opens a value field" width="100%">
</p>

- **Alt-click** any knob, value or slot pill to type a number: `250`, `-6`, `1.5k`, `30L`. **Enter** applies it and **Esc** cancels.
- Controls you cannot use right now are dimmed: **Cutoff/Reso** while the filter is Off (touching one turns on Lowpass) and Amp **Release** in One-Shot.
- The hint bar always says what the control under the mouse does, including the shortcut.

---

## 8. Sound Design Recipes

<details>
<summary><strong>Recipe 1:</strong> Footsteps that never machine-gun (<code>Shuffle</code> + <code>Humanize</code>)</summary>

1. Record or pick 4–8 steps on one surface. Trim each item tightly on the Timeline.
2. Select them and run **Create from selection**.
3. Leave **Shuffle** on, click **Humanize**, and set **Vel>Amp** to 50 % so soft notes are quieter.
4. Drive it from a MIDI footstep pattern. For a second surface, make a second instance.

</details>

<details>
<summary><strong>Recipe 2:</strong> Weapon foley with soft and hard hits (<code>Velocity</code> + Velocity → Cutoff)</summary>

1. Load slots ordered soft → hard. Switch **Slot Mode** to **Velocity**.
2. Drag **VELOCITY**'s `+` onto **Cutoff** and drag the ring up about 30 % so hard hits are brighter.
3. Lower **Vel>Amp** to 20–30 % because the layers already carry the dynamics.

</details>

<details>
<summary><strong>Recipe 3:</strong> One-file impact kit (<code>Key Map</code> + Keytrack off)</summary>

1. Split one long impact recording into hits on the Timeline, and fade each slice.
2. **Create from selection**, switch to **Key Map**, click **Spread roots from C4**.
3. Turn **Keytrack** off so every key plays its hit at original pitch. Drag roots apart to leave gaps.

</details>

<details>
<summary><strong>Recipe 4:</strong> Thick layered hit (<code>Stack</code> + per-slot trims)</summary>

1. Put a transient, a body and a tail in three slots, and set **Slot Mode** to **Stack**.
2. Trim each slot on the waveform and balance them with the slot **Gain** pills.
3. Add **Drive** 15–25 % and route **Random** to **Pitch** lightly (±0.5 st) for variation.

</details>

<details>
<summary><strong>Recipe 5:</strong> Living ambience loop (<code>Loop</code> + LFO)</summary>

1. Load one ambience loop and set **Play Mode** to **Loop**. Set the loop flags on a seamless region.
2. Route **LFO** (Sine, 0.1–0.3 Hz) to **Cutoff** and **Pan** with small depths.
3. Hold a long note, or automate **Macro 1** routed to Cutoff for scene changes.

</details>

<details>
<summary><strong>Recipe 6:</strong> Pitched UI blips (<code>Keytrack</code> + Random + Note)</summary>

1. Load one short blip, leave **Keytrack** on and set its **Root**.
2. Route **Random** to **Pitch** (±2 st) and **Note** to **Cutoff** so higher notes are brighter.
3. Play a scale for a family of related UI sounds.

</details>

<sub>[← Overview](../README.md) · [Shortcuts, Reference & FAQ →](REFERENCE.md)</sub>
