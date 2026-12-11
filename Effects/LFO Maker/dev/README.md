# LFO Maker – developer notes

How LFO Maker works inside, how to change it and how to test it: the code layout, the gmem protocol, the sandbox
test harness, and what was learned about JSFX and REAPER along the way. Read this before changing the JSFX or its link
service.

## What it is
- **JS: LFO Maker**: a JSFX modulation source with 8 lanes (Out 1–8).
- Each lane has its own mode (Whoosh / Random / Envelope / Wave / Steps / Follow), its own range, slew, tempo sync, seed, settings, envelope and step levels.
- Plugin parameters on the same track follow a lane through REAPER parameter-modulation links (plink).
- LFOs can modulate each other inside the plugin: an LFO's Rate, Depth or Offset can follow another LFO ("Modulate LFO" in the Destinations panel). This needs no link service. On the timeline a rate-modulated LFO is exact too: the same position gives the same value from any play position.
- One clock for every lane: values are computed for the **end** of each audio block (REAPER's link reaches the new value at the block's last sample, so there is no block of delay). With Trigger = Timeline (the default) every lane follows the project position, so the same moment sounds the same from any play position and in renders.
- A background Lua "link service" talks to the JSFX over gmem. It lets the JSFX UI link, unlink or re-amount the last-touched knob, lists the existing links, and keeps the shared envelope preset library. It runs only when the user starts it (the window says how and has Stop; starting with REAPER is an opt-in action).

## Files
This repository is the only source: edit the files here, test them in the sandbox, release them through ReaPack.

| File | Role |
|---|---|
| `Effects/LFO Maker/lfo_maker.jsfx` | **The LFO Maker** (~4,350 lines) and the ReaPack package: its header holds the version, the changelog and `provides:` (the link service as `[script main]`, the Maker Kit copy). |
| `Effects/LFO Maker/maker_kit.jsfx-inc` | The Maker Kit copy it imports for the Kit 3 look (palette, rounded fills, fonts). Never edit it here: edit `Effects/Maker Kit/` and run `bash .agents/sync-maker-kit.sh`. Both sandbox scripts install it next to the JSFX. |
| `Effects/LFO Maker/tRoshan_LFO Maker - Link service.lua` | The link service, VER 8 (lanes, preset library, audible play position, the linked plugins' values for the graph; v5: mute, base, remove everything an LFO drives; v6: Base in the parameter's own units, chain-order flag, "Move LFO up"; v7: instance and link ids, active-project list, single-instance guard, 512 links; v8: Stop from the window). A toggle-style background action. `@noindex`: it ships with the JSFX package. **Run only one link service**: a second copy refuses to start (v7). It never starts by itself (see "Starting and stopping the link service"). |
| `Effects/LFO Maker/tRoshan_LFO Maker - Start link service with REAPER.lua` | An opt-in toggle action (off until run): starts the service with REAPER, or stops doing so (`[script main]`, `@noindex`). |
| `Effects/LFO Maker/Functions/LFO Maker autostart.lua` | What that action and the service share: the `Scripts\__startup.lua` block, the action lookup, the toggle state (`[script nomain]`: installed, not in the action list). |
| `Effects/LFO Maker/dev/` | These notes and the sandbox test harness (below). `.reapack-index.conf` in the repository root keeps the folder out of the index, so ReaPack never installs it. |
| `dev/sync_gen.ps1` | Regenerates the window's copy of the generator (see "Code structure"). |
| `Data\LFO Maker\envelope presets.txt` (REAPER resource folder) | Envelope preset library, written by the service: one preset per line, `name<TAB>n<TAB>t v c t v c …`. |

ReaPack installs the package as `Effects\tRoshan Scripts\Effects\LFO Maker\lfo_maker.jsfx` and, in
`Scripts\tRoshan Scripts\Effects\LFO Maker\`, `tRoshan_LFO Maker - Link service.lua` (action "Script: tRoshan_LFO
Maker - Link service.lua"), `tRoshan_LFO Maker - Start link service with REAPER.lua` (its action) and
`Functions\LFO Maker autostart.lua`, all in the REAPER resource folder; the sandbox installs them in the same places.

## Development workflow
1. Edit the repository's files (on a branch). Generator changes: edit the `a_` copy only, then run
   `powershell -File "Effects\LFO Maker\dev\sync_gen.ps1"` to regenerate the `u_` copy.
2. Run the sandbox (below): the whole suite before every release, single tests while you work. It doesn't touch your
   REAPER or your projects.
3. To try a change in your own REAPER, copy `lfo_maker.jsfx` over the installed one
   (`Effects\tRoshan Scripts\Effects\LFO Maker\` in the resource folder; ReaPack replaces it at the next update), then
   recompile: open the LFO Maker window, **Edit…**, then Ctrl+S in the JSFX IDE (compile errors show there), or set the
   FX offline and back online (that closes its window). After changing the service (or its `Functions\` helper or
   the start-with-REAPER action), copy it the same way and run its action twice (stop, start): gmem[1] should read 8
   and gmem[0] should keep counting.
4. Quick checks in REAPER:
   - 214 parameters.
   - Out 1..8 keep moving.
   - **If every Out stays at 0 or frozen, it didn't compile**, or REAPER's audio device is closed (outputs freeze while audio is stopped; by default REAPER closes it when it is stopped and not the active program: Preferences > Audio > "Close audio device when stopped and application is inactive", `audiocloseinactive`).
5. Release: bump `//version:` in the JSFX header and replace the `//changelog:` lines with this release's changes (the
   service has no version of its own; when it changes, say in the changelog that the action has to be run twice).
   Check with `bundle exec reapack-index --check` (see the repository README), commit, push to your fork and open a
   pull request to `thareeqroshan/ReaperStuff` `master`. Once it is merged, the `deploy` workflow regenerates
   `index.xml` and ReaPack offers the new version.

## Parameter layout (param index = slider − 1; all sliders hidden; 211 sliders = 214 params with REAPER's bypass/wet/delta)
- Params 0–7: `Out 1..8` (0..1), written from @block (after slew). Links use `plink.param` = lane index.
- Param 8: Trigger (0 Free, 1 Timeline (default; was "restart on play"), 2 retrigger on MIDI note).
- Param 9: Edit count. `commit()` increments it and calls slider_automate, which creates an undo point for envelope, step and bulk edits.
- Lane L block, base = 10 + 16·L:
  - +0 Mode (0..4)
  - +1 Low %
  - +2 High % (Low > High inverts)
  - +3 Seed
  - +4..+15 P0..P11
- Lane-wide, appended after the lane blocks so older indices never moved:
  - 138 + L: Sync (slider SY + L, SY = 139)
  - 146 + L: Slew ms (slider SW + L, SW = 147; 0 = off)
  - 154 + L: On (slider SON + L, SON = 155; default on). Off: @block outputs 0, so the parameters it drives rest at their base; the generator keeps running.
  - 162: Instance id (slider163; random, assigned in @block when 0; the service gives a copied LFO Maker a new one). Links are listed and commands addressed by it.
  - 163 + L·3 + k: lane L's modulator for k = 0 Rate, 1 Depth, 2 Offset (slider MSB + L·3 + k, MSB = 164): 0 none, n = LFO n, −n = muted.
  - 187 + L·3 + k: its amount in % (−100..100; slider MAB + L·3 + k, MAB = 188).

| Mode | P0.. |
|---|---|
| Whoosh | shape (single/double/mixed), length s, gap s, peak pos %, curve, var peak, var len, var pos, var gap, var curve |
| Random | rate Hz, smooth %, timing var %, jump % |
| Envelope | length s, gap s, loop(0)/one-shot(1), level var %, time var % |
| Wave | wave (sine/tri/saw up/saw down/square), rate Hz, phase °, width %, bend, rate var %, depth var % |
| Steps | steps (1..32), step length s, glide %, swing % (0..75), level var %, time var %, skip % |
| Follow (mode 5) | source (0 track 1/2, 1 sidechain 3/4), attack ms (0.1..500), release ms (5..5000), gain dB (−24..24), floor dB (−72..−6), rise(0)/duck(1); seed unused |

Switching mode in the window stashes P0..P11 per lane per mode (modes 0–3: STASH + L·64 + m·16; Steps: STASH4 + L·16; Follow: STASH5 + L·16; slot 15 = valid flag) and restores the stash or the defaults. **Setting only the Mode param (automation, API) keeps the old mode's P values**; set all 12 when scripting.

### Tempo sync
- With Sync on, lengths/gaps are read as beats (quarter notes) and rates as cycles per beat, snapped to the note-value table DIV (1/64 … 8/1, incl. triplets and dotted; labels are strings 800 + i). The raw slider values are kept, so turning Sync off restores the seconds/Hz.
- Synced lanes run on a beat clock. While playing with Trigger Free or Timeline they are **locked to the grid**: `a_g_align` puts them where they would be had they run from beat 0 (on play start and whenever beat_position jumps: seek, loop, tempo change), then they are stepped by the beat_position delta. A one-shot envelope just restarts. With MIDI trigger they restart on notes and run at the tempo.
- Knobs with `K_SYN` (1 length, 2 rate, 3 gap) step through the note values when synced; double-click = 1/4 (gap 0).

