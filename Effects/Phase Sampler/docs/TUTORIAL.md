# Phase Sampler: Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts, Reference & FAQ →](REFERENCE.md)

This guide covers **Phase Sampler v1.3** from the first drop to finished, playable variation sets. Each section stands on its own.

---

## 1. Loading Samples

<p align="center">
  <img src="media/loaded-six-slots.png" alt="Six footstep and impact variations loaded as coloured slot tabs" width="100%">
</p>

There are three ways in, and all of them fill up to 16 slots:

| From | How | What carries over |
| --- | --- | --- |
| **Timeline items** | Select items, run **`Phase Sampler - Create from selection`** (new track) or **`Load selection into sampler`** (append to the selected track's sampler) | Item trim (start/end), fades, item and take gain, pan, pitch, reverse |
| **Media Explorer** | Select files, run either action *(needs js_ReaScriptAPI)* | Whole files |
| **Drag and drop** | Drop audio files onto the plugin window | Whole files, appended to the next empty slots |

**Create from selection** also names the track after the first sample, arms it for MIDI input and opens the plugin, so you can play right away.

**Trimmed slices are separate slots.** Cut one long recording into hits on the Timeline (split, trim, fade) and load the slices: each keeps its own start/end inside the same file.

### Editing a slot
- Click a **tab** to select a slot. **Left/Right** (or `[` `]`) steps through slots, and the strip scrolls when there are more tabs than fit.
- On the waveform, drag the **orange flags** to trim and the **amber dots** to set fades. A bubble shows the exact value while you drag.
- Press **Space**, double-click the waveform or click the **play button** to hear the selected slot at its root note. A single click on the waveform never plays, so trimming stays quiet.
- The slot row's **Gain**, **Tune** and **Root** pills change only this slot. Drag them, scroll over them, double-click to reset, or Alt-click to type.
- Click a tab's **LED** to mute that slot (it leaves the rotation). Hover a tab and click its **`x`** to remove it. With one sample loaded, a **Remove** button appears instead.

---

## 2. Variations That Never Repeat

Pick a **Multi-Sample Mode** from the dropdown in the sample header. It only appears once two or more samples are loaded.

| Mode | Behaviour | Use it when |
| --- | --- | --- |
| **Shuffle** | Plays every slot once in random order, then deals a new order. The first slot of a new round is never the last slot of the previous one | Default for footsteps, impacts, cloth, UI ticks |
| **Round Robin** | 1, 2, 3 … in slot order | You want a fixed, predictable alternation |
| **No-Repeat** | Random slot, never the previous one | Big sets where a full Shuffle round would feel patterned |
| **Random** | Pure random, repeats allowed | Beds and textures where repeats do not matter |
| **Stack** | All active slots at once | Layering a transient, a body and a tail into one hit |

Combine with **Play Mode**: **One-Shot** plays the whole slot regardless of note length. **Gate** releases on note-off. **Loop** and **Ping-Pong** loop until release, which is useful for engine or ambience loops.

---

## 3. Key Map: Put Slots on Keys

<p align="center">
  <img src="media/key-map.png" alt="Key Map keyboard with coloured zones and numbered root markers" width="100%">
</p>

In **Key Map** mode a keyboard appears under the waveform. Every slot has a **Root** note:

- A slot plays at original pitch on its root and **owns every key up to the next root**. Notes below the lowest root use the lowest slot.
- **Slots that share a root** become round-robin layers of that zone. Their marker shows the first slot number followed by `+`.
- **Drag a numbered root marker** to move it. **Right-click any key** to make it the root of the selected slot. **Click a key** to play it and select its slot.
- Freshly loaded samples all sit on C4. In that case the map lays them out as C4, C#4, D4 … in slot order, the wrapped repeats are drawn faint, and **`Spread roots from C4`** turns that layout into real roots in one click.

Turn **Keytrack** off to make every key play at original pitch (a drum-kit style map).

---

## 4. Velocity Layers

<p align="center">
  <img src="media/velocity-lanes.png" alt="Velocity lanes splitting 0-127 across six slots" width="100%">
</p>

**Velocity** mode splits 1–127 evenly across the active slots, in slot order: slot 1 is the softest layer. The lanes under the waveform show each split. Hover a lane to read its range, click to play and select it, and watch the marker follow incoming velocity. Order your slots soft to hard, or mute a slot to remove its lane.

---

## 5. Modulation: Drag to Route

<p align="center">
  <img src="media/route-mode.png" alt="Route Mode for the Random modulator with glowing target knobs and a Done button" width="100%">
</p>

Seven sources can modulate knobs: **Mod Env**, **LFO**, **Random** (new value per note), **Velocity**, **Note** (key position), **Macro 1** and **Macro 2**.

1. **Drag** a source's **`+`** and drop it on a knob or value. It is routed at once, and the hint bar says what you are about to modulate.
2. Or **click** the `+` to enter **Route Mode**: every routable control glows. Drag on a control to set its depth, and repeat for as many targets as you like. Press **Done**, **Esc**, or click the waveform to leave.
3. Coloured rings around a knob show its routes. Drag a ring for depth, Alt-click to type a depth, double-click or right-click to clear it.

**Humanize** (top bar) is a one-click Random preset: ±1.5 st pitch, +3% start, ±1.5 dB gain, ±14% pan and ±12% cutoff per hit. Click it again to remove those routes.

Routable targets: Master Pitch, Start, Master Gain, Pan, Cutoff, Reso, Drive, Amp Attack/Decay/Release, Mod Env Decay, LFO Rate and LFO Depth.

---

## 6. Typing Values, Undo and the Adaptive Screen

<p align="center">
  <img src="media/type-in.png" alt="Typing an exact cutoff value into an Alt-clicked knob" width="100%">
</p>

- **Alt-click** any knob, value or slot pill to type a number: `250`, `-6`, `1.5k`, `30L`. **Enter** applies it and **Esc** cancels.
- **Undo / Redo** (buttons, **Ctrl+Z**, **Ctrl+Shift+Z**) cover knob moves, routing and slot edits. Undoing a removed slot reloads its sample from disk.
- Controls you cannot use right now are dimmed: **Cutoff/Reso** while the filter is Off (touching one turns on Lowpass) and Amp **Release** in One-Shot.
- The hint bar at the bottom always says what the control under the mouse does.

---

## 7. Sound Design Recipes

| Recipe | Setup |
| --- | --- |
| **Footsteps that never machine-gun** | Load 4–8 steps · Shuffle · Humanize on · Vel>Amp 50% so soft notes are quieter |
| **Weapon foley with soft and hard hits** | Load slots soft → hard · Velocity mode · route **Velocity** to Cutoff (+30%) so hard hits are brighter |
| **One-file impact kit** | Split a long impact recording on the Timeline · Create from selection · Key Map · Spread roots · Keytrack off |
| **Thick layered hit** | Transient, body and tail in three slots · Stack · trim each tail on the waveform · Drive 15–25% |
| **Living ambience loop** | One loop · Play Mode **Loop** · route **LFO** (0.1–0.3 Hz) to Cutoff and Pan |
| **Pitched UI blips** | One blip · Keytrack on · route **Random** to Pitch (±2 st) and **Note** to Cutoff |

<sub>[← Overview](../README.md) · [Shortcuts, Reference & FAQ →](REFERENCE.md)</sub>
