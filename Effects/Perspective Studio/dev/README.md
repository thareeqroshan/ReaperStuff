# Perspective Studio — Developer & Maintainer Guide

Architecture, shared-math sync workflow, parameter map, `gmem` protocol, companion ReaScripts, and test/release workflow for **Perspective Studio**. Read this before editing `perspective_studio.jsfx` or its companion scripts.

## What it is
- **JS: Perspective Studio** (`Effects/Perspective Studio/perspective_studio.jsfx`): an interactive spatial-context, distance/occlusion simulator and post-production worldizer for game audio and film/TV post.
- **DSP chain:** Built-in audition signals (`Dialogue Burst`, `Transient Click`, `Pink Ambience`, `Voice Spam`) → high-shelf air damping + Cytomic SVF air absorption LPF → material-dependent wall occlusion LPF & body resonance → distance-driven reverb send (8-tap early reflections + 2-stage allpass diffuser + 4-line Hadamard FDN tail whose wet/dry ratio grows with distance) → far-field stereo narrowing + equal-power azimuth panning + off-ear head-shadow LPF & ITD → Worldizer color profiles (8 profiles: HP/LP/resonant peak/saturation/underwater wobble) → optional non-spatialized game mix Background Bed (`Room Tone`, `Battle Rumble`, `Crowd Walla`).
- **UI (`@gfx 960 600`):** Daylight architectural blueprint stage with draggable Sound Source, rotatable Listener head, draggable/resizable Wall/Door obstacle, live acoustic rays (**Emerald** = Clear LOS, **Amber** = Edge Diffraction, **Coral** = Occluded Through Wall), interactive Distance & Air-LPF curve graph, 8 one-click Perspective Scene cards + Custom snapshot, and `EXPLORE / DICE` randomizer.

## Files & ReaPack install paths

| Repo path | Role | ReaPack install path |
|---|---|---|
| `Effects/Perspective Studio/perspective_studio.jsfx` | Main JSFX (~2,180 lines) + ReaPack package header (`//version:`, `//changelog:`, `//provides:`) | `Effects/tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx` |
| `Effects/Perspective Studio/tRoshan_Perspective Studio - Snap perspective to scene cuts.lua` | `[script main]`, `-- @noindex`. Reads project markers/regions and writes square-step Scene automation envelopes (compact ReaImGui picker when available, direct fallback otherwise) | `Scripts/tRoshan Scripts/Effects/Perspective Studio/...` |
| `Effects/Perspective Studio/tRoshan_Perspective Studio - Export attenuation table.lua` | `[script main]`, `-- @noindex`. Exports the active Distance (m) → Gain (dB) → Air LPF (Hz) → Wwise LPF (%) → Reverb Wet (%) → FMOD Linear Gain breakpoint table (ReaImGui table + clipboard TSV/CSV/Markdown + Save CSV) | `Scripts/tRoshan Scripts/Effects/Perspective Studio/...` |
| `Effects/Perspective Studio/Functions/Perspective Studio helper.lua` | `[script nomain]`, `-- @noindex`. Shared FX lookup/insert, keyword-to-scene matcher, square-step envelope writer, and exact Lua mirror of JSFX curve/air/reverb math | `Scripts/tRoshan Scripts/Effects/Perspective Studio/Functions/...` |
| `Effects/Perspective Studio/dev/sync_shared.py` | Regenerates the `//@@UI_COPY_BEGIN..END` (`u_*`) math block from `//@@SHARED_BEGIN..END` (`a_*`) | *(dev only, ignored by `.reapack-index.conf`)* |
| `Effects/Perspective Studio/dev/test_perspective.lua` | End-to-end headless REAPER 7 integration & screenshot verification suite | *(dev only)* |

## Shared math workflow (`sync_shared.py`)
EEL2 function `local()` variables are static, so `@block` and `@gfx` must never call the same function. All geometry, rolloff curve, occlusion, and scene-recall math lives between `//@@SHARED_BEGIN` and `//@@SHARED_END` with `a_*` names.
- **Edit ONLY the `a_*` functions**, then regenerate the `u_*` copy:
  ```bash
  python3 "Effects/Perspective Studio/dev/sync_shared.py"
  ```
