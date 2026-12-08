# Doppler Forge — Developer & Maintainer Guide

Architecture, parameter map, `gmem` protocol, DSP/UI thread-safety rules, companion ReaScripts, and test/release commands for **Doppler Forge**. Read this before making changes so you can jump straight to the right section without re-scanning the 1,900-line JSFX.

## What it is
- **JS: Doppler Forge** (`Effects/Doppler Forge/doppler_forge.jsfx`): an apex-locked physical Doppler and 2D kinetic motion processor for game audio and post-production.
- **Motion modes:** `Timeline Apex` (default — deterministic `play_position` lock so playback from any point and offline renders hit `Apex Time` frame-accurately), `Loop / Free`, `One-Shot Trigger` (UI Launch button or MIDI note-on), and `Live Mouse Fly` (drag the orb around the listener in real time with velocity-derived Doppler).
- **DSP chain:** Cubic/Hermite interpolated fractional-delay Doppler engine → inverse-square distance attenuation → distance-driven air absorption LPF → stereo azimuth panning + micro-ITD → selectable height-based ground reflection bounce → built-in Audition Exciters (`Pass Input`, `Jet / Whoosh`, `Engine Saw`, `Sci-Fi Pulse`).
- **UI (`@gfx 940 600`):** Midnight-indigo vector radar with draggable Start `[S]`, Bezier Curve `[C]`, End `[E]`, and Listener handles, 8 Flight Presets, `MUTATE` dice generator, live Doppler wavefront rings, telemetry bar, and Doppler pitch/level S-curve scope.

## Files & ReaPack install paths

| Repo path | Role | ReaPack install path |
|---|---|---|
| `Effects/Doppler Forge/doppler_forge.jsfx` | Main JSFX + ReaPack package header (`//version:`, `//changelog:`, `//provides:`) | `Effects/tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx` |
| `Effects/Doppler Forge/tRoshan_Doppler Forge - Pin apex to cursor.lua` | `[script main]`, `-- @noindex`. Inserts/reuses Doppler Forge, sets Pass Duration to time selection/item length, pins Apex Time to item Snap Offset or Edit Cursor | `Scripts/tRoshan Scripts/Effects/Doppler Forge/...` |
| `Effects/Doppler Forge/tRoshan_Doppler Forge - Create flyby variations.lua` | `[script main]`, `-- @noindex`. Spawns randomized L↔R trajectory variation tracks with varied presets, heights, speeds, and locked apex times | `Scripts/tRoshan Scripts/Effects/Doppler Forge/...` |
| `Effects/Doppler Forge/Functions/Doppler Forge helper.lua` | `[script nomain]`, `-- @noindex`. Shared TrackFX lookup/insert, apex pinning, item cloning, and deterministic variation generator | `Scripts/tRoshan Scripts/Effects/Doppler Forge/Functions/...` |
| `Effects/Doppler Forge/dev/` | Ignored by `.reapack-index.conf` (never installed). Contains this guide, `.gitignore`, and `test_doppler.lua` | *(dev only)* |

## Parameter layout
All sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **26 total params** (23 sliders + Bypass, Wet, Delta).

| Param | Slider | Name | Range / Enum | Default |
|---:|---:|---|---|---|
| 0 | `slider1` | Motion Mode | `0:Timeline Apex, 1:Loop/Free, 2:One-Shot, 3:Live Mouse Fly` | `0` |
| 1 | `slider2` | Apex Time (s) | `0..3600` (step `0.001`) | `2.0` |
| 2 | `slider3` | Pass Duration (s) | `0.2..16.0` | `2.4` |
| 3 | `slider4` | Doppler Scale (%) | `0..250` | `100` |
| 4 | `slider5` | Stage Radius (m) | `8..120` | `40` |
| 5 | `slider6` | Distance Rolloff (%) | `0..200` | `100` |
| 6 | `slider7` | Air Absorption (%) | `0..200` | `100` |
| 7 | `slider8` | Stereo Width (%) | `0..150` | `100` |
| 8 | `slider9` | Source Height (m) | `0.1..20.0` | `1.8` |
| 9 | `slider10` | Ground Bounce (%) | `0..100` | `35` |
| 10 | `slider11` | Audition Exciter | `0:Pass Input, 1:Jet/Whoosh, 2:Engine Saw, 3:Sci-Fi Pulse` | `0` |
| 11 | `slider12` | Flight Preset | `0:Classic Flyby, 1:Swoop-In, 2:Orbit, 3:Whip-Pan, 4:Dive-Bomb, 5:Ricochet, 6:Spiral, 7:Hover-Dart` | `0` |
| 12 | `slider13` | Output Gain (dB) | `-24..18` | `0` |
| 13 | `slider14` | Start X | `-1.2..1.2` | `-0.85` |
| 14 | `slider15` | Start Y | `-1.0..1.0` | `0.10` |
| 15 | `slider16` | Curve X | `-1.2..1.2` | `0.00` |
| 16 | `slider17` | Curve Y | `-1.0..1.0` | `0.07` |
| 17 | `slider18` | End X | `-1.2..1.2` | `0.85` |
| 18 | `slider19` | End Y | `-1.0..1.0` | `0.10` |
| 19 | `slider20` | Listener X | `-0.85..0.85` | `0.00` |
| 20 | `slider21` | Listener Y | `-0.85..0.85` | `0.00` |
| 21 | `slider22` | Speed Curve Skew | `-1.0..1.0` | `0.00` |
| 22 | `slider23` | Instance ID | `0..10000000` (auto-assigned on boot) | `0` |

