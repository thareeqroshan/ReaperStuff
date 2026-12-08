# Resonance Maker – developer notes

How Resonance Maker works inside, how to change it and how to test it: the Exciter/Body architecture, the 28-mode unconditionally stable resonator bank, the 4-corner bilinear morph and 14 material recipes, the FFT capture analyzer, the code and memory layout, the `gmem` protocol, the sandbox test suite, and the JSFX/REAPER pitfalls learned along the way. Read this before editing `modal_forge.jsfx` or its companion ReaScripts.

## What it is
- **JS: Resonance Maker** (`Effects/Modal Forge/modal_forge.jsfx`): a 28-mode physical-modeling modal resonator and playable acoustic surface for game audio and foley sound design.
- **Exciter / Resonant Body split:** incoming stereo audio passes through Input Drive, a dual-envelope Transient Punch shaper, and a Brightness HPF. The dry exciter path mixes with a 28-mode resonant body made of damped complex oscillators (`z[n] = r·e^(jω)·z[n-1] + feed·g_in`) whose Cartesian pole coefficients ramp convexly inside the unit circle so the bank stays unconditionally stable for every frequency below Nyquist.
- **Built-in physical exciters:** click the **Strike / Rub Surface** to trigger a Hard, Soft, Metal, or Wood mallet impulse (X = strike position, Y = velocity) or drag across it for continuous stick-slip friction excitation — playable even on an empty track or stopped transport.
- **4-Corner Material Morph + Sculptable Modal Harp:** bilinearly morphs any 4 of 14 material slots (12 physical recipes + `Captured Custom` + procedural `Inspired` via the `INSPIRE` dice button). Left-dragging the 28-bar Modal Harp sculpts partial levels (`SC_A`); right-dragging or Shift-dragging sculpts per-mode decays (`SC_D`).
- **Two companion ReaScripts** bundled via `//provides:`:
  - **Capture material from selected item**: reads the selected timeline audio item via `CreateTakeAudioAccessor`, runs a pure-Lua 8192-point Radix-2 FFT + parabolic peak picker + two-window T60 decay estimator, and transfers up to 28 partials into slot 12 (`Captured Custom`) over `gmem`.
  - **Create surface variations**: duplicates selected dry impact/footstep item(s) onto 4 color-coded tracks (`Surface - Wood`, `Surface - Metal`, `Surface - Stone`, `Surface - Glass`), each pre-dialed with a dedicated Resonance Maker preset.

## Files
This repository is the only source: edit the files here, test them in the headless REAPER sandbox, and release through ReaPack.

| File | Role |
|---|---|
| `Effects/Modal Forge/modal_forge.jsfx` | Main JSFX (~1,362 lines) and the ReaPack package: header carries `//version:`, `//changelog:`, and `//provides:`. `ext_noinit = 1` keeps material tables, sculpt arrays, and captured materials alive across transport start/stop. |
| `Effects/Modal Forge/tRoshan_Resonance Maker - Capture material from selected item.lua` | `[script main]`, `-- @noindex` (68 lines). Analyzes the first selected audio item and loads its extracted modes into the focused/selected/new Resonance Maker instance. |
| `Effects/Modal Forge/tRoshan_Resonance Maker - Create surface variations.lua` | `[script main]`, `-- @noindex` (111 lines). Clones selected audio item(s) onto 4 surface-variant tracks (`Wood`, `Metal`, `Stone`, `Glass`) with pre-configured Resonance Maker instances. |
| `Effects/Modal Forge/Functions/Modal Forge analyzer.lua` | `[script nomain]`, `-- @noindex` (611 lines). Pure-Lua Radix-2 FFT, Hann windowing, parabolic log-magnitude peak picker, two-window T60 estimator, `CreateTakeAudioAccessor` reader, `gmem` sender, FX lookup/insertion, and the 4 surface presets. |
| `Effects/Modal Forge/dev/` | Ignored by `.reapack-index.conf` (never installed by ReaPack). Contains these notes, `.gitignore` (ignores `shots/` and `*.wav`), and `test_modal.lua` (386 lines). |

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
All 20 sliders are hidden (`-` prefix). `TrackFX_GetParam` / `TrackFX_SetParam` use 0-based index `sliderN - 1` with raw values. REAPER reports **23 total params** (20 sliders + Bypass, Wet, Delta).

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

## DSP & physical modeling internals

