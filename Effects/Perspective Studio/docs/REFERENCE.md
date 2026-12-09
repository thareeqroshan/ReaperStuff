# Distance Maker — Shortcuts, Reference & FAQ

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)

Quick-lookup reference for **Distance Maker v1.3**. Shortcuts are shown up front; expand any section below for parameter ranges, wall materials, spaces, worldizers, scenes, keyword rules, and troubleshooting.

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Anywhere** | `Ctrl+Z` · `Ctrl+Shift+Z` (or `Ctrl+Y`) | Undo · Redo (also the header buttons; the Audition panel is not recorded) |
| | `Space` | Play the test sound |
| | Hover anything | The hint bar at the bottom says what it does |
| **Stage** | Drag the **source** | Set distance & direction |
| | Drag the **listener (`L`)** · `Shift` + drag | Move the listener (the source stays put in the room) · Move both together |
| | Drag the **ring** around `L` | Turn the listener's head (`-180°..+180°`) |
| | Drag the **wall** · its **ends** | Move it · Stretch (`0.5–60 m`) and turn it |
| | Mouse wheel or `-` / `+` | Zoom (`6 m – 160 m` across) |
| **Distance graph** | Click or drag | Set the source's distance on the curve |
| **Sliders** *(Block, Length, game bed Level)* | Drag · wheel · double-click · `Alt`+click | Adjust (`Shift` fine) · Step · Reset · Type a value |
| **Pills** *(Min, Max, Drop, Air/Exp, Room, Shadow, Mix, Narrow, Wet, Out)* | Drag up/down · wheel · double-click · `Alt`+click | Adjust (`Shift` fine) · Step · Reset · Type a value |
| **Room / Worldizer** | Click | Open the menu of all 8 |
| **Header** | **`Dice`** · **A** / **B** · right-click **A/B** | Roll a new perspective · Switch perspectives · Copy this slot to the other |
| **Scene** | Click a scene · **`Custom`** · **`Save`** | Recall it · Recall your saved one · Save the current one as Custom |
| **Window edge** | Drag to resize | Zoom the whole interface: every control and all text grow with the window and stay sharp |

---

## Detailed Reference

<details>
<summary><strong>Parameter Ranges & Defaults</strong> (all 31 automatable parameters)</summary>

| Param | Name | Range | Default | Note |
| :-: | --- | --- | :-: | --- |
| 0 | **Perspective Scene** | `0:Custom` … `8:Underwater` | `2:Mid Room` | Recalls params 1..23 & 30 on change |
| 1–2 | **Source Distance / Azimuth** | `0.5–80 m` · `-180°..+180°` | `4.5 m, -38°` | Compass angle (`0°` = North, CW+) |
| 3–5 | **Listener X / Y / Facing** | `X ±40 m, Y ±25 m, ±180°` | `0.5, -3, 0°` | Compass facing (`0°` = North, CW+) |
| 6–9 | **Wall X / Y / Length / Angle** | `±60, ±40, 0.5–60 m, ±180°` | `4.2, 2.2, 3.6, 100°` | Math angle (`0°` = East, CCW+) |
| 10 | **Wall Material** | `Open` … `Underwater` (`0..6`) | `2:Wood Door` | Transmission loss, LPF & body resonance |
| 11 | **Occlusion Amount (%)** | `0%` – `100%` | `0%` | Manual override blend toward full wall occlusion |
| 12 | **Rolloff Curve** | `Log`, `Linear`, `S-Curve`, `Custom Exp` | `0:Log` | Distance attenuation law |
| 13–16 | **Min / Max Dist / Max Atten / Exp** | `0.5–20 m`, `2–80 m`, `6–80 dB`, `0.2–5` | `1, 40, 48, 2` | `Exp` replaces `Air` micro-slider when `Custom Exp` active |
| 17 | **Air Absorption (%)** | `0%` – `200%` | `100%` | Distance LPF + 5 kHz air high-shelf |
| 18–19 | **Space Type / Space Amount (%)** | `Dry` … `Tiled Bathroom` (`0..7`), `0–200%` | `2:Living Room, 100%` | Distance-driven ER + allpass + 4-line Hadamard FDN |
| 20–21 | **Worldizer Profile / Mix (%)** | `Off` … `Underwater` (`0..7`), `0–100%` | `0:Off, 100%` | Post-space spectral/saturation coloration |
| 22–23 | **Head Shadow / Far Narrowing (%)** | `0%` – `100%` each | `70%, 60%` | Off-ear LPF + 0.62 ms ITD / far M/S collapse |
| 24–25 | **Effect Mix (%) / Output Gain (dB)** | `0–100%` · `-24..+12 dB` | `100%, 0 dB` | Not overwritten by Perspective Scenes |
| 26–29 | **Test Signal / Voice Spam / Bed / Bed dB** | `0..3`, `0..1`, `0..3`, `-60..-12 dB` | `0, 0, 0, -36 dB` | Audition controls (not overwritten by Scenes) |
| 30 | **Stage View (m)** | `6.0` – `160.0 m` | `16.0 m` | Width of the stage view in metres |

