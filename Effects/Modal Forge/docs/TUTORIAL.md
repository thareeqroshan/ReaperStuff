# Resonance Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

**Jump to:** [Strike & Rub Surface](#1-playing-the-strike--rub-surface) · [MIDI & Key Track](#2-playing-from-midi) · [Material Morph & INSPIRE](#3-4-corner-material-morph--14-material-slots) · [Modal Harp Sculpting](#4-sculpting-the-28-bar-modal-harp) · [Body & Exciter Shaping](#5-body--exciter-shaping) · [Capture & Surface Variations](#6-material-capture--surface-variations) · [Recipes](#7-sound-design-recipes)

---

## 1. Playing the Strike & Rub Surface

You don't need audio on the track to design or audition materials. **Panel 01 (Strike / Rub Surface)** is a live physical-modeling surface with a real-time Chladni nodal sand visualization driven by the actual energy of all 28 resonant modes.

<p align="center">
  <img src="media/strike-chladni.png" alt="Active mallet strike illuminating Chladni nodal sand field and 28-bar Modal Harp" width="100%">
</p>

- **Tap to strike:** Horizontal position (`X`) sets **`Strike Pos`** from **Center** (`0%`, warm fundamental emphasis) to **Edge** (`100%`, bright high-partial nodal comb). Vertical position (`Y`) sets how hard you hit (**Soft** at the bottom, **Hard** at the top).
- **Hits have real dynamics:** a harder hit is louder *and* brighter, because the mallet touches the surface for a shorter time and reaches higher modes. A soft hit is quiet and dark. Tap the same spot at different heights to hear it:

<p align="center">
  <img src="media/demo-strike.gif" alt="Hard, medium and soft strikes on Steel Plate" width="100%">
</p>

- **4 Mallet types (Header):**
  - **`Hard`:** 0.2–0.65 ms contact plus a short filtered contact tick.
  - **`Soft`:** 3–6.5 ms felt-style contact, no tick: round and warm.
  - **`Metal`:** 0.12–0.28 ms contact plus a bright metallic contact noise.
  - **`Wood`:** 0.7–1.3 ms woody knock with a light tick.
- **Drag to rub / scrape:** dragging excites a friction model: filtered friction noise plus stick-slip grains whose rate follows your drag speed (from slow creaks to fast grinding) and whose weight follows how high you drag (pressure). Speed is measured over time, not per screen frame, so the rub is smooth even if REAPER's UI stutters. It eases out over about 70 ms when you stop or let go.

<p align="center">
  <img src="media/demo-rub.gif" alt="Rubbing slowly along the bottom, then fast along the top" width="100%">
</p>

---

## 2. Playing from MIDI

Resonance Maker listens to MIDI on its track. Every **note-on strikes the surface** at the current **Strike Pos** and mallet, with the note's velocity, at the exact sample the note starts. MIDI passes through to later plugins.

- **Draw a MIDI item** on the track, or arm the track and play your keyboard. Audio and MIDI can share the track: the input audio keeps exciting the body while notes add strikes.
- **KEY TRACK OFF** (default): notes only strike, so pitch stays where the **Pitch** knob is. Great for sequencing impacts and foley hits from a drum pattern.
- **KEY TRACK ON** (the switch under the Exciter knobs): notes also set the pitch. **C4 plays at the Pitch knob's setting**, other notes transpose from there, so the Pitch knob still tunes the whole instrument. The object is monophonic: a new note retunes whatever is still ringing, like re-tuning one bell, and the new strike masks the jump.
- The small dot on the switch flashes when a note arrives, so you can check routing at a glance.

<p align="center">
  <img src="media/demo-midi.gif" alt="A MIDI melody plays a bronze bell; switching Key Track on makes it follow the notes" width="100%">
</p>

---

## 3. 4-Corner Material Morph & 14 Material Slots

**Panel 02 (Material Morph)** interpolates smoothly between four assignable corner materials in log-frequency and log-decay space, so dragging the puck feels like physically mutating an object's material rather than crossfading two static audio streams. Every mode glides to its new frequency and decay over about 20 ms, so you can morph, swap a corner's material or roll **INSPIRE** while the object is still ringing, without clicks.

<p align="center">
  <img src="media/morph-materials.png" alt="Material Morph pad mid-drag with the Modal Harp showing live energy" width="100%">
</p>

- **Click any corner chip (`A`, `B`, `C`, `D`):** Pick from **12 built-in physical recipes** (*Hollow Wood*, *Steel Plate*, *Crystal Glass*, *Sci-Fi Hull*, *Stone Cavern*, *Shattered Glass*, *Ceramic Pot*, *Anvil*, *Tension Wire*, *Bronze Bell*, *Plastic Hollow*, *Sci-Fi Armor*) or open the **`Custom`** submenu for **`Captured Custom`** and **`Inspired`**.
- **Double-click the morph well:** Re-centers the puck to `(0.50, 0.50)`.
- **Click `INSPIRE` (Header):** Generates a brand-new procedural partial distribution in slot `13 (Inspired)`, assigns it to whichever corner is closest to the puck, and glides the puck 70% toward that corner:

<p align="center">
  <img src="media/demo-morph-inspire.gif" alt="Rolling INSPIRE to generate procedural modal materials" width="100%">
</p>

---

## 4. Sculpting the 28-Bar Modal Harp

**Panel 05 (Modal Harp)** gives direct hands-on control over all 28 resonant modes:

- **Left-drag across bars:** Paint per-mode **level** multipliers (`0×` to `4×`, teal bars) — mute an annoying ringing partial or boost a shimmering overtone cluster.
- **Right-drag or `Shift` + drag:** Paint per-mode **decay** multipliers (`0.05×` to `8×`, ochre ticks & polyline) — shorten low boom while letting upper bells ring out, or vice versa.
- **Reset:** **Double-click** the Harp or click **`FLAT`** (top-right) to restore all 28 level and decay multipliers to `1.0×`.
- **Nyquist indicator:** Modes pushed above `46%` of the sample rate automatically fade out cleanly and dim their frequency labels at the bottom of the Harp.
- Sculpting glides too: you can paint while a sound rings.
- All Modal Harp sculpting, `Captured Custom` data, and `Inspired` recipes are saved automatically inside your REAPER project.

---

## 5. Body & Exciter Shaping

- **03 Body (`Pitch`, `Inharm`, `Decay`, `Tilt`, `Strike Pos`, `Spread`, `Shimmer`, `Tension`):**
  - **`Inharm` (`0–100%`):** At **`50% TRUE`**, modes use the exact material ratios. Below `50%` (`HARM` / `BAR`), partials pull toward musical integer harmonics; above `50%` (`PLATE` / `CHAOS`), stiff quadratic dispersion and subtle chaos turn clean hits into metallic clangs and sci-fi debris.
  - **`Tilt` (`-100%..+100%`):** Positive values damp high partials faster (natural acoustic absorption); negative values damp lows faster for airy, shimmering metallic tails.
  - **`Shimmer` (`0–100%`, default `35%`):** every mode is a pair of twin resonators. Shimmer detunes the pair so they beat slowly (about 0.3 to 3 Hz, never more than 12 cents), the way the doublet modes of a real bell, glass or plate do, and spreads the pair across the stereo field (scaled by **Spread**). At `0%` the twins are identical and the body is a clean, still, mono-per-mode resonator.
  - **`Tension` (`0–100%`, default `0%`):** louder ringing raises every mode's pitch a little (up to about 4 semitones at full level), and it settles as the ring decays. Hard hits get the characteristic downward "bwow" of a tom, gong, thunder sheet or struck steel; soft hits barely bend.

<p align="center">
  <img src="media/demo-shimmer-tension.gif" alt="Metal hits with Shimmer then Tension turned up" width="100%">
</p>

- **04 Exciter (`Bright`, `Drive`, `Punch`, `Warmth`, `Body Mix`, `Output`):**
  - **`Bright`:** high-passes the input before it reaches the body and the dry path. The body always gets a gentle fixed low cut (140 Hz, first order) so bass thumps and kicks no longer overdrive the lowest modes.
  - **`Punch` (`-100%..+100%`):** dual-envelope transient shaper. It shapes the **dry attack** fully and the body feed only gently, so the ring level stays steady while you dial in snap.
  - **`Warmth` (`0–100%`):** soft saturation of the body that glues dense modal chords together.
  - **Levels:** the body is calibrated so ordinary transients come out at a sensible level and hits keep their dynamics. A leveler eases the body down only when sustained or tonal input makes it run hot, and a transparent soft clip (linear below about -1.4 dBFS) catches stray peaks. There is no hard limiter in the path.

---

## 6. Material Capture & Surface Variations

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

## 7. Sound Design Recipes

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

<details>
<summary><strong>Recipe 5:</strong> Tuned Gong or Steel Drum from a MIDI Clip</summary>

1. Put **JS: Resonance Maker** on an empty track and draw a MIDI item with a melody.
2. Corner A = **`Bronze Bell`**, Corner B = **`Steel Plate`**, puck about 30% toward B; **Mallet = `Soft`** for a steel drum, **`Metal`** for a gong.
3. Switch **KEY TRACK** on, set **`Decay = 3–5 s`**, **`Shimmer = 55%`**, **`Tension = 35%`** (gong) or **`10%`** (steel drum), **`Body Mix = 100%`**.
4. Vary note velocities: louder notes bend further and sound brighter.

</details>

<details>
<summary><strong>Recipe 6:</strong> Creaking Door or Bowed Metal (Rub)</summary>

1. Corner A = **`Hollow Wood`** for a creak, or **`Sci-Fi Hull`** for bowed metal; **`Decay = 2.5 s`**, **`Inharm = 58%`**, **`Shimmer = 60%`**.
2. Drag slowly and low on the surface for sparse, heavy stick-slip creaks; speed up and move higher for a continuous bowed tone.
3. Record the track output while you perform, then pick the best take.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)