### Exciter conditioning chain
1. **Input Drive (`slider7`):** `drive_g = 10^(slider7 / 20)` scales `spl0, spl1`.
2. **Transient Punch (`slider8`, `punch_v ∈ [-1, 1]`):** tracks rectified mono `xm = 0.5*(|xl| + |xr|)` with two AR envelopes:
   - Fast `envF`: `0.8 ms` attack, `30 ms` release.
   - Slow `envS`: `20 ms` attack, `200 ms` release.
   - Gain `tg = clamp(1 + punch_v * 2.5 * (envF - envS) / (envS + 0.0005), 0.2, 4.0)`.
3. **Exciter Brightness (`slider6`, `bright ∈ [0, 1]`):** 1st-order HPF at `hp_fc = 20 * 200^bright` (`20 Hz..4000 Hz`):
   - Dry exciter path: `ex = x + (hp - x) * bright`.
   - Resonator body feed (mono): `feed = mono_x + (mono_hp - mono_x) * (bright * 0.6) + mal + clk * 0.5 + scr`. Scaling `bright` by `0.6` on the body feed preserves low-end excitation even when Brightness is at 100%.

### Built-in Strike & Rub physical exciters
- **Mallet strikes (`a_fire_strike`):** velocity `v = clamp(vel, 0.05, 1.0)` (on the pad, `X` sets `slider11` and `Y` maps top = `1.0` to bottom = `0.05`). Generates a raised-cosine (Hann) impulse of constant total area `1.6 * v` over `strike_N` samples plus a linearly decaying white-noise contact click over `click_len` samples:
  - **0 Hard:** contact `0.6 - 0.4v` ms (`0.20..0.58 ms`), click `0.2 ms` (`amp = 0.08v`).
  - **1 Soft:** contact `6.0 - 3.0v` ms (`3.00..5.85 ms`), no contact click.
  - **2 Metal:** contact `0.25 - 0.1v` ms (`0.15..0.245 ms`), click `1.5 ms` (`amp = 0.35v`).
  - **3 Wood:** contact `1.2 - 0.5v` ms (`0.70..1.175 ms`), click `0.6 ms` (`amp = 0.18v`).
  - Routing: resonator `feed` gets `mal + clk * 0.5`; dry path gets `mal * 0.6 + clk`.
- **Rub / Scrape stick-slip friction:** dragging across the Strike pad beyond 6 design pixels sets `ui_scrape_amt` from drag speed and `ui_scrape_y` from Y position. The audio thread smooths `scr_target = max(gmem_scrape, ui_scrape_amt)` (`* 0.0015`/sample), filters white noise through a Y-controlled 1-pole LPF (`scr_lpc = 0.04 + 0.5*(1 - y)`) and DC-blocker, injects stochastic stick-slip micro-impulses (probability `scr_amt * 0.03`/sample, amplitude `±2.5`), and feeds `scr_hp * scr_amt * 0.12` into the resonator bank.

### 28-mode complex resonator bank (`a_update_modes`)
- **4-corner bilinear morph:** `mxs, mys` track `slider12, slider13` with a 60 ms 1-pole smoother (`sm = 1` on `first_block`). Corner weights `wA=(1-mxs)(1-mys)`, `wB=mxs(1-mys)`, `wC=(1-mxs)mys`, `wD=mxs*mys` blend each mode `k = 0..27`:
  - Frequency ratios: **geometric (log-space)** `rm = exp(Σ w_i * ln(max(0.01, r_i)))`.
  - Amplitudes: **linear** `am = Σ w_i * a_i`.
  - Decay multipliers: **geometric (log-space)** `dm = exp(Σ w_i * ln(max(0.005, d_i)))`.
- **Pitch & Inharmonicity warp (`slider1`, `slider2`):**
  - Base frequency `f0 = 220 * 2^(slider1 / 12)`.
  - `inh = clamp(slider2 / 100, 0, 1)`:
    - Below 50% (`HARM`/`BAR`): blends geometrically toward nearest integer harmonic (`hh = rm < 0.75 ? 0.5 : floor(rm + 0.5)`).
    - At 50% (`TRUE`): `r = rm` (exact material ratios).
    - Above 50% (`PLATE`/`CHAOS`): `inh_b = (inh - 0.5) * 2`, `r = rm * (1 + inh_b^2 * 0.004 * k^2) * (1 + inh_b * 0.24 * (HJ[k] - 0.5))` (stiff quadratic dispersion + ±12% deterministic hash spread).
  - `f = f0 * max(0.02, r)`. `FIN_F[k] = f` is stored **before** Nyquist clamping (`nyq = 0.46 * srate`) so the Modal Harp can visually dim modes above Nyquist while `aud` smoothly fades them out over `0.40..0.46 * srate` (and sub-38 Hz modes over `18..38 Hz`).
