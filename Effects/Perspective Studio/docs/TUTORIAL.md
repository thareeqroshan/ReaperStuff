# Distance Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

**Jump to:** [Stage & Occlusion](#1-the-stage--ray-wall-acoustics) · [Distance Curves & Air Absorption](#2-distance-rolloff-curves--air-absorption) · [Scenes, Space & Worldizer](#3-perspective-scenes-space--worldizer) · [Companion Actions & Export](#4-companion-actions--wwisefmod-export) · [Auditioning in Mix Context](#5-auditioning-in-mix-context) · [Recipes](#6-sound-design-recipes)

---

## 1. The Stage & Ray-Wall Acoustics

Start with **Mid Room** and select **Repeat**. Tap **Block path**, then **No wall**. Both keep the source and listener in place and reset manual occlusion. Select **Block path** again, drag the wall out of the way and listen as the sound rounds its edge.

The recordings below show the earlier interface. In 1.5 the stage and controls share a single window with tabs.

<p align="center">
  <img src="media/hero-overview.gif" alt="Sweeping the source behind a concrete wall: green clear path, amber round the edge, rose through the wall" width="100%">
</p>

- **Drag the source:** Sets **Distance** (`0.5–80 m`) and **Azimuth** (`-180°..+180°`).
- **Drag the Listener (`L`):** Moves the Listener while keeping the Source anchored in the room — hold **`Shift`** to drag Listener and Source rigidly together. Drag the **ring** around `L` (or its teal nose) to turn **Listener Facing** and hear head shadow + binaural micro-ITD shift smoothly across ears.
- **Drag the Wall / Door:** Drag the **center body** to slide the wall, or drag either **end handle** to resize (`0.5–60 m`) and rotate it.
- **Zoom (`Stage View`):** Scroll the mouse wheel over the stage or click **`-`** / **`+`** in the Stage title bar (`6 m` tight room to `160 m` exterior field).

### Three Continuous Acoustic States

| Clear line of sight (green) | Around the wall's edge (amber) | Through the wall (rose) |
| :-: | :-: | :-: |
| Unobstructed direct path + distance rolloff + air absorption | Source grazing or just behind a wall edge — sound bends around the corner (`-6 dB` at grazing, progressive darkening) | Ray passes solidly through the wall — material transmission loss, occlusion LPF, and low-mid body resonance dominate |

<details>
<summary>Visual comparison: Clear LOS, Edge Diffraction & Solid Concrete Occlusion</summary>

<p align="center">
  <img src="media/state-clear-los.png" alt="Clear line-of-sight state in Mid Room (green path)" width="100%">
</p>
<p align="center">
  <img src="media/state-diffracted.png" alt="Sound bending round the edge of a concrete wall (amber path)" width="100%">
</p>
<p align="center">
  <img src="media/state-occluded-wall.png" alt="Behind a 14 m concrete wall (rose path, low tone filter, lots of room)" width="100%">
</p>

</details>

- **7 Wall Materials:** `Open`, `Glass` (`-14 dB`, 5 kHz), `Wood` (`-20 dB`, 1.5 kHz), `Drywall` (`-26 dB`, 950 Hz), `Concrete` (`-42 dB`, 380 Hz), `Steel` (`-48 dB`, 300 Hz, +8 dB metallic resonance), and `Water` (`-22 dB`, 650 Hz). The Wall title shows the picked material's loss and filter.
- **`Block` (`0–100%`):** Manually blends toward full material occlusion even if the ray isn't hitting the wall — handy when automating cover states directly.

---

## 2. Distance Rolloff Curves & Air Absorption

The **Distance** panel lets you shape attenuation exactly like a game engine ShareSet; click or drag on the graph to audition any distance:

- **`Log` (Logarithmic / Inverse):** Classic inverse-distance rolloff — fast drop-off up close, gradual tail at distance.
- **`Linear`:** Amplitude-linear falloff reaching `Max Attenuation` at `Max Distance`.
- **`S` (S-Curve):** Smooth Hermite plateau near `Min Distance` and soft landing at `Max Distance`.
- **`Exp` (Custom Exponential):** Arbitrary power curve (`0.2` convex to `5.0` steep concave — the Exponent slider appears below Air).
- **Air Absorption (`0–200%`):** Combines a Cytomic LPF (`20 kHz → 700 Hz`, plus rear-head darkening down to `385 Hz` behind the Listener) with a 5 kHz high-shelf air-damping filter (up to `-12 dB`).

---

## 3. Perspective Scenes, Space & Worldizer

Click any of the **8 scenes** to recall a complete stage, wall, curve, space, and worldizer setup — or click **`Save as custom`** to keep your current settings as **`Custom`** (saved with your project). *edited* next to the Scene title means you've changed the picked scene since you clicked it:

<p align="center">
  <img src="media/demo-scenes-walkthrough.gif" alt="Stepping through all 8 built-in Perspective Scenes" width="100%">
</p>

- **Distance-Driven Space:** Eight rooms (*Dry*, *Small Room*, *Living Room*, *Hallway*, *Large Hall*, *Exterior*, *Car Cabin*, *Tiled Bathroom*) built on 8-tap early reflections + 2-stage allpass diffusion + a 4-line Hadamard FDN tail. The wet/dry ratio increases naturally as the Source moves away from the Listener.
- **8 Worldizer Color Profiles:** Post-space spectral/saturation coloring (*Off*, *Small Speaker*, *Phone / Radio*, *Car Cabin*, *Helmet Comms*, *Megaphone / PA*, *TV Next Room*, and *Underwater* with a slow 0.7 Hz LPF wobble):

<p align="center">
  <img src="media/scene-helmet-comms.png" alt="Helmet / Comms scene with active Worldizer profile and live audition burst" width="100%">
</p>

- **Dice, Undo and A/B:** **`Dice`** rolls a whole new perspective (and keeps it as `Custom`). `Ctrl+Z` / **Undo** takes back any change, including a scene pick or a Dice roll. Click **B** to try another perspective while **A** keeps the current one; right-click **A/B** to copy one slot to the other.

<p align="center">
  <img src="media/demo-dice-undo.gif" alt="Rolling Dice, undoing it, and comparing two perspectives with A/B" width="100%">
</p>

- **One-lane automation:** Automating **`Perspective Scene` (`slider1`)** smoothly recalls all 24 scene parameters cleanly without creating 24 competing envelopes.

---

## 4. Companion Actions & Wwise/FMOD Export

Both companion actions install automatically with Distance Maker in REAPER's Action List:

### Snap Perspective to Scene Cuts
Run **`Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua`**:
1. Place REAPER **markers** or **regions** at your picture cuts (works great right after running **Video Scene Detect**).
2. Name cuts descriptively (`Intimate`, `Next Room`, `Hallway`, `Exterior`, `Car`, `Helmet`, `Underwater`, or explicit numbers like `3 - Door`).
3. Run the action on your track: it opens a compact ReaImGui review table where you can adjust any cut's assigned scene (or applies directly if ReaImGui isn't installed) and writes clean **square-step** automation points on `Perspective Scene` in a single undo step.