</details>

<details>
<summary><strong>Wall Materials, Space Types & Worldizer Profiles</strong></summary>

### Wall Materials (`slider11`)
| # | Material | Loss | LPF | Body Resonance |
| :-: | --- | :-: | :-: | --- |
| 0 | **None / Open** | `0 dB` | `20 kHz` | — |
| 1 | **Glass Window** | `-14 dB` | `5.0 kHz` | `1800 Hz`, `+4 dB` (`Q 2.0`) |
| 2 | **Wood Door** | `-20 dB` | `1.5 kHz` | `260 Hz`, `+5 dB` (`Q 1.6`) |
| 3 | **Drywall** | `-26 dB` | `950 Hz` | `170 Hz`, `+6 dB` (`Q 1.4`) |
| 4 | **Concrete** | `-42 dB` | `380 Hz` | `95 Hz`, `+5 dB` (`Q 1.2`) |
| 5 | **Heavy Steel** | `-48 dB` | `300 Hz` | `140 Hz`, `+8 dB` (`Q 4.0`) |
| 6 | **Underwater / Submerged** | `-22 dB` | `650 Hz` | `420 Hz`, `+7 dB` (`Q 2.5`) |

### Space Types (`slider19`)
| # | Space | Size | RT60 | Damping | Predelay |
| :-: | --- | :-: | :-: | :-: | :-: |
| 0 | **Dry / Anechoic** | `0.50` | `0.20 s` | `6.0 kHz` | `0 ms` |
| 1 | **Small Room** | `0.55` | `0.45 s` | `7.0 kHz` | `2 ms` |
| 2 | **Living Room** | `0.80` | `0.70 s` | `6.0 kHz` | `4 ms` |
| 3 | **Hallway** | `1.25` | `1.50 s` | `5.0 kHz` | `6 ms` |
| 4 | **Large Hall** | `2.20` | `2.60 s` | `4.5 kHz` | `18 ms` |
| 5 | **Exterior** | `1.80` | `0.90 s` | `3.0 kHz` | `35 ms` |
| 6 | **Car Cabin** | `0.25` | `0.25 s` | `4.0 kHz` | `1 ms` |
| 7 | **Tiled Bathroom** | `0.60` | `1.30 s` | `9.0 kHz` | `2 ms` |

### Worldizer Profiles (`slider21`)
| # | Profile | Band (`HP – LP`) | Peak EQ | Saturation | Special |
| :-: | --- | :-: | --- | :-: | --- |
| 0 | **Off** | `20 Hz – 20 kHz` | flat | `0.00` | Bypassed |
| 1 | **Small Speaker** | `320 Hz – 7.0 kHz` | `2.2 kHz +6 dB` | `0.35` | — |
| 2 | **Phone / Radio** | `450 Hz – 3.4 kHz` | `1.5 kHz +5 dB` | `0.55` | — |
| 3 | **Car Cabin** | `35 Hz – 6.0 kHz` | `110 Hz +7 dB` | `0.10` | Cabin boom |
| 4 | **Helmet Comms** | `280 Hz – 4.2 kHz` | `1.15 kHz +9 dB` | `0.60` | High-Q nasal comms |
| 5 | **Megaphone / PA** | `600 Hz – 4.2 kHz` | `2.4 kHz +10 dB` | `0.90` | Heavy horn drive |
| 6 | **TV Next Room** | `160 Hz – 2.8 kHz` | `750 Hz +4 dB` | `0.15` | — |
| 7 | **Underwater** | `60 Hz – 700 Hz` | `320 Hz +7 dB` | `0.08` | `0.7 Hz` LPF wobble |

</details>

