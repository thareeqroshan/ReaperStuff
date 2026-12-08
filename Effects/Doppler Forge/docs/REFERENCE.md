# Doppler Maker — Shortcuts, Reference & FAQ

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)

Quick-lookup reference for **Doppler Maker v1.0**. Shortcuts are shown up front; expand any section below for parameter ranges, preset coordinates, scripting hooks, and troubleshooting.

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Vector Radar** | Left-drag `[S]`, `[C]`, `[E]`, or Listener | Move Start, Curve, End, or Listener handle |
| | `Shift` + Click anywhere on radar *(Modes 0–2)* | Immediately grab and drag Curve handle `[C]` |
| | Left-drag anywhere *(Live Fly mode)* | Perform real-time orb flight around the Listener |
| | Left-drag Listener icon *(Live Fly mode)* | Reposition Listener without leaving Live Fly |
| **Rotary Knobs** *(Card B)* | Drag up/down · `Shift` + drag | Adjust value · Fine adjustment |
| | Right-click | Reset knob to default value |
| **Horizontal Bars** *(Width, Skew, Gain)* | Drag left/right · Right-click | Adjust value · Reset to default |
| **Top Bar** | Click **`MUTATE`** · **`LAUNCH FLYBY`** | Randomize trajectory & physics · Trigger preview / one-shot pass |
| **MIDI Input** *(One-Shot mode)* | Note-On | Trigger pass, scale exciter velocity, tune `Eng Saw` / `Sci-Fi` pitch |

---

## Detailed Reference

<details>
<summary><strong>Parameter Ranges & Defaults</strong> (all 23 automatable parameters)</summary>

| Param | Name | Range | Default | Note |
| :-: | --- | --- | :-: | --- |
| 0 | **Motion Mode** | `Timeline Apex`, `Loop / Free`, `One-Shot Trigger`, `Live Mouse Fly` | `Timeline Apex` | Locks CPA to `Apex Time` by default |
| 1 | **Apex Time (s)** | `0.000` – `3600.000 s` | `2.000 s` | Timeline CPA target in `Timeline Apex` |
| 2 | **Pass Duration (s)** | `0.20` – `16.00 s` | `2.40 s` | Total Start-to-End pass duration |
| 3 | **Doppler Scale (%)** | `0%` – `250%` | `100%` | Scales physical `d / 343 m/s` propagation delay |
| 4 | **Stage Radius (m)** | `8.0` – `120.0 m` | `40.0 m` | Physical meter radius of outer radar ring |
| 5 | **Distance Rolloff (%)** | `0%` – `200%` | `100%` | Inverse-square attenuation exponent |
| 6 | **Air Absorption (%)** | `0%` – `200%` | `100%` | Distance + rear-head 12 dB/oct LPF (`380 Hz – 20.5 kHz`) |
| 7 | **Stereo Width (%)** | `0%` – `150%` | `100%` | Azimuth panning depth + binaural micro-ITD (`±0.32 ms`) |
| 8 | **Source Height (m)** | `0.1` – `20.0 m` | `1.8 m` | Elevation above ground (Listener ears at `1.65 m`) |
| 9 | **Ground Bounce (%)** | `0%` – `100%` | `35%` | Ground-plane reflection tap (3.2 kHz LPF) |
| 10 | **Audition Exciter** | `Pass Input`, `Jet / Whoosh`, `Engine Saw`, `Sci-Fi Pulse` | `Pass Input` | Built-in exciter summed with track input |
| 11 | **Flight Preset** | `Classic Flyby` … `Hover-Dart` (`0..7`) | `Classic Flyby` | Loads preset coordinates, skew & height |
| 12 | **Output Gain (dB)** | `-24.0` – `+18.0 dB` | `0.0 dB` | Post-acoustic gain before soft-knee ceiling |
| 13–14 | **Start X / Y** | `X: -1.2..1.2` · `Y: -1.0..1.0` | `-0.85, 0.10` | Normalized start coordinates |
| 15–16 | **Curve X / Y** | `X: -1.2..1.2` · `Y: -1.0..1.0` | `0.00, 0.07` | Normalized apex/curve control handle |
| 17–18 | **End X / Y** | `X: -1.2..1.2` · `Y: -1.0..1.0` | `0.85, 0.10` | Normalized end coordinates |
| 19–20 | **Listener X / Y** | `-0.85` – `+0.85` | `0.00, 0.00` | Normalized listener coordinates |
| 21 | **Speed Curve Skew** | `-1.00` – `+1.00` | `0.00` | `+` fast entry / slow exit · `-` slow entry / fast exit |
| 22 | **Instance ID** | `0` – `10000000` | *(auto)* | Assigned automatically on boot, saved with project |

