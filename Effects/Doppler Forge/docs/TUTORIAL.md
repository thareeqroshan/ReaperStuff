# Doppler Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

**Jump to:** [Timeline Apex Sync](#1-timeline-apex--frame-accurate-sync) · [Motion Modes & Live Fly](#2-motion-modes--live-mouse-fly) · [Flight Presets & Shaping](#3-flight-presets--trajectory-shaping) · [Acoustics & Exciters](#4-physics-acoustics--audition-exciters) · [Companion Actions](#5-companion-actions--batch-variations) · [Recipes](#6-sound-design-recipes)

---

## 1. Timeline Apex & Frame-Accurate Sync

Most Doppler plugins start moving when playback starts — which breaks every time you hit Play from a different bar or shorten a clip. **Doppler Maker** defaults to **Timeline Apex**, anchoring the trajectory's **Closest Point of Approach (CPA)** directly to **`Apex Time`** on REAPER's project clock.

<p align="center">
  <img src="media/hero-overview.gif" alt="Timeline-locked flyby pass with blue-to-red Doppler shift and apex reticle" width="100%">
</p>

- **Automatic CPA solver:** Whenever you drag `[S]`, `[C]`, `[E]`, or the Listener, Doppler Maker solves the exact Closest Point of Approach (`APEX` emerald diamond on the radar and vertical emerald line on the S-curve scope).
- **Exact from anywhere:** Starting playback 1 second before `Apex Time` or 10 seconds before `Apex Time` — or rendering stems offline — lands the exact same peak at the exact same frame (`APEX LOCKED` lights up in emerald within `±1.2` frames at 24 fps).
- **Stopped preview:** While REAPER's transport is stopped in `Timeline Apex`, clicking **`LAUNCH FLYBY`** runs a local preview pass without moving your timeline or altering `Apex Time`. Starting REAPER playback hands control right back to the timeline.

---

## 2. Motion Modes & Live Mouse Fly

| Mode | How It Triggers | Great For |
| --- | --- | --- |
| **Timeline Apex** | Follows REAPER `play_position` around `Apex Time` | Syncing pass-bys to picture cuts, impacts, and deterministic renders |
| **Loop / Free** | Runs continuously (`u = 0 → 1`) with an 18 ms wrap crossfade | Tweaking `Doppler`, `Span Rad`, `Height`, and `Air LPF` continuously |
| **One-Shot** | Fires once on **`LAUNCH FLYBY`** or MIDI Note-On (passes MIDI through) | MIDI-triggered swings, projectiles, and playable whooshes |
| **Live Fly** | Drag anywhere on the radar to fly the orb around the Listener in real time | Expressive hand-performed passes, erratic drones, hovering insects |

<details>
<summary>Tips for One-Shot MIDI & Live Mouse Fly</summary>

- **MIDI in One-Shot mode:** Incoming Note-On messages trigger a pass, scale built-in exciter level from velocity (`35–100%`), and tune `Engine Saw` / `Sci-Fi Pulse` pitch directly to the MIDI note. All MIDI passes through cleanly to downstream plugins.
- **Live Mouse Fly:** Pointer coordinates are smoothed with a 71 ms kinetic filter so fast flicks produce clean, physical Doppler pitch sweeps without zipper noise. You can still reposition the **Listener** directly in Live Fly mode by clicking inside the Listener icon.

</details>

---

## 3. Flight Presets & Trajectory Shaping

Every trajectory is defined by four handles on the vector radar (**Start `[S]`**, **Curve `[C]`**, **End `[E]`**, and **Listener**) plus **`Speed Skew`** (`-100%..+100%`), which warps travel speed along the pass without changing the path shape.

<p align="center">
  <img src="media/demo-presets-mutate.gif" alt="Cycling through all 8 Flight Presets and MUTATE random trajectories" width="100%">
</p>

- **Drag `[S]`, `[C]`, `[E]` or Listener:** Reshape any path live; hold **`Shift`** and click anywhere on the radar to grab `[C]` immediately without hunting for the handle.
- **8 Flight Presets:**
  - **Quadratic Bézier passes:** `Flyby`, `Swoop-In`, `Whip-Pan` (concentrated high-speed whip across apex), `Dive-Bomb` (elevated `6.5 m` descent), and `Hover-Dart` (fast entry, brief center hover with flutter, fast exit).
  - **Polar passes around the Listener:** `Orbit` (smooth ~1-loop circular pass) and `Spiral` (~2-revolution spiraling pass).
  - **Sharp corner pass:** `Ricochet` (hyperbolically smoothed V-bounce off `[C]`).

<details>
<summary>Visual gallery: Swoop-In, Orbit, Ricochet & Dive-Bomb</summary>

<p align="center">
  <img src="media/preset-swoop-in.png" alt="Swoop-In asymmetric curved pass with positive Speed Skew" width="100%">
</p>
<p align="center">
  <img src="media/preset-orbit.png" alt="Orbit circular pass around Listener using Sci-Fi Pulse exciter" width="100%">
</p>
<p align="center">
  <img src="media/preset-ricochet.png" alt="Ricochet V-bounce trajectory using Engine Saw exciter" width="100%">
</p>
<p align="center">
  <img src="media/preset-dive-bomb.png" alt="Dive-Bomb elevated descent with 60% ground bounce" width="100%">
</p>

</details>

---

## 4. Physics, Acoustics & Audition Exciters

Doppler Maker computes real 3D distances (`Stage Radius` × 2D coordinates plus `Source Height` relative to a `1.65 m` listener ear height):

- **`Doppler` (`0–250%`):** Scales physical propagation delay (`d / 343 m/s`). `100%` is real-world acoustics; push to `140–200%` for exaggerated cinematic whooshes or lower to `40–70%` for subtle natural movement.
- **`Span Rad` (`8–120 m`):** Scales the entire radar radius in meters. Larger spans raise velocities (stronger Doppler shift and deeper far-field attenuation) over the same `Pass Duration`.
- **`Rolloff` (`0–200%`) & `Air LPF` (`0–200%`):** Control inverse-square distance attenuation and the 12 dB/oct distance + rear-head pinna low-pass filter (`380 Hz – 20.5 kHz`).
- **`Height` (`0.1–20 m`) & `Bounce` (`0–100%`):** Models the ground-plane reflection via the method of images (`src_h + 1.65 m`), creating realistic comb-filtering sweeps as a low-flying source crosses overhead and approaches the ground.
- **`Stereo Width` (`0–150%`):** Controls equal-power azimuth panning and binaural micro-ITD (`±0.32 ms` per ear), while distant sources naturally narrow in M/S width as they recede.
- **Built-in Audition Exciters:** Switch from **`Pass In`** to **`Jet Noise`** (SVF pink noise + sub rumble), **`Eng Saw`** (detuned PolyBLEP saws + sub), or **`Sci-Fi`** (AM-pulsed 2-op FM) to design passes on an empty track or layer extra kinetic texture with your source audio (exciters sum with track input).

---

## 5. Companion Actions & Batch Variations

Both companion actions install automatically with Doppler Maker in REAPER's Action List:

### Pin Apex to Cursor
Run **`Script: tRoshan_Doppler Maker - Pin apex to cursor.lua`**:
1. Select an audio item on the timeline (or select/focus a track).
2. Place either the item's **Snap Offset** (`> 0.5 ms`, takes priority) or the **Edit Cursor** at your desired apex frame.
3. Run the action: it inserts or reuses Doppler Maker, sets **Motion Mode** to `Timeline Apex`, matches **Pass Duration** to the time selection (if active) or selected item span, and pins **Apex Time** to that frame in a single undo step.

### Create Flyby Variations
Run **`Script: tRoshan_Doppler Maker - Create flyby variations.lua`**:
- **One selected item:** Spawns **4** staggered variation tracks directly below the source (`0.40 s` gap between items), alternating L→R and R→L across 6 trajectory archetypes (`Close Flyby`, `High Swoop`, `Whip-Pan`, `Dive-Bomb`, `Ricochet`, `Orbital Pass`) with varied stage radii, heights, Doppler scales, ground bounce, and skew.
- **Multiple selected items:** Spawns one variation track per item at each item's original timeline position.
- Every variation's `Apex Time` locks to its item's Snap Offset (or midpoint), and all spawned items stay selected so you can batch-render immediately.

---

## 6. Sound Design Recipes

<details>
<summary><strong>Recipe 1:</strong> Frame-Accurate Vehicle Pass-By to Picture</summary>

1. Drop a steady engine loop onto a track spanning the camera shot and drag the item's **Snap Offset** to the exact frame the car passes the camera.
2. Run **`Script: tRoshan_Doppler Maker - Pin apex to cursor.lua`**.
3. Pick **`Flyby`** or **`Swoop-In`**, set **`Span Rad = 45 m`**, **`Height = 1.2 m`**, **`Bounce = 45%`** (asphalt comb sweep), and **`Air LPF = 120%`**.
4. Nudge **`[C]`** closer to the Listener for a more intense apex surge; press Play from anywhere to verify the `APEX LOCKED` badge hits on the exact frame.

</details>

<details>
<summary><strong>Recipe 2:</strong> Sci-Fi Drone Orbiting the Player</summary>

1. Add **JS: Doppler Maker** to a synth drone or empty track with **`Audition Exciter = Sci-Fi`**.
2. Set **Motion Mode** to **`Loop / Free`**, pick **`Orbit`** (or **`Spiral`**), **`Duration = 3.6 s`**, **`Doppler = 135%`**, **`Stereo Width = 125%`**, and **`Height = 3.0 m`**.
3. Drag **`[C]`** slightly off-center so each revolution sweeps closer on one side and wider on the other.

</details>

<details>
<summary><strong>Recipe 3:</strong> Cinematic Arrow / Projectile Whip-Pan Batch</summary>

1. Select a short 0.8 s whoosh or air-burst item on the timeline.
2. Run **`Script: tRoshan_Doppler Maker - Create flyby variations.lua`** to create 4 staggered alternating L↔R passes in one undo step.
3. On any track you want extra snap, pick **`Whip-Pan`**, set **`Doppler = 175%`**, **`Duration = 0.9 s`**, and **`Bounce = 0%`**. Render all selected variation items as separate game assets.

</details>

<details>
<summary><strong>Recipe 4:</strong> Performing Organic Creature / Insect Flight (<code>Live Fly</code>)</summary>

1. Put a buzzing texture on a track with **JS: Doppler Maker** and switch the top bar to **`Live Fly`**.
2. Set **`Span Rad = 16 m`**, **`Doppler = 140%`**, **`Stereo Width = 130%`**, **`Rolloff = 130%`**.
3. Record track output (or touch-automate) while weaving the orb in tight figure-eights around the Listener icon.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)
