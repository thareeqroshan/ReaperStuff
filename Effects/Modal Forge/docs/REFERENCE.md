# Resonance Maker — Shortcuts, Reference & FAQ

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)

Quick-lookup reference for **Resonance Maker v2.3**. Shortcuts are shown up front; expand any section below for parameter ranges, material recipes, surface presets, and troubleshooting.

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Strike** surface | Click | Trigger mallet strike (`X` = Strike Position, `Y` = Velocity) |
| | Left-drag across surface | Bow: drag speed sets bow speed, height sets pressure (scaled from the **Bow** knob); letting go lifts the bow |
| | `Space` (window focused) | Strike again at the last spot |
| **MIDI** | Note-on on the track | `Strike` mode: strike with the note's velocity (sample-accurate) · `Bow` mode: bow while the note is held (velocity = bow speed) |
| | Click **Key Track** (header) | Notes also set the pitch (C4 = Pitch knob) · click again for strike-only |
| **Material** pad | Left-drag puck · Double-click | Morph smoothly across 4 corners · Re-center `(0.50, 0.50)` |
| | Click corner chip (`A` / `B` / `C` / `D`) | Pick from 12 recipes + `Custom ▸ Captured / Inspired` |
| **Knobs** *(8 Body, 8 Exciter)* | Drag up/down · `Shift` + drag | Adjust value · 5× fine adjustment |
| | Mouse wheel · Double-click | Nudge value (`±2%`) · Reset to default |
| | `Alt` + click | Type a value (`Enter` sets, `Esc` cancels) |
| **Shape** strip | Click a cell · drag across · double-click | Pick `Material`, `Bar`, `Plate`, `Shell`, `Drum`, `Tube`, `String` · blend between neighbours (past `Tube` crossfades into the string) · back to `Material` |
| **Exciter** header | Click `Strike` / `Bow` | Play Mode: what MIDI notes and input audio do |
| **Size** slider | Click / drag · `Shift` + drag · wheel | Set size (`Tiny` → `Huge`) · fine · nudge |
| | Double-click · `Alt` + click | Reset to `0%` · type a value |
| **Partials** *(28 bars)* | Left-drag across bars | Paint per-mode level multipliers (`0×` – `4×`) |
| | Right-drag or `Shift` + drag | Paint per-mode decay multipliers (`0.05×` – `8×`) |
| | Double-click or click **`Flat`** | Reset all 28 level and decay sculpt multipliers to `1.0×` |
| **Header** | Click a **Mallet** cell · **`Inspire`** | Switch mallet impulse · Generate procedural material into nearest corner |
| | **Undo** / **Redo** · `Ctrl+Z` / `Ctrl+Shift+Z` or `Ctrl+Y` | Step back / forward through edits (32 steps; strikes are not recorded) |
| | Click **A** / **B** · Right-click A/B | Switch between two sounds · Copy this sound to the other slot |
| **Anywhere** | Hover | The hint line at the bottom explains the control under the mouse |
| **Window edge** | Drag to resize | Zoom the whole interface: every control and all text grow with the window and stay sharp |

---

## Detailed Reference

<details>
<summary><strong>Parameter Ranges & Defaults</strong> (all 29 automatable parameters)</summary>