</details>

<details>
<summary><strong>Flight Presets</strong> (all 8 built-in trajectory kernels)</summary>

| # | Preset | Path Shape | Skew | Height | Character |
| :-: | --- | --- | :-: | :-: | --- |
| 0 | **Classic Flyby** | Quadratic Bézier | `0.00` | `1.8 m` | Clean L→R symmetrical pass close across the front |
| 1 | **Swoop-In** | Quadratic Bézier | `+0.18` | `2.4 m` | High curved sweep dipping tightly past the Listener |
| 2 | **Orbit** | Polar Bézier | `0.00` | `1.7 m` | Smooth circular loop around the Listener |
| 3 | **Whip-Pan** | Bézier + apex warp | `0.00` | `1.5 m` | Fast whip concentrating maximum velocity across the apex |
| 4 | **Dive-Bomb** | Quadratic Bézier | `-0.32` | `6.5 m` | Accelerating high-altitude plunge pulling out to the right |
| 5 | **Ricochet** | Hyperbolic V-bounce | `+0.10` | `1.6 m` | Sharp angle deflection right off the `[C]` point |
| 6 | **Spiral** | Polar Bézier (~2 loops) | `0.00` | `2.2 m` | Multi-turn spiraling trajectory sweeping past center |
| 7 | **Hover-Dart** | Bézier + flutter warp | `0.00` | `1.9 m` | Fast approach, brief fluttering center hover, rapid dart away |

</details>

<details>
<summary><strong>Companion Script Hooks & Automation</strong> (<code>ExtState</code> section <code>"tRoshan_DopplerForge"</code>)</summary>

- **`variation_count`** (`"2"` – `"12"`, default `"4"`): Override how many variation tracks `Create flyby variations.lua` creates when a single item is selected.
- **`variation_seed`** *(integer)*: Pin the random seed for reproducible batch variation runs.
- **`silent`** (`"1"`): Suppress error message boxes in automated/batch scripts (writes errors to `last_error` instead).

</details>

<details>
<summary><strong>Installed Files</strong> (relative to REAPER Resource Path)</summary>

| Path | Purpose |
| --- | --- |
| `Effects/tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx` | Main `JS: Doppler Maker` plugin |
| `Scripts/tRoshan Scripts/Effects/Doppler Forge/tRoshan_Doppler Maker - Pin apex to cursor.lua` | Timeline apex pinning action |
| `Scripts/tRoshan Scripts/Effects/Doppler Forge/tRoshan_Doppler Maker - Create flyby variations.lua` | Batch L↔R flyby variation generator |
| `Scripts/tRoshan Scripts/Effects/Doppler Forge/Functions/Doppler Forge helper.lua` | Shared helper library (`@noindex`) |

</details>

---

## FAQ & Troubleshooting

<details>
<summary><strong>Why is there no sound when I click <code>LAUNCH FLYBY</code> on an empty track?</strong></summary>

By default **Audition Exciter** is set to **`Pass In`** (processes incoming track audio only). Switch it to **`Jet Noise`**, **`Eng Saw`**, or **`Sci-Fi`** in Card C to audition passes on an empty track — then switch back to **`Pass In`** once you add your own audio item.

</details>

<details>
<summary><strong>Why does my pass sound quiet or already finished when I press Play?</strong></summary>

In **`Timeline Apex`** mode, the orb crosses the apex at **`Apex Time`** (default `2.00 s`). If your audio item sits later on the timeline (for example at `0:45`), select the item, place the Edit Cursor or item Snap Offset on your apex frame, and run **`Script: tRoshan_Doppler Maker - Pin apex to cursor.lua`** — or switch to **`Loop / Free`** while designing.

</details>

<details>
<summary><strong>Can I hear extreme pitch shifts without delay-line clicks or artifacts?</strong></summary>

Yes. Doppler Maker uses 4-point cubic Hermite interpolation, clamps per-sample delay slew below Mach 1 (`0.24× – 3.10×` pitch ratio) so it never reverses time in the buffer, and applies an automatic 18 ms dual-tap crossfade on seeks, loop wraps, and one-shot retriggers.

</details>

<details>
<summary><strong>How do I keep custom radar handles when reloading a REAPER project?</strong></summary>

Custom `[S]`, `[C]`, `[E]`, and Listener positions are saved automatically with the project without being overwritten by the selected Flight Preset on reload.

</details>

<details>
<summary><strong>Why does the telemetry freeze when REAPER is unfocused?</strong></summary>

REAPER closes its audio device when stopped and unfocused by default (`Preferences › Audio › Close audio device when stopped and application is inactive`). Clicking back into REAPER or starting playback resumes live meters and previews immediately.

</details>

---

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)
