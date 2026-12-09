# Distance Maker – developer notes

How Distance Maker works inside, how to change it and how to test it: the 2D blueprint geometry and ray-wall acoustics, the rolloff curves and air absorption, the distance-driven ER/FDN space and worldizer chain, the shared-math sync workflow (`sync_shared.py`), the code and memory layout, the `gmem` protocol, the companion scripts, the sandbox test suite, and the JSFX/Lua/REAPER pitfalls learned along the way. Read this before editing `perspective_studio.jsfx` or its companion ReaScripts.

## What it is
- **JS: Distance Maker** (`Effects/Perspective Studio/perspective_studio.jsfx`): an interactive spatial-context, distance/occlusion simulator and post-production worldizer for game audio and film/TV post.
- **DSP chain:** optional built-in audition signals (`Dialogue Burst`, `Transient Click`, `Pink Ambience`, `Voice Spam`) summed with track input → high-shelf air damping (5 kHz) + Cytomic SVF air absorption LPF (with rear-head darkening) → Cytomic SVF wall occlusion/diffraction LPF + material body-resonance peaking EQ → mono distance-driven reverb send (post-occlusion, pre-distance) feeding 8-tap early reflections + 2-stage allpass diffuser + 4-line Hadamard FDN tail → direct distance & occlusion gain → far-field stereo narrowing + equal-power azimuth panning + off-ear head-shadow LPF & micro-ITD (up to 0.62 ms) → parallel Effect Mix → 8-profile Worldizer chain (HP/LP/Peak/Padé saturation/underwater wobble) → Output Gain → optional non-spatialized game-mix Background Bed (`Room Tone`, `Battle Rumble`, `Crowd Walla`) → NaN/runaway reset guard.
- **Maker Kit UI (`@gfx 980 620`):** draggable source, listener + facing ring and wall (ends stretch and turn it) across 7 materials, live sound paths (**green** clear, **amber** round the edge, **rose** through the wall), a clickable 65-point level & air graph, 8 one-click scenes + a saved `Custom` (`Save`), `Dice`, undo/redo and A/B, and an Audition panel.
- **Two companion ReaScripts** bundled via `//provides:`:
  - **Snap perspective to scene cuts**: reads project markers and/or regions (for example, cuts created by **Video Scene Detect**), maps cut names to Perspective Scenes `0..8`, and writes clean square-step automation envelopes on `slider1`.
  - **Export attenuation table**: evaluates the active distance rolloff, air-absorption LPF, and reverb send parameters and exports a Wwise/FMOD-ready breakpoint table (`Distance_m`, `Gain_dB`, `Air_LPF_Hz`, `Wwise_LPF_Pct`, `Reverb_Wet_Pct`, `FMOD_Linear_Gain`) to clipboard (TSV/CSV/Markdown) or CSV file.

## Files
This repository is the only source: edit the files here, regenerate the `u_*` shared-math copy when needed, test in the headless REAPER sandbox, and release through ReaPack.

| File | Role |
|---|---|
| `Effects/Perspective Studio/perspective_studio.jsfx` | Main JSFX (~2,184 lines) and the ReaPack package: header carries `//version:`, `//changelog:`, and `//provides:`. `ext_noinit = 1`, `gfx_ext_retina = 1`. |
| `Effects/Perspective Studio/tRoshan_Distance Maker - Snap perspective to scene cuts.lua` | `[script main]`, `-- @noindex` (228 lines). Compact ReaImGui scene-cut mapper (`640×440`), direct fallback when ReaImGui is absent, plus non-blocking automation hook. |
| `Effects/Perspective Studio/tRoshan_Distance Maker - Export attenuation table.lua` | `[script main]`, `-- @noindex` (189 lines). ReaImGui breakpoint table viewer & exporter (`680×450`), clipboard/console fallback without ReaImGui, plus non-blocking automation hook. |
| `Effects/Perspective Studio/Functions/Perspective Studio helper.lua` | `[script nomain]`, `-- @noindex` (568 lines). Shared FX lookup/insertion, keyword-to-scene matcher, square-step envelope writer (`PARMENV` range-aware), exact Lua mirror of JSFX curve/air/wet math, and Wwise/FMOD formatters. |
| `Effects/Perspective Studio/dev/sync_shared.py` | Regenerates `//@@UI_COPY_BEGIN..END` (`u_*`) from `//@@SHARED_BEGIN..END` (`a_*`). Supports `--check` for verification. |
| `Effects/Perspective Studio/dev/` | Ignored by `.reapack-index.conf` (never installed by ReaPack). Contains these notes, `.gitignore` (`shots/`, `*.wav`), `sync_shared.py`, `test_perspective.lua` (DSP + scripts suite), `ui_test.lua` (UI regression), `gif_scenario.lua` and `make_gifs.py` (docs media). |
| `Effects/Perspective Studio/maker_kit.jsfx-inc`, `maker_undo.jsfx-inc` | Byte-identical copies of the shared Maker Kit (`Effects/Maker Kit/`), listed in `//provides:`. Never edit here; run `bash .agents/sync-maker-kit.sh`. |

ReaPack installs the JSFX at `Effects/tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx` and the scripts under `Scripts/tRoshan Scripts/Effects/Perspective Studio/` (`tRoshan_Distance Maker - Snap perspective to scene cuts.lua`, `tRoshan_Distance Maker - Export attenuation table.lua`, and `Functions/Perspective Studio helper.lua`), all inside REAPER's resource folder. The headless sandbox installs them at the same paths.