### Export Attenuation Table (Wwise / FMOD)
Run **`Script: tRoshan_Distance Maker - Export attenuation table.lua`**:
- Reads your active **Rolloff Curve**, **Min/Max Distance**, **Max Attenuation**, **Custom Exponent**, **Air Absorption**, **Space Type**, and **Space Amount**.
- Computes exact breakpoints (`0 m`, `Min Distance`, 10 log-spaced steps to `Max Distance`) with **`Distance_m`**, **`Gain_dB`**, **`Air_LPF_Hz`**, **`Wwise_LPF_Pct`** (`0% = 20 kHz`, `100% = 200 Hz`), **`Reverb_Wet_Pct`**, and **`FMOD_Linear_Gain`**.
- Auto-copies a **TSV** table to the clipboard for pasting into spreadsheets/Wwise notes, with one-click **Copy CSV**, **Copy Markdown**, and **Save CSV** (`Perspective_Studio_Attenuation.csv` in the project folder).

---

## 5. Auditioning in Mix Context

The **Audition** panel helps verify whether a distant, occluded, or worldized asset still reads in a real game mix:

- **`Play` (or `Space`) & the test sound:** Injects a synthesized 4-syllable **Dialogue Burst**, a sharp **Transient Click**, or continuous **Pink Ambience** *before* spatialization so you can design perspectives on an empty track.
- **`Repeat`:** Repeats the selected Voice burst (`0.42 s`) or Click (`0.11 s`) continuously while you drag the Source and Wall hands-free.
- **Game bed (`Room` / `Battle` / `Crowd` + `Level`):** Adds a non-spatialized mix bed *after* Output Gain so you can test intelligibility against room tone, explosions/crackles, or crowd walla without affecting the spatialized asset's own settings (set it back to **`Off`** before rendering stems).

---

## 6. Sound Design Recipes

<details>
<summary><strong>Recipe 1:</strong> Dialogue Cut from Inside a Room to Behind a Closed Door</summary>

1. Add **JS: Distance Maker** to your dialogue track.
2. Drop a marker named **`Intimate`** at the close-up cut and **`Next Room Door`** where the camera moves outside the door.
3. Run **`Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua`** and click **Write Square-Step Automation**.
4. Fine-tune **`Wood`** vs **`Drywall`** if you want the muffled door bleed tighter or darker.

</details>

<details>
<summary><strong>Recipe 2:</strong> Designing & Exporting a Wwise Gunshot Attenuation Curve</summary>

1. Put a dry gunshot transient on a track with **JS: Distance Maker** and click **`Exterior`** (`5`).
2. Switch the curve to **`S`** or **`Log`**, set **`Min = 2.0 m`**, **`Max = 80 m`**, **`Drop = 48 dB`**, **`Air = 120%`**, **Room = `Exterior` (`Room 100%`)**.
3. Turn on the **`Battle`** game bed at `-28 dB` and drag along the Distance graph from `2 m` to `80 m` to verify the shot still cuts through at `40 m`.
4. Switch the bed back to **`Off`** and run **`Script: tRoshan_Distance Maker - Export attenuation table.lua`** to save the exact Wwise LPF % and gain breakpoints.

</details>

<details>
<summary><strong>Recipe 3:</strong> Radio / Helmet Comms Shout with Live Occlusion</summary>

1. Recall **`Helmet`** (`7`) — loads `Helmet Comms` worldizer (`280 Hz–4.2 kHz`, `+9 dB` nasal peak, `0.60` saturation) and tight `Car Cabin` early reflections.
2. Set **Space → World mix** to `75–90%` to keep natural voice weight alongside the comms crunch.
3. Automate **`Wet`** (`slider25`) or **`Scene`** when the character removes their visor.

</details>

<details>
<summary><strong>Recipe 4:</strong> Underwater Submersion Transition</summary>

1. Recall **`Underwater`** (`8`) — engages `Submerged` occlusion wall, `Large Hall` diffuse wash, and the `Underwater` worldizer with a slow 0.7 Hz LPF wobble.
2. Automate **`Block`** (`slider12`) and the **`World mix`** (`slider22`) from `0% → 100%` over 0.4 s as the camera dips below the surface.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)
