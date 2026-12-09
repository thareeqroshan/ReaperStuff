# MIDI Maker – developer notes

How MIDI Maker works inside and how to test it. Read this before changing the JSFX.

## What it is
- **JS: MIDI Maker**: a MIDI effect (no audio pins) with four chained modules, Key › Chord › Arp › Feel, sharing one
  key and scale, plus a 16-step pattern (Rhythm, Velocity, Pitch) that drives the arp. Built on the shared Maker Kit
  (`Effects/Maker Kit/`); accent `0x8d8cf7`.
- No Lua scripts, no Maker Bus, no link service. Its gmem namespace `tRoshanMIDIMaker` is used only by tests (the kit's
  mouse hook, UI telemetry, the output log).

## Files
| File | Role |
|---|---|
| `midi_maker.jsfx` | The plugin and the ReaPack package (version, changelog, `provides:`) |
| `maker_kit.jsfx-inc`, `maker_undo.jsfx-inc` | Byte-identical copies of `Effects/Maker Kit/` (`.agents/sync-maker-kit.sh`; never edit here) |
| `dev/ui_test.lua` | UI + MIDI regression (43 checks) |
| `dev/gif_scenario.lua`, `dev/make_gifs.py` | Records and assembles the docs GIFs |

## Development workflow
1. Edit on a branch. Kit changes go to `Effects/Maker Kit/`, then `bash .agents/sync-maker-kit.sh`.
2. `reaper-sandbox --jsfx "Effects/MIDI Maker/midi_maker.jsfx" --shot md` compiles it and takes a screenshot. A compile
   error shows in REAPER's FX header text in the screenshot (the window may still draw).
3. `reaper-sandbox --script "Effects/MIDI Maker/dev/ui_test.lua" --shots-dir /tmp/mdui --sheet sheet` runs the
   regression (~40 s). Review `sheet.png`, not each shot.
4. Bump `//version:` and replace `//changelog:` lines; run `reaper-check`.

