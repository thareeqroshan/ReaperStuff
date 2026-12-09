# Doppler Maker – developer notes

How Doppler Maker works inside, how to change it and how to test it: the path geometry and CPA solver, the sub-block motion clock, the fractional-delay Doppler and acoustic chain, the code and memory layout, the `gmem` protocol, the companion scripts, the sandbox test suite, and the JSFX/REAPER pitfalls learned along the way. Read this before editing `doppler_forge.jsfx` or its companion ReaScripts.

## What it is
- **JS: Doppler Maker** (`Effects/Doppler Forge/doppler_forge.jsfx`): an apex-locked physical Doppler and 2D kinetic motion processor for game audio and post-production.
- **Four motion modes** (`slider1`):
  - **Timeline Apex** (default): locks the trajectory's Closest Point of Approach (CPA) to `Apex Time` on the project timeline (`play_position`), so playback from any starting point and offline renders hit the exact same frame.
  - **Loop / Free**: cycles continuously from `u = 0` to `1` over `Pass Duration`, with an 18 ms dual-tap crossfade on wrap so there is no pitch chirp.
  - **One-Shot Trigger**: fires a single pass on UI **Launch** (or Space), `gmem[95]`, or MIDI Note-On (velocity scales exciter level, note pitch sets exciter frequency; all MIDI passes through).
  - **Live Mouse Fly**: drag the orb directly around the listener on the radar to perform velocity-derived Doppler in real time.
- **DSP chain**: optional built-in Audition Exciter (`Pass Input`, `Jet / Whoosh`, `Engine Saw`, `Sci-Fi Pulse`) summed with track input → distance-dependent M/S stereo width collapse → stereo circular delay buffer with 4-point cubic Hermite fractional-delay Doppler + Mach clamp + 18 ms jump crossfade → optional height-based ground bounce reflection through a 3.2 kHz LPF → 2-pole distance + rear-head air absorption LPF → equal-power azimuth panning + binaural micro-ITD + inverse-square distance rolloff → master gain, soft-knee ceiling and finite guard.
- **Two companion ReaScripts** bundled via `//provides:`:
  - **Pin apex to cursor**: inserts/reuses Doppler Maker on the selected item's or focused track, matches `Pass Duration` to the time selection or item span, and pins `Apex Time` to the item's Snap Offset or the Edit Cursor.
  - **Create flyby variations**: takes selected media item(s) and creates variation tracks with alternating L→R / R→L trajectories, varied flight presets, stage radii, speeds, and source heights, each apex-locked to its item.

## Files
This repository is the only source: edit the files here, test them in the headless REAPER sandbox, and release through ReaPack.

| File | Role |
|---|---|
| `Effects/Doppler Forge/doppler_forge.jsfx` | Main JSFX (~1,922 lines) and the ReaPack package: header carries `//version:`, `//changelog:`, and `//provides:`. `ext_noinit = 1` preserves delay buffers, `prev_preset`, and instance ID across transport start/stop. |
| `Effects/Doppler Forge/tRoshan_Doppler Maker - Pin apex to cursor.lua` | `[script main]`, `-- @noindex` (48 lines). Inserts or reuses Doppler Maker, matches `Pass Duration`, and pins `Apex Time` to item Snap Offset (if `> 0.5 ms`) or Edit Cursor. |
| `Effects/Doppler Forge/tRoshan_Doppler Maker - Create flyby variations.lua` | `[script main]`, `-- @noindex` (80 lines). Spawns randomized alternating-direction flyby variation tracks for selected item(s) and selects the spawned items for batch rendering. |
| `Effects/Doppler Forge/Functions/Doppler Forge helper.lua` | `[script nomain]`, `-- @noindex` (332 lines). Shared FX lookup/insertion, apex context resolution, item/take cloning, deterministic 6-archetype variation generator, and headless-safe error reporting. |
| `Effects/Doppler Forge/dev/` | Ignored by `.reapack-index.conf` (never installed by ReaPack). Contains these notes, `.gitignore` (ignores `shots/` and `*.wav`), `test_doppler.lua` (DSP + scripts suite), `ui_test.lua` (UI regression), `gif_scenario.lua` and `make_gifs.py` (docs media). |
| `Effects/Doppler Forge/maker_kit.jsfx-inc`, `maker_undo.jsfx-inc` | Byte-identical copies of the shared Maker Kit (`Effects/Maker Kit/`), listed in `//provides:`. Never edit here; run `bash .agents/sync-maker-kit.sh`. |

ReaPack installs the JSFX at `Effects/tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx` and the scripts under `Scripts/tRoshan Scripts/Effects/Doppler Forge/` (`tRoshan_Doppler Maker - Pin apex to cursor.lua`, `tRoshan_Doppler Maker - Create flyby variations.lua`, and `Functions/Doppler Forge helper.lua`), all inside REAPER's resource folder. The headless sandbox installs them at the same paths.

## Development workflow
1. Edit the files in `Effects/Doppler Forge/` on a branch.
   - If you change any path-evaluation math in `a_eval_path`, apply the identical change to `ui_eval_path` (Doppler Maker keeps both copies manually rather than via a generator script).
2. Run a fast Lua syntax check on the companion scripts and test harness:
   ```bash
   luac5.4 -p \
     "Effects/Doppler Forge/Functions/Doppler Forge helper.lua" \
     "Effects/Doppler Forge/tRoshan_Doppler Maker - Pin apex to cursor.lua" \
     "Effects/Doppler Forge/tRoshan_Doppler Maker - Create flyby variations.lua" \
     "Effects/Doppler Forge/dev/test_doppler.lua"
   ```