### Slew
One-pole smoothing per block in @block (`SLA[L]`, time constant = Slew ms). The timeline preview applies the same smoothing from the page snapshot `SNS`.

### Follow (mode 5)
- `@sample` runs a peak follower per Follow lane (`FLE`, one-pole: attack coefficient when the input is above the envelope, release below) on max(|L|, |R|) of inputs 1/2 or 3/4. Only lanes in the `FLS` list (built in `@block`, `fl_n` of them) run, so a project without Follow lanes pays one comparison per sample. Audio is never written.
- `@block` turns the envelope into `FLU[L]` = clamp((dB + gain − floor) / −floor, 0..1), turned over for Duck, before the lane loop; `a_g_val` returns it for mode 5 (then range, depth / offset modulation and slew as usual). So the level is the one measured during the previous block: one block of latency.
- The timing functions give mode 5 a nominal 1 s cycle with no gap or variation (`a_cyc_b` / `a_cyc_a`), so stepping and aligning stay harmless. `a_g_var` is 0.
- Not deterministic on the timeline: a lane whose Rate follows a Follow lane is left out of the exact rate sims (`a_xdesc`, `b_xo`) and runs as in Free mode at the measured rate.
- Window: a Follow lane's live history is recorded up to now only (`hs_ext` eases from `FLP[L]` to the new value over the samples added each frame; `HN1` stops at now in the modulation branch). `PF` is 0.9 instead of 0.25 in the one-lane view of a Follow lane, so the graph shows mostly the past. The stopped Timeline preview is a flat line at the current level.
- Pins: `in_pin` Track L/R + Sidechain L/R, `out_pin` Track L/R (the header's "4 in 2 out").

### The clock (one clock for every lane)
- @block computes each lane for the **end** of the block (`b_pe` = where the timeline will be then). REAPER ramps a JSFX / VST3 / CLAP target to the new value across the block, reaching it at the last sample, so a target after the LFO Maker has no block of delay (measured: error 0.00000 vs block end). A target **before** the LFO Maker in the chain follows one block late; the window says so ("1 block late · Move LFO up").
- **Timeline** (slider9 = 1, default): every lane follows the project position, in seconds, or beats when synced (`gt = play_position`). The same moment gives the same value from any play position and in renders (measured: max difference 0.00000). While stopped every lane waits at the value at the edit cursor (`b_hold`: aligned to the cursor each block), so the first block after play starts from it. Old projects saved with "Restart on play" get Timeline (identical when playing from 0). One-shot envelopes restart at play start.
- **Free**: lanes run all the time; synced lanes lock to the bar grid while playing.
- **MIDI**: a note-on restarts every lane at the note's own sample offset (`gt = −b_ro / srate`).
- Jumps (seek, loop, tempo) are detected in beats and seconds (`b_al`) and the lane is aligned (`a_g_align`).
- **Exact alignment, O(1)**: timing variation is jitter around a fixed grid (no drift): a cycle's length = base + A·(h(c+1) − h(c)), its gap likewise (`a_cyc_len` / `a_cyc_gap` / `a_cyc_start`, `a_cyc_b` base, `a_cyc_a` amplitude clamped so nothing goes below its minimum). Cycle n starts within one cycle of n·T, so `a_g_align` finds the cycle from `floor(pos / T)` with a few steps back, at any depth.
- Random values are deterministic per cycle (`a_rv`): Jump 0 drifts slowly (a value every K cycles, blended), higher Jump mixes in fresh values.
- **No jumps on rate changes**: generator slot `st[15]` holds the shape length the position was measured against; when the length changes (`a_g_resc`) the position is rescaled, so the wave continues smoothly. Tradeoff: an unsynced Timeline lane keeps its continuity on a rate change and realigns only on play start or a seek.
- **Rate modulation on the timeline is exact as well**: a lane whose rate follows another LFO is where the sum of its rate from the project start puts it (its sim, see "Modulation between LFOs"); it is aligned there on play start, seeks, loops and while stopped, and stepped by the change of that position while playing. The same position gives the same value from any play position and in renders, whatever the block size.

### Modulation between LFOs
- Per lane three slots (Rate, Depth, Offset), each following one other LFO (sliders above). The modulator's value is its final output (after its own range, modulation and slew): this block's for a lower-numbered LFO, the last block's for a higher one, so loops between LFOs are allowed and deterministic. A modulator that is off (or muted, or amount 0) doesn't modulate.
- **Rate**: the lane's clock runs `2^(3·amount·v)` times faster (+100 % = up to 8× at the modulator's top, −100 % = 1/8). In Free and MIDI mode every `a_g_step` is scaled by the modulator's latest output.
- **Rate on the timeline (Trigger = Timeline) is exact**: the lane's position at project position T is P(T) = Σ h·2^(3·amount·v(t_k)) over the grid t_k = k·h from the project start to T, a left Riemann sum (the rate is constant within a step, at the modulator's value at the step's start; P is linear within the last step, `a_xpos`). h = 1/256 s, or 1/128 beat for a synced lane (its position is in beats). The lane is placed with `a_g_align(L, st, P)` on play start, seeks, loops and while stopped, and stepped by the change of P while playing, so the value depends only on the position: not on where playback started or on the block size (renders run the same code). Measured (`t_xrate`): difference 0.000000 between play starts, at 1000 s, at 8500 s and for synced lanes.
  - Accuracy against the continuous integral: about half a step times the spread of the rate factor (at ±100 %: ≤ 3.5 steps = 14 ms of the LFO's own time, or 3.5/128 beat when synced), and it doesn't grow along the project for a smooth modulator; a modulator that jumps (Random with Jump, Steps, square) adds at most a step's worth per jump.
  - What v is (the sim: `a_xdesc`, `a_xvals`, `a_x0`, `a_xadv`): every LFO the position depends on is computed on the same grid from position 0: its own position (its rate modulation the same way), its range, its depth / offset modulation (a modulator with a higher number gives its value from the step before, as in @block) and its slew as a one-pole per step (time constant in ms). The rate factors use every value at the step's start, so loops between LFOs (rate, depth or offset) are allowed and deterministic. Only what is needed is computed: a target's position (descriptor 1) needs its rate modulator's value; a value (2) needs the position and the depth / offset modulators' values. The target's own settings are not in the sim (it is placed by `a_g_align`).
  - Units: two sims, one in seconds (unsynced targets) and one in beats (synced targets). An LFO of the other unit inside a sim is converted with the current tempo, and so is the time constant of a slewed LFO in the beats sim; then the sim depends on the tempo (it is in its key): **exact at a constant tempo only**. Unsynced with unsynced, and synced with synced without slew, are exact under any tempo map (play_position / beat_position).
  - A one-shot envelope target still starts over at play start (`a_g_align` ignores its position); a one-shot envelope as a modulator counts as played once from the project start. Before position 0, P(T) = T.
  - Cache: a step costs about 0.6 µs per LFO whose value is needed (a target needs none). Checkpoints of each sim (every 512 steps = 2 s or 4 beats; when 4096 are full, 8192 s, every other one goes and the spacing doubles, `x_thin`) are filled from the start in the background (`x_fill`, its own cursor), within 20 % of the block while stopped and 3 % while playing (`time_precise()` every 16 steps): about 460 s of project per second while stopped for three LFOs modulating one another. Playing moves the play cursor a few steps a block (`x_at`) and stores the checkpoints it passes. A seek lands on the checkpoint before it and computes at most 512 steps. A cache key (`xd[51]`: the settings of every LFO involved, the tempo when it matters) is checked every block; a new key drops the checkpoints.
  - Until the sim has reached a position (just after a change, far ahead) the lane waits and plays as before (aligned as if unmodulated, stepped by the modulator's latest output; `XR_A`), with the fill at 20 % of each block, and is aligned exactly once it has (an event for the window, `b_xj`). Renders started then begin that way too. A change to an LFO involved while playing keeps the lane's continuity (stepped as in Free mode until the next play start, seek or loop; `XR_E = 0`), like a rate change of an unmodulated timeline lane (`a_g_resc`); so does a lane that was waiting to be aligned (back to the 3 % budget). So while a setting of an LFO involved is automated (or the tempo changes, when it is in the key) the lane behaves as before this feature: following the modulator block by block, not exact.
  - Measured (1024 samples at 44.1 kHz = 23.2 ms blocks, three LFOs modulating one another): normal playback 0.85 ms longest block (the background fill included); a seek to 4000 s while playing 0.73 ms; the same right after a change 4.8 ms (the 20 % budget), exact after 8.8 s. Budget, checked by `t_xrate`: 25 % of a block.
- **Depth**: the movement from Low is scaled: `x = Low + (x − Low)·g`, g = 1 − a·(1 − v) (a ≥ 0: all of it at the modulator's top, 1 − a at its bottom), g = 1 + a·v (a < 0: the other way round).
- **Offset**: `x + a·v`, clamped to 0..1.
- Depth and offset are applied before the slew. Generator functions `a_md` (the modulator or −1), `a_mw` (rate factor), `a_mv` (depth / offset) and the sim (`a_xdesc` … `a_xpos`) are in the `a_` block, so the window has `u_` copies.
- Window: the live history computes lanes that modulate one another **together, sample by sample in LFO order** (`md_on` → lockstep in the `hs_*` section; `hs_sv` = a modulator's value at a sample); stopped previews of a modulated lane use `md_ser` (the lane and everything it depends on, through any number of steps, aligned to the cursor and computed together). A rate-modulated lane on the timeline is placed by its sim in both (`xw_pos`: the window's own cursor per lane, restored from the audio thread's checkpoints by `xw_get`, a seqlock on `XR_G`, and run on with the `u_` copy, so its positions are the audio thread's to the last bit; it never runs more than 16 checkpoints' worth on its own, so the window doesn't stall; the history steps it with `hs_go` / `hs_xp`, as the audio thread did at its seed, `SNX`). Until the audio thread has computed that far the preview is computed as the audio thread then plays and drawn again 0.15 s later. A lane's key `MKP` includes the keys of what modulates it, so it is recomputed when they change. Tested: audio and window agree (offset, depth, rate, the stopped preview's first value, also 1000 s in, the live history at the same project time after a far seek).
- UI: **Modulate LFO** (Destinations header, tpos 71) opens a panel in the window (`pm_mod`): a row per other LFO on show and New LFO, each with Rate / Depth / Offset toggles (on, in the selected LFO's colour: it moves that; a dot in another LFO's colour: that LFO does; click again to stop; New LFO adds one, as Add LFO). It stays open while you switch toggles; a click outside or Esc closes it (`md_toggle`, rows `MPL`, test positions 159 panel, 160 + row·3 + k). Each modulation is a row in the source's Destinations (`md_row`: on / off = mute, "LFO 2 › Rate" with its mode in its colour, the effect now, ×; Amount bipolar like Depth, cap 6 drag; on the right the effect over the source's Low..High, e.g. "×1.20 – ×5.28"). The target's graph shows a chip per modulation ("Rate ← LFO 1", tpos 50 + k; click opens the source). A rail row of an LFO that drives only LFOs says what it modulates ("LFO 2 Rate +1"). Remove LFO drops every modulation from it (`md_drop`); Reset clears what modulates it; copy / paste carries it (not onto itself).
- Not built (low reward today): a per-LFO output curve (every mode already has its curve: Whoosh Curve, Wave Bend, Random Smooth, drawn envelopes and steps) and sample & hold (Random and Steps cover it). MIDI CC output (14-bit, sample-timed) would be the way past REAPER's once-per-block links and its same-chain limit, for synths that MIDI-learn; build it only when needed.

## Code structure (search for the `// ----------` markers)
- **@init**: constants and memory map:
  - knob tables K_* (0..239, K_SYN = 220), LC lane colours (muted on purpose; VARC = the variation settings' colour), LV outputs, LT/LTN links per lane, LU lane-used, PKH/PKT meter peaks, LK_* link list (12000..12463, LK_GI = the link's gmem list index)
  - ENV 32000 + L·64, STASH 34000 (512), CLIP 36000 / CLIPE 36100 / CLIPS 36200 / CLIPQ 36300 / CLIPS4 36340, TMP 36400, SXP 36500 (step x positions), SQS 36600, SEQ 37000 + L·32, STASH4 37300 + L·16, DIV 37500 / DIVM 37530
  - ST 40000 live states, SLA 40140 slew states, SNS 40150, BSY 40170 (synced+locked last block), SN 40200 page snapshot, PS/LS 40400/40420, BTK 40500 + L·16 (timing keys)
  - PV 41000 + s·4000 preview pages (2 slots), CB 49000 + s·400 cycle starts, PCK 50000 cache keys, EPV 51000 editor curve, PT0/PWN/PNC/PNP 55600.. page start/length/cycles/samples
  - rail: RPV 60000 + L·1000 each lane's output over the rail window (RPN[L] + 1 samples), RPK 68000 cache keys, RT/RY/RH 68310/68320/68330 row tall?/top/height, LS2 68340 scratch generator state (`lane_prev`), K_S 68400 control widths, KP_SL/KP_NG/KP_CW/KP_NK 68460/68464/68468/68472 settings row slot width / groups / pick-one width / knobs, ICO 68500 points of the icon being drawn
  - live history (`hs_*`): HRV / HRT / HRC 200000 / 240000 / 280000 + L·4096 (value, LFO time, cycle per sample), HSM 320000 + L·16 generator state, HSL/HSN/HSO/HST/HSK/HSD/HSQ 320200.. per lane, TRV/TRT/TRC 321000.. scratch, SCV 334000 column values; scrollers S_K/S_B/S_H/S_W/S_N/S_T/S_P/S_QH/S_D/S_G/S_WD 343000..
  - images: 2 and 3 = preview pages and 10 + L = rail waveforms while stopped, 4 = envelope / steps editor, 5 = main graph strip and 20 + L = rail strips while live, 6 = scratch for shifting a strip
  - link list (service v6/v7): LK_BS 12600 base, LK_BF 12700 target before the LFO Maker, LK_ID 12800 link id
  - modulation: MDO/MDT/MDK 69000/69010/69020 (how many LFOs lane l modulates, the first and what), MKO/MKP/MKT 69030/69040/69050 (keys), MR_T/MR_K 69100/69130 (the selected LFO's modulation rows), MMT/MMK 69200/69240 (the Modulate menu's items); `md_ser` scratch JV 360000 + l·4000, JST 392000 + l·16, JY/JU/JSM/JBS/JIN 392200.., JC 392300 (cycle numbers)
  - exact rate modulation (sims u = 0 seconds, 1 beats): audio descriptors XR_D 400000 + u·64, window descriptors XR_W 400200, play cursors XR_PC 400400 + u·164, fill cursors XR_FC 400800, the window's cursor per lane XR_WC 401200 + l·164; per sim XR_F (checkpoints valid) / XR_C (their spacing in steps) / XR_G (seqlock, odd while they are replaced) / XR_K (key) / XR_V / XR_T / XR_R 402600..402660; per lane XR_E (exact now) / XR_A (to be aligned) / XR_P (position) / XR_L (key) / XR_WV (window cursor's key) 402670..402710, SNX / HSX / HPP / HSB / HSB0 / HSR / JX / JP / JC0 / XWQ 402720..402810; checkpoints XR_CK 500000 + (u·4096 + c)·164 (to 1,843,488). A sim state (164): per lane l at +l·20: 0..15 generator state, 16 position, 17 slew, 18 value, 19 rate factor; [160] the step
