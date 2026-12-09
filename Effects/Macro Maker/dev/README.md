# Macro Maker – developer notes

How Macro Maker works inside, how the Maker Bus and the link service talk, and how to test it. Read this before
changing the JSFX, the link service or `maker_bus.jsfx-inc`.

## What it is
- **JS: Macro Maker**: 8 macros, 8 variation slots, a 4-corner morph pad, Rand with locks, Glide, undo and A/B. Built on
  the shared Maker Kit (`Effects/Maker Kit/`).
- The audio thread turns the macros (or the morph) into **Out 1–8** every block, after Glide. Target parameters follow
  Out n through **REAPER parameter links** (plink), so mappings are native, saved on the targets, and work in renders and
  without any script.
- The **link service** (Lua) makes, lists, edits and removes those links for the window. It is the first client of the
  **Maker Bus**, the shared gmem namespace `tRoshanMakers`.
- Audio passes through untouched (`@sample` is empty).

## Files
| File | Role |
|---|---|
| `macro_maker.jsfx` | The plugin and the ReaPack package (version, changelog, `provides:`) |
| `maker_kit.jsfx-inc`, `maker_undo.jsfx-inc`, `maker_bus.jsfx-inc` | Byte-identical copies of `Effects/Maker Kit/` (`.agents/sync-maker-kit.sh`; never edit here) |
| `tRoshan_Macro Maker - Link service.lua` | The link service, VER 1, `[script main]`, `@noindex` header (ships with the JSFX package). Runs as a part of the Maker Service; run directly as an action it only starts the Maker Service |
| `tRoshan_Maker Service.lua`, `tRoshan_Maker Service - Start with REAPER.lua`, `Functions/Maker Service autostart.lua` | Byte-identical copies of `Effects/Maker Kit/service/` (the shared Maker Service; see the Maker Kit README) |
| `dev/ui_test.lua` | UI + service regression (39 checks, through the Maker Service) |
| `dev/gif_scenario.lua`, `dev/make_gifs.py` | Records and assembles the docs GIFs |

## Development workflow
1. Edit on a branch. Kit or bus changes go to `Effects/Maker Kit/`, then `bash .agents/sync-maker-kit.sh`.
2. `reaper-sandbox --jsfx "Effects/Macro Maker/macro_maker.jsfx" --shot mm` compiles it and takes a screenshot.
3. `reaper-sandbox --script "Effects/Macro Maker/dev/ui_test.lua" --shots-dir /tmp/mmui --sheet sheet` runs the
   regression. Review `sheet.png`, not each shot.
4. Bump `//version:` and replace `//changelog:` lines; run `reaper-check`.
5. If the bus layout changes, bump `LAYOUT_VER` in the service and `MB_LAYOUT_VER` in the include together, and keep
   old clients working (see "Compatibility").

## Parameter layout (param index = slider − 1)
| Slider | Param | Name | Notes |
|---|---|---|---|
| 1–8 | 0–7 | Macro n (%) | 0..100, the knobs |
| 9–16 | 8–15 | Out n | 0..1, written in `@block`. Link source: `plink.param = 8 + n − 1` |
| 17 | 16 | Morph | 0/1 |
| 18, 19 | 17, 18 | Morph X, Y | 0..1, Y = 1 at the top |
| 20–23 | 19–22 | Corner A–D Variation | slot 0..7 |
| 24 | 23 | Glide (ms) | one-pole time constant |
| 25 | 24 | Rand Amount | 0 Nudge, 1 Vary, 2 Wild |
| 26 | 25 | Instance ID | random 1..2^24 − 1, assigned in `@block` when 0 |

Append new sliders only; never reorder.

## Audio thread (`@block`)
- `mb_block(slider26, 1, PVER)` claims and beats this instance's bus slot.
- Morph on and at least one corner stored: target = `a_morph()` (bilinear weights, empty corners drop out,
  renormalised). Else target = `slider(1 + k) / 100`.
- `OUTV[k] += (target − OUTV[k]) · (1 − e^(−dt/τ))`, τ = Glide; snapped when within 1e-5; the first block after load
  jumps (`b_ok`), so a project never opens with a sweep from 0. `slider(9 + k) = OUTV[k]`.
