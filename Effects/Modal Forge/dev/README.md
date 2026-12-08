# Modal Forge — Developer & Maintainer Guide

Architecture, parameter map, memory layout, `gmem` capture protocol, DSP/UI thread-safety rules, and test/release workflow for **Modal Forge**. Read this before editing `modal_forge.jsfx` or its companion ReaScripts.

## What it is
- **JS: Modal Forge** (`Effects/Modal Forge/modal_forge.jsfx`): a 28-mode unconditionally stable physical-modeling modal resonator and tactile acoustic instrument.
- **DSP architecture:** Incoming audio is split into a conditioned **Exciter** (Drive, Transient Punch, Brightness HPF) and a **Resonant Body** made of 28 damped complex oscillators (`z[n] = r*e^(j*w)*z[n-1] + feed*g_in`) with convex per-sample coefficient ramps, soft rational warmth saturation, stereo modal spreading, and a safety peak limiter.
- **Built-in physics exciters:** Click the **Strike / Rub Surface** to trigger a Hard/Soft/Metal/Wood mallet strike (X = strike position, Y = velocity) or drag across it for continuous stick-slip friction/rub excitation.
- **4-Corner Material Morph + Sculptable Harp:** Bilinearly morphs 4 assignable corner materials across 12 built-in physical recipes + `Captured Custom` (slot 12) + `Inspired` (slot 13, randomized via the `INSPIRE` dice button). Left-drag on the 28-bar Modal Harp sculpts partial levels (`SC_A`); right-drag / shift-drag sculpts per-mode decays (`SC_D`).

## Files & ReaPack install paths

| Repo path | Role | ReaPack install path |
|---|---|---|
| `Effects/Modal Forge/modal_forge.jsfx` | Main JSFX (~1,360 lines) + ReaPack package header (`//version:`, `//changelog:`, `//provides:`) | `Effects/tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx` |
| `Effects/Modal Forge/tRoshan_Modal Forge - Capture material from selected item.lua` | `[script main]`, `-- @noindex`. Extracts up to 28 resonant modes from the selected timeline audio item via FFT + two-window T60 decay estimation and loads them into slot 12 (`Captured Custom`) | `Scripts/tRoshan Scripts/Effects/Modal Forge/...` |
| `Effects/Modal Forge/tRoshan_Modal Forge - Create surface variations.lua` | `[script main]`, `-- @noindex`. Duplicates selected dry impact/footstep item(s) onto 4 surface-variant tracks (`Wood`, `Metal`, `Stone`, `Glass`) with pre-dialed Modal Forge presets | `Scripts/tRoshan Scripts/Effects/Modal Forge/...` |
| `Effects/Modal Forge/Functions/Modal Forge analyzer.lua` | `[script nomain]`, `-- @noindex`. Pure-Lua Radix-2 FFT, parabolic peak picker, two-window T60 estimator, `CreateTakeAudioAccessor` reader, `gmem` sender, and surface presets | `Scripts/tRoshan Scripts/Effects/Modal Forge/Functions/...` |
| `Effects/Modal Forge/dev/` | Ignored by `.reapack-index.conf` (never installed). Contains this guide, `.gitignore`, and `test_modal.lua` | *(dev only)* |

## Parameter layout
All sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **23 total params** (20 sliders + Bypass, Wet, Delta).

| Param | Slider | Name | Range / Enum | Default |
|---:|---:|---|---|---|
| 0 | `slider1` | Pitch (st) | `-36..36` (around `220 Hz`) | `0` |
| 1 | `slider2` | Inharmonicity (%) | `0..100` (`50` = exact material ratios) | `50` |
| 2 | `slider3` | Decay (s) | `0.05..15` | `1.8` |
| 3 | `slider4` | Damping Tilt (%) | `-100..100` | `0` |
| 4 | `slider5` | Body Mix (%) | `0..100` | `85` |
| 5 | `slider6` | Exciter Brightness (%) | `0..100` | `35` |
| 6 | `slider7` | Input Drive (dB) | `-12..24` | `0` |
| 7 | `slider8` | Transient Punch (%) | `-100..100` | `25` |
| 8 | `slider9` | Warmth (%) | `0..100` | `20` |
| 9 | `slider10` | Stereo Spread (%) | `0..100` | `60` |
| 10 | `slider11` | Strike Position (%) | `0..100` | `30` |
| 11 | `slider12` | Morph X | `0..1` | `0.5` |
| 12 | `slider13` | Morph Y | `0..1` | `0.5` |
| 13–16 | `slider14..17` | Corner A / B / C / D Material | `0..13` (`0:Hollow Wood`, `1:Steel Plate`, `2:Crystal Glass`, `3:Sci-Fi Hull`, `4:Stone Cavern`, `5:Shattered Glass`, `6:Ceramic Pot`, `7:Anvil`, `8:Tension Wire`, `9:Bronze Bell`, `10:Plastic Hollow`, `11:Sci-Fi Armor`, `12:Captured Custom`, `13:Inspired`) | `0, 1, 2, 3` |
| 17 | `slider18` | Mallet | `0:Hard, 1:Soft, 2:Metal, 3:Wood` | `0` |
| 18 | `slider19` | Output (dB) | `-24..12` | `0` |
| 19 | `slider20` | Instance ID | `0..10000000` (auto-assigned on `@init`) | `0` |

