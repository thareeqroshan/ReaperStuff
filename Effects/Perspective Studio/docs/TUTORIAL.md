# Distance Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

## Place a sound

Start with **Across the room**. Press **Loop test** to hear a voice at 4.5 m. Press **Block path** to put the wood door in front of it. With the source still at 4.5 m, select **Glass** and then **Concrete**. Press **Clear path** to remove the wall.

- **Drag the source:** Sets **Distance** (`0.5–80 m`) and **Azimuth** (`-180°..+180°`).
- **Drag the Listener (`L`):** Moves the Listener while keeping the Source anchored in the room — hold **`Shift`** to drag Listener and Source rigidly together. Drag the **ring** around `L` (or its teal nose) to turn **Listener Facing** and hear head shadow + binaural micro-ITD shift smoothly across ears.
- **Drag the Wall / Door:** Drag the **center body** to slide the wall, or drag either **end handle** to resize (`0.5–60 m`) and rotate it.

Use the mouse wheel over the stage to zoom or select **Fit** to see both endpoints.

### Three Continuous Acoustic States

| Clear line of sight (green) | Around the wall's edge (amber) | Through the wall (rose) |
| :-: | :-: | :-: |
| Unobstructed direct path + distance rolloff + air absorption | Source grazing or just behind a wall edge — sound bends around the corner (`-6 dB` at grazing, progressive darkening) | Ray passes solidly through the wall — material transmission loss, occlusion LPF, and low-mid body resonance dominate |

- **7 Wall Materials:** `Open`, `Glass` (`-14 dB`, 5 kHz), `Wood` (`-20 dB`, 1.5 kHz), `Drywall` (`-26 dB`, 950 Hz), `Concrete` (`-42 dB`, 380 Hz), `Steel` (`-48 dB`, 300 Hz, +8 dB metallic resonance), and `Water` (`-22 dB`, 650 Hz).
- **Fine tune → Min block (`0–100%`):** Manually blends toward full material occlusion even if the ray isn't hitting the wall — handy when automating cover states directly.

## Change how distance sounds

Drag **Distance** to move the sound along its current bearing. The readouts below the map include the effect of the wall. On wide screens, the preview shows the selected curve before wall processing. Click it to edit that curve.

Open **Fine tune → Falloff & wall**. **Start** sets where the drop begins, **End** where it stops, and **Max loss** how far the level falls.

- **`Log` (Logarithmic / Inverse):** Classic inverse-distance rolloff — fast drop-off up close, gradual tail at distance.
- **`Linear`:** Amplitude-linear falloff reaching `Max Attenuation` at `Max Distance`.
- **`S` (S-Curve):** Smooth Hermite plateau near `Min Distance` and soft landing at `Max Distance`.
- **`Exp` (Custom Exponential):** Arbitrary power curve (`0.2` convex to `5.0` steep concave — the Exponent slider appears below Air).
- **Air Absorption (`0–200%`):** Combines a Cytomic LPF (`20 kHz → 700 Hz`, plus rear-head darkening down to `385 Hz` behind the Listener) with a 5 kHz high-shelf air-damping filter (up to `-12 dB`).

## Make a passing voice lose its bass

1. Start with **Across the room**. Press **Loop test**, then **Curves**.
2. Select **High-pass**. Leave the first point at Off. Drag the 20 m point up to about 450 Hz. Set the last point to 800 Hz by selecting the value below the graph and typing 800.
3. Sweep **Listen at** from 1 to 25 m. Listen for the thinning of the voice. Choose **Smooth** to ease into each change.
4. Choose **Spread**. Pull the near end up and leave the far end at zero. Move **Listen at** again. A close voice fills more of the stereo image and settles toward its bearing as it recedes.
5. Press **Map**, then choose **Save as custom** from the preset menu. The project keeps all five curves together.

The built-in falloff stays active until you first edit that lane. At that point its four reference handles become editable breakpoints. Moving a point reshapes the adjoining segments. Unchanged pairs of reference points retain their original falloff. **Smooth** eases all segments in the selected curve. The scale gives nearby sources more room. Move a point horizontally to change its distance or vertically to change the value. Both end distances stay fixed.

## Choose the room and colour

- **Distance-Driven Space:** Eight rooms (*Dry*, *Small Room*, *Living Room*, *Hallway*, *Large Hall*, *Exterior*, *Car Cabin*, *Tiled Bathroom*) built on 8-tap early reflections + 2-stage allpass diffusion + a 4-line Hadamard FDN tail. The wet/dry ratio increases naturally as the Source moves away from the Listener.

**Fine tune → Tone & mix** lets you add the sound of a small speaker, phone, car cabin, helmet, megaphone, distant TV or underwater source. Use **Colour mix** to blend it with the original sound.

## Recall a setup