## Development workflow
1. Edit the files in `Effects/Perspective Studio/` on a branch.
   - **Shared math rule:** all geometry, rolloff curve, occlusion/diffraction, wet-send, and scene-recall math lives between `//@@SHARED_BEGIN` and `//@@SHARED_END` (`a_*` functions, lines 152–286). **Edit only the `a_*` block**, then regenerate the `u_*` copy (`//@@UI_COPY_BEGIN..END`, lines 288–422):
     ```bash
     python3 "Effects/Perspective Studio/dev/sync_shared.py"
     python3 "Effects/Perspective Studio/dev/sync_shared.py" --check
     ```
   - **Lua parity rule:** `Perspective Studio helper.lua` mirrors `eval_curve_db`, `eval_air_lpf_hz`, `eval_dist_norm`, `eval_reverb_wet_pct`, and `SPACE_BASE_WET` in Lua (not touched by `sync_shared.py`). Update both if you change rolloff, air-absorption, or space base-wet math.
2. Run a fast Lua syntax check:
   ```bash
   luac5.4 -p \
     "Effects/Perspective Studio/Functions/Perspective Studio helper.lua" \
     "Effects/Perspective Studio/tRoshan_Distance Maker - Snap perspective to scene cuts.lua" \
     "Effects/Perspective Studio/tRoshan_Distance Maker - Export attenuation table.lua" \
     "Effects/Perspective Studio/dev/test_perspective.lua"
   ```
3. Run the headless REAPER 7 integration suite and inspect the 3 generated screenshots:
   ```bash
   reaper-sandbox --script "Effects/Perspective Studio/dev/test_perspective.lua" \
     --shots-dir "Effects/Perspective Studio/dev/shots"
   ```
   This spins up a throw-away portable REAPER in Xvfb + openbox with Dummy Audio, installs the JSFX and companion scripts at their ReaPack paths, runs all 17 checks, and saves `perspective_clear.png`, `perspective_occluded_wall.png`, and `perspective_helmet_comms.png` (git-ignored).