## Memory map & `gmem` protocol (`options:gmem=tRoshanDopplerForge`)

### Local JSFX memory (`options:maxmem=4194304`)
- `UI_SCOPE_ST = 1024`, `UI_SCOPE_DB = 1120` — `@gfx`-only 65-float pitch/gain preview caches.
- `BUF_L = 65536`, `BUF_R = 327680` — circular stereo delay buffers (`BUF_LEN = 262144`, `BUF_MASK = 262143`; ~5.9s at 44.1 kHz).

### `gmem` slots
- **Audio → external telemetry (`gmem[0..17]`):**
  - `0`: Instance ID (`slider23`)
  - `1`: Current path parameter `u` (`0..1`)
  - `2`: Current 3D distance (m)
  - `3`: Speed (m/s), `4`: Radial velocity (m/s)
  - `5`: Doppler shift (semitones), `6`: Doppler rate ratio
  - `7`: Distance gain (dB), `8`: Air absorption LPF (Hz), `9`: Stereo pan (`-1..1`)
  - `10` / `11`: Block peak L / R, `12`: Latched max peak
  - `13`: Closest-point-of-approach `u` (`a_u_cpa`), `14`: CPA distance (m)
  - `15`: Apex frame offset (`@24fps`), `16`: One-shot active (`0`/`1`), `17`: Zero-crossing frequency estimate (Hz)
- **External / test commands (`gmem[91..94]`):**
  - `91 = 1`: Trigger One-Shot flyby
  - `92 = 1`: Reset latched max peak (`gmem[12]`)
  - `93 = 1`: Trigger Mutate randomizer
  - `94 = 1..8`: Load Flight Preset `(val - 1)`

## Companion script automation hooks (`ExtState` / section `"tRoshan_DopplerForge"`)
- `variation_count` (int `2..12`, default `4`): Number of variation tracks spawned when a single item is selected.
- `variation_seed` (int): Deterministic PRNG seed for `Create flyby variations.lua`.
- `last_pin`, `last_variations`: Written by the companion scripts for inspection/testing.

## Code conventions & EEL2 gotchas
1. **Strict audio vs `@gfx` separation:** Audio-thread helpers use `a_*` prefixes (`a_eval_path`, `a_hermite_L`, `a_hermite_R`); UI helpers use `ui_*` (`ui_eval_path`, `ui_knob`, `ui_button`, etc.). Never call `a_*` functions from `@gfx`.
2. **EEL2 is case-insensitive!** Never declare a top-level variable in `@gfx` whose lowercase name matches a DSP global (for example, `dR` in `@sample` is right-channel delay, so `@gfx` uses `ui_dr` for the apex reticle radius).
3. **CPA dirty flag:** Whenever `@gfx` mutates trajectory sliders or presets, set `a_cpa_dirty = 1` so `@block` recomputes `a_u_cpa` and `a_d_cpa_m` cleanly on the audio thread.
4. **Testing time alignment:** In headless tests, classify approach / apex / recession windows against `gmem[1]` (`tele_u`) and `gmem[13]` (`a_u_cpa`) rather than `reaper.GetPlayPosition()`, which includes REAPER's anticipative audio buffer lookahead.

## Fast iteration, testing & release workflow
```bash
# 1. Fast Lua syntax check
luac5.4 -p "Effects/Doppler Forge/Functions/Doppler Forge helper.lua" \
  "Effects/Doppler Forge/tRoshan_Doppler Forge - Pin apex to cursor.lua" \
  "Effects/Doppler Forge/tRoshan_Doppler Forge - Create flyby variations.lua" \
  "Effects/Doppler Forge/dev/test_doppler.lua"

# 2. Full headless REAPER 7 integration test + 3 screenshots
reaper-sandbox --script "Effects/Doppler Forge/dev/test_doppler.lua" \
  --shots-dir "Effects/Doppler Forge/dev/shots"

# 3. Repo-wide pre-flight check (Lua syntax, regressions, ReaPack header check)
reaper-check
```
Before releasing a user-facing update: bump `//version:` and update `//changelog:` in `doppler_forge.jsfx`, verify all tests + screenshots + `reaper-check` pass, and never hand-edit `index.xml` (CI regenerates it on merge to `master`).
