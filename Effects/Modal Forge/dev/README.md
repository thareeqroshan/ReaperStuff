# Resonance Maker – developer notes

How Resonance Maker works inside, how to change it and how to test it: the Exciter/Body architecture, the 28-mode unconditionally stable resonator bank, the 4-corner bilinear morph, 14 material recipes and 5 body shapes, the shared Maker Kit UI with undo and A/B, the FFT capture analyzer, the code and memory layout, the `gmem` protocol, the sandbox test suite, and the JSFX/REAPER pitfalls learned along the way. Read this before editing `modal_forge.jsfx`, `modal_forge_engine.jsfx-inc`, the Maker Kit copies or the companion ReaScripts.

## What it is
- **JS: Resonance Maker** (`Effects/Modal Forge/modal_forge.jsfx`): a 28-mode physical-modeling modal resonator and playable acoustic surface for game audio and foley sound design.
- **Exciter / Resonant Body split:** incoming stereo audio passes through Input Drive, a dual-envelope Transient Punch shaper, and a Brightness HPF. The dry exciter path mixes with a 28-mode resonant body; each mode is a pair of twin damped complex resonators (`z[n] = r·e^(jω)·z[n-1] + feed·g_in`) that can beat against each other (Shimmer). Parameters are smoothed at a fixed 32-sample control rate (engine v2, `modal_forge_engine.jsfx-inc`).
- **MIDI:** note-ons strike sample-accurately with velocity; Key Track (`slider23`) makes notes set the pitch (C4 = Pitch knob).
- **Built-in physical exciters:** click the **Strike / Rub Surface** to trigger a Hard, Soft, Metal, or Wood mallet impulse (X = strike position, Y = velocity) or drag across it for continuous stick-slip friction excitation — playable even on an empty track or stopped transport.
- **4-Corner Material Morph, Shape & Size, sculptable Partials:** bilinearly morphs any 4 of 14 material slots (12 physical recipes + `Captured Custom` + procedural `Inspired` via the `Inspire` button). **Shape** (`slider24`) swaps the partial ratios for one of 5 body tables, **Size** (`slider25`) scales pitch, decay and tilt together. Left-dragging the 28 Partials bars sculpts partial levels (`SC_A`); right-dragging or Shift-dragging sculpts per-mode decays (`SC_D`).
- **Two companion ReaScripts** bundled via `//provides:`:
  - **Capture material from selected item**: reads the selected timeline audio item via `CreateTakeAudioAccessor`, runs a pure-Lua 8192-point Radix-2 FFT + parabolic peak picker + two-window T60 decay estimator, and transfers up to 28 partials into slot 12 (`Captured Custom`) over `gmem`.
  - **Create surface variations**: duplicates selected dry impact/footstep item(s) onto 4 color-coded tracks (`Surface - Wood`, `Surface - Metal`, `Surface - Stone`, `Surface - Glass`), each pre-dialed with a dedicated Resonance Maker preset.

## Files
This repository is the only source: edit the files here, test them in the headless REAPER sandbox, and release through ReaPack.