3. Run the headless REAPER 7 integration suite and inspect the 3 generated screenshots:
   ```bash
   reaper-sandbox --script "Effects/Doppler Forge/dev/test_doppler.lua" \
     --shots-dir "Effects/Doppler Forge/dev/shots"
   ```
   This spins up a throw-away portable REAPER inside Xvfb + openbox with Dummy Audio, installs this repo's JSFX and scripts at their ReaPack paths, runs all 18 checks, and captures `doppler_default.png`, `doppler_active_flyby.png`, and `doppler_orbit_preset.png` (git-ignored).
4. To try a change in a desktop REAPER install, copy `doppler_forge.jsfx` over `Effects/tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx` in your resource folder, then recompile: open the FX window, click **Edit…**, and press `Ctrl+S` in the JSFX IDE (compile errors show there), or toggle the FX offline and back online. Quick sanity checks in REAPER:
   - **26 parameters** exposed (23 hidden sliders + REAPER's Bypass, Wet, Delta).
   - Pick the `Jet` source and click **Launch** (or press Space): the source crosses the stage, wavefront arcs trail behind it, the `PITCH` readout swings positive → negative, and the meter in Pitch & Level moves.
   - If telemetry stays frozen at 0, either the JSFX failed to compile or REAPER's audio device is closed while inactive (`Preferences > Audio > Close audio device when stopped and application is inactive`, `audiocloseinactive`).
5. Release: bump `//version:` and update `//changelog:` in `doppler_forge.jsfx`, run `reaper-check` (Lua syntax, regressions, `reapack-index --check`), commit, push, and open a PR to `master`. Never hand-edit `index.xml` — the `deploy` GitHub Action regenerates it on merge.

## Parameter layout
All 23 sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **26 total params** (23 sliders + Bypass, Wet, Delta).

| Param | Slider | Default | Range | Step | Name / Enum |
|---:|---:|---:|---|---:|---|
| 0 | `slider1` | `0` | `0..3` | `1` | Motion Mode: `0:Timeline Apex`, `1:Loop / Free`, `2:One-Shot Trigger`, `3:Live Mouse Fly` |
| 1 | `slider2` | `2.0` | `0..3600` | `0.001` | Apex Time (s) |
| 2 | `slider3` | `2.4` | `0.2..16.0` | `0.01` | Pass Duration (s) |
| 3 | `slider4` | `100` | `0..250` | `1` | Doppler Scale (%) |
| 4 | `slider5` | `40` | `8..120` | `0.5` | Stage Radius (m) |
| 5 | `slider6` | `100` | `0..200` | `1` | Distance Rolloff (%) |
| 6 | `slider7` | `100` | `0..200` | `1` | Air Absorption (%) |
| 7 | `slider8` | `100` | `0..150` | `1` | Stereo Width (%) |
| 8 | `slider9` | `1.8` | `0.1..20.0` | `0.1` | Source Height (m) |
| 9 | `slider10` | `35` | `0..100` | `1` | Ground Bounce (%) |
| 10 | `slider11` | `0` | `0..3` | `1` | Audition Exciter: `0:Pass Input`, `1:Jet / Whoosh`, `2:Engine Saw`, `3:Sci-Fi Pulse` |
| 11 | `slider12` | `0` | `0..7` | `1` | Flight Preset: `0:Classic Flyby`, `1:Swoop-In`, `2:Orbit`, `3:Whip-Pan`, `4:Dive-Bomb`, `5:Ricochet`, `6:Spiral`, `7:Hover-Dart` |
| 12 | `slider13` | `0` | `-24..18` | `0.1` | Output Gain (dB) |
| 13 | `slider14` | `-0.85` | `-1.2..1.2` | `0.001` | Start X (normalized) |
| 14 | `slider15` | `0.10` | `-1.0..1.0` | `0.001` | Start Y (normalized) |
| 15 | `slider16` | `0.00` | `-1.2..1.2` | `0.001` | Curve X (normalized) |
| 16 | `slider17` | `0.07` | `-1.0..1.0` | `0.001` | Curve Y (normalized) |
| 17 | `slider18` | `0.85` | `-1.2..1.2` | `0.001` | End X (normalized) |
| 18 | `slider19` | `0.10` | `-1.0..1.0` | `0.001` | End Y (normalized) |
| 19 | `slider20` | `0.00` | `-0.85..0.85` | `0.001` | Listener X (normalized) |
| 20 | `slider21` | `0.00` | `-0.85..0.85` | `0.001` | Listener Y (normalized) |
| 21 | `slider22` | `0.00` | `-1.0..1.0` | `0.01` | Speed Curve Skew |
| 22 | `slider23` | `0` | `0..10000000` | `1` | Instance ID (auto-assigned `10000..9009999` on first boot if `<= 0`) |

**Preset-slider interaction (important for scripting/automation):** `@slider` compares `floor(slider12 + 0.5)` against `prev_preset`; whenever it changes, `apply_flight_preset()` overwrites `slider14..22` and `slider9` with that preset's coordinates and height. When scripting custom geometry via `TrackFX_SetParam` (as `helper.apply_variation` does), always set `slider12` **first**, then set the coordinate/height/skew sliders afterwards. Also note that fresh-load slider defaults for `slider14..19` (`-0.85, 0.10, 0.00, 0.07, 0.85, 0.10`) are slightly tighter than `apply_flight_preset(0)` (`-0.92, 0.11, 0.00, 0.06, 0.92, 0.11`); because first boot sets `prev_preset = floor(slider12 + 0.5)`, preset 0 is not re-applied until explicitly selected.

## DSP & acoustics internals

### Coordinate system & 3D geometry
- The radar uses a normalized 2D top-down plane where `+X` is right and `+Y` is forward (listener faces `+Y`).
- Physical coordinates scale by `stage_rad_m = max(4.0, slider5)`: `sx_m = a_px * stage_rad_m`, `sy_m = a_py * stage_rad_m`, `lx_m = slider20 * stage_rad_m`, `ly_m = slider21 * stage_rad_m`.
- Height uses the method-of-images ground plane at `z = 0` with `LISTENER_EAR_H = 1.65 m`:
  - `dh_dir = src_h_m - 1.65`, `dh_gnd = src_h_m + 1.65`
  - `d_dir_m = sqrt(dx_m^2 + dy_m^2 + dh_dir^2)`
  - `d_gnd_m = sqrt(dx_m^2 + dy_m^2 + dh_gnd^2)`
- Radial velocity toward the listener (`+` approaching / blue shift, `-` receding / red shift):
  - `vrad_ms = -(dx_m * vx_ms + dy_m * vy_ms) / d_dir_m` (0 when `d_dir_m <= 0.001`).

### Trajectory kernels, Speed Curve Skew & CPA solver
`a_eval_path(u, preset, sx, sy, cx, cy, ex, ey, lx, ly, skew)` (duplicated as `ui_eval_path` for `@gfx`) maps normalized path progress `u ∈ [0, 1]` to `(a_px, a_py)`:
1. **Speed Curve Skew warp:**
   - `k = clamp(skew * 0.65, -0.65, 0.65)`
   - `w = uc + k * uc * (1 - uc)` (positive skew front-loads velocity; negative skew back-loads it).
   - Preset 3 (`Whip-Pan`) adds `0.125 * sin(2π(w - 0.5))` to compress travel speed across the apex.
   - Preset 7 (`Hover-Dart`) adds `0.132 * sin(2πw)` for fast entry, slow mid-path hover, and fast exit.
2. **Spatial kernels:**
   - **Presets 0, 1, 3, 4, 7 (Interpolating Quadratic Bézier):** solves the control point so `B(0.5) = C`: `hx = 2*cx - 0.5*(sx + ex)`, `hy = 2*cy - 0.5*(sy + ey)`, then evaluates `(1-w)^2*S + 2(1-w)w*H + w^2*E`. Preset 7 adds perpendicular hover flutter `0.065 * sin(πu)^2 * sin(6πu)` along the unit normal of chord `E - S`.
   - **Preset 2 (`Orbit`):** polar quadratic Bézier around Listener `(lx, ly)` through `S`, `C`, `E` (`r_orb >= 0.04`), unwrapping angles clockwise with a minimum `0.35 rad` step per control point.
   - **Preset 5 (`Ricochet`):** hyperbolically smoothed V-corner at `C` (`eps = 0.022`, `norm_k = 0.5 / (sqrt(0.25 + eps^2) - eps)`, `phi = (sqrt((w - 0.5)^2 + eps^2) - eps) * norm_k`).
   - **Preset 6 (`Spiral`):** same polar quadratic Bézier as `Orbit`, with `r_orb >= 0.035` and `2.6 rad` clockwise unwrap steps (~2 full revolutions).
3. **CPA solver (`a_recompute_cpa`):**
   - Runs in `@block` whenever `a_cpa_dirty != 0` or any of `slider5, 9, 12, 14..22` changed since the previous block.
   - Stage 1: coarse global scan over 129 samples (`u = i / 128`, `i = 0..128`) minimizing 2D squared distance to `(lx, ly)`.
   - Stage 2: 10 iterations of golden-section refinement (`0.381966` / `0.618034`) over `[best_u - 1/64, best_u + 1/64]`, reaching ~`2.5e-4` precision in `u`.
   - Publishes `a_u_cpa` and 3D `a_d_cpa_m = sqrt(best_d2 * slider5^2 + (slider9 - 1.65)^2)`.

### Motion clock & sub-block kinematics
- Kinematics update every **8 samples** (`dt_sub = 8 / srate`, ~5.51 kHz at 44.1 kHz, `< 0.18 ms` control jitter) and are forced on sample 0 of every block (`sub_cnt = 0` in `@block`).
- **Timeline Apex (Mode 0):** `cur_proj_t = blk_play_pos + blk_sample_idx / srate`, `raw_u = a_u_cpa + (cur_proj_t - apex_time_s) / pass_dur_s`, `cur_u = clamp(raw_u, 0, 1)`. The exciter gate opens while playing and `raw_u ∈ [-0.08, 1.08]`. Clicking **Launch** while stopped runs a local preview pass (`oneshot_active = 1`); starting REAPER transport immediately clears `oneshot_active = 0` so timeline lock takes over.
- **Loop / Free (Mode 1):** integrates `loop_phase += dt_sub / pass_dur_s`; wrapping past `1.0` sets `need_xfade_snap = 1`.
- **One-Shot Trigger (Mode 2):** advances `oneshot_u` from `0` to `1` on UI Launch, `gmem[95]`, or MIDI Note-On (`0x90`, vel > 0; sets `midi_note_hz` and `midi_vel_gain = 0.35 + 0.65*(vel/127)`).
- **Live Mouse Fly (Mode 3):** smooths `(ui_mouse_wx, ui_mouse_wy)` with `alpha = 1 - exp(-dt_sub * 14.0)` (~71 ms TC) and derives `(fly_vx, fly_vy)` directly from `(nx - fly_x) / dt_sub`. `motion_gate` is `1.0` while dragging or previewing, `0.25` when idle so exciters stay gently audible.
- **Transport seek/jump detection:** `@block` flags `transport_jumped = 1` on play/stop transitions or when `abs(play_position - expected_play_pos) > 0.06 s`.
- **Trajectory velocity (Modes 0–2):** central finite difference around `cur_u` with `du_eps = 0.002` whenever motion is active (`u_active`).

### Fractional-delay Doppler engine & jump crossfade
- **Target propagation delay:** `tau_new_samps = clamp((0.004 + dop_scale * (d_dir_m / 343.0)) * srate, 48, BUF_LEN - 4096)` (4 ms minimum floor + physical `d / c` delay scaled by `slider4`, with `SPEED_OF_SOUND = 343.0 m/s`).
- **Sub-block ramp + 2-stage smoother + Mach clamp:**
  - `tau_tgt_cur` ramps linearly across the 8-sample sub-block toward `tau_new_samps`.
  - Two cascaded 1-pole smoothers (`tau_smooth_a`: 10 ms TC in Modes 0–2, 28 ms TC in Mode 3) filter `tau_tgt_cur → tau_s1 → tau_cur`.
  - Per-sample delay delta is clamped: `d_tau = clamp(tau_smooth_a * (tau_s1 - tau_cur), -2.1, 0.76)`. Because instantaneous pitch ratio is `inst_ratio = 1 - d_tau`, this clamps Doppler pitch smoothly to `[0.24×, 3.10×]` (preventing Mach ≥ 1 time-reversal and ultrasonic aliasing).
- **18 ms seamless jump crossfade:** on `transport_jumped`, `launch_snap_req`, or Mode 1 loop wrap, the engine latches `xfade_old_tau = tau_cur`, snaps `tau_tgt_cur = tau_s1 = tau_cur = tau_new_samps`, sets `xfade_pos = 1.0`, and linearly crossfades new and old delay taps over `0.018 * srate` samples.
- **4-point cubic Hermite interpolation (`a_hermite_L` / `a_hermite_R`):** reads `(i1 - 1, i1, i1 + 1, i1 + 2) & BUF_MASK` in Catmull-Rom Horner form. Final read delays are `dL = clamp(tau_cur + itd_samps, 4, BUF_LEN - 8)` and `dR = clamp(tau_cur - itd_samps, 4, BUF_LEN - 8)`.

### Distance rolloff, ground bounce, air absorption, panning & safety stage
- **Near-field stereo width collapse:** before writing into the delay lines, input M/S side is scaled by `near_width = 3.6 / (3.6 + 0.55 * d_dir_m)` (smoothed at 6 ms TC) so distant sources naturally narrow toward a point source.
- **Inverse-square distance rolloff:** `rolloff_exp = (slider6 * 0.01) * 1.18`, `d_eff = sqrt(d_dir_m^2 + 0.85^2)`, `dist_gain = clamp((3.6 / max(1.35, d_eff)) ^ rolloff_exp, 0.001, 2.2)`.
- **Ground bounce reflection:** extra path delay `gnd_extra = clamp(((d_gnd_m - d_dir_m) / 343.0) * srate, 1, 4096)` samples; gain `(slider10 * 0.01) * 0.62 * (d_dir_m / max(0.5, d_gnd_m))`. Mono sum of L/R delayed taps passes through a 1-pole **3.2 kHz** ground-absorption LPF (with `< 1e-20` denormal flush) and adds equally to L/R.
- **Air absorption (2-pole LPF, 12 dB/oct):**
  - Rear-head pinna shadow when `dy_m < 0`: `rear_factor = 1 + 0.35 * min(1, -dy_m / max(2, d_dir_m))`.
  - Cutoff: `air_hz = clamp(20500 / (1 + air_amt * 0.145 * rear_factor * max(0, d_dir_m - 1.4)^1.15), 380, 20500)`.
  - Applied via two cascaded 1-pole filters per channel (`air_l1/l2`, `air_r1/r2`, with `< 1e-20` denormal flush).
- **Stereo azimuth pan & micro-ITD:** `sin_az = dx_m / sqrt(r2d_sq + 0.45)`, `pan_val = clamp(sin_az * width_amt, -1, 1)`. Equal-power panning (`cos/sin` over `[0, π/2]`) multiplies `dist_gain`; micro-ITD shifts delays by `±0.32 ms * pan_val` (0.64 ms max interaural difference).
- **Output ceiling & finite guard:** `master_gain = 10^(slider13 / 20)` smoothed at 6 ms TC; soft-knee saturation above `|out| > 0.95` (`0.95 + 0.25 * e / (1 + e)`, asymptote `±1.20`); hard finite guard zeroes anything outside `[-4, 4]`.
- **Zero-crossing output frequency tracker:** measures rising zero crossings of `out_L + out_R` with linear sub-sample interpolation over 45 ms windows (`zc_count >= 3`) to publish `zc_freq_hz` to `gmem[17]` for automated pitch verification.

### Built-in Audition Exciters
Summed with track input (`spl0 + exc_L`, `spl1 + exc_R`). `exc_env` tracks `motion_gate` (12 ms attack, 85 ms release), scaled by `midi_vel_gain` and speed modulation `spd_norm = min(1.5, tele_speed_ms * 0.018)`:
- **0 (`Pass Input`):** silent (`exc_env = 0`).
- **1 (`Jet / Whoosh`):** 3-pole pink noise (`0.997, 0.985, 0.950`) → 2-pole SVF (`q = 0.55`, cutoff `340 + 780 * spd_norm` Hz) + sub-rumble sine (`88 * (1 + 0.25 * spd_norm)` Hz) + white air hiss, with slight R decorrelation.
- **2 (`Engine Saw`):** dual detuned PolyBLEP sawtooths (`midi_note_hz` and `×1.007`) + sub-octave sine → 1-pole LPF sweeping `950 + 900 * spd_norm` Hz.
- **3 (`Sci-Fi Pulse`):** 2-operator FM (`f_car = 2 * midi_note_hz`, modulator ratio `1.498`, index `1.35 + 0.6 * spd_norm`) AM-pulsed at `11.5 + 6.0 * spd_norm` Hz, with `+0.25 rad` stereo carrier phase offset.

### Flight Presets & `MUTATE`
| # | Name | Start `(s14, s15)` | Curve `(s16, s17)` | End `(s18, s19)` | Skew (`s22`) | Height (`s9`) | Kernel |
|---:|---|---|---|---|---:|---:|---|
| 0 | Classic Flyby | `(-0.92, 0.11)` | `(0.00, 0.06)` | `(0.92, 0.11)` | `0.00` | `1.8` | Quad Bézier |
| 1 | Swoop-In | `(-0.90, 0.72)` | `(-0.04, -0.09)` | `(0.92, 0.58)` | `+0.18` | `2.4` | Quad Bézier |
| 2 | Orbit | `(-0.62, 0.34)` | `(0.22, -0.18)` | `(-0.48, 0.52)` | `0.00` | `1.7` | Polar Bézier (`0.35 rad`) |
| 3 | Whip-Pan | `(-1.02, 0.04)` | `(0.00, 0.025)` | `(1.02, 0.04)` | `0.00` | `1.5` | Quad Bézier + apex warp |
| 4 | Dive-Bomb | `(-0.52, 0.88)` | `(0.03, 0.05)` | `(0.86, 0.36)` | `-0.32` | `6.5` | Quad Bézier |
| 5 | Ricochet | `(-0.88, 0.54)` | `(-0.03, 0.06)` | `(0.84, 0.68)` | `+0.10` | `1.6` | Hyperbolic V-bounce |
| 6 | Spiral | `(-0.82, 0.48)` | `(0.14, 0.09)` | `(0.76, -0.44)` | `0.00` | `2.2` | Polar Bézier (`2.6 rad`) |
| 7 | Hover-Dart | `(-0.94, -0.28)` | `(0.02, 0.11)` | `(0.94, 0.34)` | `0.00` | `1.9` | Quad Bézier + hover flutter |

All 8 presets reset Listener to `(0, 0)` except `Swoop-In` (`(0, 0.02)`). `a_mutate_path()` runs in `@block` (triggered by `ui_mutate_req` or `gmem[97]`): picks a random preset `0..7` and direction `±1`, randomizes `S/C/E`, `slider22` (`±0.55`), `slider5` (`28..76 m`, 0.5 m steps), `slider9` (`1.2..6.7 m`, 0.1 m steps), and `slider10` (`20..70%`), leaves the Listener untouched, and sets `a_cpa_dirty = 1`.

## Code structure & memory map

### Local memory map (`options:maxmem=4194304`)
| Symbol | Base | Size | Range | Purpose |
|---|---:|---:|---|---|
| `UI_SCOPE_ST` | `1024` | 65 | `1024..1088` | Reserved in `@init` for scope pitch cache (**currently unused**; `@gfx` computes 41 points inline per frame) |
| `UI_SCOPE_DB` | `1120` | 65 | `1120..1184` | Reserved in `@init` for scope gain cache (**currently unused**) |
| `BUF_L` | `65536` | `262144` (`BUF_LEN`) | `65536..327679` | Left circular delay buffer (`BUF_MASK = 262143`; ~5.94 s @ 44.1 kHz, ~2.73 s @ 96 kHz) |
| `BUF_R` | `327680` | `262144` (`BUF_LEN`) | `327680..589823` | Right circular delay buffer |

### Section walkthrough (`doppler_forge.jsfx`)
- **`@init` (lines 49–338):** constants, memory bases, `ext_noinit = 1`, first-boot guard (`!df_booted`) generating `slider23` instance ID, `apply_flight_preset()`, audio helpers `a_rand`, `a_eval_path`, `a_recompute_cpa`, `a_hermite_L/R`, `a_polyblep`, `a_mutate_path`.
- **`@serialize` (lines 339–341):** persists `prev_preset` and `slider23` (`file_var`). Saving `prev_preset` prevents `@slider` from clobbering custom coordinates on project reload.
- **`@slider` (lines 343–348):** detects `slider12` changes against `prev_preset`, calls `apply_flight_preset()`, and sets `a_cpa_dirty = 1`.
- **`@block` (lines 350–477):** processes `gmem[95..98]` (plus the legacy `91..94` forwarder) and UI request flags (`ui_launch_req`, `ui_mutate_req`), drains MIDI Note-On triggers (passing all MIDI through), recomputes CPA when dirty, detects transport play/stop/seek jumps, computes per-block smoothing constants, publishes `gmem[0..17]`, and decays `meter_pk_L/R`.
- **`@sample` (lines 478–822):** 8-sample sub-block kinematics → exciter synthesis → M/S near-width write to `BUF_L`/`BUF_R` → 2-stage Mach-clamped delay smoothing → Hermite reads + 18 ms jump crossfade → ground bounce tap + 3.2 kHz LPF → 2-pole air absorption LPF → equal-power pan + master gain + soft-knee ceiling + finite guard → peak meters + zero-crossing pitch tracker.
- **`@gfx 980 620`:** drawn with the shared **Maker Kit** (`maker_kit.jsfx-inc` + `maker_undo.jsfx-inc`, byte-identical copies of `Effects/Maker Kit/`; edit only the source there and run `bash .agents/sync-maker-kit.sh`). Accent `K_ACC = K_CYAN`. Plugin helpers are `dm_*`; `ui_eval_path` is the UI copy of the path kernel. Fixed logical layout, scaled by `UIS = gfx_ext_retina` on HiDPI:
  1. **Header** (`12, 10, 956×40`, `dm_header`): mode segment (`Timeline`, `Loop`, `One-shot`, `Live`), Undo / Redo, A/B, `Mutate`, `Launch` / `Flying...`.
  2. **Flight Path stage** (`12, 58, 600×446`, well `20, 86, 584×410`, one normalised unit = 172 px, centre `(312, 293.05)`, `dm_stage`): grid, range rings in metres, facing cone, dashed `S–C–E` hull, 64-segment bold path (`dm_bold`) blended blue → amber at the CPA with chevrons, filled teal CPA diamond + "closest" label chip (placed toward the listener so it never covers `C`), `S` / `C` / `E` nodes as filled `u_blk` chips with `mk_ink` letters and a hover halo, listener head (`K_CAP`) with nose and rounded L/R level ears, the source with 5 wavefront arcs offset by the visual Mach number.
  3. **Flight** (`624, 58, 344×96`, `dm_presets`): 8 preset cells.
  4. **Motion** (`624, 162, 344×186`, `dm_knobs`): 8 `u_pp_knob`s (radius 20, centres `KN_X + 46 + col·84`, `KN_Y + 68 + row·79`), ids `100..107` (`slider2..7, 9, 10`, table `dm_ksl / klo / khi / kdef`).
  5. **Source & Mix** (`624, 356, 344×148`, `dm_mix`): exciter segment and 3 slider rows, ids `200..202` (`slider8, 22, 13`).
  6. **Readouts** (`12, 512, 600×76`, `dm_readouts`: five 114 px `u_soft` tiles via `dm_card`) and **Pitch & Level** (`624, 512, 344×76`, `dm_profile`): 41-point pitch/level preview, CPA tick, playhead, `u_meter`.
  7. **Hint bar** (`u_hintbar`): `#hint_str` set by whatever is hovered, status on the right.

### UI gestures, undo and typed values
- `dm_drag`: `0` idle; `11` Start, `12` Curve, `13` End (`x ∈ [-1.18, 1.18]`, `y ∈ [-0.96, 0.96]`); `14` Listener (`±0.82`); `15` Live fly. Hit radius 14 px (priority `C` → `S` → `E` → Listener); **Shift+click** anywhere grabs `C`; in Live, dragging anywhere flies the source unless the click is on the Listener.
- Knobs and sliders are kit widgets: drag (Shift fine), wheel, double-click resets, **Alt+click** opens the typed field (`te_*`, applied by `dm_te_apply`).
- **Undo / A/B:** `mk_un_init(600000, 32)` over sliders `1..22` (not the instance id). A gesture (click, wheel, key) opens a step and `mk_un_frame_end` pushes it only if something changed, so every widget is covered. Live-mode flying and Space are not gestures. `Ctrl+Z` / `Ctrl+Shift+Z` / `Ctrl+Y`, and the header buttons. After a restore `a_cpa_dirty = 1`.
- **Keys:** `Space` launches, `Esc` closes a menu.

## `gmem` protocol (`options:gmem=tRoshanDopplerForge`)

### Audio → external telemetry (`@block`)
| Address | Source | Meaning / units |
|---:|---|---|
| `0` | `slider23` | Instance ID (`10000..9009999`) |
| `1` | `tele_u` | Current path parameter `u` (`0..1`) |
| `2` | `tele_dist_m` | Current 3D direct distance (m) |
| `3` / `4` | `tele_speed_ms` / `tele_vrad_ms` | 2D speed (m/s) / radial velocity toward listener (+ approach, − recede, m/s) |
| `5` / `6` | `tele_pitch_st` / `tele_dop_ratio` | Live DSP Doppler shift (semitones) / playback rate ratio (`1 - d_tau`) |
| `7` / `8` / `9` | `tele_gain_db` / `tele_air_hz` / `tele_pan` | Distance attenuation (dB) / air absorption LPF (Hz) / stereo pan (`-1..+1`) |
| `10` / `11` / `12` | `meter_pk_L` / `meter_pk_R` / `max_peak_latch` | Decaying L/R peaks / latched max peak (linear) |
| `13` / `14` | `a_u_cpa` / `a_d_cpa_m` | Closest-point-of-approach `u` (`0..1`) / 3D CPA distance (m) |
| `15` | `tele_apex_frames` | Offset from apex in 24 fps frames |
| `16` | `oneshot_active` | One-shot active flag (`0` or `1`) |
| `17` | `zc_freq_hz` | Sub-sample zero-crossing output frequency estimate (Hz, 45 ms window) |

### External / test → audio commands (auto-cleared to `0` on consumption)
| Address | Trigger | Action |
|---:|---|---|
| `95` | `>= 0.5` | Trigger One-Shot launch (`oneshot_active = 1`, `oneshot_u = 0`, `launch_snap_req = 1`) |
| `96` | `>= 0.5` | Reset `max_peak_latch` and `gmem[12]` to `0` |
| `97` | `>= 0.5` | Run `a_mutate_path()` |
| `98` | `>= 1.0` | Load Flight Preset `clamp(floor(val - 1 + 0.5), 0, 7)` and set `a_cpa_dirty = 1` |

Version 1.2 moved the commands from `91..94` to `95..98` because `90..93` is the Maker Kit mouse test hook. While the hook is off (`gmem[90] < 0.5`), `@block` still forwards the old `91..94` to the new addresses, so 1.x scripts keep working. Tests that use the hook must zero `91..93` before setting `gmem[90] = 0`, or the forwarder reads the last mouse position as commands. `39` turns on UI telemetry at `40..45` (undo depth, redo depth, A/B slot, `dm_drag`, frame time, worst frame time).

Note: `gmem` slots are shared across instances; when multiple Doppler Maker instances exist on a project, the last instance running `@block` writes `gmem[0..17]`, and commands are consumed by whichever instance runs `@block` first.

## Companion scripts & `ExtState` hooks
Both companion scripts load `Functions/Doppler Forge helper.lua` via `dofile`, wrap mutations in `Undo_BeginBlock` / `PreventUIRefresh` / `pcall` / `Undo_EndBlock`, and route errors to `ExtState` instead of `ShowMessageBox` when `REAPER_SANDBOX_OUT` is set or `ExtState("tRoshan_DopplerForge", "silent") == "1"`.

- **`Pin apex to cursor.lua`:**
  - Resolves context from selected media items (first selected item's track; spans all selected items on that track) or falls back to the focused Doppler Maker FX / first selected track.
  - Uses the first selected item's `D_SNAPOFFSET` (if `> 0.0005 s`) as `Apex Time`, otherwise the Edit Cursor. Sets `Pass Duration` from the time selection (if `> 0.05 s`), else the selected item span clamped to `[0.2, 16.0]`, else preserves the current duration.
  - Inserts Doppler Maker (trying ReaPack path, short path, `SandboxTarget`, and display name) or reuses the existing instance, switches it to `Timeline Apex`, and floats its window.
- **`Create flyby variations.lua`:**
  - Single selected item: spawns `variation_count` (`2..12`, default `4`) tracks below the source track, staggering cloned items with a `0.40 s` gap. Multiple selected items: spawns one variation track per item at each item's original position.
  - Deterministic LCG generator cycles through **6 archetypes** (`Close Flyby` [preset 0], `High Swoop` [1], `Whip-Pan` [3], `Dive-Bomb` [4], `Ricochet` [5], `Orbital Pass` [2] — presets 6 Spiral and 7 Hover-Dart are omitted from batch variations), strictly alternating L→R (odd) and R→L (even), randomizing stage radius, height, Doppler scale, skew, ground bounce (`20..65%`), and stereo width (`95..125%`).
  - Pins each variation's `Apex Time` to its item's Snap Offset (if `> 0.0005 s`) or midpoint, and leaves all newly spawned items selected for immediate batch rendering.

### `ExtState` keys (section `"tRoshan_DopplerForge"`, non-persistent)
| Key | Direction | Value | Purpose |
|---|---|---|---|
| `silent` | Input | `"1"` | Suppresses `ShowMessageBox` during automated runs |
| `variation_count` | Input | `"2"`..`"12"` (default `4`) | Track count in single-item mode |
| `variation_seed` | Input | integer | Deterministic PRNG seed for `Create flyby variations.lua` |
| `last_error` | Output | string | Error message captured when headless |
| `last_pin` | Output | `"apex=%.4f;dur=%.4f;src=%s"` | Telemetry from `Pin apex to cursor.lua` |
| `last_variations` | Output | integer string | Number of variations created |

## Undo & serialization
- `@serialize` saves `prev_preset` and `slider23` (`file_var`).
- `@gfx` calls `slider_automate` for every slider it writes (modes, handle drags, presets, knobs, exciter, slider rows), so REAPER records undo points too. The plugin's own Undo / Redo / A/B (`maker_undo`) works inside the window and is independent of REAPER's undo.
- `a_mutate_path()` (audio thread) and `gmem[98]` do **not** call `slider_automate`; REAPER saves the mutated slider state on project save, and clicking/adjusting any control creates normal undo points.

## UI regression and docs media
- **`dev/ui_test.lua`** (19 checks): drives the Maker Kit `@gfx` through the mouse hook (`gmem[90..93]`, logical 980×620 px; screenshot y − 29) and reads the telemetry at `40..45`: presets, undo/redo, a knob, dragging `S`, Live and One-shot modes, Launch, Mutate as one undo step, the exciter, A/B, a typed value, the frame-time budget, and the legacy `gmem[91]` launch.
  ```bash
  reaper-sandbox --script "Effects/Doppler Forge/dev/ui_test.lua" --shots-dir /tmp/dmui --sheet sheet
  ```
- **`dev/gif_scenario.lua` + `dev/make_gifs.py`** record and assemble `docs/media` (`hero-overview.gif`, `demo-presets-mutate.gif`, `demo-shape-live.gif`, the four preset PNGs and `ui-anatomy-labeled.png`, whose numbered boxes are listed in `ANATOMY` at the top of `make_gifs.py`). About 4 minutes:
  ```bash
  mkdir -p /tmp/dmgif
  reaper-sandbox --script "Effects/Doppler Forge/dev/gif_scenario.lua" \
    --env DM_GIF_MANIFEST=/tmp/dmgif/manifest.txt --shots-dir /tmp/dmgif/frames --timeout 1200
  python3 "Effects/Doppler Forge/dev/make_gifs.py" /tmp/dmgif/manifest.txt /tmp/dmgif/frames "Effects/Doppler Forge/docs/media"
  ```

## Sandbox test suite (`dev/test_doppler.lua`)
Runs inside `reaper-sandbox` (`Effects/LFO Maker/dev/sandbox.py`), which launches portable Linux REAPER 7 in Xvfb + openbox with Dummy Audio (`audiocloseinactive=0`, `verchk=0`). The suite synthesizes a 2.6 s stereo 440 Hz sine WAV (`RefTone_440Hz.wav`) on Track 1 (`0.30..2.90 s`), runs companion scripts in-process by temporarily overriding `reaper.get_action_context`, and asserts **18 checks + 3 screenshots**:
1. JSFX loads cleanly at ReaPack path and compiles with `>= 23` params.
2. Audio engine runs and publishes instance ID (`gmem[0] >= 10000`).
3. **Screenshot 1 (`doppler_default.png`)** captured.
4. `Pin apex to cursor.lua` pins accurately to item Snap Offset (`1.75 s`, `dur = 2.60 s`) and, after clearing Snap Offset, to Edit Cursor (`1.60 s`), both within `5 ms`.
5. **Live DSP flyby verification** (`Doppler Scale = 135%`, `Stage Radius = 55 m`, `Ground Bounce = 0%`, `Pass Input`, playback `0.35..2.75 s`, polling every 35 ms and windowing by `gmem[1]` vs `gmem[13]`):
   - Finite non-zero audio (`gmem[12] > 0.10` and `Track_GetPeakInfo > 0.05`).
   - Verified pitch shift on the 440 Hz tone: approach `> 465 Hz` (`> +1.0 st`), recession `250..418 Hz` (`< -1.0 st`), total swing `> 60 Hz`.
   - Inverse-square apex loudness peak: apex level `> 1.8×` both approach and recession, minimum 3D distance `< 5.5 m`.
   - L→R azimuth pan: `mean(pkL - pkR) > 0.005` on approach and `mean(pkR - pkL) > 0.005` on recession.
6. **Built-in Audition Exciter & One-Shot** (item muted, `Mode = One-Shot`, `Jet / Whoosh`, `Swoop-In`, `gmem[95] = 1`): produces finite non-zero audio (`gmem[12] > 0.05`), advances `gmem[1] > 0.15`, and captures **Screenshot 2 (`doppler_active_flyby.png`)**.
7. Switches to `Orbit` + `Sci-Fi Pulse` (`Doppler Scale = 125%`), launches, and captures **Screenshot 3 (`doppler_orbit_preset.png`)**.
8. `Create flyby variations.lua` (`variation_count = 4`, `variation_seed = 202612`): spawns 4 tracks (`CountTracks == 5`), every track has Doppler Maker at FX 0, includes both L→R and R→L directions, and `>= 2` distinct source heights.

## EEL2 / JSFX & REAPER pitfalls learned
- **Variable names are case-insensitive:** `dR` in `@sample` (right-channel delay) is identical to `dr`. `@gfx` keeps the apex reticle radius in a function local for the same reason. Keep new `@gfx` scratch globals prefixed (`dm_` / `ui_`) and search case-insensitively before adding top-level names.
- **Audio vs. `@gfx` thread isolation:** EEL2 function `local()`s are static, not reentrant. Audio helpers use `a_*` and UI helpers use `ui_*`; never call `a_*` functions from `@gfx`. Note that `apply_flight_preset()` is currently called from both `@slider`/`@block` and `@gfx` preset buttons — keep it restricted to writing sliders + `prev_preset` (never touch filter or delay-line state inside it).
- **REAPER anticipative FX lookahead in tests:** `reaper.GetPlayPosition()` lags behind the audio block REAPER is actually rendering. Classify approach / apex / recession windows against audio-thread `gmem[1]` (`tele_u`) and `gmem[13]` (`a_u_cpa`), never `GetPlayPosition()`.
- **Preset override order:** `@slider` applies preset defaults whenever `slider12 != prev_preset`. External scripts must write `slider12` before writing custom coordinates, and `@serialize` must save `prev_preset` so project reload does not overwrite custom paths.
- **Delay jump chirps & Mach singularity:** snapping `tau_cur` directly clicks and smoothing across a seek chirps — always route discontinuities through the 18 ms dual-tap crossfade (`need_xfade_snap`). Always clamp per-sample `d_tau ∈ [-2.1, 0.76]` and flush denormals `< 1e-20` in the ground and air LPFs.
- **Unused memory constants:** `UI_SCOPE_ST` (`1024..1088`) and `UI_SCOPE_DB` (`1120..1184`) are declared in `@init` but not currently populated by `@gfx`; don't assume they hold cached data or allocate overlapping tables there.
- **Headless dialog hangs:** `reaper.ShowMessageBox` blocks deferred Lua scripts indefinitely under headless Xvfb; always route companion-script errors through `helper.notify_error()`.

## Design principles (keep them)
- **Apex-first determinism:** `Timeline Apex` is the default mode; hitting a picture frame should never require eyeballing pass start times or guessing playback lead-in.
- **Physical clarity over gimmick controls:** every parameter maps to a real acoustic cue (speed of sound, stage radius, height-derived ground reflection, air absorption, rear-head shadow, micro-ITD).
- **Immediate auditionability:** built-in exciters + `Launch` let sound designers sculpt a pass on an empty track before dropping in source material.
- **Zero-chirp transport & looping:** seeks, loop wraps, and one-shot retriggers crossfade cleanly without delay-line glitches.
- **Scriptable batch workflow:** variation generation is deterministic when seeded and leaves spawned items selected for one-step batch rendering.

## Open items / ideas
- Add mouse-wheel nudging and double-click-to-default on knobs and horizontal bars (currently drag + right-click reset).
- Call `slider_automate` on `MUTATE` and on all coordinate sliders updated by `apply_flight_preset()` so REAPER creates an immediate undo step for preset/mutate changes.
- Partition or instance-filter `gmem` commands (`95..98`) by `slider23` if multi-instance scripted control is needed.
- Optional `sync_shared` script if `a_eval_path` / `ui_eval_path` grows more trajectory kernels.
- Optional elevation automation curve (varying `Source Height` along `u` for true 3D dive-bombs).