| Param | Name | Range | Default | Note |
| :-: | --- | --- | :-: | --- |
| 0 | **Pitch (st)** | `-36.0` – `+36.0 st` | `0.0 st` | Base `220 Hz` (`27.5 Hz – 1760 Hz`) |
| 1 | **Inharmonicity (%)** | `0%` – `100%` | `50%` | `50%` = exact material ratios (`TRUE`); `<50%` harmonic; `>50%` dispersive/chaotic |
| 2 | **Decay (s)** | `0.05` – `15.00 s` | `1.80 s` | Log-scaled knob; global T60 reference |
| 3 | **Damping Tilt (%)** | `-100%` – `+100%` | `0%` | `+` damps highs faster · `-` damps lows faster |
| 4 | **Body Mix (%)** | `0%` – `100%` | `85%` | Dry conditioned exciter vs. 28-mode resonant body |
| 5 | **Exciter Brightness (%)** | `0%` – `100%` | `35%` | 1st-order HPF sweeping `20 Hz – 4000 Hz` |
| 6 | **Input Drive (dB)** | `-12.0` – `+24.0 dB` | `0.0 dB` | Pre-exciter input gain |
| 7 | **Transient Punch (%)** | `-100%` – `+100%` | `+25%` | Dual-envelope transient shaper: full on the dry attack, gentle on the body feed |
| 8 | **Warmth (%)** | `0%` – `100%` | `20%` | Soft body saturation (Padé tanh), level-matched |
| 9 | **Stereo Spread (%)** | `0%` – `100%` | `60%` | Per-mode alternating golden-ratio panning; also spreads each mode's twin pair when Shimmer is up |
| 10 | **Strike Position (%)** | `0%` – `100%` | `30%` | `0%` Center (warm) → `100%` Edge (bright/nodal comb) |
| 11–12 | **Morph X / Y** | `0.000` – `1.000` | `0.50, 0.50` | 2D bilinear weights across Corners A, B, C, D |
| 13–16 | **Corner A / B / C / D** | `0` – `13` | `0, 1, 2, 3` | Assigned material slot per corner |
| 17 | **Mallet** | `Hard`, `Soft`, `Metal`, `Wood` | `Hard` | Built-in Strike pad impulse & contact click |
| 18 | **Output (dB)** | `-24.0` – `+12.0 dB` | `0.0 dB` | Master gain before the transparent soft clip |
| 19 | **Instance ID** | `0` – `10000000` | *(auto)* | Used to target FFT material capture via `gmem` |
| 20 | **Shimmer (%)** | `0%` – `100%` | `35%` | Twin-resonator beating (0.3–3 Hz, max 12 cents) and pair width; `0%` = still, single resonators |
| 21 | **Tension (%)** | `0%` – `100%` | `0%` | Loud ringing raises pitch (up to ~4 st), relaxing as it decays |
| 22 | **MIDI Key Track** | `Off`, `On` | `Off` | `On`: MIDI notes set pitch, C4 = Pitch knob. Notes always strike |
| 23 | **Shape** | `0` – `5` | `0` (Material) | `0` Material ratios · `1` Bar · `2` Plate · `3` Shell · `4` Drum · `5` Tube; fractional values blend neighbours |
| 24 | **Size (%)** | `-100%` – `+100%` | `0%` | `+100%`: 2 octaves lower, ~2.5× longer ring, darker tilt · `-100%`: the opposite |
| 25 | **String (%)** | `0%` – `100%` | `0%` | Crossfades the modal body into a waveguide string (the `String` cell sets `100%`). Pitch, Decay, Tilt (tone), Strike Pos (pluck/bow point) and Spread apply |
| 26 | **Bow Pressure (%)** | `0%` – `100%` | `50%` | Bow pressure for pad drags and Bow mode: low = airy, high = gritty growl |
| 27 | **Rattle (%)** | `0%` – `100%` | `0%` | Loose-contact buzz each time the body swings past a gap; more = smaller gap |
| 28 | **Play Mode** | `Strike`, `Bow` | `Strike` | `Bow`: held MIDI notes and input audio bow the body (velocity / input level = bow speed) instead of striking |

</details>

<details>
<summary><strong>All 14 Material Slots</strong></summary>

| # | Material | Acoustic Character |
| :-: | --- | --- |
| 0 | **Hollow Wood** | Free-free bar modes + short damped hollow cavity body |
| 1 | **Steel Plate** | Rectangular 2D plate eigenvalues with sustained metallic ring |
| 2 | **Crystal Glass** | Thin-shell bending modes in shimmering beating doublets |
| 3 | **Sci-Fi Hull** | Geometric partial pairs with slow phasing resonances |
| 4 | **Stone Cavern** | Dense dull low-boom cluster with short upper decay |
| 5 | **Shattered Glass** | Sparse bright high-frequency random shards |
| 6 | **Ceramic Pot** | Smooth slightly stiff partials with warm mid-body rolloff |
| 7 | **Anvil** | Strong fundamental anchored under a dense metallic upper cluster |
| 8 | **Tension Wire** | Stiff string dispersion (`k·√(1 + 0.0012k²)`) |
| 9 | **Bronze Bell** | Classic bell hum/prime/tierce/quint/nominal partials + upper shimmer |
| 10 | **Plastic Hollow** | Steep rolloff and heavily damped short hollow knock |
| 11 | **Sci-Fi Armor** | Ring-modulated carrier/sideband metallic armor resonance |
| 12 | **Captured Custom** | Populated by `Capture material from selected item.lua` (defaults to Bronze Bell until captured) |
| 13 | **Inspired** | Procedurally generated on demand via **`Inspire`** |

</details>

<details>
<summary><strong>Surface Variation Presets</strong> (<code>Create surface variations.lua</code>)</summary>

| Track | Pitch | Inharm | Decay | Tilt | Mix | Corners (`A / B / C / D`) |
| --- | :-: | :-: | :-: | :-: | :-: | --- |
| **Surface - Wood** | `-2 st` | `46%` | `0.38 s` | `+38%` | `68%` | Hollow Wood / Plastic / Ceramic / Hollow Wood |
| **Surface - Metal** | `+3 st` | `62%` | `1.95 s` | `-10%` | `80%` | Steel Plate / Anvil / Bronze Bell / Sci-Fi Hull |
| **Surface - Stone** | `-7 st` | `55%` | `0.55 s` | `+52%` | `62%` | Stone Cavern / Ceramic / Anvil / Stone Cavern |
| **Surface - Glass** | `+14 st` | `52%` | `1.45 s` | `-22%` | `78%` | Crystal Glass / Shattered Glass / Tension Wire / Crystal Glass |

