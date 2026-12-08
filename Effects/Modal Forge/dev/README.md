# Resonance Maker – developer notes

How Resonance Maker works inside, how to change it and how to test it: the Exciter/Body architecture, the 28-mode unconditionally stable resonator bank, the 4-corner bilinear morph and 14 material recipes, the FFT capture analyzer, the code and memory layout, the `gmem` protocol, the sandbox test suite, and the JSFX/REAPER pitfalls learned along the way. Read this before editing `modal_forge.jsfx`, `modal_forge_engine.jsfx-inc` or the companion ReaScripts.

## What it is
- **JS: Resonance Maker** (`Effects/Modal Forge/modal_forge.jsfx`): a 28-mode physical-modeling modal resonator and playable acoustic surface for game audio and foley sound design.
- **Exciter / Resonant Body split:** incoming stereo audio passes through Input Drive, a dual-envelope Transient Punch shaper, and a Brightness HPF. The dry exciter path mixes with a 28-mode resonant body; each mode is a pair of twin damped complex resonators (`z[n] = r·e^(jω)·z[n-1] + feed·g_in`) that can beat against each other (Shimmer). Parameters are smoothed at a fixed 32-sample control rate (engine v2, `modal_forge_engine.jsfx-inc`).
- **MIDI:** note-ons strike sample-accurately with velocity; Key Track (`slider23`) makes notes set the pitch (C4 = Pitch knob).
- **Built-in physical exciters:** click the **Strike / Rub Surface** to trigger a Hard, Soft, Metal, or Wood mallet impulse (X = strike position, Y = velocity) or drag across it for continuous stick-slip friction excitation — playable even on an empty track or stopped transport.
- **4-Corner Material Morph + Sculptable Modal Harp:** bilinearly morphs any 4 of 14 material slots (12 physical recipes + `Captured Custom` + procedural `Inspired` via the `INSPIRE` dice button). Left-dragging the 28-bar Modal Harp sculpts partial levels (`SC_A`); right-dragging or Shift-dragging sculpts per-mode decays (`SC_D`).
- **Two companion ReaScripts** bundled via `//provides:`:
  - **Capture material from selected item**: reads the selected timeline audio item via `CreateTakeAudioAccessor`, runs a pure-Lua 8192-point Radix-2 FFT + parabolic peak picker + two-window T60 decay estimator, and transfers up to 28 partials into slot 12 (`Captured Custom`) over `gmem`.
  - **Create surface variations**: duplicates selected dry impact/footstep item(s) onto 4 color-coded tracks (`Surface - Wood`, `Surface - Metal`, `Surface - Stone`, `Surface - Glass`), each pre-dialed with a dedicated Resonance Maker preset.

## Files
This repository is the only source: edit the files here, test them in the headless REAPER sandbox, and release through ReaPack.

| File | Role |
|---|---|
| `Effects/Modal Forge/modal_forge.jsfx` | Main JSFX and the ReaPack package: header (`//version:`, `//changelog:`, `//provides:`), sliders, section glue (`@init`, `@serialize`, `@block`, `@sample`) and the `@gfx` UI. `ext_noinit = 1` keeps material tables, sculpt arrays, and captured materials alive across transport start/stop. |
| `Effects/Modal Forge/modal_forge_engine.jsfx-inc` | The audio engine (`a_*` only): material recipes, Inspire, mode targets, control-rate smoothing, twin resonators, exciters, MIDI, leveler/warmth/soft clip, gmem capture import. Listed in `//provides:`. Needs its own `@init` line or REAPER refuses the import. |
| `Effects/Modal Forge/tRoshan_Resonance Maker - Capture material from selected item.lua` | `[script main]`, `-- @noindex` (68 lines). Analyzes the first selected audio item and loads its extracted modes into the focused/selected/new Resonance Maker instance. |
| `Effects/Modal Forge/tRoshan_Resonance Maker - Create surface variations.lua` | `[script main]`, `-- @noindex` (111 lines). Clones selected audio item(s) onto 4 surface-variant tracks (`Wood`, `Metal`, `Stone`, `Glass`) with pre-configured Resonance Maker instances. |
| `Effects/Modal Forge/Functions/Modal Forge analyzer.lua` | `[script nomain]`, `-- @noindex` (611 lines). Pure-Lua Radix-2 FFT, Hann windowing, parabolic log-magnitude peak picker, two-window T60 estimator, `CreateTakeAudioAccessor` reader, `gmem` sender, FX lookup/insertion, and the 4 surface presets. |
| `Effects/Modal Forge/dev/` | Ignored by `.reapack-index.conf` (never installed by ReaPack). Contains these notes, `.gitignore` (ignores `shots/` and `*.wav`), `test_modal.lua` (integration suite), `gif_scenario.lua` + `make_gifs.py` (docs GIFs), and `audio/` (offline render + analysis harness: `make_inputs.py`, `render_harness.lua`, `scenarios.lua`, `analyze.py`). |

ReaPack installs the JSFX at `Effects/tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx` and the scripts under `Scripts/tRoshan Scripts/Effects/Modal Forge/` (`tRoshan_Resonance Maker - Capture material from selected item.lua`, `tRoshan_Resonance Maker - Create surface variations.lua`, and `Functions/Modal Forge analyzer.lua`), all inside REAPER's resource folder. The headless sandbox installs them at the same paths.