| File | Role |
|---|---|
| `Effects/Modal Forge/modal_forge.jsfx` | Main JSFX and the ReaPack package: header (`//version:`, `//changelog:`, `//provides:`), sliders, section glue (`@init`, `@serialize`, `@block`, `@sample`) and the `@gfx` UI. `ext_noinit = 1` keeps material tables, sculpt arrays, and captured materials alive across transport start/stop. |
| `Effects/Modal Forge/modal_forge_engine.jsfx-inc` | The audio engine (`a_*` only): material recipes, shape tables (`a_gen_shapes`), Inspire, mode targets, control-rate smoothing, twin resonators, exciters, MIDI, leveler/warmth/soft clip, gmem capture import. Listed in `//provides:`. Needs its own `@init` line or REAPER refuses the import. |
| `Effects/Modal Forge/maker_kit.jsfx-inc`, `maker_undo.jsfx-inc` | Byte-identical copies of the shared [Maker Kit](../../Maker%20Kit/README.md) (theme, widgets, typed values, menus, hint line; generic undo/redo + A/B). **Never edit these copies**: edit `Effects/Maker Kit/`, then run `bash .agents/sync-maker-kit.sh`. `reaper-check` fails if a copy drifts. Both are in `//provides:`. |
| `Effects/Modal Forge/tRoshan_Resonance Maker - Capture material from selected item.lua` | `[script main]`, `-- @noindex` (68 lines). Analyzes the first selected audio item and loads its extracted modes into the focused/selected/new Resonance Maker instance. |
| `Effects/Modal Forge/tRoshan_Resonance Maker - Create surface variations.lua` | `[script main]`, `-- @noindex` (111 lines). Clones selected audio item(s) onto 4 surface-variant tracks (`Wood`, `Metal`, `Stone`, `Glass`) with pre-configured Resonance Maker instances. |
| `Effects/Modal Forge/Functions/Modal Forge analyzer.lua` | `[script nomain]`, `-- @noindex` (611 lines). Pure-Lua Radix-2 FFT, Hann windowing, parabolic log-magnitude peak picker, two-window T60 estimator, `CreateTakeAudioAccessor` reader, `gmem` sender, FX lookup/insertion, and the 4 surface presets. |
| `Effects/Modal Forge/dev/` | Ignored by `.reapack-index.conf` (never installed by ReaPack). Contains these notes, `.gitignore` (ignores `shots/` and `*.wav`), `test_modal.lua` (integration suite), `ui_test.lua` (UI regression), `gif_scenario.lua` + `make_gifs.py` (docs GIFs), and `audio/` (offline render + analysis harness: `make_inputs.py`, `render_harness.lua`, `scenarios.lua`, `analyze.py`). |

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
   Then run the UI regression, which clicks through the real `@gfx` with the mouse hook and checks what each gesture changed (19 checks + 8 shots, review only `sheet.png`):
   ```bash
   reaper-sandbox --script "Effects/Modal Forge/dev/ui_test.lua" --shots-dir /tmp/rmui --sheet sheet
   ```