## Parameter layout (param index = slider − 1)
See [docs/REFERENCE.md](../docs/REFERENCE.md#parameters). Append new sliders only; never reorder. All 26 sliders are
part of undo/A-B (`mk_un_slider(1..26)`).

## Threads
- `@block` owns the engine: functions `a_*` and the `a_*` / `ar_*` / `pl_*` / `q_*` globals. `@gfx` never calls an
  `a_*` function (EEL2 function locals are shared between threads). The UI has its own copy of the scale tables
  (`mi_ubuild` → `UFLR`/`UINS`) for drawing.
- `@gfx` helpers are `mi_*`, its globals `mu_*`. It writes sliders (`mi_set` → `slider_automate`) and the pattern memory.
- UI → audio: the window keyboard pushes `(status, note, vel)` into the ring `AUDQ` (64 entries; `aud_w` written by the
  UI, `aud_r` by the audio thread); **Panic** bumps `mi_panic_req`.
- Audio → UI (read only): `INON`/`OUTON` (held input / sounding output per pitch), `LC`/`lc_n`/`lc_root`/`lc_t` (the
  last chord or arp notes), `ar_step` (playhead), `pl_n` (arp pool size), `a_alive_t` (last block time).

## Engine (`@block`)
Per block:
1. Rebuild the scale tables when root or scale changed (`a_build`: `FLR[pc]` = index of the scale note at or below each
   pitch class from the root, `INS[pc]` = in scale).
2. Transport start/stop → `a_reset` (all notes off, forget sources, keyboard state). Loop/seek while playing (beat
   position jumps by > 0.01) or a rate change → `ar_last_k` realigned to the new grid. Latch or Arp turned off → free
   arp sources no key holds.
3. Collect input: window keyboard (offset 0) then `midirecv`.
4. Merge input events and arp steps in time order (`a_next_step` gives the next step's offset; a step fires only when
   it is strictly earlier than the next input, so input at the same offset goes first).
5. `a_flush` sends the queue entries due this block, sorted by time with note-offs first, then compacts the queue.

### Scale math
- Degree of a note: `rel = n − root + 12`, `oct = floor(rel / 12)`, `D = oct · N + FLR[rel mod 12]`; `a_off` = semitones
  above that scale note (0 when in key). Note of a degree: `root − 12 + floor(D / N) · 12 + SCL[D mod N]`.
- `a_shift(n, d)`: degree + d, offset kept. Used by chords, the Pitch lane and Wander.
- `a_snap(n, mode)`: Nearest (tie down) / Up / Down / Drop (−1).

### Sources and the output queue
- Each input note-on claims a **source** slot (32): channel, input note, held flag, arp flag, velocity, arrival order,
  out channel, and up to 8 output voices with their serial and start time.
- Direct path (Arp off): voices are queued as note-ons at `t + humanize + k · strum`; the note-off is queued at
  `max(release time, voice start + 1)`, so a humanized or strummed note never ends before it starts.
- Every note-on gets a **serial**. `ACTSER[ch · 128 + pitch]` holds the serial of the sounding note; a note-off is sent
  only if its serial still matches, and a note-on over a sounding pitch sends an off first. This is what makes
  retriggers, ties, overlaps (gate > 100%) and Panic safe: no hanging or prematurely killed notes.
- Queue: 500 entries (`QT` absolute sample time, `QM1..3` message, `QS` serial; serial 0 = pass-through message).

### Arp
- Pool (`a_pool`): the voices of all arp sources, deduplicated by pitch (latest arrival wins). When it goes from empty
  to non-empty, `ar_i = 0`, and if the transport is stopped the free clock is reset so step 0 lands on that note's
  offset (`a_fb = −offset · beats_per_sample`).
- Clock: step k starts at beat `k · L + (k odd ? swing · L / 3 : 0)`. Playing: block start beat = `beat_position`.
  Stopped: `a_fb`, advanced by `samplesblock · tempo / 60 / srate` every block (so tempo changes don't jump).
  `ar_last_k` stops a step firing twice; `a_next_step` skips steps that are already in the past.
- Step (`a_fire`): pattern index `p = k mod steps`. Rest: nothing, `ar_prev = 0`. Tie after a played step: nothing (the
  note started earlier was already given the extra length). Note: count the following tie steps and set the gate to
  `(ties + gate%) · L`; pick note(s) by mode from the pool sorted by pitch (or arrival for Played) and expanded by
  octaves (`j` in `0..n·oct−1` → `SRT[j mod n] + 12 · floor(j / n)`); then Chance, Wander, Pitch lane, velocity,
  Timing; queue on and off together. `ar_i` advances on played steps only (rests don't skip notes).

## UI thread (`@gfx 980 620`)
Layout constants: `KB_*` keyboard, `MO_Y/MO_H` module row with `KY_*`, `CH_*`, `AR_*`, `FL_*`, `PT_*` pattern panel,
`PG_X`/`PG_SW` step grid, `LN_*` lane rows.

- **Module panels** (`mi_module`): caption + On toggle; a module that's off gets a translucent veil (`mi_veil`) over its
  body rather than a global alpha (overlapping translucent shapes would show seams).
- **Keyboard** (`mi_keyboard`): 35 white keys from `kb_lo` (saved). Auto-follow when an active note is out of view and
  the mouse isn't holding a key. Mouse: `mi_kb_hit` (black keys first), velocity `40 + 87 · depth`; drag changes note.
- **Pattern** (`mi_pattern`): one paint gesture per mouse-down (`mu_paint` 1 rhythm, 2 velocity, 3 pitch); ties by
  Shift-click/right-click. Roll functions `mi_roll_rhythm/vel/pitch` write the lanes directly; the kit's undo snapshots
  the change as one step.
- **Recipes** (`mi_recipe`): set every slider except Key On/Root/Scale to neutral, then the recipe's values and pattern.
- **Undo**: `mk_un_init(20000, 32)`, sliders 1–26, memory `PG`, `PV`, `PP` (16 each). Keyboard playing changes neither,
  so it never fills the undo list.

## Memory map (below 20000; undo snapshots from 20000)
| Addr | Contents |
|---|---|
| 100 / 300 | `SCL` 15 × 12 scale intervals / `SCLN` notes per scale |
| 320 / 340, 360 / 380 | `FLR`/`INS` (audio), `UFLR`/`UINS` (UI) |
| 400 / 450 / 460 | `CHD` chord degree shapes (8 × 5) / `CHN` voices / `CHS` semitone shapes |
| 500 / 520 / 540 | `PG` rhythm (0 rest, 1 note, 2 tie) / `PV` velocity 0..1 / `PP` pitch −7..7 — serialized as one 56-float block |
| 600 – 959 | source arrays `S_USED`, `S_CH`, `S_IN`, `S_DOWN`, `S_ARP`, `S_N`, `S_VEL`, `S_ORD`, `S_OC` (32 each) |
| 1000 / 1300 / 1600 | `S_OUT` / `S_SER` / `S_TON` (32 × 8) |
| 2000 / 2100 / 2200 | arp pool `PL` / `PLV` / `PLO` (64) |
| 2300 / 2400 | `SRT` / `SRV` pool sorted for the current step |
| 3000 – 5899 | queue `QT`, `QM1`, `QM2`, `QM3`, `QS` (500 each, 600 apart) |
| 6000 | `ACTSER` 16 × 128 sounding serials |
| 8100 / 8300 | `OUTON` / `INON` per pitch |
| 8500 – 9649 | block input `IN_O`, `IN_1`, `IN_2`, `IN_3` (250) |
| 9800 | `AUDQ` window keyboard ring (64 × 3) |
| 10100 / 10300 / 10900 / 11000 / 11400 | `LC` last notes / `DUE` / `TMP` audio scratch / `UTMP` / `MU_ROLL` Roll flash times |

`@serialize`: `ser_v` (1), the pattern block, `kb_lo`.

## gmem (`tRoshanMIDIMaker`, tests only)
| Addr | Use |
|---|---|
| 38 | 1 = log every note MIDI Maker sends |
| 39 | 1 = UI telemetry on |
| 40 – 54 | telemetry: undo/redo counts, A/B, open menu, frame time / worst, `ar_step`, `pl_n`, sounding notes, `kb_lo`, queue size, rhythm bits of steps 1–4, `PP[0] + 100·PP[1]`, typed field, held window key |
| 90 – 93 | kit mouse hook (enable, x, y, mouse_cap) in logical px |
| 200 | log count; entries from 201, 4 floats each: `on + 2·channel`, pitch, velocity, time in s |

## Tests and GIFs
- `dev/ui_test.lua` plays through the window keyboard and a MIDI item with the transport running, and checks the logged
  output: scale snapping (Near/Up/Drop/Key off), diatonic chords (Dm, B°, Dm7, Em7 in A minor), inversion, bass, strum
  spacing, arp order (Up, Down, Up-Down over 2 octaves, Chord), step timing (≤ 2 ms error), rate change mid-play,
  pattern painting, rests, Pitch lane, undo of pattern edits and Roll, latch, Panic, velocity range, Chance, Out channel,
  grid sync from an item, no hanging notes after transport stop, recipes, and the frame-time budget.
- GIFs: `MD_GIF_TEMPO` (default 60 BPM) keeps the arp readable at ~2 frames per second of capture.
  ```
  reaper-sandbox --script "Effects/MIDI Maker/dev/gif_scenario.lua" \
    --env MD_GIF_MANIFEST=/tmp/mdgif/manifest.txt --shots-dir /tmp/mdgif/frames --timeout 1500
  python3 "Effects/MIDI Maker/dev/make_gifs.py" /tmp/mdgif/manifest.txt /tmp/mdgif/frames "Effects/MIDI Maker/docs/media"
  ```
  Demos: hero, key, chord, arp, pattern, feel (about 10 minutes in all).

## EEL2 gotchas met here
- `1e9` is not a number literal in JSFX: it's a syntax error. Write `1000000000`.
- Case-insensitive names: a local `w` in a function hides the global `W`; `N` and `n`, `P` and `p` are the same local.
- A "built" cache key that starts at 0 matches the default C Major (0 × 100 + 0), so the tables were never built; start
  such keys at −1.