- **Decay, Damping Tilt & Harp Sculpt:**
  - `t60 = clamp(slider3 * dm * max(0.05, r)^(-tilt * 0.85), 0.008, 40)` (`tilt = slider4 / 100`).
  - `BASE_A[k] = max(0, am) * aud`, `BASE_T[k] = t60`.
  - `FIN_A[k] = BASE_A[k] * clamp(SC_A[k], 0, 4)`, `FIN_T[k] = clamp(t60 * clamp(SC_D[k], 0.05, 8), 0.006, 60)`.
- **Complex pole recurrence & unconditional stability:**
  - `rr = exp(-6.907755 / (FIN_T[k] * srate))`, `w = 2π * min(f, nyq) / srate`.
  - Target Cartesian rotation coefficients: `B_TC[k] = rr * cos(w)`, `B_TS[k] = rr * sin(w)`.
  - Per-sample recurrence: `nr = c * zr - s * zi + feed * B_GIN[k]`, `ni = s * zr + c * zi`. Output taps `ni` (zero-crossing sine impulse response).
  - Across `samplesblock`, `B_CC, B_SS, B_GL, B_GR` ramp linearly toward their targets (`B_DC..B_DR`) and snap at `ramp_n <= 0`. Because the open unit disk `|z| < 1` is convex, every interpolated `(c, s)` stays strictly inside the unit circle — fast sweeps and morphs can never blow up.
- **Strike Position nodal weighting & input normalization (`slider11`, `pos ∈ [0, 1]`):**
  - Decay-length energy compensation: `rref = exp(-6.907755 / (0.08 * srate))`, `nrm = min(1, ((1 - rr) / (1 - rref))^0.3)`.
  - `low = exp(-k * 0.16)`, `high = 0.2 + 0.8 * sqrt(k / 27)`, nodal comb `comb = 0.5 + 0.5 * |sin((k + 1) * π * (0.5 - 0.44 * pos))|`.
  - `B_GIN[k] = (low * (1 - pos) + high * pos) * comb * nrm`.
- **Stereo Spread & Body Normalization (`slider10`):**
  - `pan = ((k & 1) ? 1 : -1) * spread * (0.35 + 0.65 * frac(k * 0.618 + 0.3))`.
  - `body_norm = 1.1 / sqrt(Σ FIN_A[k]^2 + 0.02)`, equal-power L/R gains `FIN_A[k] * body_norm * cos/sin((pan + 1)*π/4) * sqrt(2)`.
- **Warmth, Mix & Safety Limiter:**
  - Padé rational tanh on body sum (`warm_d = 1 + warm * 3`, clamped `±3`): `b*(27 + b^2)/(27 + 9*b^2) / warm_d * (1 + warm * 0.6)`.
  - Mixes `dry_l/r` with `bl/br` via `slider5`, scales by `10^(slider19 / 20)`, applies an instant-attack / 120 ms release safety limiter at `0.97` (-0.26 dBFS), clamps `[-1, 1]`, and runs a NaN guard (`x != x`) that zeroes outputs and resets resonator states. `@block` flushes denormals whenever `|z| < 1e-10`.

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

### Local memory map (highest address `53027`, default 8M limit)
| Symbol | Base | Size / Layout | Range | Owner / Purpose |
|---|---:|---|---:|---|
| `MAT` | `10000` | `14 × 96` (`+0..27` ratios, `+32..59` amps, `+64..91` decays) | `10000..11343` | Audio / `@serialize` — 14 material tables |
| `FIN_F` / `FIN_A` / `FIN_T` | `12000` / `12032` / `12064` | `1 × 28` each | `12000..12091` | Audio → `@gfx` — final mode Hz (pre-clamp), amp, T60 |
| `BASE_A` / `BASE_T` / `FIN_P` | `12096` / `12128` / `12160` | `1 × 28` each | `12096..12187` | Audio → `@gfx` — pre-sculpt amp/T60 & stereo pan |
| `SC_A` / `SC_D` | `12200` / `12232` | `1 × 28` each | `12200..12259` | `@gfx` → Audio / `@serialize` — Harp level (`0..4`) & decay (`0.05..8`) sculpt |
| `B_ZR`..`B_DR` | `12300`..`12860` | 15 arrays × `28` (40-slot stride) | `12300..12887` | Audio — `zr, zi, cc, ss, gin, gl, gr, tc, ts, tl, tr, dc, ds, dl, dr` |
| `ENV` / `HJ` / `TMP` | `12900` / `12940` / `13000` | `28` / `28` / `64` | `12900..13063` | Audio — live mode envelopes, inharmonicity hashes, plate sort scratch |
| `GK` | `14000` | `0..47` knobs, `100..183` Chladni `(m,n,sg)`, `600..627` weights, `2000..2951` `34×28` field | `14000..16951` | `@gfx`-only tables & Chladni frame buffer |
| `PHI` | `20000` | `28 × 28 × 34` | `20000..46655` | `@gfx`-only precomputed square-plate Chladni basis functions |
| `RIP` / `GENV` | `52000` / `53000` | `24 × 8` / `28` | `52000..53027` | `@gfx`-only ripple ring buffer & smoothed mode envelopes |

