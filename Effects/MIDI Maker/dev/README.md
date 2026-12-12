# MIDI Maker – developer notes

How MIDI Maker 2 works inside and how to test it. Read this before changing the JSFX.

## What it is
- **JS: MIDI Maker**: a MIDI generator (no audio pins). Held notes become a pool of notes in key; a rhythm engine
  (note-value generator or 16-step grid) says when; a walker (shape) picks which; harmony, dynamics, glitch and four
  CC slots shape the result. Built on the shared Maker Kit (`Effects/Maker Kit/`); accent `0x8d8cf7`.
- 2.0 is a rewrite of the 1.x Key/Chord/Arp/Feel device. Sliders were renumbered (1.x projects load with 2.0's
  defaults); `@serialize` reads the 1.x block (`ser_v` 1) into scratch so old projects open cleanly.
- No Lua scripts, no Maker Bus, no link service. Its gmem namespace `tRoshanMIDIMaker` is used only by tests (the kit's
  mouse hook, UI telemetry, the output log).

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

## Parameter layout (param index = slider − 1)
See [docs/REFERENCE.md](../docs/REFERENCE.md#parameters). Keep the original slider numbers. Slider 69 selects the editor. `NSL` (68) is the count of generator sliders.
The Maker Kit accepts 64 slider entries. MIDI Maker mirrors sliders 65–69 in `MU_TAIL` around UI gestures and restores them after undo, redo or A/B. Snapshots also include `SG` (96 generator step values), `CSC` (12 custom-scale entries) and `DG` (97 direct bar values).

### Preserving edits across moods

`mi_watch_edits` compares current sliders and generator grid data with the last observed values before and after each UI gesture. This captures changes from host controls as well as native widgets. `MKEEP` tracks the selected mood, its checksum and edited fields in undo and A/B snapshots. On load, nondefault settings count as edits. The v5 data layout is unchanged.

`mi_mood` builds a proposed preset in `MPLAN`. It applies changed values once, skipping protected controls entirely. Notes protects Harmony On and Voices, and edited generator grids survive Gated and Ratchet. Applying a mood or recalling a snapshot refreshes the comparison values without turning preset choices into manual edits.

## Threads
- `@block` owns the engine: functions `a_*`, globals `a_*`, `g_*` (rhythm), `sh_*` (walker), `prog_*` (chord changes),
  `po_*` (pool), `q_*` (queue). `@gfx` never calls an `a_*` function (EEL2 function locals are shared between threads).
- Pure helpers used by both threads (no locals that keep state): `mi_lfo`, `mi_shape_idx`, `mi_val_beats`,
  `mi_step_beats`, `mi_lfo_beats`, `mi_glitch_beats`, `mi_stack_steps`. The UI has its own scale tables
  (`mi_ubuild` → `UINS`/`UFLR`).
- UI → audio: the window keyboard pushes `(status, note, vel)` into the ring `AUDQ` (64; `aud_w` by the UI, `aud_r` by
  audio); **Panic** bumps `mi_panic_req`; sliders; the step lanes and `CSC` in memory.
- Audio → UI (read only): `INON`/`OUTON` (held input / sounding output per pitch), `UPO`/`upo_n`/`upo_home` (the
  pool), the note trail ring `TR_*` + `tr_w`, `a_now_s`/`a_now_b`/`a_now_tp` (clock for smooth scrolling),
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

`a_direct_tick` uses an independent four-beat loop at 1/16 resolution. The clock rounds to the nearest sample, deferring a tick rounded to the next block to offset zero there. This leaves v2.3 boundary handling unchanged. The direct path skips the walker, scale, harmony, swing, humanization and generated controllers. It draws random numbers only for notes set below 100% chance, repeating from the seed at each downbeat. Pitch is `clamp(DP[step] + DX[0] + newest_held_note - 60, 0, 127)`. The newest key also supplies the channel when Out Channel is Same. A stopped tap on the editor keyboard queues private status 256 for a 180 ms audition. **Hold C4** uses regular input messages.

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

## UI thread (`@gfx 980 620`)
Both editors use the same persistent Steps / Generator header. The direct editor uses logical 980 × 620 with 16 steps in a row or 390 × 560 with two rows of eight in portrait. `mu_pick` is the selected step and `a_step_i` follows playback. Selection alone leaves the undo stack untouched.

Generator layout: header, `TL_*` trail panel, `KP_*` key panel, `KB_*` keyboard, `TB_*` tab row (Play | More at x 12..232, the
seven page tabs from x 244 when More is open), `PG_*` page; step grid `SGX`/`SGW`
and lanes `LR_*`, `LC_*`, `LV_*`, `LP_*`, `LX_*`.
- Pages are functions `mi_page_*`; `mu_page` (saved) is the open one: 0..6 the pages under More, 7 the Play page
  (`mi_page_play`; new instances and 2.0/2.1 projects open on it, `ser_v` 3). `mu_lock` (bits 0..4 = Notes, Density,
  Range, Swing, Length; saved from `ser_v` 4) holds Play knobs. Both `mi_mood` and `mi_roll_play` skip them. `UMG` (11700, 80 values from the `#mu_mg` string in @init) draws the mood pictures. `mu_last_pg` is where More returns.
  `mi_sum` fingerprints sliders and steps so a picked mood shows *shaped by you* once anything changes. Knobs go through `mi_kn` (slider-bound, records
  `UKLO`/`UKHI` so Alt-click typing via `mi_te_apply` clamps right: control ids are `1000 + slider`).
- `mi_trail(x, y, w, h, span, mode)` draws the note trail (0 piano roll, 1 rhythm, 2 glitches stand out); the pitch
  range follows the notes and the pool with hysteresis.
- Shape cards draw `mi_ui_idx` (the shape and direction over a 5-note pool), so they change with Direction.
- Fill: `mi_fill_apply` lights the `round(fill × steps)` steps with the lowest rank `SFR`; Roll re-ranks (strong beats
  favoured) and redraws the other lanes.

## Memory map (below 20000; undo snapshots from 20000)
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

`@serialize` writes `ser_v` 5, the unchanged v2.3 prefix (`SG` block of 96, `CSC` block of 12, `kb_lo`, `mu_page`, `mu_lock`), then 97 values at `DG`. Earlier versions reset the direct bar and opt out of slider 69, including when a legacy preset replaces a prior direct instance.

## gmem (`tRoshanMIDIMaker`, tests only)
| Addr | Use |
|---|---|
| 38 | 1 = log everything MIDI Maker sends |
| 39 | 1 = UI telemetry on |
| 40 – 61 | telemetry: undo/redo counts, A/B, open menu, frame time / worst, page, pool size, sounding notes, `kb_lo`, queue size, rhythm bits of steps 1–4, `prog_deg`, typed field, held window key, `a_run`, `a_step_i`, `upo_home`, event count, `SRP[0] + 10·SCH[0]`, notes in the scale, `a_root` |
| 62 – 63 | Mood and lock mask |
| 64 – 71 | Direct selection (zero based), pitch, state, transpose, velocity, repeats, gate and chance |
| 90 – 93 | kit mouse hook (enable, x, y, mouse_cap) in logical px |
| 200 | log count; entries from 201, 4 floats each: `kind + 8·channel` (1 on, 0 off, 2 CC, 3 bend, 4 aftertouch), data 1, data 2, time in s |

## Tests and GIFs
- The direct checks use two full bars per case, verifying every note-on and note-off, pitch, channel, velocity and timing within 50 μs of the expected offsets. Cases include editing E4, muting the last step, Undo, transposition with a different scale, A/B, Latch, Panic and switching editors. The legacy checks pin the first six pitches and tick positions of the original seed-42 loop.
- `dev/ui_test.lua` plays through the window keyboard and MIDI items and checks the logged output: shapes (Line, Down,
  Bounce, Pedal low, Spiral), Follow vs Fixed keys, Home 100%, Around range, harmony stacks and Chords, Scatter, note
  values and timing (≤ 2 ms), the Notes count (0%, 50%, a live 0→100% sweep with no hanging notes, Your chord at
  100% and 50%), Density, Glitch Stutter/Octaves, the velocity LFO, CC slots (per-note, bar ramp, pitch
  bend), Out channel, Latch and Panic, steps with a rest and a ratchet, Fill, undo of a step edit, Repeat 1 bar replays
  bars exactly, Endless differs, chord changes, Your chord from an item, the Play page (opens on it, Notes knob turns
  Harmony on, untouched mood presets and protected edits, one undo takes it back, Lock survives a mood and Roll knobs, More), no hanging notes, frame budget.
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