- Also keep `Effects/Perspective Studio/Functions/Perspective Studio helper.lua` (`eval_curve_db`, `eval_air_lpf_hz`, `eval_reverb_wet_pct`, `SPACE_BASE_WET`) in sync if you change the rolloff or air-absorption formulas.

## Parameter layout
All sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **34 total params** (31 sliders + Bypass, Wet, Delta).

| Param | Slider | Name | Range / Enum | Default |
|---:|---:|---|---|---|
| 0 | `slider1` | Perspective Scene | `0:Custom, 1:Intimate/Close, 2:Mid Room, 3:Next Room, 4:Down Hallway, 5:Distant Exterior, 6:Car Cabin, 7:Helmet/Comms, 8:Underwater` | `2` |
| 1 | `slider2` | Source Distance (m) | `0.5..80` | `4.5` |
| 2 | `slider3` | Source Azimuth (deg) | `-180..180` | `-38` |
| 3–5 | `slider4..6` | Listener X / Y (m) & Facing (deg) | `-40..40`, `-25..25`, `-180..180` | `0.5, -3, 0` |
| 6–9 | `slider7..10` | Wall Center X / Y, Length (m), Angle (deg) | `-60..60`, `-40..40`, `0.5..60`, `-180..180` | `4.2, 2.2, 3.6, 100` |
| 10 | `slider11` | Wall Material | `0:Open, 1:Glass, 2:Wood Door, 3:Drywall, 4:Concrete, 5:Heavy Steel, 6:Underwater` | `2` |
| 11 | `slider12` | Occlusion Amount (%) | `0..100` (manual override blend) | `0` |
| 12 | `slider13` | Rolloff Curve | `0:Logarithmic, 1:Linear, 2:S-Curve, 3:Custom Exponential` | `0` |
| 13–16 | `slider14..17` | Min Dist (m), Max Dist (m), Max Atten (dB), Custom Exp | `0.5..20`, `2..80`, `6..80`, `0.2..5` | `1, 40, 48, 2` |
| 17 | `slider18` | Air Absorption (%) | `0..200` | `100` |
| 18–19 | `slider19..20` | Space Type & Space Amount (%) | `0:Dry, 1:Small Room, 2:Living Room, 3:Hallway, 4:Large Hall, 5:Exterior, 6:Car Cabin, 7:Tiled Bathroom`; `0..200` | `2, 100` |
| 20–21 | `slider21..22` | Worldizer Profile & Mix (%) | `0:Off, 1:Small Speaker, 2:Phone/Radio, 3:Car Cabin, 4:Helmet Comms, 5:Megaphone/PA, 6:TV Next Room, 7:Underwater`; `0..100` | `0, 100` |
| 22–25 | `slider23..26` | Head Shadow (%), Far Narrowing (%), Effect Mix (%), Output Gain (dB) | `0..100`, `0..100`, `0..100`, `-24..12` | `70, 60, 100, 0` |
| 26–29 | `slider27..30` | Test Signal, Voice Spam, Background Bed, Bed Level (dB) | `0..3`, `0..1`, `0..3`, `-60..-12` | `0, 0, 0, -36` |
| 30 | `slider31` | Stage View (m) | `6..160` (blueprint zoom span) | `16` |

## Memory map & `gmem` protocol (`options:gmem=tRoshanPerspectiveStudio`)

### Local JSFX memory
- `SC_TAB = 0` (`9 × 24` scene rows; row `0` = user `STORE CUSTOM` snapshot, persisted in `@serialize`), `MAT_TAB = 256`, `SPC_TAB = 320`, `WZ_TAB = 400`, `ER_T = 480`, `ER_GN = 490`, `FDN_MS = 500`, `VOW = 510`.
- `BUF0 = 1024`: dynamic sample-rate-sized ring buffers (`FDN_B`, `AP_B`, `ER_B`, `ITD_B`) allocated in `dsp_setup()`.