## Development workflow
1. Edit the files in `Effects/Modal Forge/` on a branch.
2. Run a Lua 5.4 syntax check (the companion scripts use Lua 5.4 bitwise operators):
   ```bash
   luac5.4 -p \
     "Effects/Modal Forge/Functions/Modal Forge analyzer.lua" \
     "Effects/Modal Forge/tRoshan_Resonance Maker - Capture material from selected item.lua" \
     "Effects/Modal Forge/tRoshan_Resonance Maker - Create surface variations.lua" \
     "Effects/Modal Forge/dev/test_modal.lua"
   ```
3. Run the headless REAPER 7 integration suite and inspect the 3 generated screenshots:
   ```bash
   reaper-sandbox --script "Effects/Modal Forge/dev/test_modal.lua" \
     --shots-dir "Effects/Modal Forge/dev/shots"
   ```
   This spins up a throw-away portable REAPER in Xvfb + openbox with Dummy Audio, installs the JSFX and companion scripts at their ReaPack paths, runs all 12 checks (including live FFT bell capture and surface variation creation), and saves `modal_default.png`, `modal_active_strike.png`, and `modal_captured_material.png` (git-ignored).
4. To try a change in a desktop REAPER install, copy `modal_forge.jsfx` over `Effects/tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx` in your resource folder, then recompile: open the FX window, click **Edit…**, and press `Ctrl+S` in the JSFX IDE (compile errors show there), or toggle the FX offline and back online. Quick sanity checks in REAPER:
   - **23 parameters** exposed (20 hidden sliders + REAPER's Bypass, Wet, Delta).
   - Click the **Strike / Rub Surface**: ripples expand, the Chladni sand pattern illuminates, the Modal Harp energy bars rise and decay, and the header LED meter moves.
   - If clicking produces no sound and the LCD stays dark, either the JSFX failed to compile or REAPER's audio device is closed while inactive (`audiocloseinactive`).
5. Release: bump `//version:` and update `//changelog:` in `modal_forge.jsfx`, run `reaper-check`, commit, push, and open a PR to `master`. Never hand-edit `index.xml` — the `deploy` GitHub Action regenerates it on merge.

## Parameter layout
All 23 sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **26 total params** (23 sliders + Bypass, Wet, Delta). Sliders 21–23 were appended in v2 so v1 projects and automation keep their indices.

| Param | Slider | Default | Range | Step | Name / Enum |
|---:|---:|---:|---|---:|---|
| 0 | `slider1` | `0` | `-36..36` | `0.01` | Pitch (st) — relative to `220 Hz` (`27.5..1760 Hz`) |
| 1 | `slider2` | `50` | `0..100` | `0.1` | Inharmonicity (%) — `50%` = exact material ratios (`TRUE`) |
| 2 | `slider3` | `1.8` | `0.05..15` | `0.001` | Decay (s) — log-mapped knob (`0.05 * 300^n`) |
| 3 | `slider4` | `0` | `-100..100` | `0.1` | Damping Tilt (%) — `+` damps highs faster, `-` damps lows faster |
| 4 | `slider5` | `85` | `0..100` | `0.1` | Body Mix (%) — dry exciter vs resonant body blend |
| 5 | `slider6` | `35` | `0..100` | `0.1` | Exciter Brightness (%) — HPF `20 Hz..4000 Hz` |
| 6 | `slider7` | `0` | `-12..24` | `0.1` | Input Drive (dB) |
| 7 | `slider8` | `25` | `-100..100` | `0.1` | Transient Punch (%) — dual-AR attack enhancer/softener |
| 8 | `slider9` | `20` | `0..100` | `0.1` | Warmth (%) — Padé rational tanh body saturation |
| 9 | `slider10` | `60` | `0..100` | `0.1` | Stereo Spread (%) — per-mode alternating golden-ratio panning |
| 10 | `slider11` | `30` | `0..100` | `0.1` | Strike Position (%) — `0%` Center (warm/low) → `100%` Edge (bright/nodal) |
| 11 | `slider12` | `0.5` | `0..1` | `0.001` | Morph X (`0` = Left A/C, `1` = Right B/D) |
| 12 | `slider13` | `0.5` | `0..1` | `0.001` | Morph Y (`0` = Top A/B, `1` = Bottom C/D) |
| 13–16 | `slider14..17` | `0, 1, 2, 3` | `0..13` | `1` | Corner A / B / C / D Material: `0:Hollow Wood`, `1:Steel Plate`, `2:Crystal Glass`, `3:Sci-Fi Hull`, `4:Stone Cavern`, `5:Shattered Glass`, `6:Ceramic Pot`, `7:Anvil`, `8:Tension Wire`, `9:Bronze Bell`, `10:Plastic Hollow`, `11:Sci-Fi Armor`, `12:Captured Custom`, `13:Inspired` |
| 17 | `slider18` | `0` | `0..3` | `1` | Mallet: `0:Hard`, `1:Soft`, `2:Metal`, `3:Wood` |
| 18 | `slider19` | `0` | `-24..12` | `0.1` | Output (dB) |
| 19 | `slider20` | `0` | `0..10000000` | `1` | Instance ID (assigned `1000000..9999998` in `@init`) |
| 20 | `slider21` | `35` | `0..100` | `0.1` | Shimmer (%) — twin-resonator beating and pair width |
| 21 | `slider22` | `0` | `0..100` | `0.1` | Tension (%) — level-dependent pitch rise |
| 22 | `slider23` | `0` | `0..1` | `1` | MIDI Key Track: `0:Off`, `1:On` |

## DSP & physical modeling internals (engine v2)

All DSP lives in `modal_forge_engine.jsfx-inc`; every function there is `a_*` (audio thread). The UI only touches sliders, `ui_*` request variables, `SC_A`/`SC_D`, and reads `FIN_*`/`BASE_*`/`ENV`/`meter_*`/`strike_*`/`midi_count`. That boundary is what lets the planned Maker Kit UI replace `@gfx` without touching the sound.

### Signal flow
```
input -> drive -> transient punch -> brightness HPF --+--> dry exciter path (punch at full strength) ----------+
mallet pulse + contact noise + rub friction ----------+--> body feed (140 Hz HPF, punch at 1/4)               |
body feed -> 28 modes x 2 twin resonators -> leveler -> warmth -> body mix -----------------------------------+-> output gain -> soft clip
```

### Three rates
1. **Block rate (`a_compute_targets`, `a_block_scalars`, `a_midi_in`):** reads sliders, does the 4-corner bilinear morph (log ratios, linear amps, log decays), pitch and inharmonicity warp, decay/tilt, Harp sculpt, strike-position input weights and pans, and writes per-mode *targets* `T_LF` (log Hz), `T_LT` (log T60), `T_A` (output gain incl. `body_norm`), `T_G` (input gain), `T_P` (pan). Also publishes `FIN_*`/`BASE_*` for the UI and queues MIDI note-ons with their sample offsets.
2. **Control rate (`a_control`, every `CR = 32` samples, ~0.7 ms):** one-pole smooths every target (`cs_f`: 22 ms for frequency/decay, `cs_a`: 12 ms for gains/pans), applies Tension, splits each mode into its twin pair, and writes resonator coefficients. Output gains get a per-sample linear ramp across the next 32 samples only while they move (`g_ramp`), otherwise they snap and the ramp loop is skipped. It also measures per-mode energy (`ENV`), detects silence (`bank_idle`), sets the active-mode count `n_act`, and computes the leveler gain. Because smoothing happens here and not per host block, the sound is identical at 64 or 4096 sample buffers.
3. **Sample rate (`a_process`):** fires queued MIDI strikes at their exact offset, smooths the scalar controls (`drive`, `out`, `mix`, `bright`, `punch`, `warmth`, HPF coefficient; 8 ms one-poles), runs exciters, the resonator bank, leveler, warmth, mix and soft clip.

### Resonators
- Each mode record (`M_STR = 18` floats at `RB = 54000`) holds two complex one-pole resonators `z = r·e^(jω)·z + u` (twin A at `f·(1-det)`, twin B at `f·(1+det)`), one shared input gain and four output gains (L/R per twin) with their ramps. The rotation is energy-preserving and `r < 1`, so the bank is stable for any frequency or modulation; the output tap is `Im(z)`.
- **Shimmer:** `beat = shimmer·(0.3 + 2.7·DT[k])` Hz, `det = min(0.007, beat / 2f)`. Twin gains `tw_g = 0.5·(1 + 0.41·min(1, 3·shimmer))` keep loudness about constant between coherent (identical twins) and decorrelated pairs. Twin pans are `pan ± spread·0.45·min(1, 3·shimmer)`.
- **Twin mode:** with Shimmer and twin width at 0 the bank runs single resonators (twin gains summed into twin A), about a third cheaper. It switches to twins at once when Shimmer goes up (copying A's state into B, so it is seamless) but back to single only while the bank is idle, because detuned twins have drifted apart in phase.
- **Tension:** `mu = tension · min(1.4, ten_lvl / 0.5) · ln2·4/12` is added to every mode's log frequency. `ten_lvl` is the body output level from the energy sum (instant rise, ~0.3/tick fall), so a hard hit starts up to ~4 st sharp and glides down as it decays.
- **Input weighting:** `T_G[k] = position weight × comb × nrm`, with `nrm = min(1, ((1 - r)/(1 - r_80ms))^0.3)` so long decays don't swell without bound under sustained input.
- **Gain staging:** audio enters the body at `K_AUD = 0.05` (after the fixed 140 Hz first-order HPF and gentle punch), mallets at `K_MAL = 0.85`. `body_norm = 1/sqrt(Σ amp² + 0.02)`. Calibrated with the render harness so a 0.88-peak 12 ms click rings at roughly -6 dBFS and a velocity-127 Hard strike at about 0.55 peak.
- **Silence:** when the energy sum is below `1e-12` and no excitation arrived during the last tick, states are zeroed and the bank loop is skipped (`bank_idle`) until the feed is non-zero again. This also removes denormals.

### Exciters
- **Mallet (`a_fire_strike`):** raised-cosine force pulse; contact time by mallet and velocity: Hard `0.65 - 0.45v` ms, Soft `6.5 - 3.5v` ms, Metal `0.28 - 0.16v` ms, Wood `1.3 - 0.6v` ms. Area `K_MAL·1.6·v^1.15`, so soft hits are quieter and (via longer contact) darker. Contact noise is a one-pole-filtered exponential burst per mallet (Metal 1.2 ms bright, Wood 0.5 ms, Hard 0.25 ms, Soft none). Routing: body gets `mal + 0.5·noise`, dry path gets `0.5·mal + noise`.
- **MIDI:** `a_midi_in` queues note-ons (status `0x90`, velocity > 0) with their offsets and passes every message through. `a_fire_note` strikes at `slider11` with `velocity/127`; with Key Track on it sets `key_st = note - 60`, recomputes targets and snaps the smoothed log-frequencies (phase continuous, masked by the new strike).
- **Rub (`ui_scrape_amt`, `ui_scrape_y`, `gmem[25]`):** target smoothed with 40 ms. Friction noise is low-passed white noise (cutoff up with pressure and speed) through a DC blocker; stick-slip grains come from a phase accumulator at `(35 + 420·speed)` Hz with ±30% jitter, each grain a smoothed pulse weighted by pressure. The UI measures drag speed in design px/s with a 70 ms time-based smoother, so it never follows frame-rate hiccups.

### Output stage
- **Leveler:** peak detector on the body (2 ms attack, 250 ms release); above `LV_THR = 0.36` gain is `(LV_THR/env)^0.8`, interpolated per sample across each control tick. Transients mostly pass; sustained or tonal input is held down smoothly.
- **Warmth:** Padé tanh `b·(27 + b²)/(27 + 9b²)` at drive `1 + 3·warmth`, with level compensation `(1 + 0.5·warmth)/drive`.
- **Soft clip:** linear below 0.85, then `0.85 + 0.15·t/sqrt(1 + t²)` with `t = (|x| - 0.85)/0.15`, so the output never exceeds 1.0. NaN guard resets states.

### What was wrong in v1.1 (measured, for reference)
Rendering v1.1 offline showed every scenario pinned at the 0.97 limiter (RMS -5 to -7 dBFS from a -32 dBFS click input), identical levels for hits of velocity 1.0 and 0.3, broadband smear from the warmth stage being driven into its clamp, and coefficient/gain ramps restarting every host block. The fixes above are the 2.0 engine.

### All 14 Material Slots
Slots `0..11` and `13` are sorted ascending by ratio (`a_sort_mat`) and normalized (`a_norm_mat`: ratios divided by the strongest mode's ratio, clamped `[0.05, 80]`; max amp = `1`; decay mults `[0.01, 8]`).

| # | Material | Spectral recipe |
|---:|---|---|
| 0 | **Hollow Wood** | 8 free-free Euler-Bernoulli bar modes (`((2j+3)/3.0112)^2`) + 20 short hollow cavity modes (`0.62 * 1.17^j` ±2%) |
| 1 | **Steel Plate** | Lowest 28 eigenvalues of an 8×8 rectangular plate `m^2 + (1.13n)^2`, sustained metallic decays |
| 2 | **Crystal Glass** | 14 thin-shell bending modes `n(n^2-1)/sqrt(n^2+1)` (`n=2..15`) as beating doublets (`1.0025 + 0.0008p`) |
| 3 | **Sci-Fi Hull** | 14 geometric partial pairs `1.22^p*(1 + 0.06sin(1.7p))` with slow phasing beat doublets |
| 4 | **Stone Cavern** | Dense dull cluster `1 + 0.55k + 0.25sin(1.9k)` with short decays and 2.5× low-mode boom |
| 5 | **Shattered Glass** | Sparse bright high-frequency random shards `1 + 1.25k + 0.9*hash`, slow rolloff |
| 6 | **Ceramic Pot** | Smooth super-linear `1 + 0.68k^1.12` (+2% jitter), steep amplitude & decay rolloff |
| 7 | **Anvil** | Strong fundamental (`r=1, a=1, d=2.2`) + 27-mode dense metallic cluster above `2.1×` |
| 8 | **Tension Wire** | Stiff string dispersion `k*sqrt(1 + 0.0012k^2)`, `k^-0.75` amplitude rolloff |
| 9 | **Bronze Bell** | 14 classic bell partials (hum/prime/minor tierce/quint/nominal `1..12`, normalized to nominal `4.0`) + 14 geometric upper modes |
| 10 | **Plastic Hollow** | `1 + 0.75k^1.05` with steep rolloff (`1/(1+0.55k)`) and heavily damped decays |
| 11 | **Sci-Fi Armor** | 14 ring-modulated carrier/sideband pairs `(p+1)` and `(p+1) + 0.41*sqrt(p+1)` |
| 12 | **Captured Custom** | Defaults to a copy of Bronze Bell until FFT capture loads via `gmem`; sorted but **not** re-normalized so ratios stay anchored to `cap_f0` |
| 13 | **Inspired** | Procedural `a_inspire(seed)`: randomizes spacing, exponent, jitter, cosine formant, decay slope, and 45% doublet chance. Clicking **INSPIRE** assigns slot 13 to the corner nearest the morph puck and glides the puck 70% toward that corner. |

## Code structure & memory map

### Local memory map (highest address `56191`, default 8M limit)
| Symbol | Base | Size / Layout | Range | Owner / Purpose |
|---|---:|---|---:|---|
| `MAT` | `10000` | `14 × 96` (`+0..27` ratios, `+32..59` amps, `+64..91` decays) | `10000..11343` | Audio / `@serialize` — 14 material tables |
| `FIN_F` / `FIN_A` / `FIN_T` | `12000` / `12032` / `12064` | `1 × 28` each | `12000..12091` | Audio → `@gfx` — final mode Hz (pre-clamp), amp, T60 |
| `BASE_A` / `BASE_T` / `FIN_P` | `12096` / `12128` / `12160` | `1 × 28` each | `12096..12187` | Audio → `@gfx` — pre-sculpt amp/T60 & stereo pan |
| `SC_A` / `SC_D` | `12200` / `12232` | `1 × 28` each | `12200..12259` | `@gfx` → Audio / `@serialize` — Harp level (`0..4`) & decay (`0.05..8`) sculpt |
| `ENV` / `HJ` / `TMP` | `12900` / `12940` / `13000` | `28` / `28` / `64` | `12900..13063` | Audio — live mode envelopes, inharmonicity hashes, plate sort scratch |
| `GK` | `14000` | `0..47` knobs, `100..183` Chladni `(m,n,sg)`, `600..627` weights, `2000..2951` `34×28` field | `14000..16951` | `@gfx`-only tables & Chladni frame buffer |
| `PHI` | `20000` | `28 × 28 × 34` | `20000..46655` | `@gfx`-only precomputed square-plate Chladni basis functions |
| `RIP` / `GENV` | `52000` / `53000` | `24 × 8` / `28` | `52000..53027` | `@gfx`-only ripple ring buffer & smoothed mode envelopes |
| `RB` | `54000` | `28 × 18` mode records | `54000..54503` | Audio — twin states `zr1 zi1 zr2 zi2`, rotations `c1 s1 c2 s2`, input gain, output gains `l1 r1 l2 r2` and their per-sample ramps |
| `T_*` / `S_*` | `55000..55159` / `55200..55359` | `5 × 32` each | | Audio — per-mode targets and smoothed values: log Hz, log T60, gain, input gain, pan |
| `DT` / `MQ` | `55400` / `56000` | `28` / `64 × 3` | `55400..55427` / `56000..56191` | Audio — twin beat hashes; MIDI note queue (offset, note, velocity) |

Offscreen `@gfx` image buffers: `2` = Strike/Rub well, `3` = Morph pad well, `4` = Modal Harp well.

### Section walkthrough
- **`modal_forge_engine.jsfx-inc`:** material recipes (`a_gen_materials`, `a_inspire`, sort/normalize helpers), `a_engine_consts`, `a_reset_states`, `a_snap_all`, `a_fire_strike`, `a_compute_targets`, `a_control`, `a_block_scalars`, `a_midi_in`, `a_fire_note`, `a_process`, `a_poll_gmem`.
- **`@init`:** `ext_noinit = 1`, memory bases, `a_engine_consts()`, first-run material generation, `HJ`/`DT` hashes, state reset, `slider20` instance ID, `a_last_seq`, `first_block = 1`.
- **`@serialize`:** persists `ser_ver = 1`, `SC_A[0..27]`, `SC_D[0..27]`, `MAT[MAT_CAP*96 .. +191]` (both `Captured Custom` and `Inspired`), `cap_valid`, `cap_f0`, `cap_count`, and `inspire_seed`, with read-side validation/fallbacks. Unchanged in v2, so v1 projects load.
- **`@block`:** heartbeat, `a_poll_gmem()`, `a_midi_in()`, `gmem[20..25]` hooks, UI strike/inspire requests, `a_compute_targets()`, `a_block_scalars()`, first-block snap, telemetry export.
- **`@sample`:** `a_process()`.
- **`@gfx 960 600` (L658–1362):** uniform scale `g_sc = max(0.3, min(gfx_w/960, gfx_h/600))`, one-time `g_init_tables()` computing the `34×28` Chladni basis `PHI`, 5 panels:
  1. **Header (`0,0,960,56`):** LCD (`F0`, `T60`, dominant corner %, signal LED), 4-way Mallet selector, `INSPIRE` dice button, 10-segment stereo LED meter (`-40 dB` + `4.2 dB`/seg).
  2. **01 Strike / Rub Surface (`20,64,340,292`, buf 2):** live Chladni sand nodal field + antinodes, up to 24 expanding ripples (`1.6 s` life; strike = 3 vermilion rings, rub = 1 ochre ring every `50 ms`), Strike Position indicator bar.
  3. **02 Material Morph (`372,64,260,292`, buf 3):** 4 corner material chips (pop-up `gfx_showmenu` with `>Custom` submenu for slots 12–13), 30-strip bilinear gradient well, draggable puck with energy halo.
  4. **03 Body & 04 Exciter (`644,64,296,292`):** 14 rotary knobs on a 4-column grid (70 px pitch): Body (`PITCH`, `INHARM`, log `DECAY`, `TILT`, `STRIKE POS`, `SPREAD`, `SHIMMER`, `TENSION` = knob ids 0–5, 12, 13) and Exciter (`BRIGHT`, `DRIVE`, `PUNCH`, `WARMTH`, `BODY MIX`, `OUTPUT` = ids 6–11), plus the MIDI `KEY TRACK` switch (`slider23`, dot flashes on `midi_count` changes) in the last two Exciter cells.
  5. **05 Modal Harp (`20,368,920,220`, buf 4):** 28 bars showing static level (`sqrt(FIN_A)`), live mode energy (`sqrt(GENV/g_emax)`), log decay ticks + polyline (`0.02..20 s`), frequency labels (dimmed above `0.46*srate`), hover readout, and `FLAT` reset pill.

### UI drag capture IDs (`g_drag`) & gestures
- `0` idle; `2` Strike/Rub pad; `3` Morph puck; `5` Modal Harp paint (`g_harp_mode = 0` level, `1` decay; linearly interpolates across fast drags); `9` consumed one-shot click; `100..113` Knobs `0..13`.
- **Knobs:** vertical drag (`180 px` full sweep; **Shift+Drag** `900 px` fine), mouse wheel (`±0.02`/notch), **Double-click** resets to default.
- **Morph pad:** left-drag puck, **Double-click** centers `(0.5, 0.5)`.
- **Modal Harp:** **Left-drag** paints partial level `SC_A[k]` (`0..4`, skips modes with `BASE_A <= 0.0005`); **Right-drag** or **Shift+Drag** paints per-mode decay `SC_D[k]` (`0.05..8`); **Double-click** or **FLAT** resets all `SC_A = SC_D = 1`.

## `gmem` protocol (`options:gmem=tRoshanModalForge`)

| Slot(s) | Direction | Purpose |
|---|---|---|
| `100..127` | Lua → JSFX | Captured mode frequency ratios (`0.02..80`, relative to `cap_f0`) |
| `200..227` | Lua → JSFX | Captured mode amplitudes (`0..1`) |
| `300..327` | Lua → JSFX | Captured mode decay multipliers (`0.02..8`) |
| `1` / `2` / `3` / `6` | Lua → JSFX | Target Instance ID (`< 0.5` = any) / command (`1` = load `MAT_CAP`) / mode count (`1..28`) / fundamental `f0` (Hz) |
| `0` / `5` | Lua ↔ JSFX | Capture sequence counter (**incremented last** to commit) / JSFX ack (`gmem[5] = seq`) |
| `9` / `23` | Test → JSFX | Instance ID filter for telemetry publishing / test triggers (`< 0.5` = any) |
| `20` / `21` | Test → JSFX | Strike velocity (`> 0` fires strike, auto-clears) / strike position (`0..1`, updates `slider11`) |
| `24` / `25` | Test → JSFX | `> 0` triggers `INSPIRE` (auto-clears) / continuous scrape intensity (`0..1`) |
| `90..93` | Test → `@gfx` | UI mouse override (`90 >= 0.5` overrides `g_mx, g_my, g_cap` in `960×600` coords; not instance-filtered) |
| `8`, `10..18` | JSFX → Test | Telemetry: `slider20`, heartbeat `hb`, latched peak, body energy `esum` (sum of per-mode output amplitudes), `strike_count`, `nan_count + bad_out`, block peak, weighted spectral centroid (Hz), `bank_idle`, leveler gain |
| `30..38` | JSFX → Test | Telemetry: `cap_valid`, `cap_f0`, `cap_count`, `inspire_count`, `cap_seq_count`, Corner A..D material indices |
| `400..427`, `440..467`, `480..507`, `520..547` | JSFX → Test | Telemetry: `ENV[0..27]`, `FIN_F[0..27]`, `FIN_A[0..27]`, `FIN_T[0..27]` |

## Companion scripts & FFT analyzer internals

### `Functions/Modal Forge analyzer.lua`
- **Sample reading (`read_item_samples`):** reads up to `2.5 s` from the active take via `CreateTakeAudioAccessor` + `GetAudioAccessorSamples` in 4096-frame chunks, downmixing stereo to mono (`DestroyAudioAccessor` is always called even on error).
- **Framing & pure-Lua 8192-point Radix-2 FFT:** requires `>= 64` samples and `peak >= 1e-6`, peak-normalizes, finds onset at `|v| >= 0.12`, skips `3 ms` of initial click if `> 60 ms` remain, and chooses an early window (`win_len <= 8192`, Hann-windowed) plus a late window offset by `dt_samples` (up to `0.35 s`) when `rem >= 1024`.
- **Parabolic log-magnitude peak picker:** searches `35 Hz..min(18000, 0.45*sr)` above `-42 dB` (`0.008 * max_mag`), refining local maxima with a 3-bin log-parabola (`delta ∈ [-0.5, 0.5]`).
- **Two-window T60 decay estimation:** compares early (`amp1`) vs late (`amp2`) peak magnitude over `dt_sec`: `T60 = clamp(6.907755 * dt_sec / ln(amp1 / amp2), 0.05, 15.0)` (fast-decay fallback `dt_sec * 1.1` when `amp2 <= 1e-7`; sustained fallback `5.0 s` when `amp2 >= 0.985 * amp1`).
- **Mode selection & exact pitch quantization:** greedily picks up to 28 loudest peaks separated by at least `max(14 Hz, 0.022 * min(f1, f2))`, anchors `f0` to the lowest mode with `amp >= 0.20 * top_amp` (`30..1700 Hz`), quantizes `pitch_st` to `slider1`'s `0.01 st` step **before** recomputing `f0 = 220 * 2^(pitch_st/12)` and `ratio = freq / f0`, so Resonance Maker reproduces exact Hz without quantization drift.
- **Transfer (`apply_captured_to_fx`):** sets `Pitch = pitch_st`, `Inharmonicity = 50%`, `Decay = ref_t60` (amp-weighted mean T60), `Damping Tilt = 0%`, `Corner A = 12`, `Morph = (0, 0)`, writes `gmem[100..327]` and metadata slots, then increments `gmem[0]` last.

### Action scripts & scripting hooks
- **`Capture material from selected item.lua`:** captures the first selected audio item, targets the focused Resonance Maker FX (or selected track / item track / new `"Resonance Maker: <name>"` track), floats its window, wraps in one undo block, and respects `_G.MODAL_FORGE_SILENT = true` (returning/storing `_G.MODAL_FORGE_LAST_CAPTURE = { ok, err, profile }`).
- **`Create surface variations.lua`:** collects selected audio items sorted by position, inserts 4 colored tracks below the lowest source track (`Surface - Wood`, `Surface - Metal`, `Surface - Stone`, `Surface - Glass`), clones items via `GetItemStateChunk`/`SetItemStateChunk` (stripping `\nGUID %b{}`, `\nIGUID %b{}`, `\nPOOLEDEVTS %b{}` so REAPER assigns unique GUIDs), appends `" [Wood]"` etc. to take names, and loads each surface preset. Respects `_G.MODAL_FORGE_SILENT` and `_G.MODAL_FORGE_SURFACES`.

## Undo & serialization
- `@serialize` saves `ser_ver = 1`, `SC_A[0..27]`, `SC_D[0..27]`, both `MAT_CAP` and `MAT_INS` (`192` floats), `cap_valid`, `cap_f0`, `cap_count`, and `inspire_seed`.
- Knobs, corner menus, Morph pad, Mallet selector, Strike pad `slider11`, and `INSPIRE` corner/morph moves call `slider_automate`.
- Modal Harp painting (`SC_A`, `SC_D`) and `FLAT` write directly to JSFX memory without touching a slider — they persist across project save/load via `@serialize`, but do not currently create standalone REAPER undo entries.

## Sandbox test suite (`dev/test_modal.lua`)
Runs under `reaper-sandbox` (portable Linux REAPER 7 in Xvfb + Dummy Audio). Synthesizes `Dry_Impact.wav` (`2.0 s`, 12 ms transient burst) and `Metal_Bell.wav` (`1.8 s`, 6 decaying partials: `330, 660, 910, 1485, 2240, 3190 Hz`), and runs **12 checks + 3 screenshots**:
1. JSFX loads and compiles with `>= 20` params; `@block` heartbeat increments with instance-filtered telemetry (`gmem[9]`, `gmem[23]`).
2. **Screenshot 1 (`modal_default.png`)** captured.
3. Dry impact excites finite resonant tail on `Hollow Wood` (`pk > 0.02`, `energy > 0.0002` in v2 output-amplitude units, `nan == 0`).
4. `Crystal Glass` produces a distinct brighter modal spectrum (`centroid_glass > centroid_wood * 1.25`).
5. Built-in Strike Pad trigger (`gmem[20/21]`, `Metal` mallet) synthesizes finite audio on stopped transport (`strike_count` incremented, `pk > 0.05`, `energy > 0.02`, `nan == 0`) and captures **Screenshot 2 (`modal_active_strike.png`)**.
6. `Capture material from selected item.lua` analyzes `Metal_Bell.wav` (scheduled via `reaper.defer` so `GetAudioAccessorSamples` runs on the main Lua state), acknowledges via `gmem[34]`, sets `cap_valid == 1` and `Corner A == 12`, matches `>= 4/6` synthesized bell partials within `< 3%` Hz error (6/6 in practice), and captures **Screenshot 3 (`modal_captured_material.png`)**.
7. `Create surface variations.lua` creates 4 `"Surface - ..."` tracks (`Wood`, `Metal`, `Stone`, `Glass`), each containing Resonance Maker and a cloned item.

## Audio engine verification (`dev/audio/`)
Listening isn't possible in the cloud, so engine changes are checked by rendering real audio through the JSFX in headless REAPER and measuring it:
```bash
python3 "Effects/Modal Forge/dev/audio/make_inputs.py" /tmp/rm_in          # clicks, drums, tone, steps, scrape, silence
reaper-sandbox --script "Effects/Modal Forge/dev/audio/render_harness.lua" \
  --env "RM_SCEN=$PWD/Effects/Modal Forge/dev/audio/scenarios.lua" --env RM_IN=/tmp/rm_in --env RM_OUT=/tmp/rm_out
python3 "Effects/Modal Forge/dev/audio/analyze.py" /tmp/rm_out --sheet /tmp/rm_sheet.png [--compare /tmp/rm_before]
```
- `scenarios.lua` lists renders: input file, length, params by 0-based index, FX envelopes (`env = {{param, pts}}`, native units) and MIDI notes. Each renders to `<name>.wav` (32-bit float) via action 42230; `timings.json` records render time (a CPU proxy, x realtime).
- `analyze.py` prints peak, RMS, % of samples above 0.95, click count (second-difference spikes vs local level), dropouts (one-frame 18 dB level drops), level jitter, centroid and spectral peak count, and draws spectrogram + waveform sheets, side by side with `--compare`.
- Pass `--env "RM_FX=JS:tRoshan Scripts/Effects/Modal Forge/<file>.jsfx"` to render another copy (e.g. an old version dropped next to it) for A/B.
- The input files themselves score ~30 "clicks" (their own sharp transients), so compare against the input, not against zero.
- `engine-before-after.png` in `docs/media` was made from these renders.

## Docs GIFs
```bash
reaper-sandbox --script "Effects/Modal Forge/dev/gif_scenario.lua" \
  --env RM_GIF_MANIFEST=/tmp/rmgif/manifest.txt --shots-dir /tmp/rmgif/frames --timeout 900
python3 "Effects/Modal Forge/dev/make_gifs.py" /tmp/rmgif/manifest.txt /tmp/rmgif/frames /tmp/rmgif/out --width 680
```
Writes `demo-hero`, `demo-strike`, `demo-rub`, `demo-shimmer-tension`, `demo-morph-inspire`, `demo-midi` (copy `demo-hero.gif` to `hero-overview.gif`). Mouse goes through the `gmem[90..93]` hook; leave ~150 ms between mouse-up and the next press or the UI misses the click.

## EEL2 / JSFX & REAPER pitfalls learned
- **Case-insensitive names bite engines too:** v2's first draft named the resonator stride `RS`, which was silently overwritten by the slow-envelope release `rS`, and a global `NR` collided with a local `nr` in `a_process`, so the bank produced silence. Grep for case-only collisions when adding globals (the stride is now `M_STR`).
- **Imported `.jsfx-inc` needs a section:** a file with only functions fails with "has no @init or other code"; start the engine with `@init`.
- **`sleep` is a reserved-looking name:** avoid built-in-like names (`sleep`, `rand`, ...) as globals; the idle flag is `bank_idle`.
- **Global namespace & case-insensitivity across threads:** bare top-level loop counters like `k` or `e` in `@gfx` collide with `@block`/`@sample` loop variables. All audio helpers use `a_*`, all UI helpers use `g_*`, and top-level `@gfx` loops use `g_k`/`g_e`.
- **`reaper.GetAudioAccessorSamples` returns `nil` inside Lua coroutines:** REAPER's Lua binding pushes sample results onto the main `lua_State`. Normal user actions always run on the main thread; coroutine-based test harnesses must bounce calls to `Capture material from selected item.lua` through `reaper.defer(...)`.
- **`MAT_CAP` must skip `a_norm_mat`:** normalizing ratios by the strongest partial would shift a captured bell's fundamental up to its loudest overtone; `a_poll_gmem` calls `a_sort_mat` only, while `analyzer.lua` pre-quantizes `pitch_st` to `0.01 st` before computing ratios.
- **Denormals & EEL2 NaN checks:** damped complex poles decay into subnormals; v2 zeroes the states when the bank goes idle. EEL2 has no `isnan()`, so NaN detection uses `(x != x)`.
- **Sequence-last `gmem[0]` commit:** always write `gmem[100..327]` and `gmem[1, 2, 3, 6]` before incrementing `gmem[0]`, so `@block` never ingests a half-written capture.
- **Item chunk cloning GUIDs:** duplicating items via `GetItemStateChunk`/`SetItemStateChunk` must strip `\nGUID %b{}`, `\nIGUID %b{}`, and `\nPOOLEDEVTS %b{}` so REAPER mints fresh GUIDs.
- **Unconditional `slider20` assignment in `@init`:** line 314 sits outside `mf_inited != 1`, so any `@init` re-run (such as a sample-rate change) regenerates the Instance ID even with `ext_noinit = 1`.
- **`gmem[90..93]` UI test override is global:** unlike `gmem[9]` and `gmem[23]`, it is not filtered by Instance ID.
- **Minor dead code note:** `g_buf_begin` (lines 855–856) has two overwritten `g_ox`/`g_oy` assignments immediately before the active ones (harmless).

## Design principles (keep them)
- **Unconditionally stable by construction:** energy-preserving rotations with `r < 1`, idle zeroing and a soft clip mean aggressive morphs, high inharmonicity, and captured materials never explode.
- **Dynamics first:** no gain riding on normal material; calibrate levels with the render harness instead of adding limiting.
- **Everything glides:** any new parameter that changes mode frequencies, decays or gains goes through the control-rate targets, never straight into coefficients.
- **Renders are user-initiated:** nothing renders or writes files on its own; workflows invite live auditioning and re-rolling.
- **Tactile immediacy:** clicking or dragging the Strike/Rub surface lets sound designers play and audition materials directly without routing MIDI or external audio first.
- **Visual-acoustic honesty:** the Chladni nodal field and Modal Harp bars are driven by the real per-mode audio envelopes (`ENV[0..27]`), and modes above Nyquist are visibly dimmed.
- **True pitch preservation on FFT capture:** captured materials stay tuned to the analyzed source rather than re-normalizing to an arbitrary overtone.

## Open items / ideas
- Add a hidden `Edit count` slider bumped with `slider_automate` when painting the Modal Harp or clicking `FLAT` (as in LFO Maker's `commit()`), so `@serialize` sculpt edits participate in REAPER's Ctrl+Z undo stack.
- Move `slider20` auto-assignment inside `slider20 <= 0` so a sample-rate change doesn't rotate an instance's ID mid-session.
- Replace `gfx_showmenu` on the 4 corner material chips with an in-window dropdown so the Chladni sand field and Harp meters keep animating while browsing materials.
- Polyphony for Key Track (a second bank or voice stealing), and pitch bend / mod wheel to Tension.
- CPU: the twin bank costs ~2x v1 while ringing. Ideas: cull modes whose gain is tiny in the middle of the list, or run twins only for the loudest N modes.
- Port the UI to the shared Maker Kit (the engine boundary is ready).
