# MIDI Maker – developer notes

How MIDI Maker 2 works inside and how to test it. Read this before changing the JSFX.

## What it is
- **JS: MIDI Maker**: a MIDI generator (no audio pins). Held notes become a pool of notes in key; a rhythm engine
  (note-value generator or 16-step grid) says when; a walker (shape) picks which; harmony, dynamics, glitch and four
  CC slots shape the result. Built on the shared Maker Kit (`Effects/Maker Kit/`); accent `0x8d8cf7`.
- 2.0 is a rewrite of the 1.x Key/Chord/Arp/Feel device. Sliders were renumbered (1.x projects load with 2.0's
  defaults); `@serialize` reads the 1.x block (`ser_v` 1) into scratch so old projects open cleanly.
- Steps runs a separate bar of 16 written pitches, with its own transpose, root and scale. The editor switch leaves the Generator grid intact.
- The standalone JSFX needs no Lua scripts or background service. Tests and the web accessibility bridge use the opt-in `tRoshanMIDIMaker` gmem namespace.

## Files
| File | Role |
|---|---|
| `midi_maker.jsfx` | The plugin and the ReaPack package (version, changelog, `provides:`) |
| `maker_kit.jsfx-inc`, `maker_undo.jsfx-inc` | Byte-identical copies of `Effects/Maker Kit/` (`.agents/sync-maker-kit.sh`; never edit here) |
| `dev/ui_test.lua` | UI + MIDI regression including direct editor (~3 min) |
| `dev/gif_scenario.lua`, `dev/make_gifs.py` | Records and assembles the docs GIFs |

## Development workflow
1. Edit on a branch. Kit changes go to `Effects/Maker Kit/`, then `bash .agents/sync-maker-kit.sh`.
2. `reaper-sandbox --jsfx "Effects/MIDI Maker/midi_maker.jsfx" --shot md` compiles it and takes a screenshot. A compile
   error shows as text in the window.
3. `reaper-sandbox --script "Effects/MIDI Maker/dev/ui_test.lua" --shots-dir /tmp/mdui --sheet sheet --timeout 500`
   runs the regression. Review `sheet.png` (every page is shot), not each shot.
4. Bump `//version:` and replace `//changelog:` lines; run `reaper-check`.

### Standalone pilot

Run the following command at the repository root to build a single file for a separate installation.

```bash
python3 "Effects/MIDI Maker/dev/standalone.py" /tmp/midi-maker
```

Copy `/tmp/midi-maker/MIDI-Maker-Pilot.jsfx` into the REAPER resource directory's `Effects` folder. This export has its own FX browser name and filename. It combines the two Maker Kit initializers with the plugin's initializer in import order. The parameter list, serialization, audio processing and graphics come directly from the ReaPack sources.

For an isolated test, copy a portable REAPER runtime to a temporary directory, put the file in its `Effects` folder and run the same regression against that copy.

```bash
reaper-sandbox --reaper-dir /tmp/midi-maker/REAPER \
  --script "Effects/MIDI Maker/dev/ui_test.lua" \
  --env MIDI_MAKER_TEST_FX=MIDI-Maker-Pilot.jsfx \
  --shots-dir /tmp/midi-maker/ui --sheet sheet --timeout 500
```