- REAPER ramps a linked JSFX/VST3/CLAP parameter to the new value across the block (see LFO Maker's notes), so a target
  below Macro Maker has no block of delay; one above it is one block late.

## UI thread (`@gfx 980 620`)
Helpers are `mm_*`; layout constants `MAC_*`, `TG_*`, `VR_*`, `MO_*`, `PAD_*`, `CELL_*`, `ROW_*`.

- **Shown value** (`mm_shown`): the morph result `MVU` (from `u_morph`, a UI copy of `a_morph`) while Morph is on, else
  the knob. Turning a knob, Rand or a recall while morphing first calls `mm_morph_off()`, which copies `MVU` into the
  knobs, so nothing jumps.
- **Glide dot**: a dot on the knob ring at `Out n` while it differs from the shown value.
- **Map mode**: `lrn` = macro + 1, written to the slot every frame; it follows the selection (`lrn = sel + 1`). Esc or
  Done clears it; the service being off clears it.
- **Learn feedback**: when the slot's learn count changes, the window reads the message code and the label, shows it in
  the hint line for 2.5 s, and names a still-unnamed macro after the parameter (`mm_param_part`: text after `› `,
  without a trailing ` (unit)`).
- **Target list**: copied from the slot when its list sequence changes or every 0.5 s, but never during a range drag
  (`rg_i >= 0`), so a drag isn't overwritten by an older list. Strings: labels 300 + i, min texts 400 + i, max texts
  500 + i.
- **Range drag**: `rg_mode` 0 = min end, 1 = max end, 2 = both; ends are picked within 7 px. Each frame that changes the
  range sends `CMD_RANGE` (final = 0); release sends it with final = 1 (the service makes the undo point then).
- **Names** live in memory (`NAMES`, 8 × 32: length + bytes) so `@serialize` stores them; typed with the kit field
  (`te_id` 2000 + m) but committed by the host (Enter, Esc, click outside) because the kit's commit parses numbers.
- **Guide** (`mm_guide_draw`, `mm_gstep`): opens by itself on frame 20 when `mm_guide_seen` is 0 and nothing is mapped;
  `?` and the amber service pill toggle `mm_guide`. While open, the panels get the mouse at −10000 and no click
  (`mm_click` keeps the real one for the guide, but not on the frame that opened it). Closing sets `mm_guide_seen`
  (serialized). Step ticks: 1 = `mm_svc && mm_found`, 2 = `mm_tot > 0`, 3 = `mm_g_turn` (a macro with targets was
  turned this session).
- **Mapping feedback** (`mm_toast`): on learn message 0 or 4 a green **Linked** bar over the bottom of the target list for
  3 s, and the row whose label matches (`strncmp` 40 chars, labels 300 + i vs `#mm_lrn_lbl`) flashes for 1.6 s. Map mode
  outlines the macro cell and the target panel.
- **Menus** (`dd_open`): 20 macro cell, 30 target row, 40 variation slot, 50 service, 100–103 corner chips. All
  in-window; an open menu hides the mouse from the panels.
- **Undo**: sliders 1–8 and 17–25, plus `LOCK`, `VUSED`, `VAR` (`mk_un_init(60000, 32)`). Names and mappings are not in
  the window's undo; mappings use REAPER's undo.

### Memory map
| Address | Size | What |
|---|---|---|
| 1000 `LOCK` | 8 | lock flags |
| 1010 `VUSED` | 8 | slot used flags |
| 1100 `VAR` | 64 | 8 slots × 8 values (0..1) |
| 1200 `NAMES` | 256 | 8 × (length, 31 bytes) |
| 1500 `OUTV` | 8 | audio: glided outputs |
| 1520 `MVA` / 1540 `MVU` | 8 / 8 | morph result, audio / UI |
| 1560 `MC` | 8 | macro colours |
| 2000.. `TGM TGLO TGHI TGK TGB` | 5 × 100 | target list copy (macro, min, max, key, before) |
| 2500 `TGC` / 2600 `ROWS` | 8 / 64 | targets per macro / the selected macro's rows |
| 60000.. | ~24k | Maker Kit undo ring, redo ring and A/B |

### `@serialize`
`ser_v = 2`, then `LOCK` (8), `VUSED` (8), `VAR` (64), `NAMES` (256), `sel`, and (v ≥ 2) `mm_guide_seen`. Append only; bump `ser_v` and guard new
reads with it.

## The Maker Bus (`options:gmem=tRoshanMakers`)
Shared by every Maker that imports `maker_bus.jsfx-inc` and by Maker services. Full layout in the include's header:

| Address | What |
|---|---|
| 0 | service heartbeat counter |
| 1 | service version (0 = not running) |
| 2 | service owner id (one service at a time) |
| 3 | bus layout version (1) |
| 4 | service `time_precise()` at its last tick (the window treats > 1.5 s as off) |
| 5 | stop request (window sets 1, the service clears it, writes version 0 and ends) |
| 8..127 | reserved for tests: 9 telemetry instance filter, 39..63 telemetry, 90..93 mouse hook, 96..100 fake touch |
| 8192 + s·8192 | slot s, 64 slots |

Slot (offsets): `+0` instance id, `+1` audio thread `time_precise()` (stale after 3 s), `+2` kind (1 = Macro Maker),
`+3` client protocol version, `+4` found (service), `+5` learn (macro + 1), `+6` learn count, `+7` learn message
(0 mapped, 1 other track, 2 itself, 3 take FX, 4 replaced another link), `+8` list sequence, `+9` list count,
`+10` commands written, `+11` commands read, `+16 + k·6` command ring (16 × type, a1..a4), `+128` last mapped label
(length + bytes), `+192 + i·96` list entry i (up to 64): macro, min, max, key, before, label (+5, 48 bytes),
min text (+54, 20 bytes), max text (+75, 20 bytes).

**Claiming** (`mb_block`, audio thread, every block): keep the slot whose id is ours; else take the first slot that is
free or stale, clear its header and write the id. Two instances racing for one slot both re-check next block and the
loser moves on. A copied plugin carries the same id: the service gives the copy a new one (`scan_instances`).

**Commands** (window → service, ring of 16; the window drops a command when the ring is full):
| Type | Args | Effect |
|---|---|---|
| 1 `CMD_UNLINK` | key | unlink the target (it keeps its current value) |
| 2 `CMD_RANGE` | key, min, max, final | set base = min, scale = max − min, offset = 0; undo point when final |
| 3 `CMD_CLEAR` | macro | unlink every target of that macro |

**Keys** are service-side numbers for (FX GUID, param), stable while the service runs and resolved by GUID at command
time, so a reordered chain can't redirect a command.

### Compatibility
- Makers that already have a gmem namespace of their own (Variation Maker, Resonance Maker, Doppler, Distance, LFO
  Maker) keep it for their Lua loaders. A JSFX attaches to one namespace, so when one of them joins the bus, its old
  protocol moves into a reserved region of its slot and its scripts read both for one release.
- New fields go at the end of the slot header (below `+128`) or in a new kind; `+3` lets a service skip clients it
  doesn't understand.

## The link service
- Toggle-style action (`set_action_options(1 | 4)`), single instance (owner id at 2; a second copy refuses), stops on
  the bus stop request or when another service takes over.
- Every tick (defer, ~30 Hz): heartbeat; rescan instances when the project state change count changes or every 2 s;
  for each live Macro Maker slot whose id is found: commands, learning, and a fresh list when something changed.
- **Learning** compares a signature of the last touched parameter (track, FX, param, value) with the one seen when Map
  was armed, so only a new touch maps. `GetLastTouchedFX` track numbers: 0 = master, n = track n; a non-zero high word
  = take FX.
- **Link without a jump**: with the macro at v and the parameter at p, width w = min(0.5, p/v, (1 − p)/(1 − v)) and
  min = p − v·w. If w < 0.1 it falls back to w = 0.5 clamped (a small jump is unavoidable).
- **Range text**: `TrackFX_FormatParamValueNormalized`; a plain number is rounded to 3 significant digits and gets the
  unit from the parameter name's trailing `(unit)`.
- `mod.baseline` is in the parameter's own units (a JSFX slider's real range), `plink.scale` in fractions of the range;
  the bus carries 0..1.
