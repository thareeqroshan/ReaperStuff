# LFO Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

**Jump to:** [Linking & Controlling FX](#1-linking--controlling-fx) · [The 6 Modes](#2-the-six-modes) · [Cross-LFO Modulation](#3-cross-lfo-modulation) · [Clock, Sync & Views](#4-clock-sync--views) · [Recipes](#5-sound-design-recipes)

---

## 1. Linking & Controlling FX

LFO Maker drives any plugin parameters on the **same track** using REAPER's native Parameter Modulation.

<p align="center">
  <img src="media/demo-linking-workflow.gif" alt="Linking LFO Maker to ReaEQ Band 2 Frequency and adjusting Depth and Base live" width="100%">
</p>

- **Touch & Add:** Wiggle any plugin knob on the track (e.g., `ReaEQ › Freq-Band 2`), then click **`+ Add`** in Destinations. *(Or click **`+ Add parameter`** first to learn the next knob you move.)*
- **Depth & Base:** Drag **Depth** (`-100%..+100%`, left of center inverts) for sweep range and **Base** for the resting value. Hover any destination row to show *its* real units (`Hz`, `dB`, `ms`) on the main graph axis.
- **Many targets per LFO:** Keep adding knobs across EQs, delays, compressors, or synths — a single lane can drive dozens of parameters simultaneously.

<details>
<summary>Link service, Mute, and manual linking details</summary>

<p align="center">
  <img src="media/link-service-off.png" alt="Destinations callout when Link service is stopped" width="100%">
</p>

- **Starting / stopping:** Run **`LFO Maker - Link service.lua`** from REAPER's Action List when you want to add or edit links in the window (or save Envelope presets). Click **Stop** in the Destinations header anytime — existing links keep working natively in REAPER.
- **One service for every Maker:** the action starts the **Maker Service**, which runs LFO Maker's and Macro Maker's link services together. Stop in any Maker window stops all of it.
- **Auto-start (optional):** Say Yes when the Maker Service first asks, or toggle **`Script: tRoshan_Maker Service - Start with REAPER.lua`** to start it automatically via `Scripts/__startup.lua`.
- **Mute (power icon):** Rests the parameter cleanly at its **Base** while remembering your **Depth** (clicking `×` removes the link).
- **Manual link (no script):** Open REAPER's **Param › Parameter modulation › Link from MIDI or FX parameter** and pick **LFO Maker › Out 1..Out 8**.
- **Formula:** `value = clamp(Base + Depth × LFO, 0, 1)`.

</details>

### Honest Warnings & One-Click Fixes

LFO Maker flags common REAPER modulation issues in amber and fixes them in one click:

<p align="center">
  <img src="media/destinations-warnings-fixes.png" alt="Faster than parameter updates badge, Move LFO up fix, and Clips Fit fix" width="100%">
</p>

| Warning | Meaning | Fix |
| --- | --- | --- |
| **`1 block late · Move LFO up`** | The target FX is *above* LFO Maker in the chain, adding 1 audio block of delay. | Click **`Move LFO up`** — repositions LFO Maker safely with all links intact. |
| **`Clips · Fit`** | The sweep pushes past `0%` or `100%` (marked by an amber cap on the Base bar). | Click **`Fit`** — sets the maximum Depth that stays cleanly inside range. |
| **`Faster than parameter updates`** | Cycle/step is shorter than 4 REAPER audio blocks, losing waveform detail. | Lower buffer size, slow the LFO, or add **Slew**. |

---

## 2. The Six Modes

Every lane switches freely between six modes and **stashes** each mode's settings automatically when you switch away.

### Whoosh
Built for pass-bys, swells, risers, and organic non-repeating sweeps.

<p align="center">
  <img src="media/mode-whoosh.png" alt="Whoosh mode sweeping ReaEQ Frequency with hover readout bubble" width="100%">
</p>

<details>
<summary>Whoosh controls & variation</summary>

- **Shape (`Single` / `Double` / `Mixed`):** One peak, twin peaks with a mid-dip, or a seeded mix per pass.
- **Length / Gap / Peak at (`5–95%`) / Curve (`-100..+100`):** Set duration, rest between passes, climax position, and exponential vs rounded acceleration.
- **Variation (`Peak`, `Length`, `Position`, `Gap`, `Curve`) + `Seed` die:** Randomizes every pass deterministically around a fixed grid (never drifts). Click the die to roll a new sequence.

</details>

---

### Random
Smooth analog drift to crisp stepped Sample & Hold — deterministic and repeatable on the timeline.

<p align="center">
  <img src="media/mode-random.png" alt="Random mode driving ReaComp Threshold" width="100%">
</p>

<details>
<summary>Random controls</summary>

- **Rate (`0.05–20 Hz` or synced):** How often new random targets arrive.
- **Smooth (`0–100%`):** `0%` = stepped Sample & Hold · `100%` = continuous cosine glide.
- **Timing & Jump (`0–100%`):** `Timing` jitters cycle duration without drift; `Jump` blends slow wandering (`0%`) with fresh independent jumps (`100%`).

</details>

---

### Envelope & Presets
Interactive 2–20 point curve editor with per-segment bending, `One-shot` mode, and a shared preset library.

<p align="center">
  <img src="media/demo-envelope-editing.gif" alt="Adding breakpoints, curving handles, and loading a preset in Envelope mode" width="100%">
</p>

- **Click** to add a point · **Drag** to move (`Ctrl` snaps to `1/16` & `5%`) · **Double/Right-click** a point to delete.
- **Drag midpoint handles** to bend segments (`Double-click` resets to straight).
- **Right-click empty space** for built-in shapes (`Whoosh`, `Rise`, `Fall`, `Triangle`, `Gate`), `Flip`/`Reverse`, and shared **Presets**.

<details>
<summary>Envelope settings, GAP hold & shared preset library</summary>

<p align="center">
  <img src="media/mode-envelope.png" alt="Envelope editor with GAP region and hover readout" width="100%">
</p>
<p align="center">
  <img src="media/envelope-presets-menu.png" alt="In-window Envelope menu with Load preset submenu expanded" width="100%">
</p>

- **Length / Gap:** Shaded `GAP` holds the final breakpoint's level before looping.
- **Play (`Loop` / `One-shot`):** One-shot plays once and holds at the end (restarts on play start or MIDI note).
- **Variation (`Level`, `Time`):** Randomizes point heights (shown as a live ghost curve) and cycle timing.
- **Shared Presets** *(needs Link service)*: Saved to `Data/LFO Maker/envelope presets.txt` in REAPER's resource folder (up to 64 presets, available in every project, undoable with `Ctrl+Z`).

</details>

---

### Wave
Classic cyclic waveforms with horizontal `Width` morphing and vertical `Bend` shaping.

<p align="center">
  <img src="media/mode-wave.png" alt="Wave mode sculpted Sine wave driving ReaDelay Feedback" width="100%">
</p>

<details>
<summary>Wave controls</summary>

- **Wave (`Sine`, `Triangle`, `Saw up`, `Saw down`, `Square`):** Click an icon or scroll wheel over the strip.
- **Rate / Phase (`0–360°`):** Oscillation speed and cycle start offset.
- **Width (`2–98%`):** Pulse width on Square; skews half-cycle symmetry on Sine, Triangle, and Saw.
- **Bend (`-100..+100`):** Curves output height (pinched spikes vs saturated domes).
- **Variation (`Rate`, `Depth`):** Subtle per-cycle speed and amplitude life.

</details>

---

### Steps
Paintable **1–32 step** rhythmic modulation sequencer with `Glide`, `Swing`, `Skip`, and instant transforms.

<p align="center">
  <img src="media/demo-steps-painting.gif" alt="Painting step levels by dragging and flipping the pattern live" width="100%">
</p>

- **Click or drag** across bars to paint (`Ctrl` snaps to `5%`, **double-click** resets a step to `50%`).
- **Hover** anywhere on the graph to see all numeric step values and the linked parameter value.
- **Right-click** for instant patterns (`Ramp up/down`, `Triangle`, `Alternate`, `Random`, `All 50%`) and transforms (`Flip`, `Reverse`, `Shift left/right`).

<details>
<summary>Steps controls (Glide, Swing, Skip)</summary>

<p align="center">
  <img src="media/mode-steps.png" alt="Steps mode 16-step sequence showing Glide curve, Swing, and step readouts" width="100%">
</p>

- **Steps (`1–32`) & Step length (`0.02–5 s` or synced):** Try odd step counts (`5`, `7`, `11`) for evolving polyrhythms.
- **Glide (`0–100%`):** Smooth cosine portamento between steps (previewed as the bright overlaid curve).
- **Swing (`0–75%`):** Delays odd steps (2, 4, 6…) — bar widths shift visually to match.
- **Skip (`0–100%`):** Probability a step holds the previous step's value instead of jumping.

</details>

### Follow
The lane follows the **level of a sound** instead of drawing a shape: the louder the sound, the higher the lane (or the lower, with **Duck**). Use it for ducking, a filter that opens with the drums, or anything that should "follow the engine".

<p align="center">
  <img src="media/demo-follow.gif" alt="A Follow lane tracking drum hits, then switched to Duck and given a longer release" width="100%">
</p>

- **Listen to `Track`** follows the audio coming into LFO Maker on inputs **1/2** (the track itself). Put LFO Maker **after** the sound you want to follow.
- **Listen to `Sidechain`** follows inputs **3/4**. Give the track 4 channels, then send another track to channels 3/4 (track **Routing › Add new send**, audio `1/2 → 3/4`). LFO Maker's window header shows **4 in 2 out**; its pins map inputs 3/4 to track channels 3/4 by default.
- The audio **passes through untouched**: LFO Maker never changes the sound on the track.
- The graph shows what the lane did, up to now (there is no future to draw). In the one-lane view the playhead sits near the right edge, so most of the graph is history.

<details>
<summary>Follow controls (Attack, Release, Gain, Floor, Rise / Duck)</summary>

<p align="center">
  <img src="media/mode-follow.png" alt="Follow mode: the level of drum hits as a live graph, with the Follow controls below" width="100%">
</p>

- **Attack (`0.1–500 ms`):** How fast the lane rises when the sound gets louder. Short values catch every transient; `20–50 ms` feels smoother.
- **Release (`5–5000 ms`):** How fast it falls when the sound gets quieter. `100–300 ms` pumps with a beat; `1–2 s` gives slow, breathing ducking.
- **Gain (`−24…+24 dB`):** Boosts or cuts the level before it is measured. Raise it for quiet sources so the lane reaches **High**.
- **Floor (`−72…−6 dB`):** The level that counts as silence. The lane maps **Floor → 0 dB** onto **Low → High** (in dB, so it moves the way you hear it). A higher floor ignores quiet tails and noise.
- **Rise / Duck:** **Rise** goes up with the level; **Duck** goes down (silence = **High**, loud = **Low**).
- **Slew** and **Low / High** work as in every mode. Follow has no randomness, so there is no **Seed**, and **Sync** has no effect.

</details>

> **Timing:** a Follow lane is one audio block behind the sound (about 10–20 ms at usual buffer sizes), because REAPER moves linked parameters once per block. Follow lanes also can't be computed ahead, so a lane whose **Rate** follows a Follow lane runs freely rather than locked to the timeline, and offline renders follow the sound as it plays in the render.

---

## 3. Cross-LFO Modulation

Route any LFO to shape another LFO's **Rate**, **Depth**, or **Offset** — runs completely inside `JS: LFO Maker` with **no Link service required**.

<p align="center">
  <img src="media/demo-cross-lfo-mod.gif" alt="Routing LFO 1 to modulate LFO 2 Rate and Depth live" width="100%">
</p>

1. Select your source LFO and click **`Modulate LFO`** in Destinations.
2. Click **`Rate`**, **`Depth`**, or **`Offset`** on any target row (or **`+ New LFO`** to add and route one in a single click).
3. Adjust the bipolar **Amount** slider in Destinations — click the colored chips (`Rate ← LFO 1`) on the target's graph anytime to jump back to its modulator.

<details>
<summary>Modulate LFO panel, graph chips & exact behavior</summary>

<p align="center">
  <img src="media/modulate-lfo-panel.png" alt="In-window Modulate LFO routing panel" width="100%">
</p>
<p align="center">
  <img src="media/modulate-lfo-chips.png" alt="Target LFO showing Rate, Depth, and Offset chips on a Timeline-locked waveform" width="100%">
</p>

- **Rate (default `+33%`):** Multiplies clock speed by $2^{3 \cdot \text{amount} \cdot v}$ (`+33%` ≈ `×2`, `+100%` = `×8`, `-100%` = `×0.125`). **Exact on Timeline** across seeks and offline renders!
- **Depth (default `+100%`):** Scales movement above the target's `Low` value (`+` opens when modulator rises; `-` ducks when modulator rises).
- **Offset (default `+50%`):** Shifts output by `amount × modulator` (clamped `0–100%`).
- **Colored dots & loops:** A small colored dot on a panel toggle shows another LFO currently owns that slot (clicking takes it over). Mutual feedback loops between LFOs are supported and deterministic.

</details>

---

## 4. Clock, Sync & Views

| Trigger (Top-Right) | Behavior | Best For |
| --- | --- | --- |
| **Timeline** *(default)* | Follows project time/beats identically from any play position, seek, loop, or render. Holds at edit cursor while stopped. | Mixing, sound design to picture, guaranteed matching renders. |
| **Free** | Runs continuously even when stopped. Synced lanes lock to the bar grid on play. | Live sound design, auditioning patches without pressing Play. |
| **MIDI** | Restarts all lanes sample-accurately on incoming MIDI Note-On (notes pass through). Put LFO Maker before your synth. | Per-note synth modulation, plucked envelopes, keyboard performance. |

- **Tempo Sync (`♪ Sync`):** Per-lane toggle switching time/rate knobs into 18 musical note values (`1/64` to `8/1`, incl. triplets & dotted). Original seconds/Hz values are restored when turned off.
- **All-Lanes View:** Click **All lanes** to monitor and edit every active lane together on one shared timeline:

<p align="center">
  <img src="media/demo-all-lanes-sync.gif" alt="All-Lanes tempo-synced view switching settings below a shared timeline" width="100%">
</p>

<details>
<summary>Lane rail menu, Range inversion & Slew</summary>

<p align="center">
  <img src="media/lane-context-menu.png" alt="In-window right-click lane context menu" width="100%">
</p>

- **Right-click any lane** in the rail for `Copy LFO`, `Paste into LFO` (copies all 5 modes, envelopes, steps & incoming cross-mods), `New seed`, `Reset LFO`, and `Remove LFO` (unlinks its FX).
- **Invert any LFO:** Drag **`Low` above `High`** in the Range box to flip the waveform upside down.
- **Slew (`off` – `2000 ms`):** Smooth one-pole lag filter applied after Range and Depth/Offset modulation — great for rounding Square waves or fast Steps.

</details>

---

## 5. Sound Design Recipes

Expand any recipe to build it in under a minute:

<details>
<summary><strong>Recipe 1:</strong> Sci-Fi Whoosh Pass-By (<code>ReaEQ</code> + <code>ReaDelay</code>)</summary>

1. Put **JS: LFO Maker → ReaEQ → ReaDelay** on a noise/pad track.
2. **LFO 1 (`Whoosh`):** `Shape = Mixed`, `Length = 2.2 s`, `Gap = 0.35 s`, `Peak at = 62%`, `Curve = +44`, Variations `20–30%`.
   - Link **LFO 1** to **`ReaEQ › Freq-Band 2`** (`Base` ~200 Hz, `Depth +65%`) *and* **`ReaDelay › 1: Lowpass`** (`Depth +55%`).
3. **LFO 2 (`Random`):** `Rate = 2 Hz`, `Smooth = 65%` → link to **`ReaEQ › BW-Band 2`** (`Depth +30%`).
4. Click the **Seed** die until you love the passes — **Timeline** locks them identically for renders.

</details>

<details>
<summary><strong>Recipe:</strong> Sidechain Ducking Without a Compressor (<code>Follow</code> + <code>ReaEQ</code> or <code>Volume</code>)</summary>

1. On the pad track, set **4 channels**, then send the kick track to channels **3/4**.
2. Put **JS: LFO Maker** on the pad track, followed by **ReaEQ** (or **JS: Volume Adjustment**).
3. **LFO 1 (`Follow`):** `Listen to = Sidechain`, `Move = Duck`, `Attack = 5 ms`, `Release = 250 ms`, `Floor = −40 dB`, `Low = 20%`, `High = 100%`.
4. Link **LFO 1** to the volume (or to a low-shelf gain): the pad dips on every kick and breathes back in.

</details>

<details>
<summary><strong>Recipe 2:</strong> Breathing Tempo-Synced Filter Groove (<code>Steps</code> + <code>Wave</code> Depth Mod)</summary>

1. Put **JS: LFO Maker → ReaEQ** (Band 2 resonant peak).
2. **LFO 1 (`Steps`):** Enable `♪ Sync`, `Steps = 16`, `Step length = 1/16`, `Glide = 25%`, `Swing = 20%`. Paint an accented rhythm and link to **`ReaEQ › Freq-Band 2`**.
3. **LFO 2 (`Wave`):** Enable `♪ Sync`, `Sine`, `Rate = 4/1`, `Low = 15%`, `High = 100%`.
4. On **LFO 2**, click **`Modulate LFO`** → toggle **`LFO 1 › Depth`** (`Amount = +85%`). Your 16th-note filter rhythm now swells open and closed over every 4 bars.

</details>

<details>
<summary><strong>Recipe 3:</strong> Reusable Sidechain Pump Preset (<code>Envelope</code> + <code>Sync</code>)</summary>

1. Put **JS: LFO Maker → volume/gain plugin** (or `ReaEQ › Global Gain`).
2. **LFO 1 (`Envelope`):** Enable `♪ Sync`, `Length = 1/4`, `Gap = 0`, `Low = 0%`, `High = 100%`.
3. Drag start point to `0%`, end point to `100%`, add a short hold near `t = 0.05` at `0%`, and bend the rise handle for a punchy curve.
4. Right-click empty space → **`Save as preset…`** → **`Sidechain Pump`**. Reuse it in one click in any project!

</details>

<details>
<summary><strong>Recipe 4:</strong> MIDI-Triggered Accelerating Filter Burst (<code>Envelope</code> → <code>Wave</code> Rate)</summary>

1. Put **JS: LFO Maker → Synth → ReaEQ** and set Trigger (top-right) to **`MIDI`**.
2. **LFO 1 (`Envelope`):** `Length = 2.0 s`, `Play = One-shot`, right-click → **`Rise`**, bend curve downward.
3. **LFO 2 (`Wave`):** `Sine`, `Rate = 1.5 Hz` → link to **`ReaEQ › Freq-Band 2`**.
4. On **LFO 1**, click **`Modulate LFO`** → toggle **`LFO 2 › Rate`** (`Amount = +75%`). Every MIDI note restarts both lanes and accelerates cleanly from `1.5 Hz` to `~7 Hz`.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)