- **Generator**: hash PRNG `rnd(seed, cycle, k)`, deterministic per (seed, cycle).
  - 16-slot state per lane: 0 cycle, 1 time in cycle (seconds, or beats when synced), 2/3 random v0/v1, 4 one-shot done, 5/6 cache keys, 7..14 r1..r8, 15 the shape length the time was measured against.
  - Functions: g_reset / g_step / g_val / g_align / g_resc / g_var, w_val, r_val / rv / r_init / r_next, e_eval, wv_val, s_val / s_lv / s_n (Steps), snap / tl / tr (sync), ease, seg, g_cache, cyc_b / cyc_a / cyc_len / cyc_gap / cyc_start, md / mw / mv (modulation), xdesc / xvals / x0 / xadv / xpos (the exact rate modulation sims).
  - **It is emitted TWICE: `a_` (audio thread, @block) and `u_` (UI, @gfx).** Edit only the `a_` copy, then run `dev\sync_gen.ps1` to regenerate the `u_` copy (it replaces `a_name(` with `u_name(` between `function a_rnd(` and `// ---------- lane settings`). EEL function locals aren't thread-safe across @block/@gfx.
- Lane, envelope, step-pattern (`seq_set`) and clipboard ops, knob setup (`setup_knobs`, `k_norm`/`k_from_norm`/`k_nudge` with note values), drawing helpers (colh, drect, drrect, dtext, button, fitstr, after_sep…), the **plot layer** (`pl_*`, `b_*`, `pbx`/`pby`, `pv_at`, `bubble`, `vtxt`, `tgt_str`, `playhead`), `drawknob`.
- Start state: envelope and step reset is guarded by `st_ok`, because `ext_noinit = 1`.
- **@block**: instance id, MIDI retrigger at the note's sample (with MIDI pass-through), the clock (Timeline / Free / MIDI, see "The clock"), on the timeline each exact-rate sim's play cursor to the block's end (`x_upd`, `x_at`; audio-only functions at the end of @init: `x_ck`, `x_thin`, `x_pass`, `x_fill`, `x_at`, `x_upd`), per lane: rate modulation → `a_g_step` or `a_g_align` to where the timeline is at the block's end (a rate-modulated lane on the timeline: to where its sim puts it, `b_xo`) → `a_g_val` → depth / offset modulation → slew → on / off → `slider(1+L)` and LV, then the sims' background fill (`x_fill`). `b_pp0`/`b_gt0`/`b_ct0` (play position, LFO time and continuous time at the block start) for the window's clocks. `ct_a` is a continuous clock that restarts don't reset. A snapshot of every lane into SN/SNS/SNX (with `pg_t0` = LFO time, `pg_b0` = beats, `pg_c0` = `ct_a`, `pg_id` += 1) is taken only when the window asks (`pg_new`) or on an event: restart, MIDI retrigger, playback start or seek, a lane aligned once its sim was ready (`b_rt || b_al || b_xj`); `ev_n` counts those events and is bumped after the snapshot.
- **@serialize**: ser_v = 5: sel, ENV (512), STASH (512), LU (8), then (v4) SEQ (256), STASH4 (128), then (v5) STASH5 (128). A v3 or v4 state loads (steps get the default pattern, Follow its defaults); tested (`t_lanes`).
- **@gfx**, in order:
  - test input, input / dclick
  - layout (see "Window layout")
  - top bar: bordered groups of icon + label buttons (`bbox` + `sbtn`): view (One lane / All lanes), the selected lane's 5 modes, Sync (both views), trigger (Free / Timeline / MIDI); when the labels don't fit the width (`seg_lab = 0`) they become icons that name themselves in a tooltip. The clock is drawn after the display clock
  - gmem link-service parsing
  - **display clock** `ui_t`: runs on wall time and is pulled towards the audible position (service gmem 44/45, mapped through `b_pp0`/`b_gt0`) or, without the service, towards `gt`. The service's reading is extrapolated on wall time for up to 5 s, so a held-up service (Windows holds deferred scripts while any window is dragged) doesn't move the playhead; while it is fresh the window learns the render-ahead lead (`ui_lead`, `gt` − audible) and, with no usable reading, aims at `gt − ui_lead`. The clocks advance by the real frame time (`cdt`), so a held-up frame doesn't leave them behind (`fdt` stays capped for animations). The audio thread renders ahead of playback, in bursts, so everything that shows "now" uses `ui_t`; `lag = gt − ui_t` pulls the envelope/steps markers back. `ui_c` is the same on the continuous clock (`ct_a`); the live graphs scroll with it.
  - lane rail: one row per LFO on show (number, mode icon, ♪ when synced, what it drives, value, on / off switch, waveform over the shared window), then "Add LFO"
  - learning (`lrn`): after "Add parameter" the next knob moved on this track (touched seq gmem 14 changes) joins the selected LFO
  - destinations panel (one-lane view, under the graph): header "Destinations n", then on the right "● Link service on" with Stop (service v8, command 12), Modulate LFO and the add button (the touched knob in one click, or "Add parameter" to learn; drawn unavailable while the window can't link), then one `dst_row` per parameter the selected LFO drives (on / off = mute, name, its value now, ×, Depth bipolar slider, Base travel bar: the base, the span the LFO sweeps, an amber cap where it is cut off and a tick for now; on the right "Clips · Fit" (Fit = the largest depth that stays inside) or "1 block late · Move LFO up" (command 11), shortened to "Fit" / "Move LFO up" in a narrow row, else the swept range), a note row when the service needs attention or nothing is driven yet (without the service: a callout with the steps to start it), then one `md_row` per LFO it modulates; `tgt_j` = the hovered row's link, else the LFO's first link (its values label the graph; `tgt_axis` shows a value repeated by clipping once); drags: cap 4 depth, cap 5 base, cap 6 a modulation's amount
  - badges on the graph: "LFO n is off", "Faster than parameter updates (every X ms)" when a cycle (or step, rate modulation included) is shorter than 4 blocks, the chips of what modulates this LFO
  - graph (`!view ? ( … )`): live timeline (scroller 0) or, while stopped in Timeline, the preview page from the edit cursor, for Whoosh/Random/Wave; envelope editor; step editor
  - output meter (the value at the playhead when the timeline shows it)
  - settings panel, full width, both views: bordered group boxes named in their top border (Range: Low, High, Slew / the mode's name: its settings / Variation); the knob slots stretch so the boxes fill the width (`kp_inrow`); pick-one settings (Shape, Play, Wave) are rows of icons (`drawchoice`), the seed is a die (`drawdice`: click rolls, drag / wheel steps), the rest are knobs (`drawknob`). Knob gestures: vertical drag (220 px = the whole range, Shift or Ctrl 900 px; `kdrag`, cap 1), wheel (Shift / Ctrl fine), double-click = default (1/4 when synced); tested (`t_knob`)
  - tooltip (drawn last): the name of the icon the pointer has rested on for 0.35 s (`tip()` from any control)
  - hint line
  - menus: lane menu (right-click a row), envelope menu (shapes + presets), steps menu (patterns), the Modulate LFO panel. **All are drawn in the window** (`pm_open` / `pm_frame` / `pm_mod`), not with `gfx_showmenu`: REAPER's own pop-up menus are modal, so the window stopped drawing and every waveform froze while one was open. `pm_open(kind, s)` takes gfx_showmenu's string format (`|`, empty = separator, `#` greyed, `!` checked, `>` submenu, `<` its last item) and gives the same ids; the choice arrives on a later frame (`pm_done`, `pm_res`, kind `pm_dk`) and is handled at the end of @gfx. While a menu is open it has the mouse: at the frame's start (after `hint = 0`) the pointer, click and wheel go to it (`pm_mx`, `pm_cl`…) and everything else sees no hover or click; a click outside closes it without reaching what is under it. Submenus open beside their name (to the left when there is no room) and scroll with the wheel when taller than the window. Esc is read as a key state (`gfx_getchar(27)`): reading the key queue would need "send all keyboard input to plug-in", which would take Space etc. from REAPER
  - The UI must never write to ST; it copies into LS first.

### Graph rendering
- Graphs are drawn **2× supersampled into an offscreen image only when what they show changes**, then `gfx_blit` scales them down with filtering (`gfx_mode = 2`: opaque blit). The image covers the plot plus a 6 px margin (`PM`) so strokes at 0 %/100 % aren't clipped.
  - Curves: `b_curve`, a constant-width line made of parallel anti-aliased strokes along each segment's normal, with round joins.
  - Fills: `b_fill`, one gradient column per image pixel, so nothing overlaps or stripes.
  - Grid lines are aligned to whole screen pixels.
  - Strokes are opaque: partial-alpha strokes made of many short segments double up at the joints.
- **Live graphs scroll continuously (no pages).** The playhead stays a quarter in (`PF`): what has played on the left, what is coming (dimmed) on the right.
  - **Time windows** (`lane_win`, `LWD[l]`): one-lane view: every LFO is shown on its own window (a few of its cycles), so its rail row is a small copy of its graph; all lanes: one shared window, the longest of the LFOs on show. **Neither depends on the selection**: clicking through the LFOs redraws and recomputes nothing in the rail (`t_rail`; test counters gmem 85 = rail strips redrawn in full, 88 = rail pictures rendered while stopped). `win_b` = the selected LFO's window (the main graph).
  - **History** (`hs_*`, in the rail section): every lane on show keeps its output on its own time grid, sample n = time n·`HDT[l]` on `ct_a` (a power of two near its window / 1024; the ring holds 4096 samples). LFOs that modulate one another (a group, `HGR`) share one grid, fine enough for the group's shortest window (`HGW`) and coarse enough that the ring holds its longest (`HTW`); they are computed together to the group's longest window (`HTL`). A grid change resamples that lane only (`HGN[l]` counts them; scroller keys include it). The window's `u_` generator extends it ahead of the playhead a few samples a frame (≤ 3000 a frame, selected lane first). A lane is re-seeded from the audio snapshot (`hs_seed`) when its key changes (`hs_key`: its sliders, sync, slew, tempo when synced, its envelope / steps), on events (`ev_n`), or when it comes into view; what came before the snapshot stays as it was. A new window length resamples the history (`hs_resample`), keeping the part on show and dropping the far future, which is then recomputed.
  - **Scrollers** (`sc_upd(s, L, x0, y0, x1, y1, wid, w)` / `sc_draw` / `sc_blit`): each live graph is a strip image twice its window's width (column c = time c·`S_T`; window `S_WN[s]`). Each frame only the columns coming into view are drawn (background, grid, LFO-time grid lines, cycle starts, restarts, fill, curve; the curve is redrawn 4 columns back so its width stays whole), and the strip is shifted left through the scratch image when it runs out. Columns are redrawn only from where a lane was re-seeded (`hs_dirty`). The blit's fractional source offset makes the motion smooth. Band, Low/High lines, the future dimming, the playhead and labels (`hs_labels`, LFO time from the history) are drawn on top each frame.
  - Stopped in Timeline, a static preview from the edit cursor is drawn (pages from `u_g_align` at the cursor, `lane_prev`; modulated lanes via `md_ser`).
- Envelope / steps: interaction runs first, then the picture is re-rendered if its key (points or steps, sizes, lane, cycle when the steps vary) changed. Points, handles, the current and hovered step, values and readouts are drawn on top every frame.
- Readouts: hovering the timeline or envelope shows time · output % · the linked plugin's value; envelope points show theirs on hover or drag; the steps show every value while the mouse is over them. The right edge of the graph shows the linked plugin's values at the grid lines.
- Plot helpers draw into the plot rect `qx0, qy0, qx1, qy1, qw, qh`: call `plot_rect(x0, y0, x1, y1)` before `pl_dims()`. `pl_blitr` blits a logical rect.

### Window layout (`@gfx 1000 640`, resizable)
- **Dense, labelled where it helps, in the Maker Kit 3 look.** Parts sit `MG` 6 px from the window edge and `GP` 4 px apart. LFO Maker keeps its own widgets, input, hit areas and test positions, and draws them with the kit's look (see "The Kit 3 look" below). `bbox(x, y, w, h, r, border, fill)` draws a panel (`BRD` around `PBG`) as a raised `u_soft` surface on the window's `WBG`, any other pair as an anti-aliased ring; plots are darker wells, `BG`. Buttons pair an icon (`icon(id, x, y, scale)`: anti-aliased strokes on a 16 px grid, ids listed above the function) with a label. Pick-one settings are rows of icons with the choice's name below.
- **LFOs on show**: an LFO shows when `LU[L]` (added with Add LFO, edited) or it drives something (`LT[L] > 0`); a new LFO Maker shows LFO 1. Add LFO shows the first hidden LFO (new seed, on) and selects it; right-click → Remove LFO (when more than one shows) sends command 10 (unlink all it drives), resets it and clears `LU`. Reset keeps it on show.
- **Two views** (`view`, not saved): one lane (0) = lane rail on the left + the selected LFO's graph and its destinations on the right; all lanes (1) = the rail widens to the whole window and every lane's waveform is shown full width on one time line. The top bar's mode / sync icons and the settings panel stay in both views and always edit the selected lane.
- Rail rows: every LFO on show gets the same height (≤ 150 px one lane, ≤ 220 px all lanes), 3 px apart, then Add LFO; the rest stays clear. One-lane view: number, mode, name, value and the on / off switch on line 1, waveform from +22. All lanes: an info column of 150 px (number, mode, name, value and the plugin's value), waveform beside it. An LFO that is off shows "Off" and a faded waveform (what it would do); its graph says "LFO n is off".
- Rail gestures: click selects; double-click opens the LFO in the one-lane view; right-click = LFO menu (copy / paste / new seed / reset / remove); the power icon turns it off / on (also the top bar's On / Off for the selected LFO).
- Every rail row shows its own time window (`LWD[l]`; all lanes: the shared one), never the selection's. Live, each tall row is scroller 1 + L; stopped (Timeline), `lane_prev(L, …, w)` draws the preview from the edit cursor into image 10 + L (at most 3 lanes a frame, only when that lane or its window changed). All lanes: the time axis sits right under the lanes (`ax_y`), Add LFO below it.
- Layout values: top bar at y 4, 26 high; `top_y = 34`; hint line 18 high; settings `kp_rows = 1` when knobs × 56 + pick-one widths (26 per choice + 10) + 2 × `GBP` (4) per group + the gaps fit the width, else 2 rows; rows are `KPH` 82 high (`KR` ≤ 17), `pan_y = wh − 18 − KPH·kp_rows`; rail width `clamp(ww·0.2, 180, 250)` (all lanes: full width); stage `stx = rail_x + rail_w + 4`, graph panel from `top_y` to the destinations panel (header `DHH` 28, rows `DRH` 46, as many as leave the graph 200 px; the rest scroll with the wheel over the header); plot `gx0 = stx + 26 … gx1 = stx + stw − 30`, `gy0 = card_y + 18 … gy1 = card_b − 18`, the meter in the last 20 px.

### The Kit 3 look (`import maker_kit.jsfx-inc`)
- LFO Maker imports the Maker Kit for its **look only** (Option A of the port: no name collides, checked case-insensitively; the kit's only shared globals are `mx` and `k_ch`, which the kit writes only in `u_input_frame`, never called here). It does not use the kit's widgets, `u_input_frame` (mouse hook gmem 90..93) or `u_scale`; the window keeps its own input, layout and test hook.
- **Palette**: `K_ACC = 0xee74b0` (rose, unused by the other Makers) and `mk_pal(K_ACC)` in @init. The old names now come from it: `WBG = K_BG`, `PBG = K_SURF`, `BRD = K_LINE`, `BG = K_WELL`, `NEUT = K_TXT`; derived roles `C3_*` (secondary text, muted icons, hover fill, lit border, the plot grid `C3_G0`..`C3_G3`). Text uses `K_TXT` / `K_SUB` / `K_DIM` only. The lane colours `LC` and `VARC` stay as they were.
- **Shapes**: `drrect` draws with the kit's `u_fill_rr` (anti-aliased corners, the current colour and alpha). Segment groups are recessed pill tracks (`segbg`), active segments / choices / toggles the lifted accent fill `u_blk` with `mk_ink` text (`c3_blk`: the lane's colour, or the device accent for neutral ones), buttons raised pills (`c3_btn` = `u_soft`), slider tracks `u_inset` with `c3_handle` thumbs, rail cards `u_soft` (the selected one ringed and haloed in its lane colour), menus and tooltips `K_MENU` in a `K_MENUL` ring with the hovered row in `u_blk(K_ACC)`.
- **Knobs** (`drawknob`): the kit's knob drawn with `g_*` (thick value arc with round ends, raised cap, pointer, halo while hovered or dragged); same geometry and gestures as before.
- **Header badge** "LFO MAKER" between the view buttons and the mode buttons when there is room (one-lane view at the default width); nothing moves for it.
- **Fonts**: the kit's face pick (`mk_font_pick`, `#mk_face`, `mk_fcell`) with LFO Maker's own slots at em sizes: 1 values 12.5, 2 big values 15 bold, 3 labels 11.5, 4 bold labels 11.5, 5 buttons 12, 6 the badge 13 bold. Text positions are rounded to whole pixels in `dtext` / `dtextc` / `dtextv`.
- Settings group names are uppercase captions on a small tab in the group's top edge, with the group's colour dot; the Destinations header has the same caption style.

## gmem protocol (namespace "WhooshLFOLink")
The namespace keeps the name of the plugin's first version (the single-output Whoosh LFO), which the service still serves.

| Address | Meaning |
|---|---|
| 0 | heartbeat |
| 1 | service version (JSFX warns if < 2; presets need 3; v6 base units / chain order; v7 ids, new list layout; v8 Stop) |
| 2 | owner: the running service's id (single-instance guard, v7) |
| 10 | touched valid |
| 11 / 12 / 13 | touched track / fx / param |
| 14 | touched seq |
| 15 | name len, name bytes at 100.. |
| 16 | command: the sending LFO Maker's instance id (v7) |
| 20 | command seq (the JSFX queues: sends when ack = seq or after 0.5 s; the newest command waits) |
| 21 | type: 1 link, 2 unlink, 3 depth drag, 4 depth commit, 5 save envelope preset, 6 delete envelope preset; v5: 7 mute (amount 1) / unmute (0), 8 base drag, 9 base commit (amount = base 0..1), 10 unlink everything lane (28) drives; v6: 11 move the LFO Maker above the first FX it drives; v8: 12 stop the service (it acknowledges, then ends) |
| 22 / 23 / 24 / 25 / 26 | track / LFO fx / target fx / param / amount |
| 27 | ack |
| 28 | lane + 1 |
| 29 | command: the link's id (v7; the service finds the parameter by its plugin's GUID) |
| 30 | list seq |
| 31 | list count |
| 40 / 41 | preset list seq / count (max 64) |
| 44 / 45 | audible play position (`GetPlayPosition`) / `time_precise()` when it was read (service v4) |
| 75 / 76 | test only: the frame the next two were written in (−1 while writing) / the project time of the value on show (84) while live |
| 77 / 78 | test only (with 80 = 1): how far the exact rate modulation checkpoints reach, beats sim (beats) / seconds sim (s) |
| 79 / 82 | test only (with 80 = 1): bit masks of the lanes waiting to be aligned to their sim (`XR_A`) / exact now (`XR_E`) |
| 80 / 81 | test input: 1 = the audio thread publishes 77..82 / the longest block while playing in ms (the test resets it to 0) |
| 83 / 84 | test only: the stopped preview page's first value / the value the window shows for the selected LFO now |
| 85 / 88 | test only: rail strips redrawn in full / rail pictures rendered while stopped |
| 70..74 | test only (window hook on): display clock `ui_t`, `lk_alive`, `gt`, frame counter (73), the frame's `time_precise()` (74) |
| 89 | test input: 27 = Esc for an open menu (`T.key`) |
| 86 / 87 | test only: the main graph's full redraws / strip shifts while the test input is on |
| 90..98 | **test input** (sandbox harness only): 90 = 1 turns it on, 91/92 mouse x/y in logical px, 93 mouse_cap (1 left, 2 right, 4 Ctrl, 8 Shift), 94 wheel, 95 next menu choice (picked at once; −1 = show the menu in the window), 96 menu counter, 97 menu text length, 98 frame counter |
| 1000 + i·256 | list entries before v7 (max 64) |
| 18000.. | text of the last menu (test input only) |
| 20000 + i·64 | preset i: n points, then t v c per point |
| 25000 + i·48 | preset i name: length, bytes (max 47) |
| 29000.. | command staging: 29000 name length, 29001.. name (delete); 29050 n, 29051.. points (save) |
| 100000 + i·700 + k·17 | before v7: link i's target value, formatted by the plugin, when the LFO output is k/40 (k = 0..40): length, then up to 16 bytes (service v4) |
| 140000 + i·20 | before v7: link i's base value as text: length, then up to 16 bytes (service v5) |
| 150000 | v7: the active project's LFO Makers: count, then their instance ids. A window whose id is missing for over a second is in a background tab: it says so and doesn't link |
| 200000 + i·256 | v7: list entries (max 512 in the project; a window lists its own, at most 64), layout below |
| 400000 + i·700 + k·17 | v7: link i's target values (as at 100000) |
| 800000 + i·20 | v7: link i's base value as text (as at 140000) |

List entry offsets:
- +0 track
- +1 LFO fx
- +2 fx
- +3 param
- +4 scale
- +5 name len, +6.. name bytes
- +126 range len, +127.. range bytes
- +250 lane
- +251 muted, +252 base 0..1 of the parameter's range (v5; v6 converts `mod.baseline`, which JSFX and some CLAP plugins keep in their own units)
- +253 the target is before the LFO Maker in the chain (v6)
- +254 link id (v7), +255 the LFO Maker's instance id (v7; the JSFX lists entries with its own id)

Saving a preset: the JSFX stages the points and sends command 5; the service asks for the name (`GetUserInputs` "LFO Maker: save envelope preset"), confirms a replace ("LFO Maker presets"), sorts, writes the file and republishes. Deleting: command 6 with the name; the service confirms. Loading is done by the JSFX from gmem (followed by `commit()`, so it is undoable).

Link maths (REAPER): value = mod.baseline + plink.scale · (source + plink.offset). Keys: `param.N.mod.*` and `param.N.plink.*` via TrackFX_Get/SetNamedConfigParm. In the UI scale is **Depth** and baseline is **Base**.

Mute (v5) sets the depth to 0 and keeps the depth in the project's ext state (`"WhooshLFOLink"`, `"<fx GUID>:<param>"`), so the link keeps modulating and the parameter rests exactly at its base; the service publishes the kept depth as the amount, and depth changes while muted go to the ext state. Turning `plink.active` off instead freezes the parameter at its last value, and setting the value of a parameter whose modulation has no active source makes REAPER drop its modulation altogether (all `mod.*` / `plink.*` keys gone), so the service never does either on a link it keeps. Unlinking clears `plink.effect` too.

## Starting and stopping the link service
**Maker Service (LFO Maker 1.3):** the link service now runs as a part of the shared Maker Service
(`tRoshan_Maker Service.lua`, a byte-identical copy of `Effects/Maker Kit/service/`; see the Maker Kit README). Its
first lines check the ext state `tRoshanMakers/part`: set means the Maker Service started it (clear it and run as
before); not set means a person, a toolbar button or a startup entry ran the action, so it starts the Maker Service and
ends. When the Maker Service action isn't in the action list (the LFO sandbox copies only this package's own scripts),
it runs on its own, so everything below and the test suite are unchanged. Stop (command 12) ends this part; the Maker
Service then ends the other parts too.

The service runs only when the user starts it (they don't want it running when they aren't using LFO Maker); without
it the window can't add or change links, while the links already made keep working (they are REAPER's own
parameter modulation).
- **Starting**: the window says how, in a callout in Destinations while the service isn't running (`!lk_alive`; test
  position 73): "Actions › Show action list, search “LFO Maker - Link service.lua”, Run". REAPER's Action List filter
  matches every word anywhere in the name, so "LFO Maker - Link service" would also find "…Start link service with
  REAPER.lua"; the `.lua` makes it unique (`t_service` checks it in the Action List). Add parameter is drawn as
  unavailable (test position 74; 70 only while it works) until the window can link. The preset menu's note gives the
  same steps. A JSFX can't open the Action List or run actions itself.