- Undo: `Undo_OnStateChangeEx2(0, "Macro Maker: …", 2, -1)` after map, unlink, clear and the final range command.
- **Maker Service part**: the file's first lines check the ext state `tRoshanMakers/part`. Set (the Maker Service started
  this action): clear it and run as the service. Not set (someone ran the action): start the Maker Service with
  `Functions/Maker Service autostart.lua` `start()` and end; if the Maker Service action can't be found, run on its own.
  The Maker Service asks the start-with-REAPER question; this part never asks anything.

## Tests
`dev/ui_test.lua` puts Macro Maker and Resonance Maker on a track, starts the Maker Service with `dofile` (which runs this part and LFO Maker's as their own scripts), and drives the
window through the mouse hook. It fakes touches through the service's test hook (`gmem[96..100]`: enable, track index,
FX, param, sequence). Checks: slot claim, guide opens by itself / Got it / `?` / click outside, service start, Map, two touches linked with the right plink fields, refusal
of Macro Maker itself, Done, macro drag moves Out and the target, range drag and double-click, store / Rand / store /
recall / undo, lock vs Rand, morph corners, menu open/close, unlink, rename field, frame time (< 12 ms), service stop; the Maker Service heartbeat, its LFO Maker part running, and Stop in Macro Maker ending the LFO part too.

## Docs GIFs
```
reaper-sandbox --script "Effects/Macro Maker/dev/gif_scenario.lua" \
  --env MM_GIF_MANIFEST=/tmp/mmgif/manifest.txt --shots-dir /tmp/mmgif/frames --timeout 1200
python3 "Effects/Macro Maker/dev/make_gifs.py" /tmp/mmgif/manifest.txt /tmp/mmgif/frames "Effects/Macro Maker/docs/media"
```
Demos: guide, map, range, variations, morph, randlock, hero. `MM_GIF_ONLY=<demo>` records one demo (the setup still runs).

## EEL2 notes
- Names are case-insensitive: the bus constants are `MB_*` / `MBO_*` / `MBE_*`; never use those letters for locals.
- `u_fit_name` drops what looks like a file extension in the last 5 characters (`14.8 s` → `14`), so the range text
  is drawn without it.
- The kit's typed field only commits numbers; text fields commit in the host.

## Ideas
- Per-target curve (exponential/log) — plink is linear; would need Out values per target.
- MIDI learn per macro inside the window (today: REAPER's own MIDI learn on Macro n).
- Make other Makers bus clients so a macro can show their richer state (for example Resonance Maker's ringing modes).