4. To try a change in a desktop REAPER install, copy `modal_forge.jsfx` over `Effects/tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx` in your resource folder, then recompile: open the FX window, click **Edit…**, and press `Ctrl+S` in the JSFX IDE (compile errors show there), or toggle the FX offline and back online. Quick sanity checks in REAPER:
   - **25 parameters** exposed (+ REAPER's Bypass, Wet, Delta).
   - Click the **Strike** surface: ripples expand, the Chladni sand pattern illuminates, the Partials energy bars rise and decay, and the header meter moves.
   - If clicking produces no sound and the meter stays dark, either the JSFX failed to compile or REAPER's audio device is closed while inactive (`audiocloseinactive`).
5. Release: bump `//version:` and update `//changelog:` in `modal_forge.jsfx`, run `reaper-check` (it also checks the Maker Kit copies), commit, push, and open a PR to `master`. Never hand-edit `index.xml` — the `deploy` GitHub Action regenerates it on merge.

## Parameter layout
All 29 sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **32 total params** (29 sliders + Bypass, Wet, Delta). New sliders are always appended (21–23 in 2.0, 24–25 in 2.1, 26–29 in 2.2) so older projects and automation keep their indices.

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
| 23 | `slider24` | `0` | `0..5` | `0.01` | Shape: `0` Material, `1` Bar, `2` Plate, `3` Shell, `4` Drum, `5` Tube (fractions blend) |
| 24 | `slider25` | `0` | `-100..100` | `0.1` | Size (%) |
| 25 | `slider26` | `0` | `0..100` | `0.1` | String (%) — crossfade from the modal bank to the waveguide string. The UI's Shape strip treats `slider24 + slider26/100` as one 0..6 axis |
| 26 | `slider27` | `50` | `0..100` | `0.1` | Bow Pressure (%) |
| 27 | `slider28` | `0` | `0..100` | `0.1` | Rattle (%) |
| 28 | `slider29` | `0` | `0..1` | `1` | Play Mode: `0:Strike`, `1:Bow` (what MIDI notes and input audio do) |

## DSP & physical modeling internals (engine v2)

All DSP lives in `modal_forge_engine.jsfx-inc`; every function there is `a_*` (audio thread). The UI only touches sliders, `ui_*` request variables, `SC_A`/`SC_D`, and reads `FIN_*`/`BASE_*`/`ENV`/`meter_*`/`strike_*`/`midi_count`. That boundary is what lets the planned Maker Kit UI replace `@gfx` without touching the sound.

### Signal flow
```
input -> drive -> transient punch -> brightness HPF --+--> dry exciter path (punch at full strength) ----------+
mallet pulse + contact noise + rosin grain ----------+--> body feed fx (140 Hz HPF, punch at 1/4)            |
fx + bow force (from last sample's modal velocity) -> 28 modes x 2 twins --+                                    |
fx -> leaky integral -> waveguide string (+ its own bow) ------------------+-> String crossfade -> rattle      |
                                                         -> leveler -> warmth -> body mix -----------------------+-> output gain -> soft clip
```

### Three rates
1. **Block rate (`a_compute_targets`, `a_block_scalars`, `a_midi_in`):** reads sliders, does the 4-corner bilinear morph (log ratios, linear amps, log decays), shape and size, pitch and inharmonicity warp, decay/tilt, partial sculpt, strike-position input weights and pans, and writes per-mode *targets* `T_LF` (log Hz), `T_LT` (log T60), `T_A` (output gain incl. `body_norm`), `T_G` (input gain), `T_P` (pan). Also publishes `FIN_*`/`BASE_*` for the UI and queues MIDI note-ons with their sample offsets.
2. **Control rate (`a_control`, every `CR = 32` samples, ~0.7 ms):** one-pole smooths every target (`cs_f`: 22 ms for frequency/decay, `cs_a`: 12 ms for gains/pans), applies Tension, splits each mode into its twin pair, and writes resonator coefficients. Output gains get a per-sample linear ramp across the next 32 samples only while they move (`g_ramp`), otherwise they snap and the ramp loop is skipped. It also measures per-mode energy (`ENV`), detects silence (`bank_idle`), sets the active-mode count `n_act`, and computes the leveler gain. Because smoothing happens here and not per host block, the sound is identical at 64 or 4096 sample buffers.
3. **Sample rate (`a_process`):** fires queued MIDI strikes at their exact offset, smooths the scalar controls (`drive`, `out`, `mix`, `bright`, `punch`, `warmth`, HPF coefficient; 8 ms one-poles), runs exciters, the resonator bank, leveler, warmth, mix and soft clip.

### Shapes & Size (`a_gen_shapes`, `a_compute_targets`)
`SHP` holds 5 tables of 32 ratios, built once in `@init`: **Bar** (free-free beam, `((2k+3)/3.0112)²`, k = 0 is 1), **Plate** (`m² + (1.13n)²`, sorted), **Shell** (glass-like doublets), **Drum** (circular membrane Bessel zeros / 2.4048) and **Tube** (`k + 1`). In `a_compute_targets`, `slider24 = 0` keeps the morphed material ratios; `0..1` blends them toward Bar in log-ratio space, and `n..n+1` blends shape `n` to `n+1`, so dragging the strip never jumps. Amplitudes and decays always come from the material. `slider25` (Size, `-100..100%`) sets `f0 *= 2^(-2·s)`, `decay *= 2^(1.3·s)` and `tilt += 0.3·s` with `s = size/100`. Everything lands in the per-mode targets, so the control-rate smoother glides it.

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
- **Rosin grain (`ui_scrape_amt`, `ui_scrape_y`, `gmem[25]`):** the old rub texture, now at 35% under the bow (`1 − 0.65·bow_c`). Target smoothed with 40 ms. Friction noise is low-passed white noise (cutoff up with pressure and speed) through a DC blocker; stick-slip grains come from a phase accumulator at `(35 + 420·speed)` Hz with ±30% jitter, each grain a smoothed pulse weighted by pressure. The UI measures drag speed in design px/s with a 70 ms time-based smoother, so it never follows frame-rate hiccups.

### Bow, String and Rattle (2.2)
- **Bow speed** `vb_t = max(pad drag speed, Bow mode ? max(held-note speed, input level × 3.5) : 0)`, smoothed over 15 ms. Held-note speed is `0.25 + 0.75·vel/127`; `a_midi_in` now queues note-offs too (velocity 0), and `midi_held` counts held notes. In Bow mode the input's strike feed drops to 15% and its envelope (4 ms attack, 80 ms release) bows instead.
- **Contact** `bow_c` rises with the bow (15 ms) and falls linearly to 0 in 12 ms when the bow speed target is 0; the friction force is scaled by `bow_c²`. Without this the sticking friction acts as a huge damper while the bow slows down, killing the ring on release.
- **Modal bow:** the driving-point velocity is `vm = Σ gin·Re(z)` over both twins, accumulated inside the resonator loop and used on the next sample (`vmod`), so no extra pass. `vrel = vb·BOW_VM − vmod`; STK bow table `t = min(1, (|vrel·(5 − 4p)·BOW_TS| + 0.75)^−4)`; force `vrel·t·bow_kf·bow_c²` is added to the feed. `bow_kf = 0.25/Σgin²` with twins (0.5 single) is computed per control tick so one sample of force moves the velocity by about half the slip, whatever the material. The pad's height scales pressure `p` by `0.35 + 1.65·(1 − y)`.
- **String:** STK-style two-delay bowed string at `WG_NB = 66000` and `WG_BB = 82400` (16384 floats each, ring masks, linear-interpolated reads). Total delay `srate/f − 1.5` (clamped 4..16000), split at `β = 0.04 + 0.42·strike pos` (neck `(1 − β)`, bridge `β`). Bridge reflection `−lp(br)·g` with one-pole `a = 0.6 − 0.45·tilt` and `g = 10^(−3/(T60·f))`; nut reflection `−nut`. `f` follows the body pitch (with Size, Key Track and Tension) through a 22 ms log-frequency smoother. Force input is turned into velocity by a leaky integral (`2πf/srate` gain, 25 Hz leak) so hits sound like a hammer, not a click; `K_STR = 26` level-matches it to the modal bank. The string bow uses the same table with `BOW_VS = 0.05` and no extra gain (the delay junction is the velocity). Output = bridge velocity × `K_SO`; R mixes in the inverted nut wave by Spread. At `str_s ≥ 0.999` the modal feed is cut, so the bank sleeps.
- **Rattle:** on body output `d = (L + R)/2`, a jittered gap `(0.3·(1 − rattle) + 0.012)·(0.85..1.15)`; each new crossing (with hysteresis) adds `min(1, 3|d|)·(0.55..1)` to an envelope that decays in 1.6 ms. The buzz is high-passed noise × envelope (independent L/R), plus a light peak slap (`0.25·rattle` of the excess over the gap is removed). It runs before the leveler, so it can't run away.
- **Calibration** (render harness, `wet` = Body Mix 100%): string pluck and mallet within 1 dB of the modal bank (-28 dB RMS from `hits.wav`), modal and string bow about -28 to -30 dB RMS.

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
| 13 | **Inspired** | Procedural `a_inspire(seed)`: randomizes spacing, exponent, jitter, cosine formant, decay slope, and 45% doublet chance. Clicking **Inspire** assigns slot 13 to the corner nearest the morph puck and glides the puck 70% toward that corner. |

## Code structure & memory map

### Local memory map (highest address `98783`, default 8M limit)
| Symbol | Base | Size / Layout | Range | Owner / Purpose |
|---|---:|---|---:|---|
| `MAT` | `10000` | `14 × 96` (`+0..27` ratios, `+32..59` amps, `+64..91` decays) | `10000..11343` | Audio / `@serialize` — 14 material tables |
| `FIN_F` / `FIN_A` / `FIN_T` | `12000` / `12032` / `12064` | `1 × 28` each | `12000..12091` | Audio → `@gfx` — final mode Hz (pre-clamp), amp, T60 |
| `BASE_A` / `BASE_T` / `FIN_P` | `12096` / `12128` / `12160` | `1 × 28` each | `12096..12187` | Audio → `@gfx` — pre-sculpt amp/T60 & stereo pan |
| `SC_A` / `SC_D` | `12200` / `12232` | `1 × 28` each | `12200..12259` | `@gfx` → Audio / `@serialize` — Partials level (`0..4`) & decay (`0.05..8`) sculpt |
| `ENV` / `HJ` / `TMP` | `12900` / `12940` / `13000` | `28` / `28` / `64` | `12900..13063` | Audio — live mode envelopes, inharmonicity hashes, plate sort scratch |
| `GK` | `14000` | `0..47` knobs, `100..183` Chladni `(m,n,sg)`, `600..627` weights, `2000..2951` `34×28` field | `14000..16951` | `@gfx`-only tables & Chladni frame buffer |
| `PHI` | `20000` | `28 × 28 × 34` | `20000..46655` | `@gfx`-only precomputed square-plate Chladni basis functions |
| `RIP` / `GENV` | `52000` / `53000` | `24 × 8` / `28` | `52000..53027` | `@gfx`-only ripple ring buffer & smoothed mode envelopes |
| `RB` | `54000` | `28 × 18` mode records | `54000..54503` | Audio — twin states `zr1 zi1 zr2 zi2`, rotations `c1 s1 c2 s2`, input gain, output gains `l1 r1 l2 r2` and their per-sample ramps |
| `T_*` / `S_*` | `55000..55159` / `55200..55359` | `5 × 32` each | | Audio — per-mode targets and smoothed values: log Hz, log T60, gain, input gain, pan |
| `DT` / `MQ` | `55400` / `56000` | `28` / `64 × 3` | `55400..55427` / `56000..56191` | Audio — twin beat hashes; MIDI note queue (offset, note, velocity) |
| `SHP` / `UN_SEED` | `57000` / `57300` | `5 × 32` / `1` | `57000..57159` / `57300` | Audio — shape ratio tables · `@gfx` — Inspire seed mirrored so undo can restore it |
| `SHX` | `57400` | `8` edges + `7` name widths | `57400..57414` | `@gfx`-only — Shape strip cell layout |
| `MKU_*` | `60000` | config `128` + `(2·32 + 4) × 85` floats (28 sliders + `SC_A` + `SC_D` + seed) | `60000..~65900` | `@gfx`-only — Maker Kit undo ring, redo ring, pending, current, A/B snapshots |

| `WG_NB` / `WG_BB` | `66000` / `82400` | `16384` each | `66000..98783` | Audio — waveguide string delay lines (neck side, bridge side) |

Offscreen `@gfx` image buffer `2` = Strike well (window-sized, blitted into the well so ripples stay clipped; the buffer is filled with `K_SURF` and a rounded `u_inset` well is drawn into it, so the blitted rectangle's corners match the panel). The Morph pad and Partials draw straight to the window.

### Section walkthrough
- **`modal_forge_engine.jsfx-inc`:** material recipes (`a_gen_materials`, `a_inspire`, sort/normalize helpers), `a_engine_consts`, `a_reset_states`, `a_snap_all`, `a_fire_strike`, `a_compute_targets`, `a_control`, `a_block_scalars`, `a_midi_in`, `a_fire_note`, `a_process`, `a_poll_gmem`.
- **`@init`:** `ext_noinit = 1`, memory bases, `a_engine_consts()`, `a_gen_shapes()`, `K_ACC` accent, Maker Kit undo registration (`mk_un_init(60000, 32)`, sliders 1–25 except the instance id 20, `SC_A`, `SC_D`, `UN_SEED`), first-run material generation, `HJ`/`DT` hashes, state reset, `slider20` instance ID, `a_last_seq`, `first_block = 1`.
- **`@serialize`:** persists `ser_ver = 1`, `SC_A[0..27]`, `SC_D[0..27]`, `MAT[MAT_CAP*96 .. +191]` (both `Captured Custom` and `Inspired`), `cap_valid`, `cap_f0`, `cap_count`, and `inspire_seed`, with read-side validation/fallbacks. Unchanged in v2, so v1 projects load.
- **`@block`:** heartbeat, `a_poll_gmem()`, `a_midi_in()`, `gmem[20..25]` hooks, UI strike/inspire requests, undo seed restores (`ui_seed_req` → `a_inspire(ui_seed_val)`), `a_compute_targets()`, `a_block_scalars()`, first-block snap, telemetry export.
- **`@sample`:** `a_process()`.
- **`@gfx 980 620`:** drawn with the shared Maker Kit at logical 980×620 (`UIS = gfx_ext_retina` scales everything for HiDPI). One-time `rm_init_tables()` builds the `34×28` Chladni basis `PHI`. Per frame: `u_input_frame()`, typed-value keys, undo gesture start, Ctrl+Z / Ctrl+Shift+Z / Ctrl+Y, Space strike, envelope smoothing, then the panels (all helpers are `rm_*`):
  1. **`rm_header` (`12,10,956,40`):** name, **Mallet** segmented control (`slider18`), **Key Track** toggle (`slider23`; dot flashes on `midi_count`), then from the right **Undo** / **Redo**, **A** / **B** (right-click copies), **Inspire**, stereo meter.
  2. **`rm_pad` (Strike, `12,58,356,302`, well `20,88,340,264`):** Chladni sand nodal field from `ENV`, up to 24 ripples (`1.6 s`; strike rings spawn from `strike_count`, so MIDI, Space and automation draw them too), Strike Position guide.
  3. **`rm_morph` (Material, `376,58,264,302`):** 4 corner chips that open in-window menus (`dd_open = 10..13`, drawn last, the sand keeps animating), bilinear gradient well, puck with energy halo, dominant-material line.
  4. **`rm_body` (Body, `648,58,320,302`):** Shape strip (`rm_shape_strip`, `656,106,304×26`, 7 cells sized to their names (`rm_shape_cells`: text width + 14, scaled to fill; edges in `SHX[0..7]`, so `Material` is widest); click picks a cell, a drag maps x linearly between cell centres (`rm_shape_from_x`), double-click = Material. Drawn as a kit pill segment track with a lit `u_blk(K_ACC)` pill that slides with `slider24 + slider26/100` (darkened while straddling two cells so both labels read in light text)), Size `u_hslider` id `114` (`656,156,304×22`), 8 knobs (radius 17) on rows `cy = 234 / 314` at `cx = 690 + 79i`: Pitch, Decay, Inharm, Tilt, Shimmer, Tension, Strike Pos, Spread.
  5. **`rm_harp` (Partials, `12,368,628,222`):** 28 bars of static level, live energy, decay ticks + polyline, frequency labels (dimmed above `0.46·srate`), hover readout, **Flat** (active only when sculpted).
  6. **`rm_exciter` (Exciter, `648,368,320,222`, amber accent):** Bright, Punch, Warmth, Drive, Body Mix, Output.
  7. **Hint line (`u_hintbar`, y `596`):** `#hint_str` from the hovered control (every widget sets one), undo/redo messages, and on the right the body pitch and ring time.

### UI drag IDs (`rm_drag`) & gestures
- `0` idle; `2` Strike pad; `3` Morph puck; `5` Partials paint (`rm_harp_mode = 0` level, `1` decay; interpolates across fast drags); `6` Shape strip drag; `9` consumed one-shot click. Kit widgets (`u_pp_knob`, `u_hslider`) track their own drag in `ui_drag_id` (knobs `100 + slider-ish id`, Size `114`).
- **Knobs / Size:** vertical (knobs) or horizontal (Size) drag, **Shift** fine, wheel, **double-click** default, **Alt-click** typed value (`te_*`; `rm_te_apply` converts `ms`).
- **Morph pad:** left-drag puck, **double-click** centres `(0.5, 0.5)`.
- **Partials:** **Left-drag** paints `SC_A[k]` (`0..4`, skips modes with `BASE_A <= 0.0005`); **Right-drag** or **Shift+drag** paints `SC_D[k]` (`0.05..8`); **double-click** or **Flat** resets.

### Undo & A/B (Maker Kit `maker_undo.jsfx-inc`)
The kit snapshots every registered slider and memory range. `mk_un_frame_begin(start)` saves a pending snapshot when a gesture starts (click or right-click outside the strike surface, wheel, or key); `mk_un_frame_end(busy)` pushes it once the gesture ends **and** the state differs, so new widgets are covered with no per-widget code. `busy` stays true while a button is held, a typed field is open, 0.45 s after the last wheel notch, and while an Inspire roll is in flight. Strikes and rubs never start a gesture. Restores write sliders with `slider_automate`, set `mk_un_restored`, and the host then re-rolls Inspire from `UN_SEED` if the seed changed. A/B uses the same snapshots. History is not serialized.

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
| `24` / `25` | Test → JSFX | `> 0` triggers Inspire (auto-clears) / continuous scrape intensity (`0..1`) |
| `90..93` | Test → `@gfx` | UI mouse override (`90 >= 0.5` overrides `mx, my, m_cap` in logical `980×620` px, screenshot y − 29; not instance-filtered) |
| `40..45` | `@gfx` → Test | UI telemetry (when the instance filter matches): undo steps `mku_n`, redo steps `mku_rd`, A/B slot `mk_ab`, open menu `dd_open`, last and worst frame time (s) |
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
- Every slider write from the UI calls `slider_automate`, so REAPER's own undo and automation see knob, menu, pad, Shape, Size and Inspire moves.
- Partials painting (`SC_A`, `SC_D`) and **Flat** write memory directly: they persist via `@serialize` and are covered by the plugin's own Undo/Redo and A/B (above), not by REAPER's project undo.
- `@serialize` is unchanged from v1/v2 (`ser_ver = 1`), so older projects load; new sliders 24/25 default to `0`, which is the 2.0 sound.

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
Writes `demo-hero`, `demo-strike`, `demo-bow`, `demo-shimmer-tension`, `demo-morph-inspire`, `demo-midi`, `demo-shape-size`, `demo-string`, `demo-rattle` (copy `demo-hero.gif` to `hero-overview.gif`). Mouse goes through the `gmem[90..93]` hook; leave ~150 ms between mouse-up and the next press or the UI misses the click.

## EEL2 / JSFX & REAPER pitfalls learned
- **Case-insensitive names bite engines too:** v2's first draft named the resonator stride `RS`, which was silently overwritten by the slow-envelope release `rS`, and a global `NR` collided with a local `nr` in `a_process`, so the bank produced silence. Grep for case-only collisions when adding globals (the stride is now `M_STR`).
- **Imported `.jsfx-inc` needs a section:** a file with only functions fails with "has no @init or other code"; start the engine with `@init`.
- **`sleep` is a reserved-looking name:** avoid built-in-like names (`sleep`, `rand`, ...) as globals; the idle flag is `bank_idle`.
- **Global namespace & case-insensitivity across threads:** bare top-level loop counters like `k` or `e` in `@gfx` collide with `@block`/`@sample` loop variables. All audio helpers use `a_*`, all UI helpers use `g_*`, and top-level `@gfx` loops use `g_k`/`g_e`.
- **`reaper.GetAudioAccessorSamples` returns `nil` inside Lua coroutines:** REAPER's Lua binding pushes sample results onto the main `lua_State`. Normal user actions always run on the main thread; coroutine-based test harnesses must bounce calls to `Capture material from selected item.lua` through `reaper.defer(...)`.
- **`MAT_CAP` must skip `a_norm_mat`:** normalizing ratios by the strongest partial would shift a captured bell's fundamental up to its loudest overtone; `a_poll_gmem` calls `a_sort_mat` only, while `analyzer.lua` pre-quantizes `pitch_st` to `0.01 st` before computing ratios.
- **Denormals & EEL2 NaN checks:** damped complex poles decay into subnormals; v2 zeroes the states when the bank goes idle. EEL2 has no `isnan()`, so NaN detection uses `(x != x)`.
- **Sequence-last `gmem[0]` commit:** always write `gmem[100..327]` and `gmem[1, 2, 3, 6]` before incrementing `gmem[0]`, so `@block` never ingests a half-written capture.
- **Case-insensitive names, again (2.1):** a local `shp` in `a_compute_targets` shadowed the global table base `SHP`, giving near-zero frequencies; the kit's undo flag `mku_pend` was the same name as the address `MKU_PEND`, so undo restored garbage. Locals are now `shp_v` etc. and the flag is `mku_open`.
- **Clicks close an open typed field first:** a test that clicks a button while a typed value is open only commits the field; click empty space first.
- **Item chunk cloning GUIDs:** duplicating items via `GetItemStateChunk`/`SetItemStateChunk` must strip `\nGUID %b{}`, `\nIGUID %b{}`, and `\nPOOLEDEVTS %b{}` so REAPER mints fresh GUIDs.
- **Unconditional `slider20` assignment in `@init`:** line 314 sits outside `mf_inited != 1`, so any `@init` re-run (such as a sample-rate change) regenerates the Instance ID even with `ext_noinit = 1`.
- **`gmem[90..93]` UI test override is global:** unlike `gmem[9]` and `gmem[23]`, it is not filtered by Instance ID.

## Design principles (keep them)
- **Unconditionally stable by construction:** energy-preserving rotations with `r < 1`, idle zeroing and a soft clip mean aggressive morphs, high inharmonicity, and captured materials never explode. The bow is the only feedback path, and its force is bounded by the bow table and gated by contact, so it sustains but cannot grow without limit.
- **Dynamics first:** no gain riding on normal material; calibrate levels with the render harness instead of adding limiting.
- **Everything glides:** any new parameter that changes mode frequencies, decays or gains goes through the control-rate targets, never straight into coefficients.
- **Renders are user-initiated:** nothing renders or writes files on its own; workflows invite live auditioning and re-rolling.
- **Snappy and safe to explore:** respond on mouse-down, no UI easing, frames under a few ms; every edit is undoable and auditions never fill the undo list.
- **Tactile immediacy:** clicking or dragging the Strike surface lets sound designers play and audition materials directly without routing MIDI or external audio first.
- **Visual-acoustic honesty:** the Chladni nodal field and Partials bars are driven by the real per-mode audio envelopes (`ENV[0..27]`), and modes above Nyquist are visibly dimmed.
- **True pitch preservation on FFT capture:** captured materials stay tuned to the analyzed source rather than re-normalizing to an arbitrary overtone.

## Open items / ideas
- HiDPI (`gfx_ext_retina = 2`) is untested: the sandbox can't fake a retina display. Check on a real Mac/Windows HiDPI screen.
- Move `slider20` auto-assignment inside `slider20 <= 0` so a sample-rate change doesn't rotate an instance's ID mid-session.
- Polyphony for Key Track (a second bank or voice stealing), and pitch bend / mod wheel to Tension.
- CPU: the twin bank costs ~2x v1 while ringing. Ideas: cull modes whose gain is tiny in the middle of the list, or run twins only for the loudest N modes.
- Next sound work: FDN cavity, grain/scatter breaking exciter, coupled bodies. Bow, String and Rattle shipped in 2.2.
- String: the Chladni field and Partials still show the modal body while String is on (the Partials title says so). A string view (standing wave) would be more honest.
- Bow mode is monophonic like Key Track; the string has one bow/pluck point.