- **Stopping** (service v8): while it runs, the Destinations header shows "● Link service on" and Stop (test position
  72; Stop alone when the label doesn't fit). Stop sends command 12; the service acknowledges and returns from its loop,
  so it ends as when its action runs again (atexit: owner and touched cleared, toggle off). The window counts the
  service as gone at once (`lk_hbn = 0`).
- **Starting with REAPER is opt-in**: the action "tRoshan_LFO Maker - Start link service with REAPER.lua" (a toggle,
  off until the user runs it) adds or removes a marked block at the end of `Scripts\__startup.lua` in the resource
  folder, which REAPER runs at startup (the user's may already run other things, e.g. an update checker: those lines
  must survive). The service never asks and never writes that file. `Functions\LFO Maker autostart.lua` (shared,
  `dofile`d from the script's folder) does the work:
  ```
  -- LFO Maker: start the link service with REAPER (added by LFO Maker; to turn this off, run the action "…")
  do local c = reaper.NamedCommandLookup("_RS…") if c ~= 0 and reaper.GetToggleCommandState(c) ~= 1 then reaper.Main_OnCommand(c, 0) end end
  -- LFO Maker: end
  ```
  The command ID is the service's, found by its action name (`M.command`: `kbd_enumerateActions`, a name ending in
  ": <file name>"). The block does nothing when the action no longer exists (0) or already runs (running it again would
  stop it), so starting from it is a normal start, single-instance guard included. The file is read and written as
  bytes: adding appends the block (in the file's own line breaks; a missing file is created), never twice; removing
  drops only the block's lines, so the file is exactly as it was. A file that exists but can't be read is never
  written. The action's toggle state is set when it runs and by the service at every start (`M.show`, the block there
  or not), so with it on it shows on from REAPER's start; with it off and the service never run it shows nothing
  (reads as off). If the helper is missing, the service runs without it and the action says to reinstall.

## Undo
- Ctrl+Z restores envelope, step and preset-load edits (the @serialize data) and redo brings them back (`t_undo`, `t_undo2`).
- Knob edits are undone one gesture at a time: a drag (also a slow 2.5 s one, or a fine one with Shift), a wheel nudge and a double-click reset are each one undo step, and redo brings them back (`t_knob`, `t_undo2`).
- REAPER merges FX edits made within about a second into one undo step and saves that step's state once the second has passed. Undoing straight after an edit works, but an immediate redo then restores the state before the edit. Knob edits behave the same way. Ending the touch (`slider_automate(x, 1)`) or using `sliderchange` makes undo worse; keep `commit()` as it is.

## Sandbox test harness (`dev\`)
`sandbox.ps1` builds a throw-away portable REAPER, installs this repository's JSFX and link service where ReaPack
would, runs the tests in it and prints every check. It doesn't touch your REAPER or your projects. From the repository
root:

```
powershell -NoProfile -ExecutionPolicy Bypass -File "Effects\LFO Maker\dev\sandbox.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "Effects\LFO Maker\dev\sandbox.ps1" -Tests t_basic,t_knob
```

The first runs every test in `dev\tests` (about 16 minutes), the second only those. The script exits with 0 when every
check passed.

- **Needs**: REAPER 7 in `C:\Program Files\REAPER (x64)` (`-ReaperDir`), and in your REAPER resource folder
  (`-ReaperResource`, default `%APPDATA%\REAPER`) js_ReaScriptAPI (install it with ReaPack) and your license, which are
  copied into the sandbox at run time (never into the repository).
- **Each run has its own sandbox** under `%USERPROFILE%\AppData\LocalLow\LfoMakerSandbox\<date-time-pid>` (`-Root`):
  Low integrity, so it cannot write to your real REAPER folder, with Dummy Audio, started with
  `-newinst -noactivate`. Its `__startup.lua` runs `runner.lua` with the tests. Several runs can go at once, from one
  checkout or several: each stops only its own REAPER (by PID) and deletes only its own folder when it ends (`-Keep`
  keeps it). A run that was killed leaves its folder behind; delete it by hand.
- It answers dialogs as the tests ask (`T.answer`: each answer is used once, by the first dialog whose title matches;
  an unexpected dialog is cancelled after 8 s, a Yes / No message box, which has no Cancel, with No), logs every dialog
  when it first shows (`out\dialogs.txt`, `T.dialogs`), saves the screenshots they ask for (`T.shot`) to `dev\shots`
  (`-ShotsDir`; git-ignored), and warns if files of the installed package or `Scripts\__startup.lua` in your real
  REAPER folder changed during the run.
- The sandbox's `__startup.lua` runs the tests. The runner puts it back after each test if a test changed it
  (`t_autostart` changes it on purpose).
- Besides `out\result.json` at the end, `runner.lua` appends `out\progress.jsonl` as it goes (each test's start and
  end, every check and log line), so a run that hangs or crashes still shows how far it got. The Linux
  `reaper-sandbox` (`dev/sandbox.py`) uses it to report the checks that finished, name the test that was running and
  stop a shard whose test runs longer than `--stall` seconds.
- `-Jsfx` / `-Service` test other copies of the files (default: this repository's), `-Previous` another old-version
  fixture, `-BlockSize` / `-SRate` set the dummy device (default 1024 at 44.1 kHz = 23.2 ms blocks), `-TimeoutSec`
  (default 100 s a test), `-Env @{ NAME = 'value' }` extra environment variables for the sandbox REAPER.
- `-ExtraTests <folder>` adds the tests of a folder outside the repository (its `t_*.lua` and helpers are copied next
  to the repository's): without `-Tests` they run after the repository's, or name them in `-Tests`.
- **Local settings** (optional, never committed): `dev\sandbox.local.ps1` (this checkout; git-ignored), else
  `%LOCALAPPDATA%\LFO Maker dev\sandbox.local.ps1` (every checkout on the computer), else `-LocalConfig <file>`;
  `-NoLocalConfig` skips them. See `sandbox.local.example.ps1`: extra files and environment variables for the sandbox,
  and a **focus guard**, a hook that hands the keyboard focus back to your program if a sandbox window takes it (REAPER
  starts with `-noactivate`, but the FX windows the tests open can still come to the front). Without one, a test run
  can take the focus from what you are typing.
- The sandbox's reaper.ini sets `audiocloseinactive=0`: when another program is in front, REAPER would otherwise close
  the (dummy) audio device and every output would freeze, so audio tests failed depending on what you were doing
  meanwhile. It also turns off the new-version check (`verchk=0`), whose dialog would wait at startup.
- `fixtures\lfo_maker_v3.jsfx`: the LFO Maker as saved before Sync, Slew and Steps (state v3, 138 sliders), installed
  next to the current one for `t_lanes`' upgrade test.
- `probe\probe.jsfx` (installed into the sandbox's `Effects\Probe`, gmem "LfoProbe") records, every block, a linked slider at the block's start and at its last sample (`slider_next_chg`): the sample-exact view of what REAPER's link does. `probe_range.jsfx` is a JSFX target with a 0..100 slider. `tests\probe_lib.lua` (`P.add`, `P.link`, `P.start`, `P.stop`, `P.at`) wraps them.

### Tests (`dev\tests\t_*.lua`)
- `t_basic`: compiles (the outputs move), 214 parameters, Timeline by default, state v4, the window opens and the test input reaches it.
- `t_undo`, `t_undo2`: undo / redo of envelope and step edits (click, drag, menu shape, step painting) and of a knob nudge with the wheel.
- `t_knob`: knob drags: a vertical drag turns a knob (up = more, 220 px for the whole range; down = less), Shift makes it fine (900 px), a slow drag works too, a double-click restores the default, and undo / redo take each drag or reset back and bring it back.
- `t_follow`: Follow mode with a test tone plugin it writes into the sandbox (`Effects/LfoTest`): range mapping in dB, gain, floor, release, duck, sidechain on 3/4, audio pass-through, stash. `g_follow` (not in `--all`) records the frames for `docs/media/demo-follow.gif` and `mode-follow.png`; `dev/make_follow_gif.py` builds them. `g_media` (not in `--all`) records the README's pictures (`hero-overview.gif`, `demo-linking-workflow.gif`, `fx-control-side-by-side.png`, `ui-anatomy-labeled.png`, `ui-all-lanes.png`, `link-service-off.png`) with ReaEQ and ReaDelay beside the window; run it with `SANDBOX_SCREEN=2700x1400x24` (room for three windows) and build them with `dev/make_media.py <shots dir>`.
- `t_steps`, `t_slew`, `t_sync`, `t_presets`, `t_links`, `t_lanes` (copy / paste / reset and the upgrade from state v3).
- `t_stall` (probe): a blocked main thread leaves every block's linked value exact; with a stand-in service that goes quiet (0.8 s, 2.5 s, 7 s, as during a window drag on Windows) the playhead stays on the audible position and the window keeps counting the service as running.
- `t_timing` (probe): stopped hold at the cursor, no stale first block, values at the block's end (error 0), the same value from different play positions and after a far seek, no jump on a rate change, MIDI restart at the note's sample.
- `t_xrate` (probe): exact rate modulation on the timeline: three LFOs modulating one another's rate in a loop (a slewed Random, a sine, a triangle) give the same values from two play positions, from 1000 s and 1001 s, and at 8500 s (past the first 4096 checkpoints), synced lanes too (1200 s); the stopped preview starts at the value the audio waits at (1.3 s and 1000.3 s); right after a change, with the cursor far ahead of what the audio thread has filled, the window keeps drawing (≥ 12 frames a second; it used to walk there itself and froze) and its preview is then exact; the live history = the audio at the same project time after a far seek; normal playback < 2 ms a block; a seek to 4000 s while playing within 25 % of a block, also right after a change (then exact once filled). The audio thread publishes its state and longest block with gmem 80 = 1.
- `t_honest`: a 0..100 JSFX target keeps its base, Clips · Fit, 1 block late · Move LFO up (the links follow), the speed badge.
- `t_plumb`: single service, commands reach the plugin they meant after FX moves (ids), a copied LFO Maker gets its own id, a background project tab.
- `t_autostart`: starting with REAPER is opt-in, on the sandbox's own `__startup.lua`: the service starts without a question and never writes the file; the action adds the block after the file's lines (kept byte for byte), never twice, removes it (the file exactly as it was), adds it back, creates a missing file and shows its state (the service shows it too); the block starts the service, leaves a running one alone and, with another copy running, stops with the single-instance message; the file is put back.
- `t_service`: without the service the callout shows the steps and Add parameter is unavailable; with it (v8) the header shows it's on with Stop; Stop ends the service as its action would (toggle off, owner cleared, no heartbeat), the callout comes back and a link keeps moving its parameter; the window's Action List search finds only the service.
- `t_menu`: menus are drawn in the window: the waveform keeps moving while one is open, an item click picks it, a greyed item does nothing, a click outside closes it without reaching what is under it, Esc closes it, a submenu opens beside its name.
- `t_rail`: clicking through four LFOs of different speeds leaves the rail alone (no row redrawn live, in all lanes or stopped); the graph follows the selection.
- `t_mod`: Modulate LFO, offset / depth / rate in the audio and in the window, the row's amount / mute / remove, the chip, a source that is off, the stopped preview, Remove LFO, New LFO.
- `t_dest`: one LFO at first, Add LFO, off (output 0) / on, a touched knob added in one click, Add parameter learning the next knob (two parameters on one LFO), Depth ±100 %, Base, mute (rests at base, depth kept) / unmute, ×, Remove LFO (unlinks what it drove). It simulates a touched knob by writing gmem 10..15 as the service would. Tests that use LFO rows 2.. show them first with `T.add_lane()` (Add LFO).
- `t_ui` takes screenshots of both views (one lane: timeline, hover readout, used lanes in the rail, envelope point, steps hover, playing in sync; all lanes: stopped and playing) and of a tooltip; it checks the Wave pictures, the seed die, click / double-click / knob editing in all lanes, that switching views leaves the mode alone and that playing only scrolls the graph (no full redraws in 7 s, gmem 86/87), and checks the window keeps ≥ 20 fps live, while dragging, in all lanes and while playing (the sandbox's JSFX UI runs at ~21 fps either way).
- Polling tests (`T.sample`, `t_sync`'s fit) see one value per block: keep what they measure slow next to the block length (`t_sync`'s far seek uses 1/8, not 1/16 at 90 BPM); exactness is `t_timing`'s job.

### Writing tests
- A test file returns `function(T)`; `runner.lua` runs the files one after another in a defer loop (`T.sleep` and `T.wait` yield) and removes every track after each. `T.check(name, ok, detail)` records a check; `T.log` a line.
- `T.add_lfo(tr)` adds the LFO Maker by its ReaPack path (`T.JSFX`); `T.SERVICE` is the installed link service (`reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)` registers it; run its command to start / stop it). A test that starts the service stops it at the end. `T.TOGGLE` is the start-with-REAPER action, `T.STARTUP` the sandbox's `__startup.lua`.
- Tests drive the window through the gmem test input. JSFX reads the real cursor (`GetCursorPos`), so posted mouse messages can't aim, and the real mouse is never moved. `T.ui_on()` / `T.ui_off()`, `T.ui_move(x, y, cap, wait)`, `T.ui_click`, `T.ui_rclick`, `T.ui_dclick`, `T.ui_drag(x0, y0, x1, y1, steps, cap)` (cap 9 = with Shift), the wheel is gmem 94, `T.ui_menu(id)` picks the next menu's item, `T.key(27)` = Esc.
- Tests don't hard-code coordinates: while the test input is on, the window publishes where it drew each control with `tpos(id, x, y)` at gmem `19000 + id·2` (logical px). In `runner.lua`: `T.pos(id)`, `T.click_id(id)`, and `T.g(f, v)` (a point in the graph, f across, v up).
  - ids: 189 an open menu, 190 + i its item i, 159 the Modulate LFO panel, 160 + row·3 + k its toggles, 0–7 rail rows, 10–14 mode icons, 15 sync, 16/17/18 Free / Timeline / MIDI, 19/20 one lane / all lanes, 21/22 graph top-left / bottom-right, 30 + k setting k (the centre of a knob or of a pick-one row), 24 Add LFO, 25 top bar On / Off, 26 speed badge, 27 background-tab notice, 50 + k the chip of what modulates the LFO's rate / depth / offset, 80 + L an LFO's on / off switch, 70 the destinations' add button (while it works; 74 while it's unavailable), 71 Modulate LFO, 72 the link service's Stop, 73 the callout that says how to start the service, 100 + row·4 + (0 on / off, 1 depth or amount, 2 base, 3 ×) a destination or modulation row, 140 + row its fix (Fit / Move LFO up), 23 a quiet spot; ids of what isn't drawn (hidden LFOs, missing rows) are published as −1 (the hint line; `away()` in `t_ui`)
  - Controls that aren't drawn aren't republished; `t_ui` checks that the all-lanes view hides the graph by writing −1 to gmem 19042 (graph top-left) and seeing it stay.
- `T.ser(tr, k)` takes the k-th **JSFX** on the track (0 = first), not the FX index. `T.env` / `T.seq` read a lane's envelope / steps from it.
- `T.answer(title, value)` answers the next dialog whose title contains `title` (text, or `button:Yes`), once; write it before what shows the dialog. `T.dialogs(title)` counts the dialogs whose title contains `title` shown so far (to check that one did or didn't show). While a script's message box is open no other script runs, the runner included: it continues once the harness has answered. `T.shot(name, title)` saves a screenshot of the sandbox window whose title contains `title`.
- Undo tests pause about 1.5 s after an edit, like a person would: REAPER merges FX edits made within about a second.

## EEL2 / JSFX pitfalls learned
- Parenthesise ternaries in assignments and branches; use `while ( cond ? ( ...; 1 ) : 0 );`.
- No scientific notation: `1e30` is a syntax error; write `1000000000`.
- Functions must be defined before the code that calls them (single pass), including functions called from other functions.
- **Variable names are case-insensitive**: `ry` *is* `RY`. A rail loop using `rx/ry/rw/rh` overwrote the row arrays `RY/RH` (now `ro_x/ro_y/ro_w/ro_h`), and the envelope / steps live marker's `lt = …` overwrote the links-per-lane base `LT` (an old bug, now `ltm`). Before adding a top-level name, search for it case-insensitively; function `local()`s and parameters are safe.
- **That includes function parameters and locals**: `function f(L) local(l)` makes `L` and `l` one variable, so the parameter is overwritten (it broke `md_drop` and `md_ser`). The same goes for a local and a global: a local `sw` in `a_xdesc` made `slider(SW + l)` read the outputs (the sims' cache key changed with every block), and `lane_prev`'s `sw` / `sy` and `hs_ext`'s `sw` read the wrong sliders for sync and slew (fixed). Check every new function's parameters and locals case-insensitively against everything its body uses.
- `slider(n)` and `slider_automate(slider(n))` work past 64 (211 sliders here; REAPER allows 256).
- **`str_getchar(s, i, 'C')` is a *signed* char** (uppercase only means big-endian); use `'uc'` for unsigned bytes. The old `after_sep()` never matched "›" because of this; fixed.
- `gfx_showmenu` is modal: the window doesn't draw while its menu is open. Use the in-window menus (`pm_open`). Its id rule, kept by `pm_open`: ids count only selectable items: separators (empty fields) and submenu parents (`>`) take no id, greyed items (`#`) do; `<` marks the last item of a submenu.
- `get_host_placement()` returns the track index.
- @gfx runs concurrently with @block, so use separate variable names (`b_*` in @block).
- gfx_ext_retina: draw in logical coords × `sc`. The kit's helpers scale by `UIS`, so @gfx sets `UIS = sc` each frame.
- REAPER's anticipative FX processing runs @block ahead of the play position (≈160 ms in the sandbox) and in bursts, so `TrackFX_GetParam` of an output is ahead of `GetPlayPosition2`, and a playhead drawn from the audio time jitters. That's why the window uses the display clock.
- Windows holds REAPER's deferred scripts (and can hold plugin windows) while any window is dragged or resized. The audio and the links are unaffected (@block, plinks), but the service's heartbeat and audible position stop: a service with an owner id (gmem 2, cleared when it ends) counts as running for 30 s without a heartbeat, and the playhead extrapolates its last reading.
- `gfx_blit` of an offscreen image: set `gfx_mode = 2` (ignore source alpha) unless the image's alpha channel is meaningful; draw opaque strokes into it (partial-alpha segments double up at the joints).
- Functions and variables can collide in readers' heads: the plot helpers are `pbx`/`pby` because `bx` is a header variable.
- A control that moves during the frame can catch the same click twice: clicking "all lanes" moved the mode icons under the pointer and switched the lane to Random. `sbtn()` clears `click` when it fires; do the same for any new control that changes the layout.

## Measured REAPER facts (sandbox, REAPER 7.83)
- Parameter modulation is evaluated once per audio block (also confirmed by REAPER staff). JSFX, VST3 and CLAP targets are ramped across the block to the new value at its last sample; VST2 targets step.
- A target after the source follows with no delay when the source computes its value for the block's end; a target before it adds one block.
- With REAPER's own LFO on the same parameter the two add, and the result is clamped to 0..1. One plink per parameter; plink is linear (scale and offset); same FX chain only.
- `mod.baseline` is in a JSFX slider's own units (and some CLAP plugins'); turning `mod.active` on resets it to the range's minimum.
- Setting a parameter's value while its modulation has no active source makes REAPER drop the modulation; `plink.active = 0` freezes the parameter (so mute = depth 0, the depth kept in ProjExtState).
- REAPER hides the floating FX windows of background project tabs.
- `TrackFX_GetNamedConfigParm` costs 0.13–0.29 µs a call, so scanning every parameter every 2 s is negligible.
- `TrackFX_CopyToTrack` (moving the LFO Maker) keeps its links working.
- Defer scripts run about every 30 ms. A render uses its own block size, so its blocks can differ from playback's.
- While a script's message box (`reaper.MB`) is open, no other script's deferred function runs.
- A script action's named command ID is `RS` + a hash of its path under `Scripts`: the same in the sandbox as in a
  real REAPER. `AddRemoveReaScript` of an already registered script returns its existing ID. `kbd_enumerateActions`
  walks the main section's ~4,400 actions in under 2 ms; a script's name there is "Script: <file name>".
- The generator in EEL2: `a_g_step` + `a_g_val` about 0.6 µs, `a_g_align` + `a_g_val` about 2.2 µs (any mode).
- A script's gmem is attached to one namespace at a time: the probe helpers attach to "LfoProbe", so a test that reads the LFO Maker's gmem after them attaches "WhooshLFOLink" again (`t_xrate`'s `g` / `gw`).

## Design principles (keep them)
- Minimal: a new LFO Maker shows one LFO; "+ Add LFO" for more; clear space for clarity.
- One LFO drives many destinations; adding, removing, muting and switching an LFO off are one click.
- Labels where an icon alone is unclear; icons where they are obvious. Borders are fine.
- No wasted padding: every part stretches to fill the window.
- Calm colours: muted lane colours of equal weight; amber only for things that need attention.
- Smooth, continuous waveforms (no jitter, no paging); what you see is what you get, and what is coming is shown dimmed.
- The relevant parts in front: the selected LFO's graph and destinations; all LFOs on one time line when you want them.
- Stable while you browse: selecting an LFO changes the graph, never the rail (no re-zoom, no redraw).
- Nothing freezes: menus and panels are drawn in the window, so the waveforms keep moving while they are open.
- Values visible: the LFO's value, the parameter's value in its own units, the effect of each modulation.
- Honest about limits: clipping, chain order, update rate, a background tab, a service that isn't running.
- Accurate (one clock, exact on the timeline) and open to experiments (LFOs modulating LFOs).
- No regressions: every change runs the whole sandbox suite.

## Open items / ideas
- Mouse gestures are tested through the sandbox's test input (the same code paths as the mouse), not by hand: envelope add/drag/menu, step painting and patterns, knob drag (normal, fine, slow), double-click and wheel, lane copy/paste/reset, trigger and sync icons, preset menus and hover readouts, rail click / double-click, knob editing in all lanes, the Wave pictures, the seed die and the whole destinations panel (with a simulated touched knob). Recompiling a running instance (Edit… / Ctrl+S) is only tried by hand.
- After installing a new service version, run its action twice (stop, start). Run only one service.
- MIDI CC output (14-bit, sample-timed) for cross-track / MIDI-learn targets: only if needed (see "Modulation between LFOs").
- Link service support for take FX and containers.
- The graph's target-value labels and readouts need the link service v4 and a linked parameter; the values are the nearest 2.5 % step of the lane output.
- Possible features:
  - more lanes / dynamic lane count
  - step presets
  - per-step glide / probability
  - a "Sync" mode for MIDI-triggered lanes that quantises the restart to the grid

## Starting a new session
A first prompt for a coding agent: "I'm continuing development of LFO Maker, a REAPER JSFX
(`Effects/LFO Maker/lfo_maker.jsfx`) and its Lua link service; read the "Code structure" and "EEL2 / JSFX pitfalls
learned" sections of `Effects/LFO Maker/dev/README.md` first, and the other sections the task needs. Next task: …"
