# Resonance Maker — Tutorial & Sound Design Guide

[← Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

**Jump to:** [Strike & Bow Surface](#1-playing-the-strike--bow-surface) · [MIDI & Key Track](#2-playing-from-midi) · [Material Morph & Inspire](#3-4-corner-material-morph--14-material-slots) · [Shape & Size](#4-shape-and-size) · [Sculpting the Partials](#5-sculpting-the-partials) · [Body & Exciter Shaping](#6-body--exciter-shaping) · [Capture & Surface Variations](#7-material-capture--surface-variations) · [Recipes](#8-sound-design-recipes) · [Undo, A/B & Typing](#undo-ab-and-typed-values)

---

## 1. Playing the Strike & Bow Surface

You don't need audio on the track to design or audition materials. The **Strike** panel is a live physical-modeling surface with a real-time Chladni nodal sand visualization driven by the actual energy of all 28 resonant modes.

<p align="center">
  <img src="media/strike-chladni.png" alt="Active mallet strike illuminating Chladni nodal sand field and 28 partial bars" width="100%">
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
- **Drag to bow:** dragging draws a bow across the object. This is a real stick-slip friction model, like a violin bow, a wet finger on a wine glass or a rosined stick on a cymbal: the bow grips the surface, the surface springs back, and the body settles into a **sustained, self-oscillating tone** at its own pitch for as long as you keep moving.
  - **Speed** (how fast you drag) is the bow speed: slow strokes are quiet and can stutter into creaks, fast strokes sing louder.
  - **Height** is the pressure: high on the pad presses harder (grittier, more growl, can jump to a lower "subharmonic" growl on metal), low on the pad is light and glassy. The **Bow** knob in the Exciter panel sets the pressure the pad starts from.
  - A little rosin grain rides on top so slow strokes still feel textured. When you stop or let go, the bow lifts off within about 12 ms and the body rings on freely.
  - Speed is measured over time, not per screen frame, so the bow is smooth even if REAPER's UI stutters.

<p align="center">
  <img src="media/demo-bow.gif" alt="Bowing slowly low on the pad, then faster near the top, then switching Play Mode to Bow" width="100%">
</p>

- **Play Mode (`Strike` | `Bow`, Exciter header):** decides what **MIDI notes and input audio** do. In `Strike` (default) they hit the body. In `Bow` a held MIDI note bows the body for as long as it is held (velocity = bow speed, release lifts the bow), and input audio bows it at a speed that follows the input's level, so a voice, a synth pad or a noise swell can sing through a glass or a cymbal. The pad always bows when dragged and always strikes when tapped.

---

## 2. Playing from MIDI

Resonance Maker listens to MIDI on its track. Every **note-on strikes the surface** at the current **Strike Pos** and mallet, with the note's velocity, at the exact sample the note starts. MIDI passes through to later plugins.

- **Draw a MIDI item** on the track, or arm the track and play your keyboard. Audio and MIDI can share the track: the input audio keeps exciting the body while notes add strikes.
- **Key Track off** (default): notes only strike, so pitch stays where the **Pitch** knob is. Great for sequencing impacts and foley hits from a drum pattern.
- **Key Track on** (the switch in the header; its dot flashes on each note): notes also set the pitch. **C4 plays at the Pitch knob's setting**, other notes transpose from there, so the Pitch knob still tunes the whole instrument. The object is monophonic: a new note retunes whatever is still ringing, like re-tuning one bell, and the new strike masks the jump.
- The small dot on the switch flashes when a note arrives, so you can check routing at a glance.

<p align="center">
  <img src="media/demo-midi.gif" alt="A MIDI melody plays a bronze bell; switching Key Track on makes it follow the notes" width="100%">
</p>

---

## 3. 4-Corner Material Morph & 14 Material Slots

The **Material** panel interpolates smoothly between four assignable corner materials in log-frequency and log-decay space, so dragging the puck feels like physically mutating an object's material rather than crossfading two static audio streams. Every mode glides to its new frequency and decay over about 20 ms, so you can morph, swap a corner's material or roll **Inspire** while the object is still ringing, without clicks.

<p align="center">
  <img src="media/morph-materials.png" alt="Material Morph pad mid-drag with the partials showing live energy" width="100%">
</p>

- **Click any corner chip (`A`, `B`, `C`, `D`):** Pick from **12 built-in physical recipes** (*Hollow Wood*, *Steel Plate*, *Crystal Glass*, *Sci-Fi Hull*, *Stone Cavern*, *Shattered Glass*, *Ceramic Pot*, *Anvil*, *Tension Wire*, *Bronze Bell*, *Plastic Hollow*, *Sci-Fi Armor*) or open the **`Custom`** submenu for **`Captured Custom`** and **`Inspired`**.
- **Double-click the morph well:** Re-centers the puck to `(0.50, 0.50)`.
- **Click `Inspire` (header):** Generates a brand-new procedural partial distribution in slot `13 (Inspired)`, assigns it to whichever corner is closest to the puck, and glides the puck 70% toward that corner:

<p align="center">
  <img src="media/demo-morph-inspire.gif" alt="Rolling Inspire to generate procedural modal materials" width="100%">
</p>

---

## 4. Shape and Size

A material decides how an object **rings** (how long, how bright, how it decays). Its **shape** decides **which partials** it has. The **Body** panel lets you pick both separately, so steel can be a bar, a plate, a bell or a drum.

<p align="center">
  <img src="media/demo-shape-size.gif" alt="Striking while clicking through Bar, Plate, Shell, Drum and Tube, then dragging Size from small to huge" width="100%">
</p>

- **Shape strip:** click a cell, or drag across the strip to blend smoothly between neighbours (the parameter goes from `0` to `5`, so `2.5` is half Plate, half Shell).
  - **`Material`** (default): each material keeps its own measured or recipe partials, exactly like 2.0.
  - **`Bar`:** free-free beam (xylophone, marimba bar, tuning fork prong). Wide, stretched partials: bright and clangy.
  - **`Plate`:** rectangular plate. Dense, inharmonic cluster: sheet metal, cymbals, glass panes.
  - **`Shell`:** bell-like doublets that beat against each other: bowls, bells, cups.
  - **`Drum`:** circular membrane (Bessel ratios). Hollow, pitched thud: toms, tabla, frame drums.
  - **`Tube`:** integer harmonics: pipes, chimes, bottles, strings. The most musical shape.
- **Size slider (`-100%` Tiny to `+100%` Huge):** one move that changes three things together, the way a real object grows: up to two octaves lower, up to 2.5× longer ring, and a darker tilt as it gets bigger. Tiny objects ring higher, shorter and brighter. **Pitch**, **Decay** and **Tilt** still work on top.
- Both glide, so you can sweep them while a sound rings, from MIDI, or with automation.
- **Inharm** still bends whatever shape you choose, and the Partials sculpting stays on the same bar numbers, so a muted partial stays muted when you switch shape.

- **`String`** (the last cell) is a different kind of body: a **waveguide string**, the classic physical model of a plucked or bowed string, instead of 28 separate partials. It gives the exact harmonic series of a real string, with a pluck that brightens and mellows naturally, and bows into a true sawtooth-like violin tone.
  - **Pitch** (and Key Track) tune it, **Decay** is how long it sustains, **Tilt** is the tone (positive is dark like nylon or gut, negative is bright like steel), **Strike Pos** is where it is plucked or bowed (near the end is thin and nasal, near the middle is round and hollow), and **Spread** widens it.
  - Drag past `Tube` to crossfade the modal body into the string, so half a tube and half a string is a valid sound. While String is on, the Partials panel still shows the modal body it fades from, and says so in its title.

<p align="center">
  <img src="media/demo-string.gif" alt="Clicking String, plucking at two points, then bowing it" width="100%">
</p>

**Try this:** set Corner A to `Steel Plate`, strike with `Metal`, and click through Bar → Plate → Shell → Drum → Tube. Then set Shape to `Drum`, Size to `+80%` and Mallet `Soft` for a big, dark floor tom.

---

## 5. Sculpting the Partials

The **Partials** panel gives direct hands-on control over all 28 resonant modes:

- **Left-drag across bars:** Paint per-mode **level** multipliers (`0×` to `4×`, teal bars) — mute an annoying ringing partial or boost a shimmering overtone cluster.
- **Right-drag or `Shift` + drag:** Paint per-mode **decay** multipliers (`0.05×` to `8×`, ochre ticks & polyline) — shorten low boom while letting upper bells ring out, or vice versa.
- **Reset:** **Double-click** the bars or click **`Flat`** (top-right; it lights up only when something is sculpted) to restore all 28 level and decay multipliers to `1.0×`.
- **Nyquist indicator:** Modes pushed above `46%` of the sample rate automatically fade out cleanly and dim their frequency labels under the bars.
- Sculpting glides too: you can paint while a sound rings.
- All sculpting, `Captured Custom` data, and `Inspired` recipes are saved automatically inside your REAPER project.

---

## 6. Body & Exciter Shaping

- **Body knobs (`Pitch`, `Decay`, `Inharm`, `Tilt`, `Shimmer`, `Tension`, `Strike Pos`, `Spread`):**
  - **`Inharm` (`0–100%`):** At **`50% TRUE`**, modes use the exact material ratios. Below `50%` (`HARM` / `BAR`), partials pull toward musical integer harmonics; above `50%` (`PLATE` / `CHAOS`), stiff quadratic dispersion and subtle chaos turn clean hits into metallic clangs and sci-fi debris.
  - **`Tilt` (`-100%..+100%`):** Positive values damp high partials faster (natural acoustic absorption); negative values damp lows faster for airy, shimmering metallic tails.
  - **`Shimmer` (`0–100%`, default `35%`):** every mode is a pair of twin resonators. Shimmer detunes the pair so they beat slowly (about 0.3 to 3 Hz, never more than 12 cents), the way the doublet modes of a real bell, glass or plate do, and spreads the pair across the stereo field (scaled by **Spread**). At `0%` the twins are identical and the body is a clean, still, mono-per-mode resonator.
  - **`Tension` (`0–100%`, default `0%`):** louder ringing raises every mode's pitch a little (up to about 4 semitones at full level), and it settles as the ring decays. Hard hits get the characteristic downward "bwow" of a tom, gong, thunder sheet or struck steel; soft hits barely bend.

<p align="center">
  <img src="media/demo-shimmer-tension.gif" alt="Metal hits with Shimmer then Tension turned up" width="100%">
</p>

- **Exciter (`Bright`, `Punch`, `Drive`, `Warmth`, `Bow`, `Rattle`, `Body Mix`, `Output`):**
  - **`Bow` (`0–100%`, default `50%`):** bow pressure for the pad and for Bow mode. Low pressure is airy and glassy and may only half-catch; around the middle is a clean sung tone; high pressure grinds and, on metal, can lock into a raw lower growl. Dragging high or low on the pad scales it up or down from here.
  - **`Rattle` (`0–100%`, default `0%`):** a loose part that buzzes against the body every time it swings past a small gap, like snare wires under a drum, a sitar or tanpura bridge, a loose screw on sheet metal or a cracked bell. More Rattle means a smaller gap, so quieter hits buzz too and loud hits sizzle longer. The buzz follows the body's own motion, so it pulses at the body's pitch and dies with the ring.

<p align="center">
  <img src="media/demo-rattle.gif" alt="Turning Rattle up between drum hits so they start to buzz like snare wires" width="100%">
</p>

  - **`Bright`:** high-passes the input before it reaches the body and the dry path. The body always gets a gentle fixed low cut (140 Hz, first order) so bass thumps and kicks no longer overdrive the lowest modes.
  - **`Punch` (`-100%..+100%`):** dual-envelope transient shaper. It shapes the **dry attack** fully and the body feed only gently, so the ring level stays steady while you dial in snap.
  - **`Warmth` (`0–100%`):** soft saturation of the body that glues dense modal chords together.
  - **Levels:** the body is calibrated so ordinary transients come out at a sensible level and hits keep their dynamics. A leveler eases the body down only when sustained or tonal input makes it run hot, and a transparent soft clip (linear below about -1.4 dBFS) catches stray peaks. There is no hard limiter in the path.

---

## 7. Material Capture & Surface Variations

Both companion actions install automatically with Resonance Maker in REAPER's Action List:

### Capture Material from Selected Item
Run **`Script: tRoshan_Resonance Maker - Capture material from selected item.lua`**:
1. Select any resonant audio item on the timeline (a real bell, wrench hit, glass clink, ceramic tap, or metal door slam).
2. Run the action. It reads up to `2.5 s` from the active take, locates the onset, runs an 8192-point pure-Lua FFT with parabolic peak picking and two-window T60 decay estimation, and transfers up to 28 modes into Resonance Maker's **`Captured Custom`** slot at its exact fundamental pitch:

<p align="center">
  <img src="media/captured-material.png" alt="Captured 330 Hz bell partials loaded into Resonance Maker Corner A with exact frequencies visible in Partials" width="100%">
</p>

3. Play your captured object on the Strike surface, drive it with dry footsteps or drum hits, or morph it against any of the 12 built-in materials in the other three corners!

### Create Surface Variations
Run **`Script: tRoshan_Resonance Maker - Create surface variations.lua`**:
1. Select one or more dry impact or footstep items on the timeline.
2. Run the action: it creates four color-coded tracks beneath your source (**`Surface - Wood`**, **`Surface - Metal`**, **`Surface - Stone`**, **`Surface - Glass`**), duplicates your item(s) onto each track, and loads a tailored Resonance Maker preset on every track in one undo step.

---

## 8. Sound Design Recipes

<details>
<summary><strong>Recipe 1:</strong> Turning One Dry Thud into Four Game Footstep Surfaces</summary>

1. Select a dry shoe-tap or cloth-thump item on the timeline.
2. Run **`Script: tRoshan_Resonance Maker - Create surface variations.lua`**.
3. Solo each generated track (`Wood`, `Metal`, `Stone`, `Glass`) and fine-tune **`Body Mix`** (`55–80%`) and **`Decay`** (`0.25–1.5 s`) so the dry shoe transient stays grounded while the surface body sells the material.

</details>

<details>
<summary><strong>Recipe 2:</strong> Sci-Fi Forcefield / Hull Drone (Bow)</summary>

1. Put **JS: Resonance Maker** on an empty track and arm track output recording.
2. Assign Corner A = **`Sci-Fi Hull`**, Corner B = **`Sci-Fi Armor`**, Corner C = **`Crystal Glass`**, Corner D = **`Anvil`**.
3. Set **`Decay = 3.2 s`**, **`Inharm = 64% (PLATE)`**, **`Warmth = 45%`**, **`Spread = 85%`**, **`Body Mix = 100%`**.
4. Drag slowly across the **Strike** surface to bow it (top for screeching metallic friction, bottom for low hull groans) while nudging the **Morph** puck.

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
3. Left-drag the **Partials** bars to mute dissonant upper partials for a clean pitched instrument.

</details>

<details>
<summary><strong>Recipe 5:</strong> Tuned Gong or Steel Drum from a MIDI Clip</summary>

1. Put **JS: Resonance Maker** on an empty track and draw a MIDI item with a melody.
2. Corner A = **`Bronze Bell`**, Corner B = **`Steel Plate`**, puck about 30% toward B; **Mallet = `Soft`** for a steel drum, **`Metal`** for a gong.
3. Switch **Key Track** on, set **`Decay = 3–5 s`**, **`Shimmer = 55%`**, **`Tension = 35%`** (gong) or **`10%`** (steel drum), **`Body Mix = 100%`**.
4. Vary note velocities: louder notes bend further and sound brighter.

</details>

<details>
<summary><strong>Recipe 6:</strong> Creaking Door or Bowed Cymbal (Bow)</summary>

1. Corner A = **`Hollow Wood`** for a creak, or **`Steel Plate`** with Shape **`Plate`** for a bowed cymbal; **`Decay = 2.5 s`**, **`Shimmer = 60%`**.
2. For the creak, set **`Bow = 85%`** and drag slowly: the bow grabs and slips in heavy, irregular creaks. For the cymbal, set **`Bow = 40%`** and drag steadily: it blooms into a sustained, shimmering drone.
3. Record the track output while you perform, then pick the best take.

</details>

<details>
<summary><strong>Recipe 7:</strong> Singing Glass from a Synth Pad (Bow mode)</summary>

1. Put a soft pad or a held vocal on the track before Resonance Maker. Corner A = **`Crystal Glass`**, **`Key Track`** on if you also want MIDI.
2. Click **`Bow`** in the Exciter header. The input no longer strikes; its level is the bow speed.
3. **`Bow = 35%`**, **`Body Mix = 100%`**. Swells in the pad now make the glass sing and fade with it.

</details>

<details>
<summary><strong>Recipe 8:</strong> Plucked and Bowed Strings from MIDI</summary>

1. Click **`String`** in the Shape strip and turn **`Key Track`** on. **`Decay = 4 s`**, **`Tilt = +30%`** for a warm gut string, **`Strike Pos = 15%`**.
2. In `Strike` mode, MIDI notes pluck it. Switch Play Mode to **`Bow`** and held notes bow it: velocity sets the bow speed, **`Bow`** sets the pressure.
3. Add **`Rattle = 30%`** for a buzzing sitar-like bridge.

</details>

<details>
<summary><strong>Recipe 9:</strong> Snare, Tambourine-ish Shells and Junk Percussion (Rattle)</summary>

1. Shape **`Drum`**, Size **`+20%`**, Corner A = **`Hollow Wood`**, Mallet **`Hard`**, then **`Rattle = 60–80%`** for snare wires.
2. For junk percussion, use **`Steel Plate`** with Shape **`Plate`** and **`Rattle = 40%`**: a loose sheet of metal that buzzes on loud hits only.
3. Drive it from dry footsteps or a drum loop: only hits loud enough to close the gap rattle, so it follows the dynamics.

</details>

---

[← Back to Overview](../README.md) · [Shortcuts & Reference →](REFERENCE.md)

---

## Undo, A/B and Typed Values

Everything in Resonance Maker is built so that trying things is safe:

- **Undo / Redo** (header buttons, or **Ctrl+Z** and **Ctrl+Shift+Z** / **Ctrl+Y** while the window has focus): every knob drag, slider move, pad drag, material pick, Inspire roll and sculpt stroke is one step (up to 32). Strikes and bow strokes on the surface are auditions and are never recorded.
- **A/B:** click **A** or **B** to switch between two complete sounds; the one you leave is remembered. **Right-click** A/B to copy the current sound into the other slot, then change one and flip back and forth.
- **Typed values:** **Alt-click** any knob or the Size slider, type a value and press **Enter** (**Esc** cancels). Units are optional: `2.5s`, `250ms`, `-6`, `+12`.
- **Reset:** double-click a knob, the Size slider, the morph pad or the Partials bars.
- **Fine control:** hold **Shift** while dragging or scrolling.
- **Space** strikes again at the last spot, so you can keep both hands on the knobs.
- The **hint line** at the bottom names the control under the mouse and what it does.

Nothing in Resonance Maker renders or writes files on its own. When you like a sound, render it yourself.