4. To try a change in a desktop REAPER install, copy `perspective_studio.jsfx` over `Effects/tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx` in your resource folder, then recompile (**Edit…** → `Ctrl+S` in the JSFX IDE, or toggle offline/online). Quick sanity checks in REAPER:
   - **34 parameters** exposed (31 hidden sliders + REAPER's Bypass, Wet, Delta).
   - Click **Play** (or press Space) and drag the source behind the wall: the path turns green → amber → rose, the header says so in words, the `WALL` and `TONE` readouts update, and the header meter moves.
   - If the meter stays dead, either the JSFX failed to compile or REAPER's audio device is closed while inactive (`audiocloseinactive`).
5. Release: bump `//version:` and update `//changelog:` in `perspective_studio.jsfx`, verify `sync_shared.py --check` + sandbox tests + `reaper-check`, commit, push, and open a PR to `master`. Never hand-edit `index.xml`.

## Parameter layout
All 31 sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **34 total params** (31 sliders + Bypass, Wet, Delta).

| Param | Slider | Default | Range | Step | Name / Enum |
|---:|---:|---:|---|---:|---|
| 0 | `slider1` | `2` | `0..8` | `1` | Perspective Scene: `0:Custom (stored)`, `1:Intimate / Close`, `2:Mid Room`, `3:Next Room (Closed Door)`, `4:Down Hallway`, `5:Distant Exterior`, `6:Car Cabin`, `7:Helmet / Comms`, `8:Underwater` |
| 1 | `slider2` | `4.5` | `0.5..80` | `0.01` | Source Distance (m) |
| 2 | `slider3` | `-38` | `-180..180` | `0.1` | Source Azimuth (deg, compass: `0°` = North, CW+) |
| 3–5 | `slider4..6` | `0.5, -3, 0` | `-40..40`, `-25..25`, `-180..180` | `0.01 / 0.1` | Listener X (m), Listener Y (m), Listener Facing (deg, compass) |
| 6–9 | `slider7..10` | `4.2, 2.2, 3.6, 100` | `-60..60`, `-40..40`, `0.5..60`, `-180..180` | `0.01 / 0.1` | Wall Center X / Y, Wall Length (m), Wall Angle (deg, math: `0°` = East, CCW+) |
| 10 | `slider11` | `2` | `0..6` | `1` | Wall Material: `0:None / Open`, `1:Glass Window`, `2:Wood Door`, `3:Drywall`, `4:Concrete`, `5:Heavy Steel`, `6:Underwater / Submerged` |
| 11 | `slider12` | `0` | `0..100` | `0.1` | Occlusion Amount (%) — manual override blend toward full material transmission |
| 12 | `slider13` | `0` | `0..3` | `1` | Rolloff Curve: `0:Logarithmic / Inverse`, `1:Linear`, `2:S-Curve`, `3:Custom Exponential` |
| 13–16 | `slider14..17` | `1, 40, 48, 2` | `0.5..20`, `2..80`, `6..80`, `0.2..5` | `0.01 / 0.1` | Min Distance (m), Max Distance (m), Max Attenuation (dB), Custom Exponent |
| 17 | `slider18` | `100` | `0..200` | `0.1` | Air Absorption (%) |
| 18–19 | `slider19..20` | `2, 100` | `0..7`, `0..200` | `1 / 0.1` | Space Type (`0:Dry`, `1:Small Room`, `2:Living Room`, `3:Hallway`, `4:Large Hall`, `5:Exterior`, `6:Car Cabin`, `7:Tiled Bathroom`), Space Amount (%) |
| 20–21 | `slider21..22` | `0, 100` | `0..7`, `0..100` | `1 / 0.1` | Worldizer Profile (`0:Off`, `1:Small Speaker`, `2:Phone / Radio`, `3:Car Cabin`, `4:Helmet Comms`, `5:Megaphone / PA`, `6:TV Next Room`, `7:Underwater`), Worldizer Mix (%) |
| 22–25 | `slider23..26` | `70, 60, 100, 0` | `0..100`, `0..100`, `0..100`, `-24..12` | `0.1` | Head Shadow (%), Far-Field Narrowing (%), Effect Mix (%), Output Gain (dB) |
| 26–29 | `slider27..30` | `0, 0, 0, -36` | `0..3`, `0..1`, `0..3`, `-60..-12` | `1 / 0.1` | Test Signal (`0:Off`, `1:Dialogue Burst`, `2:Transient Click`, `3:Pink Ambience`), Voice Spam, Background Bed (`0:Off`, `1:Room Tone`, `2:Battle Rumble`, `3:Crowd Walla`), Bed Level (dB) |
| 30 | `slider31` | `16` | `6..160` | `0.1` | Stage View (m) — blueprint viewport horizontal span |

**Scene recall vs. manual edits:** `@block` checks `floor(slider1 + 0.5) != last_scene` and recalls all 24 scene sliders (`slider2..24`, `slider31`), leaving `slider25..30` (Effect Mix, Output Gain, Audition controls) untouched. If a Perspective Scene automation envelope is active on `slider1`, it will re-apply that scene's sliders whenever the scene changes; automated tests or scripts that want to override individual curve parameters after writing a scene envelope must clear or bypass the scene envelope first.

## DSP & acoustics internals

### 2D blueprint coordinate system (two angle conventions!)
- World axes: `+X` = East (right), `+Y` = North (up). Screen projection in `@gfx`: `ppm = 544 / clamp(slider31, 6, 160)`, `sx = 292 + wx * ppm`, `sy = 257 - wy * ppm`.
- **Source Azimuth (`slider3`) and Listener Facing (`slider6`) use compass angles** (`0°` = `+Y` North, clockwise positive):
  - `sx = lx + d * sin(az)`, `sy = ly + d * cos(az)`
  - `rel = wrap180(az - facing)`, `pan = sin(rel)`, `behind = max(0, -cos(rel))` (`0` front hemisphere, `1` directly behind).
- **Wall Angle (`slider10`) uses standard math angles** (`0°` = `+X` East, CCW positive):
  - `W1 = (Wx - 0.5*Wlen*cos(ang), Wy - 0.5*Wlen*sin(ang))`, `W2 = (Wx + 0.5*Wlen*cos(ang), Wy + 0.5*Wlen*sin(ang))`.

### Ray-wall occlusion, edge diffraction & wall materials (`a_calc`)
- **Intersection:** tests segment `S→L` against `W1–W2` when `mat > 0` (`occl = 1` iff `0 < t < 1` and `0 < u < 1`).
- **Signed edge detour `v`:** computes detour around both endpoints `d_i = |W_i - S| + |L - W_i| - |L - S|`, picks nearest edge `dl = max(0, min(d1, d2))`, and sets `v = occl ? +dl : -dl` (`-100` when `mat == 0`).
- **Continuous obstruction/diffraction across `v = 0`:**
  - Clear/grazing (`v <= 0`): `ld = -6 * exp(v / 0.5)` dB (`-6 dB` at grazing `v = 0`); `fcd = exp(ln(6000) + ln(20000/6000) * (1 - exp(v / 0.5)))` Hz.
  - Shadowed (`v > 0`): `ld = -6 - 14 * sqrt(min(v, 8))` dB (down to `-45.6 dB`); `fcd = max(200, 6000 / (1 + 2.5 * v))` Hz.
- **Power-summed edge + wall transmission:** `ge = 10^(ld/20)` (`1` when `mat == 0`), `gt = (occl && mat > 0) ? 10^(lt/20) : 0`, `gocc = sqrt(ge^2 + gt^2)`. Power weights `wt = gt^2 / max(ge^2 + gt^2, 1e-12)`, `we = 1 - wt` log-blend the occlusion LPF `fcocc = exp(we*ln(fcd) + wt*ln(fct))` and scale body resonance (`resamt = wt`).
- **Manual Occlusion override (`m = slider12 / 100`):** when `m > 0`, linearly blends `gocc` toward `10^(lt/20)`, log-blends `fcocc` toward `fct`, and blends `resamt` toward `1` (using Drywall `mb = 3` as fallback if `mat == 0`).
- **Ray state (`a_state`):**
  - Intersecting (`occl && mat > 0`): `1` (**Diffracted**, Amber) when `v < 1.8 && we > 0.5`, else `2` (**Occluded**, Coral).
  - Non-intersecting: `1` (**Diffracted / Grazing**, Amber) when `mat > 0 && v > -0.75`, else `0` (**Clear LOS**, Emerald).
  - `m > 0.5` forces `a_state = 2` (**Occluded**).

| Idx | Material | Loss (dB) | LPF (Hz) | Body Res (Hz) | Res Gain (dB) | Res Q |
|---:|---|---:|---:|---:|---:|---:|
| 0 | None / Open | `0` | `20000` | `500` | `0` | `1.0` |
| 1 | Glass Window | `-14` | `5000` | `1800` | `+4` | `2.0` |
| 2 | Wood Door | `-20` | `1500` | `260` | `+5` | `1.6` |
| 3 | Drywall | `-26` | `950` | `170` | `+6` | `1.4` |
| 4 | Concrete | `-42` | `380` | `95` | `+5` | `1.2` |
| 5 | Heavy Steel | `-48` | `300` | `140` | `+8` | `4.0` |
| 6 | Underwater / Submerged | `-22` | `650` | `420` | `+7` | `2.5` |

### Distance rolloff curves & air absorption
Let `mn = max(0.5, slider14)`, `mx = max(mn + 0.5, slider15)`, `dn = clamp((d - mn) / (mx - mn), 0, 1)`, `A = slider16`:
- **0 Logarithmic / Inverse:** `-A * min(1, ln(d/mn) / ln(mx/mn))` (0 dB for `d <= mn`).
- **1 Linear (amplitude-linear):** `fl = 10^(-A/20)`, `20 * log10(max(1 - dn*(1 - fl), 1e-6))`.
- **2 S-Curve (Hermite smoothstep):** `-A * dn^2 * (3 - 2*dn)`.
- **3 Custom Exponential:** `-A * dn^max(0.05, slider17)`.

**Air absorption & direct filter chain:**
- Base air LPF: `air_fc(d) = clamp(20000 * 10^(-(d * (slider18 / 100)) / 80), 700, 20000)` Hz.
- Rear-head darkening: `fcair = air_fc(d) * (1 - 0.45 * behind * (slider23 / 100))` (down to `385 Hz` directly behind listener at 100% Head Shadow).
- High-shelf air damping (1-pole crossover at `min(5000, fcap)` Hz): `hsdb = -min(12, d * 0.15 * slider18 / 100)` dB.
- Cytomic TPT SVF direct chain (`k = sqrt(2)`): Air High-Shelf → Air LPF (`fcair`) → Occlusion LPF (`fcocc`) → Wall Body Resonance Peaking (`resf, resdb, resq`). Direct linear gain `gdir = 10^(ddb/20) * gocc`.

### Distance-driven Space engine & spatial imaging
- **Wet send (post-occlusion/air, pre-distance gain):** uses log-normalized distance `dist_norm(d)` regardless of rolloff curve:
  - `wet = SPC_TAB[st*8 + 3] * (slider20 / 100) * (0.35 + 0.65 * dist_norm(d)) * 10^(0.3 * ddb / 20) * gocc^0.6`.
  - Reported wet %: `100 * wet / max(wet + gdir, 1e-9)` — grows naturally as distance increases.
- **8-tap Early Reflections (`ER_B`):** tap times `[7.1, 11.3, 15.7, 19.9, 24.6, 31.2, 38.4, 45.9] ms * sz` with gains `0.80..0.27`, alternating L/R dominant taps (`1.0 / 0.3` cross-bleed), scaled by `ER_level * (1.15 - 0.5 * dist_norm(d)) * 0.55`.
- **2-stage series Allpass Diffuser (`AP_B`):** delays `5.3` and `1.9 ms * sz`, `g = 0.6`.
- **4-line Hadamard FDN (`FDN_B`):** delays `[31.7, 37.9, 43.1, 47.3] ms * sz`, per-line 1-pole damping LPF, orthonormal 4×4 Hadamard feedback matrix with per-line RT60 feedback `10^(-3 * delay_s / max(0.1, RT60))`. Reverb parameters smooth with `sm_slow` (`150 ms` TC) vs `sm` (`25 ms` TC) for direct params.

| Idx | Space Type | Size | RT60 (s) | Damp (Hz) | Base Wet | ER Level | Predelay (ms) |
|---:|---|---:|---:|---:|---:|---:|---:|
| 0 | Dry / Anechoic | `0.50` | `0.20` | `6000` | `0.00` | `0.0` | `0` |
| 1 | Small Room | `0.55` | `0.45` | `7000` | `0.35` | `1.0` | `2` |
| 2 | Living Room | `0.80` | `0.70` | `6000` | `0.45` | `0.9` | `4` |
| 3 | Hallway | `1.25` | `1.50` | `5000` | `0.60` | `1.1` | `6` |
| 4 | Large Hall | `2.20` | `2.60` | `4500` | `0.75` | `0.7` | `18` |
| 5 | Exterior | `1.80` | `0.90` | `3000` | `0.45` | `0.6` | `35` |
| 6 | Car Cabin | `0.25` | `0.25` | `4000` | `0.30` | `1.2` | `1` |
| 7 | Tiled Bathroom | `0.60` | `1.30` | `9000` | `0.70` | `1.2` | `2` |

- **Far-field narrowing, equal-power pan & off-ear head shadow + ITD:**
  - M/S side scaled by `width = clamp(1 - (slider24 / 100) * dist_norm(d), 0, 1)`.
  - Equal-power pan capped to `±78%` (`b_pp = a_pan * 0.78`) so off-ear never goes dead silent.
  - Shadowed ear (`b_sh = (slider23 / 100) * |a_pan|`) gets a 1-pole LPF log-mapped `20 kHz → 1.6 kHz` (normalized by `hs_c20` so `b_sh = 0` is exact bypass `1.0`) plus ITD delay up to **0.62 ms** (`ITD_B`, 1-sample base latency).
- **Parallel Effect Mix (`slider25`):** blends dry input with spatialized direct + ER + FDN **before** the Worldizer.

### Worldizer color profiles (`WZ_TAB`)
Runs post-Effect Mix, pre-Output Gain (bypassed when `wzMix <= 0.0005`): 2-pole Cytomic HPF → 2-pole Cytomic LPF (with `±22%` 0.7 Hz wobble on `Underwater`) → Cytomic Peaking EQ → Padé rational tanh saturation (`w_dr = 1 + 5*sat`) → makeup gain → `slider22` blend.

| Idx | Profile | HP (Hz) | LP (Hz) | Peak (Hz / dB / Q) | Sat | Makeup (dB) | Wobble |
|---:|---|---:|---:|---|---:|---:|---:|
| 0 | Off | `20` | `20000` | `1000 / 0 / 1.0` | `0.00` | `0` | `0` |
| 1 | Small Speaker | `320` | `7000` | `2200 / +6 / 1.2` | `0.35` | `-1` | `0` |
| 2 | Phone / Radio | `450` | `3400` | `1500 / +5 / 1.0` | `0.55` | `+2` | `0` |
| 3 | Car Cabin | `35` | `6000` | `110 / +7 / 1.1` | `0.10` | `-2` | `0` |
| 4 | Helmet Comms | `280` | `4200` | `1150 / +9 / 2.8` | `0.60` | `-1` | `0` |
| 5 | Megaphone / PA | `600` | `4200` | `2400 / +10 / 1.8` | `0.90` | `-3` | `0` |
| 6 | TV Next Room | `160` | `2800` | `750 / +4 / 1.0` | `0.15` | `+3` | `0` |
| 7 | Underwater | `60` | `700` | `320 / +7 / 1.6` | `0.08` | `+4` | `1` |

### Audition bar & built-in Perspective Scenes
- **Test Signals (pre-spatial DSP):** `1 Dialogue Burst` (4 syllables × `0.27 s`, gliding sawtooth glottal pulse through 3 SVF vowel formants + odd-syllable consonant bursts), `2 Transient Click` (`0.09 s` noise + 3.1 kHz / 780 Hz sine pings), `3 Pink Ambience` (continuous 3-pole economy pink noise). Triggered by `Play` (or Space), `gmem[21]`, or `Repeat` (`slider28`) (`0.42 s` interval for Dialogue, `0.11 s` for Click). Clicking `Play` while the test sound is `Off` or `Pink` fires a Dialogue Burst.
- **Background Bed (post-Output Gain, non-spatialized, level `slider30` `-60..-12 dB`):** `1 Room Tone` (700 Hz LPF stereo noise + 60/120 Hz hum), `2 Battle Rumble` (low rumble + random explosions + stereo crackles), `3 Crowd Walla` (3.7 Hz syllable AM on 520/1450 Hz dual-formant noise).
- **8 Built-in Scenes (`SC_TAB`, rows 1–8; row 0 = `Custom`):**

| # | Scene | Dist / Az | Wall (Mat) | Space (%) | Worldizer (Mix%) | Stage View |
|---:|---|---|---|---|---|---:|
| 1 | Intimate / Close | `0.8 m`, `25°` | Side (`Drywall`) | Living Room `45%` | Off | `7 m` |
| 2 | Mid Room | `4.5 m`, `-38°` | Side (`Wood Door`) | Living Room `100%` | Off | `16 m` |
| 3 | Next Room (Closed Door) | `7.5 m`, `8°` | Across LOS (`Wood Door`) | Living Room `110%` | Off | `20 m` |
| 4 | Down Hallway | `24 m`, `88°` | Grazing (`Concrete`) | Hallway `120%` | Off | `32 m` |
| 5 | Distant Exterior | `62 m`, `50°` | Side (`Concrete`), `Max 80 m / 54 dB` | Exterior `100%` | Off | `110 m` |
| 6 | Car Cabin | `5.5 m`, `75°` | Across LOS (`Glass`) | Car Cabin `100%` | Car Cabin `75%` | `12 m` |
| 7 | Helmet / Comms | `0.5 m`, `-70°` | Open (`Open`), `Head Shadow 85%` | Car Cabin `35%` | Helmet Comms `100%` | `6 m` |
| 8 | Underwater | `7 m`, `-25°` | Across LOS (`Submerged`), `Air 60%` | Large Hall `70%` | Underwater `100%` | `20 m` |

- **`Dice` (`ui_dice`):** randomizes Listener, log-distributed Distance (`0.8..55 m`), Azimuth (`±75°` of facing), and wall regime (35% Clear LOS / 37% Edge Diffraction / 28% Solid Occlusion), picks Space `1..7` and 32% chance of Worldizer `1..6`, auto-frames `slider31`, and stores the result into Row 0 (`Custom`).

## Code structure & memory map

### Local memory map
- **Static tables:** `SC_TAB = 0` (`9×24`), `MAT_TAB = 256` (`7×8`), `SPC_TAB = 320` (`8×8`), `WZ_TAB = 400` (`8×8`), `ER_T = 480` (`8`), `ER_GN = 490` (`8`), `FDN_MS = 500` (`4`), `VOW = 510` (`5×3`).
- **Dynamic sample-rate ring buffers (`BUF0 = 1024`, allocated in `dsp_setup()`):**
  - `FDN_B = BUF0`, size `4 * (ceil(0.2*sr) + 8)`
  - `AP_B`, size `2 * (ceil(0.05*sr) + 8)`
  - `ER_B`, size `ceil(0.35*sr) + 8`
  - `ITD_B`, size `2 * 512` (power-of-two masked)
  - Total ~62k slots at 48 kHz (~242k at 192 kHz). Reallocated and zeroed on sample-rate change or NaN reset.

### Section walkthrough (`perspective_studio.jsfx`)
- **`@init` (L62–489):** `ext_noinit = 1`, `gfx_ext_retina = 1`, static tables, `//@@SHARED_BEGIN..END` (`a_*`, L152–286), `//@@UI_COPY_BEGIN..END` (`u_*`, L288–422, auto-generated by `sync_shared.py`), Cytomic SVF helpers, `rd()`, `dsp_setup()`.
- **`@serialize` (L491–497):** persists `ser_v = 1`, `last_scene`, `snap_ok`, `SC_TAB[0..23]` (24 floats), and `scene_init`.
- **`@block` (L499–599):** `dsp_setup()` check → host scene recall → `a_calc()` → target DSP coeffs (snapped on `first_block`) → test signal triggers (`gmem[21]`, `ui_trig`, `Voice Spam`) → `gmem[0..18]` telemetry & `gmem[20]` reset → `ui_pk` / `ui_ts_on`.
- **`@sample` (L601–798):** per-sample smoothing (`sm` 25 ms, `sm_slow` 150 ms) → test signals → direct filter chain → reverb send → direct gain + narrowing + pan + head shadow + ITD → ER + allpass + Hadamard FDN → Effect Mix → Worldizer → Output Gain → non-spatialized Background Bed → NaN/runaway guard (`!(abs(y) < 64)` triggers `dsp_setup()`) → RMS/HF/peak accumulation.
- **`@gfx 980 620`:** drawn with the shared **Maker Kit** (`maker_kit.jsfx-inc` + `maker_undo.jsfx-inc`, byte-identical copies of `Effects/Maker Kit/`; edit only the source there and run `bash .agents/sync-maker-kit.sh`). Accent `K_ACC = K_TEAL`; path colours `C_CLR = K_GRN`, `C_DIF = K_AMBER`, `C_OCC = K_ROSE`. Plugin helpers are `dz_*` (plus `ui_dice`, `ui_store_custom`, `ui_select_scene`, `ui_rand`). Fixed logical layout, scaled by `UIS = gfx_ext_retina` on HiDPI:
  1. **Header** (`12, 10, 956×40`, `dz_header`): state dot + words + distance, `Dice`, Undo / Redo, A/B, `u_meter`.
  2. **Stage** (`12, 58, 560×378`, well `20, 86, 544×342`, `dz_stage`): drawn into offscreen image `5` and blitted into the well, which clips everything cleanly (JSFX has no clip rectangle). Grid, min-distance and current-distance rings, facing cone, the path (`dz_ray`), wall + hatching + end handles, worldizer halo, listener (ring, nose, ears dimmed by head shadow), source orb with ripples and distance tag, worldizer badge, north mark and scale bar. Zoom buttons and the view width sit in the panel title.
  3. **Readouts** (`12, 444`, five 108×60 cards, `dz_readouts`) and **Audition** (`12, 512, 560×76`, `dz_audition`).
  4. **Scene** (`584, 58, 384×100`, `dz_scenes`; *edited* via `dz_edited()`), **Wall** (`584, 166`, `dz_wall`), **Distance** (`584, 286`, `dz_curve`, 65-point level/air graph), **Space** (`584, 430`, `dz_space`), then the room / worldizer menus (`dz_menus`, ids `61` / `62`) last, on top.
  5. **Hint bar** (`u_hintbar`): `#hint_str` set by whatever is hovered, status on the right.

### UI gestures, undo and typed values
- `dz_drag`: `1` source; `2` listener (keeps the source anchored in room coords unless **Shift** is held); `3` facing ring (`dl ∈ [15, 27]` px or the nose); `4` / `5` wall ends (anchor the opposite end); `6` wall body; `120` distance graph. Hit order: source → wall ends → ring → listener → wall body.
- Stage projection: `ppm = 544 / clamp(slider31, 6, 160)`, `sx = 292 + wx * ppm`, `sy = 257 - wy * ppm` (logical px).
- Sliders are `u_hslider` with ids `400 + slider` (`412` Block, `409` Length, `430` bed Level); pills are `u_drag_pill` with ids `300 + slider`. **Alt+click** opens the typed field; `dz_te_apply` maps the id back to the slider and `dz_set` clamps it (`dz_lo` / `dz_hi`, with Min < Max kept apart).
- **Undo / A/B:** `mk_un_init(1600000, 32)` over sliders `1..26` and `31` plus the Custom row `SC_TAB[0..23]`; the audition sliders `27..30` are left out. A gesture (click, wheel, key) opens a step and `mk_un_frame_end` pushes it only if something changed. After undo / redo / A-B, `dz_resync()` sets `last_scene = slider1` so `@block` does not re-apply the scene over the restored values, then reruns `u_calc()`.
- **Keys:** `Space` plays the test sound, `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y`, `Esc` closes a menu.

## `gmem` protocol (`options:gmem=tRoshanPerspectiveStudio`)

| Slot | Direction | Meaning |
|---:|---|---|
| `0` | Audio → Host | `@block` heartbeat counter |
| `1` / `2` / `3` | Audio → Host | Distance (m) / curve gain (dB) / total direct gain including occlusion (dB) |
| `4` / `17` / `18` | Audio → Host | Effective LPF `min(fcair, fcocc)` / air LPF `fcair` / occlusion LPF `fcocc` (Hz) |
| `5` / `6` / `7` | Audio → Host | Occlusion % / edge diffraction power weight `we` (`0..1`) / ray state (`0` Clear, `1` Diffracted, `2` Occluded) |
| `8` / `9` | Audio → Host | Reverb wet % / listener-relative pan (`-1..+1`) |
| `10` / `11` / `12` / `13` / `14` | Audio → Host | Decayed peak / stereo mean-square sum / >4 kHz HF energy sum / sample count / NaN-runaway count |
| `15` / `16` | Audio → Host | Cumulative audition trigger count / active `last_scene` (`0..8`) |
| `20` / `21` | Host → Audio | `>= 0.5` resets `gmem[10..14]` (self-clearing) / `>= 0.5` fires built-in audition burst (self-clearing) |
| `39` | Host → UI | `>= 0.5` turns on UI telemetry |
| `40..49` | UI → Host | Undo depth / redo depth / A/B slot / `dz_drag` / frame time / worst frame time / open menu / `last_scene` / ray state / typed-field id |
| `90..93` | Host → UI | Maker Kit mouse test hook (on, x, y, mouse_cap in logical px) |

## Companion scripts & Wwise / FMOD export math

### `Snap perspective to scene cuts.lua` & keyword matching
- Collects project markers and/or regions, sorts by timeline position, deduplicates within `1 ms`, and maps each name to Scene `0..8`:
  1. Explicit index patterns (`scene: 3`, `[4]`, `2 - ...`) match first.
  2. Otherwise `SCENE_KEYWORDS` runs in specificity order (`8` Underwater → `7` Helmet/Comms → `6` Car Cabin → `5` Distant Exterior → `4` Down Hallway → `3` Next Room → `1` Intimate/Close → `2` Mid Room), using Lua frontier patterns (`%f[%w]ext%f[%W]`, `%f[%w]car%f[%W]`, `%f[%w]int%f[%W]`, etc.) so `"ext"` doesn't match `"next"` and `"Closed Door"` hits `3` before `"Close"` hits `1`.
  3. Unmatched cuts cycle through `1..8` (or use `opts.default_scene`).
- Inspects `PARMENV` in `GetEnvelopeStateChunk` (`get_fx_envelope_range`) to handle both raw (`0..8`) and normalized (`0..1`) FX envelopes, forces `ACT 1` / `VIS 1`, writes `shape = 1` (Square-step) points, and wraps everything in one undo step.
- Uses a compact ReaImGui picker (`640×440`) when ReaImGui is installed (preserving per-row overrides on refresh), falls back to direct apply otherwise, and supports automated runs via `_G.PERSPECTIVE_STUDIO_SNAP_OPTS = { auto = true, ... }` or ExtState `"tRoshan_PerspectiveStudio" / "snap_auto" = "1"` (writing `_G.PERSPECTIVE_STUDIO_LAST_SNAP`).

### `Export attenuation table.lua` & Wwise/FMOD formulas
- Generates default breakpoints: `0.0 m`, `min_dist`, 10 log-spaced distances from `min_dist` to `max_dist` (rounded and deduplicated), ending at `max_dist`.
- Evaluates Clear LOS front-hemisphere curves via `Perspective Studio helper.lua`:
  - `FMOD_Linear_Gain = 10^(gain_db / 20)`
  - `Wwise_LPF_Pct = clamp(100 * ln(20000 / clamp(air_lpf_hz, 200, 20000)) / ln(100), 0, 100)` (`0%` = 20 kHz, `100%` = 200 Hz).
- Exports **TSV** (with `#` summary header, auto-copied to clipboard via `CF_SetClipboard` / `ImGui_SetClipboardText` and mirrored to ExtState `"last_clipboard"`), **CSV** (6 columns, saveable to `<ProjectPath>/Perspective_Studio_Attenuation.csv`), and **Markdown** (5-column table).
- Supports automated runs via `_G.PERSPECTIVE_STUDIO_EXPORT_OPTS = { auto = true, out_csv, out_tsv, out_md, ... }` or ExtState `"export_auto" = "1"` (writing `_G.PERSPECTIVE_STUDIO_LAST_EXPORT`).

## Undo & serialization
- `@serialize` saves `ser_v = 1`, `last_scene`, `snap_ok`, `SC_TAB[0..23]`, and `scene_init`.
- UI controls call `slider_automate` for every slider they write, so REAPER records undo points too; the plugin's own Undo / Redo / A/B (`maker_undo`) works inside the window and is independent of REAPER's undo.
- Selecting a scene (`ui_select_scene`) calls `sliderchange` on all 24 scene sliders (`u_notify`) and `slider_automate` **only** on `slider1`, so recording or editing Scene automation doesn't fight 24 separate parameter lanes.

## UI regression and docs media
- **`dev/ui_test.lua`** (24 checks): drives the Maker Kit `@gfx` through the mouse hook (`gmem[90..93]`, logical 980×620 px; screenshot y − 29) with telemetry on (`gmem[39] = 1`): scene pick, undo / redo (and that the audio thread does not re-apply the scene over an undo), dragging the source and the facing ring, material, the distance graph, the room menu, a pill, zoom, A/B, Dice, Play, a typed value and the frame-time budget.
  ```bash
  reaper-sandbox --script "Effects/Perspective Studio/dev/ui_test.lua" --shots-dir /tmp/dzui --sheet sheet
  ```
- **`dev/gif_scenario.lua` + `dev/make_gifs.py`** record and assemble `docs/media` (`hero-overview.gif`, `demo-scenes-walkthrough.gif`, `demo-dice-undo.gif`, the three state PNGs, `scene-helmet-comms.png` and `ui-anatomy-labeled.png`, whose numbered boxes are listed in `ANATOMY` at the top of `make_gifs.py`). About 4 minutes:
  ```bash
  mkdir -p /tmp/dzgif
  reaper-sandbox --script "Effects/Perspective Studio/dev/gif_scenario.lua" \
    --env DZ_GIF_MANIFEST=/tmp/dzgif/manifest.txt --shots-dir /tmp/dzgif/frames --timeout 1200
  python3 "Effects/Perspective Studio/dev/make_gifs.py" /tmp/dzgif/manifest.txt /tmp/dzgif/frames "Effects/Perspective Studio/docs/media"
  ```

## Sandbox test suite (`dev/test_perspective.lua`)
Runs under `reaper-sandbox` (portable Linux REAPER 7 in Xvfb + Dummy Audio). Synthesizes a 6.0 s stereo broadband WAV (`180/540/1600/5800/8400 Hz` + LCG noise, 3 Hz AM) and asserts **17 checks + 3 screenshots**:
1. JSFX loads and compiles (`>= 31` params); `@block` heartbeat runs (`gmem[0]`).
2. **Near / Clear LOS** (Scene 1 `Intimate / Close`): finite non-zero RMS/peak (`pk > 0.05`, `rms > 0.02`, `nan == 0`), `gmem[7] == 0`; switches to Scene 2 `Mid Room` and captures **Screenshot 1 (`perspective_clear.png`)**.
3. **Far / Concrete-Occluded** (Scene 3 + Concrete `18 m`, Stage View `36 m`): `gmem[7] == 2`, occlusion `> 85%`, LPF `< 600 Hz`, `nan == 0`, Near/Clear `>= 5×` louder RMS and `>= 3×` brighter HF ratio (`gmem[12] / gmem[11]`); captures **Screenshot 2 (`perspective_occluded_wall.png`)**.
4. **Stopped-transport Audition Trigger** (Scene 7 `Helmet / Comms`, `gmem[21] = 1`): increments `gmem[15]`, `pk > 0.02`, `nan == 0`; captures **Screenshot 3 (`perspective_helmet_comms.png`)** with live burst.
5. **`Snap perspective to scene cuts.lua`:** adds 3 markers + 1 region (`SC01 - Intimate Close`, `SC02 - Next Room Door`, `SC03 - Down Hallway`, `SC04 - Underwater`), runs in auto mode, verifies 4 square-step (`shape == 1`) envelope points evaluating to exact scenes `{1, 3, 4, 8}`.
6. **`Export attenuation table.lua`:** clears Scene envelope, configures S-Curve (`1.5..50 m`, `42 dB`, `120%` Air, Hallway), verifies `>= 10` rows, monotonic `gain_db` and `air_lpf_hz`, exact endpoints (`0.0 dB` at `1.5 m`, `-42.0 dB` at `50 m`), rising `reverb_wet_pct`, and CSV + Markdown files written to disk.

## EEL2 / JSFX / Lua / REAPER pitfalls learned
- **EEL2 case-insensitivity:** a bare `gd` in `@gfx` collides with `@sample`'s direct gain `gD` and causes +32 dB audio spikes. Prefix all `@gfx` scratch globals (`dz_*` / `ui_*`), and keep stage maths in function locals.
- **Static `local()` vars across threads:** never call `a_*` functions from `@gfx`. Always edit `//@@SHARED_BEGIN..END` and run `dev/sync_shared.py`.
- **Dual angle conventions:** Source Azimuth (`slider3`) and Listener Facing (`slider6`) are compass degrees (`0°` = North, CW+); Wall Angle (`slider10`) is math degrees (`0°` = East, CCW+).
- **Post-draw viewport masking:** JSFX has no clip rect; the blueprint viewport relies on opaque border masks and drawing the Top Header + surrounding panels *after* the stage.
- **Head shadow bypass normalization (`hs_c20`):** dividing the 1-pole LPF coefficient by `1 - exp(-2π*20000/sr)` ensures `0%` shadow is exact bypass (`1.0`).
- **EEL2 NaN guard:** `!(abs(y) < 64)` catches `NaN`, `±Inf`, and runaway resonance in one check (since `NaN < 64` is false), resetting all filters and delay lines via `dsp_setup()`.
- **Lua multi-return trap with `TrackFX_GetParam`:** `TrackFX_GetParam` returns `(val, minval, maxval)`. Always capture only the first value (`local v = reaper.TrackFX_GetParam(...)`) before passing it to `math.max` / `math.min`.
- **REAPER FX envelope range (`0..8` vs `0..1`):** parse `PARMENV <id> <lo> <hi>` from the envelope chunk so square-step values stay accurate across REAPER builds.
- **Word frontiers in `SCENE_KEYWORDS`:** short tokens (`ext`, `car`, `int`, `far`, `hall`, `mid`, `cu`) require `%f[%w]...%f[%W]` and priority ordering so `"ext"` doesn't match `"next"` and `"Closed Door"` matches `Next Room` before `Close`.
- **Companion Lua math parity:** `Perspective Studio helper.lua` duplicates the distance/air/wet formulas and `SPACE_BASE_WET` — keep them synced manually whenever `a_curve_db`, `a_air_fc`, `a_wet_lin`, or `SPC_TAB` changes.

## Design principles (keep them)
- **Visual-acoustic correspondence:** dragging a Source, Listener, or Wall updates real physical cues continuously with zero clicks or discontinuities (`v = 0` grazing boundary is C0 continuous across obstruction and diffraction).
- **Clean mix context testing:** the Background Bed bypasses spatialization so sound designers can test whether a distant or occluded sound still reads against Room Tone, Battle Rumble, or Crowd Walla.
- **One-lane scene automation:** automating `slider1` switches complete perspectives cleanly without tangling 24 parameter envelopes.
- **Game-engine handoff:** the attenuation curves and Wwise/FMOD export table are mathematically identical to the audio engine.

## Open items / ideas
- Expose Air Absorption (`slider18`) alongside Custom Exponent (`slider17`) when `Rolloff Curve == Custom Exponential` (currently they share the 4th micro-slider slot).
- Add an automated parity check (or generator) verifying `Perspective Studio helper.lua` matches `a_curve_db` / `a_air_fc` / `a_wet_lin` / `SPC_TAB`.
- Optional multi-wall / doorway aperture mode (two collinear segments with an adjustable door gap).