Offscreen `@gfx` image buffers: `2` = Strike/Rub well, `3` = Morph pad well, `4` = Modal Harp well.

### Section walkthrough (`modal_forge.jsfx`)
- **`@init` (L51–318):** `ext_noinit = 1`, memory bases, `a_gen_materials()`, `a_inspire(7)`, `a_reset_states()`, `HJ` hashes, `slider20` instance ID assignment, `a_last_seq = gmem[0]`, `first_block = 1`.
- **Audio helpers (L319–464):** `a_fire_strike`, `a_update_modes`, `a_poll_gmem`.
- **`@serialize` (L466–484):** persists `ser_ver = 1`, `SC_A[0..27]`, `SC_D[0..27]`, `MAT[MAT_CAP*96 .. +191]` (both `Captured Custom` and `Inspired`), `cap_valid`, `cap_f0`, `cap_count`, and `inspire_seed`, with read-side validation/fallbacks.
- **`@block` (L486–573):** heartbeat, `a_poll_gmem()`, `gmem[20..25]` hooks, UI strike/inspire requests, `a_update_modes()`, exciter/output scalars, `ENV` + centroid + denormal flush + NaN/runaway reset, telemetry export to `gmem`.
- **`@sample` (L575–656):** exciter conditioning → mallet/click → rub/scrape → 28-mode resonator bank + linear ramp → Warmth saturation → Body Mix + Output Gain → 0.97 peak limiter + NaN guard.
- **`@gfx 960 600` (L658–1362):** uniform scale `g_sc = max(0.3, min(gfx_w/960, gfx_h/600))`, one-time `g_init_tables()` computing the `34×28` Chladni basis `PHI`, 5 panels:
  1. **Header (`0,0,960,56`):** LCD (`F0`, `T60`, dominant corner %, signal LED), 4-way Mallet selector, `INSPIRE` dice button, 10-segment stereo LED meter (`-40 dB` + `4.2 dB`/seg).
  2. **01 Strike / Rub Surface (`20,64,340,292`, buf 2):** live Chladni sand nodal field + antinodes, up to 24 expanding ripples (`1.6 s` life; strike = 3 vermilion rings, rub = 1 ochre ring every `50 ms`), Strike Position indicator bar.
  3. **02 Material Morph (`372,64,260,292`, buf 3):** 4 corner material chips (pop-up `gfx_showmenu` with `>Custom` submenu for slots 12–13), 30-strip bilinear gradient well, draggable puck with energy halo.
  4. **03 Body & 04 Exciter (`644,64,296,292`):** 12 rotary knobs (4×3 grid): Body (`PITCH`, `INHARM`, log `DECAY`, `TILT`, `STRIKE POS`, `SPREAD`) and Exciter (`BRIGHT`, `DRIVE`, `PUNCH`, `WARMTH`, `BODY MIX`, `OUTPUT`).
  5. **05 Modal Harp (`20,368,920,220`, buf 4):** 28 bars showing static level (`sqrt(FIN_A)`), live mode energy (`sqrt(GENV/g_emax)`), log decay ticks + polyline (`0.02..20 s`), frequency labels (dimmed above `0.46*srate`), hover readout, and `FLAT` reset pill.