Open the menu at the top to recall a preset. Select **Save as custom** to store your changes with the project. **Randomise** lets you try a new position while keeping your saved Custom. Press **Undo** to get your last setup back. Compare two positions using **A** and **B**.

| Preset | Distance | What to listen for |
| --- | --- | --- |
| Close whisper | 0.8 m | A voice close to one ear |
| Across the room | 4.5 m | Reflections from the living room |
| Behind a door | 7.5 m | A wood door cutting the highs |
| Down the hall | 24 m | A grazing path in a corridor |
| Across a field | 62 m | Long-range air loss |
| Through car glass | 5.5 m | A glass barrier and cabin reflections |
| Helmet radio | 0.5 m | Narrow-band speech |
| Underwater | 7 m | Damped highs and a moving filter |

- **One-lane automation:** Automating **`Perspective Scene` (`slider1`)** smoothly recalls all 24 scene parameters cleanly without creating 24 competing envelopes.

## Companion Actions & Wwise/FMOD Export

Both companion actions install automatically with Distance Maker in REAPER's Action List:

### Snap Perspective to Scene Cuts
Run **`Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua`**:
1. Place REAPER **markers** or **regions** at your picture cuts (works great right after running **Video Scene Detect**).
2. Name cuts descriptively (`Close whisper`, `Behind a door`, `Down the hall`, `Across a field`, `Through car glass`, `Helmet`, `Underwater`, or explicit numbers like `3 - Door`).
3. Run the action on your track: it opens a compact ReaImGui review table where you can adjust any cut's assigned scene (or applies directly if ReaImGui isn't installed) and writes clean **square-step** automation points on `Perspective Scene` in a single undo step.

### Export Attenuation Table (Wwise / FMOD)
Run **`Script: tRoshan_Distance Maker - Export attenuation table.lua`**:
- Includes every edited breakpoint and samples between points. Reads your active **Rolloff Curve**, **Min/Max Distance**, **Max Attenuation**, **Custom Exponent**, **Air Absorption**, **Space Type**, and **Space Amount**.
- For unedited curves, computes breakpoints (`0 m`, `Min Distance`, 10 log-spaced steps to `Max Distance`) with **`Distance_m`**, **`Gain_dB`**, **`Air_LPF_Hz`**, **`Wwise_LPF_Pct`** (`0% = 20 kHz`, `100% = 200 Hz`), **`Reverb_Wet_Pct`**, and **`FMOD_Linear_Gain`**.
- Auto-copies a **TSV** table to the clipboard for pasting into spreadsheets/Wwise notes, with one-click **Copy CSV**, **Copy Markdown**, and **Save CSV** (`Perspective_Studio_Attenuation.csv` in the project folder).

## Test without a track

**Test voice** or the space bar plays a short synthetic phrase. Use **Loop test** to loop it. For transients or continuous noise choose **Fine tune → Tone & mix → Test sound**. Stop the test loop or stop the noise before rendering. To judge a sound in context, play your own mix alongside the track.

## Sound Design Recipes

<details>
<summary><strong>Recipe 1</strong> · Dialogue Cut from Inside a Room to Behind a Closed Door</summary>

1. Add **JS: Distance Maker** to your dialogue track.
2. Drop a marker named **`Close whisper`** at the close-up cut and **`Behind a door`** where the camera moves outside the door.
3. Run **`Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua`** and click **Write Square-Step Automation**.
4. Fine-tune **`Wood`** vs **`Drywall`** if you want the muffled door bleed tighter or darker.

</details>


<details>
<summary><strong>Recipe 2</strong> · Export a Wwise attenuation curve</summary>

1. Play a dry footstep and choose **Across a field**.
2. In **Fine tune**, select **S-curve** or **Log**. Set **Start** to 2 m and **End** to 80 m.
3. Press **Back**. Move **Distance** to judge the range against your mix.
4. Run **Export attenuation table** to copy the breakpoints.

</details>

<details>
<summary><strong>Recipe 3</strong> · Radio / Helmet Comms Shout with Live Occlusion</summary>

1. Recall **`Helmet radio`** (`7`) — loads `Helmet Comms` worldizer (`280 Hz–4.2 kHz`, `+9 dB` nasal peak, `0.60` saturation) and tight `Car Cabin` early reflections.
2. Set **Fine tune → Tone & mix → Colour mix** to `75–90%` to keep natural voice weight alongside the comms crunch.
3. Automate **`Wet`** (`slider25`) or **`Scene`** when the character removes their visor.

</details>

<details>
<summary><strong>Recipe 4</strong> · Underwater Submersion Transition</summary>

1. Recall **`Underwater`** (`8`) — engages `Submerged` occlusion wall, `Large Hall` diffuse wash, and the `Underwater` worldizer with a slow 0.7 Hz LPF wobble.
2. Automate **`Min block`** (`slider12`) and the **`Colour mix`** (`slider22`) from `0% → 100%` over 0.4 s as the camera dips below the surface.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)