<details>
<summary><strong>Scene-Cut Keyword Matching</strong> (<code>Snap perspective to scene cuts.lua</code>)</summary>

Explicit scene numbers (`scene: 3`, `[4]`, `2 - ...`) match first. Otherwise marker/region names match case-insensitively in priority order:

| Scene | Matched Keywords |
| :-: | --- |
| **8 (Underwater)** | `underwater`, `submerg`, `aqua`, `dive`, `drown` |
| **7 (Helmet / Comms)** | `helmet`, `comm`, `radio`, `visor`, `walkie`, `intercom`, `suit` |
| **6 (Car Cabin)** | `car`, `cabin`, `vehicle`, `truck`, `cockpit`, `sedan` |
| **5 (Distant Exterior)** | `exterior`, `ext`, `distant`, `far`, `outside`, `outdoor`, `wide`, `field` |
| **4 (Down Hallway)** | `hallway`, `hall`, `corridor`, `passage`, `tunnel` |
| **3 (Next Room)** | `next room`, `next_room`, `door`, `closed`, `occl`, `adjacent`, `behind wall`, `muffled` |
| **1 (Intimate / Close)** | `intimate`, `close`, `cu`, `ecu`, `whisper`, `pov`, `near` |
| **2 (Mid Room)** | `mid room`, `mid`, `room`, `living`, `interior`, `int`, `medium` |

</details>

<details>
<summary><strong>Installed Files</strong> (relative to REAPER Resource Path)</summary>

| Path | Purpose |
| --- | --- |
| `Effects/tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx` | Main `JS: Distance Maker` plugin |
| `Scripts/tRoshan Scripts/Effects/Perspective Studio/tRoshan_Distance Maker - Snap perspective to scene cuts.lua` | Marker/region square-step Scene automation writer |
| `Scripts/tRoshan Scripts/Effects/Perspective Studio/tRoshan_Distance Maker - Export attenuation table.lua` | Wwise/FMOD attenuation table viewer & exporter |
| `Scripts/tRoshan Scripts/Effects/Perspective Studio/Functions/Perspective Studio helper.lua` | Shared helper & Lua curve parity library (`@noindex`) |

</details>

---

## FAQ & Troubleshooting

<details>
<summary><strong>The text is too small to read comfortably</strong></summary>

Drag the plugin window bigger (its edge or corner, or widen the FX chain's plugin pane). The interface zooms to fit the window and is redrawn sharp at the new size, so text, knobs and buttons all grow together. On Windows, the text uses Segoe UI, and on macOS, Helvetica Neue. On HiDPI or scaled displays, REAPER draws the window at full resolution.

</details>

<details>
<summary><strong>Does my <code>Custom</code> scene save with the REAPER project?</strong></summary>

**Yes.** Clicking **`Save`** (or rolling **`Dice`**) stores all 24 scene parameters as `Custom` (scene `0`) inside the plugin's serialized project state (`@serialize`).

</details>

<details>
<summary><strong>I changed something by mistake. How do I get it back?</strong></summary>

Press `Ctrl+Z` (or click **Undo** in the header) as many times as you need, and `Ctrl+Shift+Z` to redo. Every drag, scene pick and Dice roll is one step, and undoing a scene pick puts your earlier tweaks back too. To compare two ideas without losing either, use **A/B**.

</details>

<details>
<summary><strong>Will Background Bed audio end up in my rendered stems?</strong></summary>

**Yes if left enabled** — the Background Bed is mixed at the plugin output so you can audition spatial assets in mix context. Switch the **game bed** back to **`Off`** before rendering final stems.

</details>

<details>
<summary><strong>Do I need ReaImGui to run the companion scripts?</strong></summary>

**No — it's optional.** With ReaImGui installed, both scripts open compact interactive windows. Without ReaImGui, `Snap perspective to scene cuts.lua` applies all timeline markers/regions directly and `Export attenuation table.lua` copies the TSV table to your clipboard and prints the table to the ReaScript console.

</details>

<details>
<summary><strong>Why did my manual tweaks reset when playing past a scene-cut envelope point?</strong></summary>

Whenever the **`Perspective Scene`** parameter (`slider1`) changes via automation, Distance Maker recalls all 24 parameters of that scene (leaving `Effect Mix`, `Output Gain`, and the Audition bar untouched). To automate a custom setup alongside scenes, save it as **`Custom`** (**`Save`**) and select `0` at that cut.

</details>

---

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)