### UI drag capture IDs (`g_drag`) & gestures
- `0` idle; `2` Strike/Rub pad; `3` Morph puck; `5` Modal Harp paint (`g_harp_mode = 0` level, `1` decay; linearly interpolates across fast drags); `9` consumed one-shot click; `100..111` Knobs `0..11`.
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
| `8`, `10..16` | JSFX → Test | Telemetry: `slider20`, heartbeat `hb`, latched peak, body energy `esum`, `strike_count`, `nan_count + bad_out`, block peak, weighted spectral centroid (Hz) |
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
3. Dry impact excites finite resonant tail on `Hollow Wood` (`pk > 0.02`, `energy > 0.01`, `nan == 0`).
4. `Crystal Glass` produces a distinct brighter modal spectrum (`centroid_glass > centroid_wood * 1.25`).
5. Built-in Strike Pad trigger (`gmem[20/21]`, `Metal` mallet) synthesizes finite audio on stopped transport (`strike_count` incremented, `pk > 0.05`, `energy > 0.02`, `nan == 0`) and captures **Screenshot 2 (`modal_active_strike.png`)**.
6. `Capture material from selected item.lua` analyzes `Metal_Bell.wav` (scheduled via `reaper.defer` so `GetAudioAccessorSamples` runs on the main Lua state), acknowledges via `gmem[34]`, sets `cap_valid == 1` and `Corner A == 12`, matches `>= 4/6` synthesized bell partials within `< 3%` Hz error (6/6 in practice), and captures **Screenshot 3 (`modal_captured_material.png`)**.
7. `Create surface variations.lua` creates 4 `"Surface - ..."` tracks (`Wood`, `Metal`, `Stone`, `Glass`), each containing Resonance Maker and a cloned item.

## EEL2 / JSFX & REAPER pitfalls learned
- **Global namespace & case-insensitivity across threads:** bare top-level loop counters like `k` or `e` in `@gfx` collide with `@block`/`@sample` loop variables. All audio helpers use `a_*`, all UI helpers use `g_*`, and top-level `@gfx` loops use `g_k`/`g_e`.
- **`reaper.GetAudioAccessorSamples` returns `nil` inside Lua coroutines:** REAPER's Lua binding pushes sample results onto the main `lua_State`. Normal user actions always run on the main thread; coroutine-based test harnesses must bounce calls to `Capture material from selected item.lua` through `reaper.defer(...)`.
- **`MAT_CAP` must skip `a_norm_mat`:** normalizing ratios by the strongest partial would shift a captured bell's fundamental up to its loudest overtone; `a_poll_gmem` calls `a_sort_mat` only, while `analyzer.lua` pre-quantizes `pitch_st` to `0.01 st` before computing ratios.
- **Denormals & EEL2 NaN checks:** damped complex poles decay into subnormals without `@block`'s `|z| < 1e-10` flush. EEL2 has no `isnan()`, so NaN detection uses `(x != x)`.
- **Sequence-last `gmem[0]` commit:** always write `gmem[100..327]` and `gmem[1, 2, 3, 6]` before incrementing `gmem[0]`, so `@block` never ingests a half-written capture.
- **Item chunk cloning GUIDs:** duplicating items via `GetItemStateChunk`/`SetItemStateChunk` must strip `\nGUID %b{}`, `\nIGUID %b{}`, and `\nPOOLEDEVTS %b{}` so REAPER mints fresh GUIDs.
- **Unconditional `slider20` assignment in `@init`:** line 314 sits outside `mf_inited != 1`, so any `@init` re-run (such as a sample-rate change) regenerates the Instance ID even with `ext_noinit = 1`.
- **`gmem[90..93]` UI test override is global:** unlike `gmem[9]` and `gmem[23]`, it is not filtered by Instance ID.
- **Minor dead code note:** `g_buf_begin` (lines 855–856) has two overwritten `g_ox`/`g_oy` assignments immediately before the active ones (harmless).

## Design principles (keep them)
- **Unconditionally stable by construction:** Cartesian pole ramping inside the unit disk + denormal flushing + peak limiter means aggressive morphs, high inharmonicity, and captured materials never explode.
- **Tactile immediacy:** clicking or dragging the Strike/Rub surface lets sound designers play and audition materials directly without routing MIDI or external audio first.
- **Visual-acoustic honesty:** the Chladni nodal field and Modal Harp bars are driven by the real per-mode audio envelopes (`ENV[0..27]`), and modes above Nyquist are visibly dimmed.
- **True pitch preservation on FFT capture:** captured materials stay tuned to the analyzed source rather than re-normalizing to an arbitrary overtone.

## Open items / ideas
- Add a hidden `Edit count` slider bumped with `slider_automate` when painting the Modal Harp or clicking `FLAT` (as in LFO Maker's `commit()`), so `@serialize` sculpt edits participate in REAPER's Ctrl+Z undo stack.
- Move `slider20` auto-assignment inside `slider20 <= 0` so a sample-rate change doesn't rotate an instance's ID mid-session.
- Replace `gfx_showmenu` on the 4 corner material chips with an in-window dropdown so the Chladni sand field and Harp meters keep animating while browsing materials.
- Optional MIDI note-to-pitch tracking & velocity-to-mallet trigger for playing Resonance Maker directly from a keyboard.
