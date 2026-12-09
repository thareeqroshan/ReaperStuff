# Variation Maker: developer notes

[← Overview](../README.md)

## Files

| File | Role |
| --- | --- |
| `phase_sampler.jsfx` | Engine (`@init` memory map, voice allocation, slot picking, SVF filter, modulation) and the `@gfx` layout |
| `maker_kit.jsfx-inc` | Byte-identical copy of the shared [Maker Kit](../../Maker%20Kit/README.md): palette, fonts, HiDPI `g_*` drawing, `u_input_frame` (mouse test hook), `u_pp_knob`, `u_pp_val`, `u_drag_pill`, `u_fit_name`, `L_row`/`L_left`/`L_right`, menus and typed entry (`te_*`). **Don't edit this copy**: edit `Effects/Maker Kit/maker_kit.jsfx-inc` and run `bash .agents/sync-maker-kit.sh`. Routing edits bump slider 30 through `MK_EDIT_SLIDER`. |
| `phase_sampler_ui.jsfx-inc` | Sampler-only widgets: `u_mod_plus` (round kit `+` button), `u_draw_adsr`, `u_mod_tile` (modulator card: kit `u_panel`, glows in the source colour while routing), `u_slot_col` |
| `phase_sampler_edit.jsfx-inc` | Undo/redo snapshots (`un_save`, `un_differs`, `un_frame_begin/end`) |
| `Functions/Variation Maker loader.lua` | Collects Timeline / Media Explorer selections and sends them over `gmem` |
| `tRoshan_Variation Maker - *.lua` | The two loader actions |
| `dev/test_sampler.lua` | End-to-end test: generated WAVs → Create from selection → audio + screenshots |
| `dev/ui_shots.lua` + `ui_scenarios.lua` | Scripted screenshots of UI states (see below) |
| `dev/ui_undo_test.lua` | Undo/redo regression scenario |
| `dev/gif_scenario.lua` + `make_gifs.py` | Records the docs GIF frames and assembles them (cursor overlay, header crop) |

`u_*` functions are UI-thread only. EEL2 function locals are not thread-safe, so never call them from `@block`/`@sample`.

## Development workflow

```bash
reaper-check                                                     # syntax + ReaPack headers
reaper-sandbox --jsfx "Effects/Phase Sampler/phase_sampler.jsfx" --shot ps   # compiles? (fails if the window is narrower than @gfx)
reaper-sandbox --script "Effects/Phase Sampler/dev/ui_shots.lua" --shots-dir /tmp/shots --sheet sheet
reaper-sandbox --script "Effects/Phase Sampler/dev/ui_shots.lua" \
  --env PS_SCEN="$PWD/Effects/Phase Sampler/dev/ui_undo_test.lua" --shots-dir /tmp/shots
reaper-sandbox --script "Effects/Phase Sampler/dev/test_sampler.lua" --shots-dir /tmp/shots
```

Review `/tmp/shots/sheet.png` (all states, half size) instead of opening every shot.

### Docs GIFs

```bash
reaper-sandbox --script "Effects/Phase Sampler/dev/ui_shots.lua" \
  --env PS_SCEN="$PWD/Effects/Phase Sampler/dev/gif_scenario.lua" --env PS_GIF_MANIFEST=/tmp/gif/manifest.txt \
  --shots-dir /tmp/gif/frames --timeout 900
python3 "Effects/Phase Sampler/dev/make_gifs.py" /tmp/gif/manifest.txt /tmp/gif/frames "Effects/Phase Sampler/docs/media"
```

Each demo is a sequence of `frame()` calls in `gif_scenario.lua`. The manifest records the hook mouse position per frame so `make_gifs.py` can draw a pointer (with a ring while a button is held). Keyboard input can't be injected headless, so typed values aren't animated.

### Scenario files
`ui_shots.lua` generates 17 short SFX, puts them on a track, and passes a helper table `E` to the scenario function:

| Helper | Does |
| --- | --- |
| `E.create(a, b)` / `E.add(a, b)` | Run Create from selection / Load selection with items `a..b` and wait for the load |
| `E.param(i, v)` | `TrackFX_SetParam` (0-based slider index) |
| `E.mouse(x, y, cap)` / `E.click(x, y, cap)` / `E.release()` | Drive the gmem mouse hook in **@gfx pixels** (screenshot y minus the 29 px FX header). `cap`: 1 left, 2 right, 8 Shift, 16 Alt |
| `E.route(src)` | Enter Route Mode for source `src` (−1 leaves) |
| `E.audition()` | Trigger one note through the current mode |
| `E.shot(name, title)` | Screenshot. A shot narrower than 980 px fails the run (compile error) |
| `E.check`, `E.log`, `E.sleep`, `E.wait`, `E.loaded()` | Assertions and timing |

## Memory map (`options:maxmem=16777216`)

| Range | Contents |
| --- | --- |
| 1000–1419 | Per-slot arrays, 16 entries each: `SL_LOADED`, `SL_OFF`, `SL_LEN`, `SL_SR`, `SL_CH`, `SL_PK`, `SL_START/END`, `SL_LSTART/LEND`, `SL_FIN/FOUT`, `SL_GAIN`, `SL_PAN`, `SL_TUNE`, `SL_REV`, `SL_NORM`, `SL_ON`, `SL_SOLO`, `SL_ROOT`, `SL_FLASH` |
| 1500 / 1540 | Shuffle bag / active-slot list |
| 2000 | `MOD_MAT`: 7 sources × 16 targets (14 used) depth matrix |
| 2200–2399 | Live modulation visuals, random history, source colours, LFO sync divisions |
| 2400 | Undo: table of per-slot array addresses |
| 3000 | `U_ACT`: UI scratch (active slots) |
| 4000 | Voices (`V_STRIDE` 32) |
| 10000 | Waveform peak cache (512 bins) |
| 30000 | File read buffer |
| 100000 … 15.8M | Audio pool (interleaved stereo) |
| 16,000,000+ | Undo ring, redo stack, pending and scratch snapshots (`UN_SZ` 400 each) |

## `gmem` protocol (`options:gmem=tRoshanPhaseSampler`)

| Index | Direction | Meaning |
| --- | --- | --- |
| 0 / 1 / 2 / 3 / 4 | loader → JSFX | Sequence number / target instance ID (0 = any) / command (1 replace, 2 append, 3 into slot) / slot for cmd 3 / entry count |
| 1000 + 600·i | loader → JSFX | Entry i: start, end, fade in, fade out, gain dB, pan, tune, reverse, path length, then path bytes from +10 |
| 5 | JSFX → loader | Acknowledged sequence number |
| 6 | JSFX → loader | This instance's ID (slider 33) |
| 10 / 11 / 12 / 13 | JSFX → tests | Last slot played / active voices / output peak / loaded slot count |
| 90–93 | test → JSFX | Mouse hook: enable, x, y, mouse_cap |
| 94 / 95 / 96 | test → JSFX | Audition one note / Route Mode source (needs 90 = 1; −1 leaves, −2 ignored) / toggle Humanize |

## Undo engine

`un_frame_begin` snapshots the whole editable state (mod matrix, per-slot arrays, sliders, sample paths) when a gesture starts. `un_frame_end` pushes it to a 24-step ring only if the state changed when the gesture ends. This catches every edit without per-widget code. Restoring reloads or clears slots so the audio matches the snapshot. Slider 30 (Edit Count) is excluded.

## EEL2 / JSFX pitfalls learned

- **Names are case-insensitive.** `UN_PEND` and `un_pend` are one variable. That bug made undo write snapshots at address 0 and shift every slider. Snapshot addresses are now `UNB_*`.
- A function must be defined before its first caller, including across imported files.
- `while (cond) x += 1;` is a syntax error: the body needs parentheses, `while (cond) (x += 1;);`.
- A JSFX that fails to compile still loads and shows its sliders, but its window shows only the error text. The sandbox flags this by window width.