### `gmem` slots
- **Audio → telemetry (`gmem[0..18]`):** `0` heartbeat, `1` distance (m), `2` curve gain (dB), `3` total direct gain (dB), `4` effective LPF (Hz), `5` occlusion %, `6` edge diffraction weight, `7` state (`0`=Clear, `1`=Diffracted, `2`=Occluded), `8` reverb wet %, `9` pan, `10` decayed peak, `11` RMS square sum, `12` HF square sum, `13` sample count, `14` NaN/Inf reset count, `15` test trigger count, `16` active scene, `17` air LPF (Hz), `18` occlusion LPF (Hz).
- **Test / automation hooks:** `gmem[20] = 1` resets RMS/HF/peak/NaN accumulators; `gmem[21] = 1` fires the built-in audition burst.

## Companion script automation hooks
- `Snap perspective to scene cuts.lua`: accepts `_G.PERSPECTIVE_STUDIO_SNAP_OPTS = { auto = true, include_markers = true, include_regions = true, clear_existing = true, track = ..., cuts = ... }` (or ExtState `"tRoshan_PerspectiveStudio"/"snap_auto" = "1"`), writes `_G.PERSPECTIVE_STUDIO_LAST_SNAP`.
- `Export attenuation table.lua`: accepts `_G.PERSPECTIVE_STUDIO_EXPORT_OPTS = { auto = true, out_csv = ..., out_tsv = ..., out_md = ..., distances = ... }` (or ExtState `"tRoshan_PerspectiveStudio"/"export_auto" = "1"`), writes `_G.PERSPECTIVE_STUDIO_LAST_EXPORT`.

## Code conventions & EEL2 / Lua gotchas
1. **EEL2 is case-insensitive!** Always prefix `@gfx` scratch globals with `ui_*` (e.g., `ui_gd`, `ui_gt`, `ui_hp`, `ui_a0`, `ui_a1`). A bare `gd` in `@gfx` collides with `@sample`'s direct gain `gD` and causes +32 dB audio spikes!
2. **Stage clipping order:** The top header bar (`y = 0..44`) and outer desk masks are drawn **after** the blueprint stage so rays and distance circles from distant sources never bleed over the header or bottom audition bar.
3. **Lua multi-return trap:** `reaper.TrackFX_GetParam` returns `(val, minval, maxval)`. Always capture only the first value (`local v = reaper.TrackFX_GetParam(...); return v`) before passing it into `math.max(...)` / `math.min(...)`.
4. **Keyword matching:** Short keywords in `SCENE_KEYWORDS` must include leading & trailing word frontiers (`%f[%w]ext%f[%W]`) so `"ext"` doesn't match `"next"`.

## Fast iteration, testing & release workflow
```bash
# 1. Regenerate u_* shared math after editing a_* in perspective_studio.jsfx
python3 "Effects/Perspective Studio/dev/sync_shared.py"

# 2. Fast Lua syntax check
luac5.4 -p "Effects/Perspective Studio/Functions/Perspective Studio helper.lua" \
  "Effects/Perspective Studio/tRoshan_Perspective Studio - Snap perspective to scene cuts.lua" \
  "Effects/Perspective Studio/tRoshan_Perspective Studio - Export attenuation table.lua" \
  "Effects/Perspective Studio/dev/test_perspective.lua"

# 3. Full headless REAPER 7 integration test + 3 screenshots
reaper-sandbox --script "Effects/Perspective Studio/dev/test_perspective.lua" \
  --shots-dir "Effects/Perspective Studio/dev/shots"

# 4. Repo-wide pre-flight check
reaper-check
```
Before releasing a user-facing update: bump `//version:` and update `//changelog:` in `perspective_studio.jsfx`, run `sync_shared.py`, verify tests + screenshots + `reaper-check`, and never hand-edit `index.xml`.