</details>

<details>
<summary><strong>Installed Files</strong> (relative to REAPER Resource Path)</summary>

| Path | Purpose |
| --- | --- |
| `Effects/tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx` | Main `JS: Resonance Maker` plugin (parameters and UI) |
| `Effects/tRoshan Scripts/Effects/Modal Forge/modal_forge_engine.jsfx-inc` | Audio engine (materials, shapes, modes, exciters, output stage) |
| `Effects/tRoshan Scripts/Effects/Modal Forge/maker_kit.jsfx-inc` | Shared Maker Kit UI (theme, knobs, sliders, menus, hint line) |
| `Effects/tRoshan Scripts/Effects/Modal Forge/maker_undo.jsfx-inc` | Shared Maker Kit undo/redo and A/B snapshots |
| `Scripts/tRoshan Scripts/Effects/Modal Forge/tRoshan_Resonance Maker - Capture material from selected item.lua` | FFT + T60 material capture action |
| `Scripts/tRoshan Scripts/Effects/Modal Forge/tRoshan_Resonance Maker - Create surface variations.lua` | 4-track surface variation generator |
| `Scripts/tRoshan Scripts/Effects/Modal Forge/Functions/Modal Forge analyzer.lua` | Shared FFT analyzer & preset library (`@noindex`) |

</details>

---

## FAQ & Troubleshooting

<details>
<summary><strong>The text is too small to read comfortably</strong></summary>

Drag the plugin window bigger (its edge or corner, or widen the FX chain's plugin pane). The interface zooms to fit the window and is redrawn sharp at the new size, so text, knobs and buttons all grow together. On Windows, the text uses Segoe UI, and on macOS, Helvetica Neue. On HiDPI or scaled displays, REAPER draws the window at full resolution.

</details>

<details>
<summary><strong>Do captured materials and Partials edits save with my REAPER project?</strong></summary>

**Yes.** Both the **Captured Custom** slot (slot 12), the **Inspired** slot (slot 13), and all 28 **Partials** level & decay sculpt curves are stored directly inside the plugin's project state (`@serialize`).

</details>

<details>
<summary><strong>What kinds of recordings work best with <code>Capture material from selected item.lua</code>?</strong></summary>

Clean single hits or rings with at least ~100–300 ms of audible decay (bells, metal strikes, glass clinks, pots, wood blocks, synth pings). The analyzer automatically skips the first 3 ms of click transient and extracts up to 28 spectral peaks with per-partial T60 decay estimates.

</details>

<details>
<summary><strong>Why are some frequency labels on the right side of Partials dimmed?</strong></summary>

Those modes sit above `46%` of your project sample rate (near Nyquist). Resonance Maker smoothly fades them out so they never alias — lower **`Pitch`** or **`Inharm`** to pull them back into the audible band.

</details>

<details>
<summary><strong>Do Undo and A/B save with my project?</strong></summary>

The **current** sound always saves with the project. The undo history and the other A/B slot live only while the project is open, so they start fresh after reloading. Use REAPER presets for sounds you want to keep.

</details>

<details>
<summary><strong>Can aggressive morphing or extreme settings make the resonator self-oscillate or clip?</strong></summary>

No. Every resonator is an energy-preserving complex rotation scaled strictly inside the unit circle, so it stays stable through any sweep. The engine zeroes its states when it goes silent (no denormals), a gentle leveler eases the body down under sustained hot input, and a transparent soft clip keeps the output below 0 dBFS.

</details>

<details>
<summary><strong>Version 1 sounded loud and squashed. Why does 2.0 sound quieter?</strong></summary>

Version 1 drove its body more than 20 dB too hot into a hard limiter, so every hit came out at the same flattened level with distortion and pumping. 2.0 is calibrated so a typical transient rings at a sensible level and quiet hits stay quiet. If you want it louder, raise **Output** or **Drive**: there is plenty of headroom, and the soft clip only touches the very top.

</details>

<details>
<summary><strong>MIDI notes do nothing.</strong></summary>

Check that the MIDI item is on the **same track** as Resonance Maker (or the track receives MIDI from a send) and that the transport is playing. The dot on the **Key Track** switch flashes for every note-on that reaches the plugin. A note with velocity 0 counts as a note-off and does not strike.

</details>

<details>
<summary><strong>How much CPU does it use?</strong></summary>

In headless REAPER 7 on a cloud VM, one instance ringing continuously with Shimmer on rendered 64 s of audio in about 3.3 s (roughly 5% of one core, including REAPER's own overhead). With Shimmer at `0%` it runs single resonators and costs about a third less. When nothing is ringing the body sleeps, which costs about half of what version 1 did at idle.

</details>

---

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)