## Parameter layout (param index = slider − 1)
See [the 71 parameters](../docs/REFERENCE.md#parameters). Keep sliders 1–68 in v2.3 order. `NSL` remains 68 for the Generator. Slider 69 selects the editor. Sliders 70 and 71 hold the Steps root and scale. The legacy rhythm selector at 23 controls Weighted or Grid within Generator.

The Maker Kit accepts 64 slider entries. MIDI Maker mirrors sliders 65–71 in `MU_TAIL` around UI gestures and restores them after undo, redo or A/B. Snapshots contain 346 values each, covering the 64 sliders, `SG` (96 Generator grid values), `CSC` (12 custom scale entries), `DG` (97 direct bar values), `MU_TAIL` (7 sliders) and `MKEEP` (70 mood and protection values).

### Preserving edits across moods

`mi_watch_edits` compares current sliders and generator grid data with the last observed values before and after each UI gesture. This captures changes from host controls as well as native widgets. `MKEEP` tracks the selected mood, its checksum and edited fields in undo and A/B snapshots. On load, nondefault settings count as edits. The v5 data layout is unchanged.

`mi_mood` builds a proposed preset in `MPLAN`. It applies changed values once, skipping protected controls entirely. Notes protects Harmony On and Voices, and edited generator grids survive Gated and Ratchet. Applying a mood or recalling a snapshot refreshes the comparison values without turning preset choices into manual edits.

## Threads
- `@block` owns the engine: functions `a_*`, globals `a_*`, `g_*` (rhythm), `sh_*` (walker), `prog_*` (chord changes),
  `po_*` (pool), `q_*` (queue). `@gfx` never calls an `a_*` function (EEL2 function locals are shared between threads).
- Pure helpers used by both threads (no locals that keep state): `mi_lfo`, `mi_shape_idx`, `mi_val_beats`,
  `mi_step_beats`, `mi_lfo_beats`, `mi_glitch_beats`, `mi_stack_steps`, `mi_step_snap`. The UI has its own scale tables
  (`mi_ubuild` → `UINS`/`UFLR`).
- UI → audio: the window keyboard pushes `(status, note, vel)` into the ring `AUDQ` (64; `aud_w` by the UI, `aud_r` by
  audio); **Panic** bumps `mi_panic_req`; sliders; the step lanes and `CSC` in memory.
- Audio → UI (read only): `INON`/`OUTON` (held input / sounding output per pitch), `UPO`/`upo_n`/`upo_home` (the
  pool), `WHY` and `why_w` with `ONBEAT`, `ONGATE` and `ONRUN` (emitted notes), `TR_*` and `tr_w` (Harmony readout),
  `a_now_s`/`a_now_b`/`a_now_tp` (playhead clock),
  `a_lfo_v`/`a_lfo_g`, `PH`/`ph_n`/`prog_deg` (chord changes), `a_step_i`, `CCV`, `a_root`, `a_run`, `a_alive_t`.

## Engine (`@block`)
Per block:
1. Transport start/stop → panic sounding notes; on stop forget item-held (not latched) notes; realign
   (`a_need_start = 0`). A jump while playing, Panic, or a change to the timeline key (rhythm source, step rate, repeat,
   seed) also realigns; a seed change reseeds.
2. Collect input (window keyboard first, then `midirecv`), then merge input events and rhythm ticks in time order:
   input at an offset goes before a tick at the same offset, so a chord on the grid is heard whole.
3. `a_need_start >= 0` → `a_gen_start(beat)`: stopped and idle, the free clock `a_fb` is reset so beat 0 is that note.
4. `a_cc_block` sends the continuous CC sources (once a block, only when the value changes); `a_flush` sends due queue
   entries.

### The random stream
`a_rnd()` is Park–Miller (`x = x·16807 mod 2³¹−1`) in exact doubles, so a seed replays bit for bit. **Every** random
choice of the engine uses it (UI-side randomness such as Roll uses `rand()`). `a_reseed()` starts it from slider 33.

### Clock and rhythm
- `g_next` is the beat of the next tick. `a_tick(b, off, dry)`: repeat boundary (reset if a new block of `Repeat` bars
  started), chord change (`a_prog`), then:
  - **Generator**: a triplet in progress continues; else `a_pick_len(b)` draws a value among those whose grid `b` is
    on, weighted by sliders 24–27; a triplet (chance slider 28) needs `b` on the grid of `2 × value`. Density draws
    whether it sounds; shuffle delays odd 16ths/8ths.
  - **Grid rhythm**: `k = ⌊b / u⌋`, `p = k mod steps`. A note step counts following ties for its length, draws its chance,
    passes velocity, pitch and repeats to `a_event`.
- `a_gen_start(bt)`: snaps to the 1/16 (or step) grid, allowing 0.04 beats of lateness. With Repeat on it resets to the
  block start and runs `a_tick(…, dry = 1)` up to `bt`, so a seek mid-loop plays exactly what that bar always plays.
  `dry` draws the same random numbers but queues nothing.

### Direct bar (`slider69 = 1`)

`a_direct_tick` uses an independent four-beat loop at 1/16 resolution. The clock rounds to the nearest sample, deferring a tick rounded to the next block to offset zero there. This leaves v2.3 boundary handling unchanged. The direct path bypasses the Generator walker, harmony, swing, humanization and generated controllers. It draws random numbers only for notes set below 100% chance, repeating from the seed at each downbeat. The newest key supplies the channel when Out Channel is Same.

The pre-scale pitch is `DP[step] + DX[0] + newest_held_note - 60`. Both the audio thread and UI preview use `mi_step_snap(pitch, root, row)` with root from slider 70 and row from slider 71 minus one. The helper clamps to 0–127, then returns that pitch for row −1 (As written) or finds the nearest valid pitch in rows 0–39, breaking ties downward. Only immutable preset rows are shared. Generator keeps its own root, scale and Follow or Fixed mode on sliders 1–3, including Custom at row 40. Changing the Steps scale leaves `DP` intact.

A stopped edit queues a 180 ms preview using private status `256 + step` with a zero-based step index. `AUDINFO` preserves the written pitch, transpose and encoded root and scale for the explanation. Input collection copies these fields into `IN_AUD`. The audition uses C4 as its anchor and ignores chance and repeats. **Hold C4** uses regular input messages.

When switching editors the queue drops pending generator events, then sends note-offs. On entry, channels with generator-owned sustain, volume, expression or pitch bend are restored to 0, 100, 127 or center respectively. A later external message of the same kind takes ownership back. On return, cached per-slot CC values are invalidated.

### One generator event (`a_event`)
`a_pool()` → `a_walk()` (shape index, direction, Home / Stray / Jump) → step pitch (`a_shift`) → `a_harmony()`
(note count from Notes: stacked voices, or chord tones `CPC` above the note in Your chord mode; Spread, Flux; sorted,
clamped, deduped into `CT`) → velocity (level or level × held velocity, LFO,
random, step velocity) → length factor (level, LFO, random; 0.03..4) → humanize and per-voice scatter `CTD` → glitch
draw → per-note CC slots (`a_cc_note`) → history `LNH` for Reverse → queue: a glitch burst (`nh` hits of `s` beats,
style per hit) or `rep` repeats of the event, each through `a_emit` (note-on/off pairs + trail entries).

### Scale math
- Degree of a note: `rel = n − root + 120`, `oct = ⌊rel / 12⌋`, `D = oct · N + FLR[rel mod 12]`; `a_off` = semitones
  above that scale note. Note of a degree: `root − 120 + ⌊D / N⌋ · 12 + SCL[D mod N]`. (`+120` keeps negative degrees
  safe for the Down/Around ranges.)
- `a_shift(n, d)`: degree + d, offset kept (chords, step pitch, chord changes, Flux). `a_snap(n)`: nearest, ties down.
- Custom scale: row 40 of `SCL` is rebuilt from `CSC` by `a_build`; the built-table key includes the 12-bit mask.

### Output queue
- 500 entries (`QT` absolute sample time, `QM1..3`, `QS` serial; serial 0 for pass-through, −1 for generated CC and bend). Sorted per block by
  time, note-offs and CCs before note-ons at the same time.
- `ACTSER[ch · 128 + pitch]` holds the serial of the sounding note; a note-off is sent only if its serial matches, a
  note-on over a sounding pitch sends an off first. This makes overlaps (length > 100%), glitch bursts, ratchets and
  Panic safe: no hanging or prematurely cut notes.

### Note decisions and live feedback

The audio thread builds each decision in `AWY`. When a note-on enters the queue, `QWHY` keeps its own copy of fields 4–31. Queue compaction moves the corresponding decision with each pending attack. After `midisend`, `a_flush` records the actual send time, pitch, velocity and channel in fields 0–3, copies the rest into the 64-entry `WHY` ring and advances `why_w`. Cancelled events leave no history. Each sounding voice or repeated hit gets a separate entry.

| Record fields | Values |
| --- | --- |
| 0–7 | Seconds, pitch, velocity, zero-based channel, mode (0 Weighted, 1 Grid, 2 Steps, 3 stopped preview), step, held key, root |
| 8–15 | Scale row, written or picked pitch, transpose, shape, choice, jump, Grid shift, pitch before snapping or harmony |
| 16–23 | Voice index and count, glitch, hit index and count, chord degree, chord input, direction |
| 24–31 | Home, planned gate in seconds, chance or density percentage, ties, beat, stack, pool index and size |

The same ring index stores three more values before `why_w` advances. `ONBEAT` holds the actual onset in beats, `a_b0 + off * a_bps`. It includes shuffle, timing variation, individual voice delays and the sample offset. `ONGATE` converts the planned gate to beats at the send tempo. A retrigger or Panic can shorten the sound. `ONRUN` stores `a_phrase`, which advances on every `a_gen_start`. Comparing phrase IDs keeps previous runs out of the live bar after a restart or seek.

`a_skip` records a gap separately with its time, beat, mode, step, percentage and reason (1 Chance, 2 Density, 3 Tie, 4 Rest). `mi_live` prepares the browser text for the latest pitch, gap or input prompt. A newer skip can replace the timing readout in the wide roll while it follows playback.

## UI thread (`@gfx 980 620`)

Both editors share `mi_header`, `mi_toolbar`, `mi_roll` and the Scale dialog. Portrait uses 390 × 694 logical pixels when `gfx_h > gfx_w`. Wide uses 980 × 620 plus `mu_pad`, the extra logical height available at the current width. The roll absorbs that height while the keyboard, tabs and controls move down. Steps shows a row of 16 cells or two rows of eight in portrait. `mu_pick` is the selected step and `a_step_i` follows playback. Selection alone leaves the undo stack untouched.

### Roll data and selection

- `mi_review` scans up to 64 emitted notes newest first, retaining only the active editor. It copies `WHY` to `MU_HISTORY` with parallel `MU_WHEN`, `MU_LENGTH` and `MU_PHRASE` arrays. A stopped audition uses its step index times 0.25 for placement.
- `mi_plot_data` prepares one bar of events from the current phrase. Generator uses the project bar length during playback. Steps spans four quarter notes. Dim events ahead of the live playhead come from the preceding bar of that phrase. `mi_pitch_lanes` keeps every displayed pitch and adds intervening scale notes when space permits. The velocity lane shares the beat axis.
- When idle, `mi_plan_steps` builds Pattern from the stored bar at C4, including ties, repeats, gate, velocity, transpose and scale. Zero-chance notes appear dim. Selecting a block sets `mu_pick`. Generator uses `mi_example` to illustrate the shape over four beats at C4 or with a sample chord, using Grid or the highest straight note weight. In weighted mode `mi_example_hit` distributes the selected density evenly. The illustration uses deterministic choices and caps the display at 64 hits and voices. Both previews use UI scratch memory and leave the audio random stream and played history untouched.
- Clicking a played note calls `mi_pin` with its history index. **I** takes a fresh copy and pins the newest note, or releases an existing pin. While pinned, only the UI copy freezes. Left increases the index to select an older note, Right decreases it to select a newer note and **R** refreshes the copy. **Resume**, Enter or **Esc** returns to the live view. `mi_roll_status` uses `mi_describe` to explain the selected note from the recorded values.
- **V** toggles `mu_big`, expanding the roll into the control area while keeping the keyboard and Generator tabs. Selecting a Generator tab restores the controls. **X** switches editors. **K** opens Scale, Left and Right change presets there, the bracket keys change the root and **Esc** closes it. Generator note chips in `mi_presets` start from `UINS`, edit `CSC` and select Custom on both layouts.

### Generator controls

- `mi_input_choice` exposes slider 4 once beside Scale, in both Generator layouts. `mi_mark` draws the colored tab and roll icons. `mi_tab_lit` uses the pinned event for the pitch, harmony, rhythm and glitch marks when inspecting a note. Controls on all eight wide pages fit 160 logical pixels at y=432 plus `mu_pad`, leaving 268 pixels plus `mu_pad` for the one-bar roll.
- `mi_tabs` draws all eight Generator pages in one row or two rows of four. Keys **0–7** map to Moods, Notes, Harmony, Rhythm, Grid, Dynamics, Glitch and CC Out. The saved `mu_page` values stay compatible with old projects. Values 0–6 select Notes through CC Out and 7 selects Moods (`mi_page_play`), the default for new and pre-v3 serialization data.
- The filled tab shows selection. `mi_tab_lit` underlines Notes, the active rhythm source (23), Harmony when enabled (13), Dynamics with LFO depth (42 or 45), Glitch with nonzero chance (48) and CC Out with an assigned source (52, 56, 60 or 64).
- Wide Generator places `KB_*` below the roll and `TB_*` above the detail page. Grid computes `SGX`/`SGW` and its five lane positions in `mi_page_steps`. CC Out uses four horizontal rows from source through range to live output.
- Portrait Generator uses `mi_phone_generator` for Moods, `mi_phone_page` for detail pages and `mi_bar_piano` for the keyboard. `mu_ph_cell`, `mu_ph_len` and `mu_ph_cc` select the Grid cell, Dynamics target and CC slot. Each detail page has a short explanation.
- `mu_lock` bits 0–4 protect Notes, Density, Range, Swing and Length from `mi_mood` and `mi_roll_play` and have been saved since `ser_v` 4. `UMG` holds 80 values derived from `#mu_mg` for the mood pictures. `mi_sum` fingerprints sliders and steps so an edited mood gets an outline. Knobs use `mi_kn` with IDs `1000 + slider`. `UKLO` and `UKHI` bound typed values in `mi_te_apply`.
- Rhythm and Glitch share the main roll. Dynamics retains its small LFO previews and Harmony uses `TR_*` for recent note names.
- Shape cards draw `mi_ui_idx` (the shape and direction over a 5-note pool), so they change with Direction.
- Fill: `mi_fill_apply` lights the `round(fill × steps)` steps with the lowest rank `SFR`; Roll re-ranks (strong beats
  favoured) and redraws the other lanes.

## Memory map
| Addr | Contents |
|---|---|
| 100 / 600 | `SCL` 41 × 12 scale intervals / `SCLN` notes per scale |
| 650 / 670, 690 / 710 | `FLR`/`INS` (audio), `UFLR`/`UINS` (UI) |
| 730 | `CSC` custom scale flags (12) |
| 800 – 895 | steps: `SG` rhythm, `SCH` chance, `SV` velocity, `SPP` pitch, `SRP` repeats, `SFR` fill rank (16 each) |
| 900 – 996 | Direct bar state, pitch, velocity, chance, repeats and gate (`DG DP DV DC DR DL`, 16 each), plus transpose (`DX`) |
| 1000 – 1231 | held notes `HN_U`, `HN_P`, `HN_CH`, `HN_ORD`, `HN_DN`, `HN_VEL` (32 each) |
| 1300 / 1400 / 1500 | `HS` held sorted / `PO` pool / `UPO` pool copy for the UI |
| 1600 / 1620 / 1640 | `LNH` last notes / `CT` chord / `CTD` voice delays |
| 1660 / 1670 / 1680 / 1700 / 1710 | `CCL` last CC sent / `CCV` for the UI / `PH` chord history / `UTMPA` audio scratch / `CPC` chord tones |
| 2000 – 4899 | queue `QT`, `QM1`, `QM2`, `QM3`, `QS` (500 each, 600 apart) |
| 5000 | `ACTSER` 16 × 128 sounding serials |
| 7100 / 7300 | `OUTON` / `INON` per pitch |
| 7500 – 8649 | block input `IN_O`, `IN_1`, `IN_2`, `IN_3` (250) |
| 8700 / 9000 | `AUDQ` window keyboard ring / `DUE` |
| 9600 – 11055 | trail ring `TR_T`, `TR_P`, `TR_L`, `TR_V`, `TR_F` (256) |
| 11200 / 11300 / 11400 / 11500 / 11600 | `MU_ROLL` / `UTMP` / `UKLO` / `UKHI` / `UDEF` |
| 11700 / 11800 | Mood glyphs / extended slider snapshots |
| 11816 / 11832 / 11848 / 11864 | Last generator-owned sustain, volume, expression and bend by channel |
| 11900 / 12000 / 12200 / 12300 | Mood edit flags / observed state / default grid / staged settings |
| 12500 – 14547 | `WHY` sent note decisions (64 × 32) |
| 14548 – 14579 | `AWY` audio decision scratch |
| 14600 / 14800 | `AUDINFO` audition ring (64 × 3) and `IN_AUD` block copy (250 × 3) |
| 15600 / 15700 / 15800 | `ONBEAT`, `ONGATE` and `ONRUN` (64 values each, parallel to `WHY`) |
| 20000 – 43655 | Maker Kit undo configuration and 68 snapshots of 346 values |
| 45000 – 60999 | `QWHY` queued note decisions (500 × 32) |
| 62000 – 64047 | `MU_HISTORY` roll history for the active editor (64 × 32) |
| 64100 / 64200 / 64300 | `MU_WHEN`, `MU_LENGTH` and `MU_PHRASE` (64 values each) |
| 64500 / 64700 | `MU_LANE` pitch lookup and `MU_PITCHES` row order (128 each) |
| 64900 / 65000 / 65100 / 65200 / 65300 | `MU_VIEW`, `MU_PHASE`, `MU_WIDTH`, `MU_ID`, `MU_DIM` (up to 96 displayed events) |
| 66000 – 68047 | `MU_EXAMPLE` idle Steps pattern or Generator example (64 × 32) |

`@serialize` writes `ser_v` 5, the unchanged v2.3 prefix (`SG` block of 96, `CSC` block of 12, `kb_lo`, `mu_page`, `mu_lock`), then 97 values at `DG`. REAPER stores sliders 69–71 as normal parameters. Loading an earlier version resets those three sliders to zero and restores the default bar, including when a legacy preset replaces a prior direct instance.

## gmem (`tRoshanMIDIMaker`)

Test logging, test UI telemetry and the web bridge have separate enable flags. The MIDI worker opts into browser feedback by setting slot 94 to 1. Its `reportMidiUI` resolves the two EEL string handles through `api.read` in the same instance and sends a `midiUI` message when the state changes. The page exposes keyboard controls and announces navigation and pinned notes to screen readers. The live note stream uses a separate silent text region.

| Addr | Use |
|---|---|
| 38 | 1 = log everything MIDI Maker sends |
| 39 | 1 = UI telemetry on |
| 40 – 61 | telemetry: undo/redo counts, A/B, open menu, frame time / worst, page, pool size, sounding notes, `kb_lo`, queue size, rhythm bits of steps 1–4, `prog_deg`, typed field, held window key, `a_run`, `a_step_i`, `upo_home`, event count, `SRP[0] + 10·SCH[0]`, notes in the scale, `a_root` |
| 62 – 63 | Mood and lock mask |
| 64 – 71 | Direct selection (zero based), pitch, state, transpose, velocity, repeats, gate and chance |
| 72 – 74 | Test readback for panel state, expanded roll and selected history pitch (−1 if empty) |
| 90 – 93 | kit mouse hook (enable, x, y, mouse_cap) in logical px |
| 94 | Set to 1 to enable browser telemetry |
| 95 | `mu_page` (0–6 Notes through CC Out, 7 Moods) |
| 96 | `mu_panel` (0 normal, 1 Scale, 2 pinned roll) |
| 97 | `mu_direct` (0 Generator, 1 Steps) |
| 98 | `#mu_live` string handle for the current note, skip or prompt |
| 99 | `#mu_detail` string handle for the note explanation, including the selected note while pinned |
| 100 | Selected Steps cell, one-based |
| 101 | Written MIDI pitch `DP[mu_pick]` before transposition or scale snapping |
| 102 | Step state `DG[mu_pick]` (0 rest, 1 note, 2 tie) |
| 103 – 104 | Selected history row (one-based, newest first, zero if empty) and active editor history count |
| 105 | `mu_big` (0 normal, 1 expanded roll) |
| 200 | log count; entries from 201, 4 floats each: `kind + 8·channel` (1 on, 0 off, 2 CC, 3 bend, 4 aftertouch), data 1, data 2, time in s |

## Tests and GIFs

The bundled GIFs show the earlier note trail and Play and More navigation. Check the scenario coordinates against the new roll, keyboard, tabs and detail pages before recording replacements.

- The direct checks use two full bars per case, verifying every note-on and note-off, pitch, channel, velocity and timing within 50 μs of the expected offsets. Cases include editing E4, muting the last step, Undo, transposition with a different scale, A/B, Latch, Panic and switching editors. The legacy checks pin the first six pitches and tick positions of the original seed-42 loop.
- `dev/ui_test.lua` plays through the window keyboard and MIDI items and checks the logged output: shapes (Line, Down,
  Bounce, Pedal low, Spiral), Follow vs Fixed keys, Home 100%, Around range, harmony stacks and Chords, Scatter, note
  values and timing (≤ 2 ms), the Notes count (0%, 50%, a live 0→100% sweep with no hanging notes, Your chord at
  100% and 50%), Density, Glitch Stutter/Octaves, the velocity LFO, CC slots (per-note, bar ramp, pitch
  bend), Out channel, Latch and Panic, steps with a rest and a ratchet, Fill, undo of a step edit, Repeat 1 bar replays
  bars exactly, Endless differs, chord changes, Your chord from an item, the Moods page (opens on it, Notes knob turns
  Harmony on, untouched mood presets and protected edits, one undo takes it back, Lock survives a mood and Roll knobs), no hanging notes, frame budget.
- GIFs: `MD_GIF_TEMPO` (default 70 BPM) keeps the trail readable at ~2 frames per second of capture.
  ```
  reaper-sandbox --script "Effects/MIDI Maker/dev/gif_scenario.lua" \
    --env MD_GIF_MANIFEST=/tmp/mdgif/manifest.txt --shots-dir /tmp/mdgif/frames --timeout 1600
  python3 "Effects/MIDI Maker/dev/make_gifs.py" /tmp/mdgif/manifest.txt /tmp/mdgif/frames "Effects/MIDI Maker/docs/media"
  ```
  Demos: hero, notes, harmony, rhythm, steps, dynamics, glitch, cc, key (about 12 minutes in all). Mouse coordinates
  must be integers (the scenario floors them).

## EEL2 gotchas met here
- `1e9` is not a number literal in JSFX: it's a syntax error. Write `1000000000`.
- `%` and `&` work on integers: the random stream uses `x − ⌊x / m⌋ · m` in doubles instead of `%`.
- Case-insensitive names: a local `w` in a function hides the global `W`; `N` and `n`, `P` and `p` are the same local.
- A "built" cache key that starts at 0 matches a real key, so caches start at −1.