## Memory map & `gmem` protocol (`options:gmem=tRoshanModalForge`)

### Local JSFX memory
- `MAT = 10000`: 14 materials × 96 floats (`+0..27` freq ratios, `+32..59` amps, `+64..91` decay mults).
- `FIN_F = 12000`, `FIN_A = 12032`, `FIN_T = 12064`, `BASE_A = 12096`, `BASE_T = 12128`, `FIN_P = 12160`: audio → `@gfx` read-only mode telemetry.
- `SC_A = 12200`, `SC_D = 12232`: `@gfx` → audio sculpt multipliers (persisted in `@serialize`).
- `B_ZR = 12300`..`B_DR = 12860`: resonator states, current/target rotation coefficients, input/output gains, and per-sample ramp deltas.
- `ENV = 12900`, `HJ = 12940`, `TMP = 13000`: live mode envelopes, inharmonicity hashes, sort scratch.
- `GK = 14000`, `PHI = 20000` (`34×28×28` Chladni sand basis), `RIP = 52000` (ripples), `GENV = 53000` (`@gfx`-only).

### `gmem` slots
- **Material capture transfer (Lua analyzer → JSFX):**
  - `100..127`: Mode frequency ratios relative to `f0`
  - `200..227`: Mode amplitudes (`0..1`)
  - `300..327`: Per-mode relative decay multipliers (`0.02..8`)
  - `1`: Target Instance ID (`0` = any), `2 = 1` (load `MAT_CAP`), `3`: Mode count (`1..28`), `6`: Fundamental `f0` (Hz)
  - `0`: Sequence number (incremented **last** to commit transfer); JSFX acknowledges in `gmem[5] = seq`.
- **Test & automation hooks:**
  - `9`: Target Instance ID for telemetry publishing (`0` = any)
  - `23`: Target Instance ID for test triggers (`0` = any)
  - `20`: Strike velocity (`>0` fires strike and auto-clears), `21`: Strike position (`0..1`)
  - `24`: `>0` triggers `INSPIRE` dice and auto-clears, `25`: Continuous scrape intensity (`0..1`)
  - `90..93`: Automated UI mouse hook (`90 >= 0.5` overrides `g_mx, g_my, g_cap` in 960×600 coords)
- **Published telemetry (`gmem[8..559]`):**
  - `8`: Instance ID, `10`: Heartbeat, `11`: Latched peak, `12`: Body energy sum, `13`: Strike count, `14`: NaN/bad-output count, `15`: Block peak, `16`: Spectral centroid (Hz)
  - `30..34`: `cap_valid`, `cap_f0`, `cap_count`, `inspire_count`, `cap_seq_count`
  - `35..38`: Corner A..D material indices
  - `400..427`: `ENV[k]`, `440..467`: `FIN_F[k]`, `480..507`: `FIN_A[k]`, `520..547`: `FIN_T[k]`

## Code conventions & REAPER / EEL2 gotchas
1. **Strict audio vs `@gfx` separation:** Audio helpers use `a_*`, UI helpers use `g_*`. Top-level `@gfx` loops must use `g_*` loop variables (`g_k`, `g_e`), **never** bare `k` or `e` (which collide with `@block`/`@sample` globals!).
2. **`reaper.GetAudioAccessorSamples` inside Lua coroutines:** In REAPER 7 Lua, `GetAudioAccessorSamples` pushes its return value onto the main `lua_State`, so calling it from inside a Lua coroutine returns `nil`. Real user actions always run on the main Lua thread; automated coroutine tests (like `test_modal.lua`) must wrap calls to `Capture material from selected item.lua` inside `reaper.defer(...)` so it executes on the main Lua state.
3. **Silent scripting hooks:** Companion scripts respect `_G.MODAL_FORGE_SILENT = true` (suppressing message boxes) and `_G.MODAL_FORGE_SURFACES` (custom preset list for surface variations); capture returns and stores `_G.MODAL_FORGE_LAST_CAPTURE`.

## Fast iteration, testing & release workflow
```bash
# 1. Fast Lua syntax check
luac5.4 -p "Effects/Modal Forge/Functions/Modal Forge analyzer.lua" \
  "Effects/Modal Forge/tRoshan_Modal Forge - Capture material from selected item.lua" \
  "Effects/Modal Forge/tRoshan_Modal Forge - Create surface variations.lua" \
  "Effects/Modal Forge/dev/test_modal.lua"

# 2. Full headless REAPER 7 integration test + 3 screenshots
reaper-sandbox --script "Effects/Modal Forge/dev/test_modal.lua" \
  --shots-dir "Effects/Modal Forge/dev/shots"

# 3. Repo-wide pre-flight check
reaper-check
```
Before releasing a user-facing update: bump `//version:` and update `//changelog:` in `modal_forge.jsfx`, verify tests + screenshots + `reaper-check`, and never hand-edit `index.xml`.
