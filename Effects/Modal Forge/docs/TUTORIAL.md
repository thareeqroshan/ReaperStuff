# Resonance Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

**Jump to:** [Strike & Rub Surface](#1-playing-the-strike--rub-surface) · [Material Morph & INSPIRE](#2-4-corner-material-morph--14-material-slots) · [Modal Harp Sculpting](#3-sculpting-the-28-bar-modal-harp) · [FFT Capture & Surface Variations](#4-fft-material-capture--surface-variations) · [Body & Exciter Shaping](#5-body--exciter-shaping) · [Recipes](#6-sound-design-recipes)

---

## 1. Playing the Strike & Rub Surface

You don't need audio on the track to design or audition materials. **Panel 01 (Strike / Rub Surface)** is a live physical-modeling surface with a real-time Chladni nodal sand visualization driven by the actual energy of all 28 resonant modes.

<p align="center">
  <img src="media/strike-chladni.png" alt="Active mallet strike illuminating Chladni nodal sand field and 28-bar Modal Harp" width="100%">
</p>

- **Tap to strike:** Horizontal position (`X`) sets **`Strike Pos`** from **Center** (`0%`, warm fundamental emphasis) to **Edge** (`100%`, bright high-partial nodal comb). Vertical position (`Y`) sets strike velocity (**Soft** at bottom → **Hard** at top).
- **4 Mallet types (Header):**
  - **`Hard`:** Crisp 0.2–0.6 ms impulse + short contact click.
  - **`Soft`:** Warm 3–6 ms felt-style rounded impulse with no contact click.
  - **`Metal`:** Ultra-sharp 0.15–0.25 ms strike + bright metallic contact click.
  - **`Wood`:** Mid-body 0.7–1.2 ms woody knock + light click.
- **Drag to rub / scrape:** Dragging across the surface excites continuous stick-slip friction noise whose brightness tracks vertical position (`Y`) and intensity tracks drag speed — ideal for bowed glass, metallic scrapes, and creature resonance.

---

## 2. 4-Corner Material Morph & 14 Material Slots

**Panel 02 (Material Morph)** interpolates smoothly between four assignable corner materials in log-frequency and log-decay space, so dragging the puck feels like physically mutating an object's material rather than crossfading two static audio streams.

<p align="center">
  <img src="media/hero-overview.gif" alt="Morphing across Hollow Wood, Steel Plate, Crystal Glass, and Sci-Fi Hull while striking" width="100%">
</p>

- **Click any corner chip (`A`, `B`, `C`, `D`):** Pick from **12 built-in physical recipes** (*Hollow Wood*, *Steel Plate*, *Crystal Glass*, *Sci-Fi Hull*, *Stone Cavern*, *Shattered Glass*, *Ceramic Pot*, *Anvil*, *Tension Wire*, *Bronze Bell*, *Plastic Hollow*, *Sci-Fi Armor*) or open the **`Custom`** submenu for **`Captured Custom`** and **`Inspired`**.
- **Double-click the morph well:** Re-centers the puck to `(0.50, 0.50)`.
- **Click `INSPIRE` (Header):** Generates a brand-new procedural partial distribution in slot `13 (Inspired)`, assigns it to whichever corner is closest to the puck, and glides the puck 70% toward that corner:

<p align="center">
  <img src="media/demo-morph-inspire.gif" alt="Rolling INSPIRE to generate procedural modal materials" width="100%">
</p>

---

## 3. Sculpting the 28-Bar Modal Harp

**Panel 05 (Modal Harp)** gives direct hands-on control over all 28 resonant modes:

<p align="center">
  <img src="media/morph-materials.png" alt="Custom sculpted Modal Harp curve on Sci-Fi Hull with PLATE inharmonicity" width="100%">
</p>

- **Left-drag across bars:** Paint per-mode **level** multipliers (`0×` to `4×`, teal bars) — mute an annoying ringing partial or boost a shimmering overtone cluster.
- **Right-drag or `Shift` + drag:** Paint per-mode **decay** multipliers (`0.05×` to `8×`, ochre ticks & polyline) — shorten low boom while letting upper bells ring out, or vice versa.
- **Reset:** **Double-click** the Harp or click **`FLAT`** (top-right) to restore all 28 level and decay multipliers to `1.0×`.
- **Nyquist indicator:** Modes pushed above `46%` of the sample rate automatically fade out cleanly and dim their frequency labels at the bottom of the Harp.
- All Modal Harp sculpting, `Captured Custom` data, and `Inspired` recipes are saved automatically inside your REAPER project.

---

## 4. FFT Material Capture & Surface Variations

Both companion actions install automatically with Resonance Maker in REAPER's Action List:

### Capture Material from Selected Item
Run **`Script: tRoshan_Resonance Maker - Capture material from selected item.lua`**:
1. Select any resonant audio item on the timeline (a real bell, wrench hit, glass clink, ceramic tap, or metal door slam).
2. Run the action. It reads up to `2.5 s` from the active take, locates the onset, runs an 8192-point pure-Lua FFT with parabolic peak picking and two-window T60 decay estimation, and transfers up to 28 modes into Resonance Maker's **`Captured Custom`** slot at its exact fundamental pitch:

<p align="center">
  <img src="media/captured-material.png" alt="Captured 330 Hz bell partials loaded into Resonance Maker Corner A with exact frequencies visible on the Modal Harp" width="100%">
</p>

3. Play your captured object on the Strike/Rub pad, drive it with dry footsteps or drum hits, or morph it against any of the 12 built-in materials in the other three corners!

### Create Surface Variations
Run **`Script: tRoshan_Resonance Maker - Create surface variations.lua`**:
1. Select one or more dry impact or footstep items on the timeline.
2. Run the action: it creates four color-coded tracks beneath your source (**`Surface - Wood`**, **`Surface - Metal`**, **`Surface - Stone`**, **`Surface - Glass`**), duplicates your item(s) onto each track, and loads a tailored Resonance Maker preset on every track in one undo step.

---

## 5. Body & Exciter Shaping

- **03 Body (`Pitch`, `Inharm`, `Decay`, `Tilt`, `Strike Pos`, `Spread`):**
  - **`Inharm` (`0–100%`):** At **`50% TRUE`**, modes use the exact material ratios. Below `50%` (`HARM` / `BAR`), partials pull toward musical integer harmonics; above `50%` (`PLATE` / `CHAOS`), stiff quadratic dispersion and subtle chaos turn clean hits into metallic clangs and sci-fi debris.
  - **`Tilt` (`-100%..+100%`):** Positive values damp high partials faster (natural acoustic absorption); negative values damp lows faster for airy, shimmering metallic tails.
- **04 Exciter (`Bright`, `Drive`, `Punch`, `Warmth`, `Body Mix`, `Output`):**
  - **`Punch` (`-100%..+100%`):** Dual-envelope transient shaper — boost to add crisp attack to muddy recordings, or pull negative to soften harsh hits into smooth bowed swells.
  - **`Warmth` (`0–100%`):** Padé rational tanh body saturation that glues dense modal chords together without digital clipping (backed by a 0.97 safety limiter).

---

## 6. Sound Design Recipes

<details>
<summary><strong>Recipe 1:</strong> Turning One Dry Thud into Four Game Footstep Surfaces</summary>

1. Select a dry shoe-tap or cloth-thump item on the timeline.
2. Run **`Script: tRoshan_Resonance Maker - Create surface variations.lua`**.
3. Solo each generated track (`Wood`, `Metal`, `Stone`, `Glass`) and fine-tune **`Body Mix`** (`55–80%`) and **`Decay`** (`0.25–1.5 s`) so the dry shoe transient stays grounded while the surface body sells the material.

</details>

<details>
<summary><strong>Recipe 2:</strong> Sci-Fi Forcefield / Hull Scrape (Rub Surface)</summary>

1. Put **JS: Resonance Maker** on an empty track and arm track output recording.
2. Assign Corner A = **`Sci-Fi Hull`**, Corner B = **`Sci-Fi Armor`**, Corner C = **`Crystal Glass`**, Corner D = **`Anvil`**.
3. Set **`Decay = 3.2 s`**, **`Inharm = 64% (PLATE)`**, **`Warmth = 45%`**, **`Spread = 85%`**, **`Body Mix = 100%`**.
4. Drag slowly across the **Strike / Rub Surface** (top for screeching metallic friction, bottom for low hull groans) while nudging the **Morph** puck.

</details>

<details>
<summary><strong>Recipe 3:</strong> Resynthesizing & Morphing a Real Kitchen Pot or Bell</summary>

1. Record or drop a single hit of a real pot, pan, or bell onto the timeline and select the item.
2. Run **`Script: tRoshan_Resonance Maker - Capture material from selected item.lua`** (loads into Corner A = `Captured`).
3. Assign Corner B = **`Crystal Glass`** and Corner C = **`Stone Cavern`**, then feed dry snare hits or synth plucks into the track while automating **Morph X / Y** and **Pitch**.

</details>

<details>
<summary><strong>Recipe 4:</strong> Harmonic Kalimba / Plucked Resonator from Noise Bursts</summary>

1. Feed short pink-noise bursts or drum transients into **JS: Resonance Maker**.
2. Assign **`Hollow Wood`** + **`Tension Wire`**, pull **`Inharm`** down to **`0–15% (HARM)`**, set **`Pitch`** to your song key (`0 st = A3 / 220 Hz`), **`Decay = 1.6 s`**, **`Tilt = +25%`**, and **`Body Mix = 92%`**.
3. Left-drag the **Modal Harp** to mute dissonant upper partials for a clean pitched instrument.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)
