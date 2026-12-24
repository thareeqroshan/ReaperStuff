# Maker Kit

The shared look, input handling and widgets of the tRoshan Maker plugins. Every Maker that uses it gets the same flat, clean design, the same mouse and keyboard habits (double-click resets, Alt-click types a value, Shift is fine control, Ctrl+Z undoes), a hint line that explains the control under the mouse, and undo/redo with A/B compare. Each plugin keeps its own accent colour.

Used by **Variation Maker** (`Effects/Phase Sampler`), **Resonance Maker** (`Effects/Modal Forge`), **Macro Maker** (`Effects/Macro Maker`, also the first Maker Bus client), **Doppler Maker** (`Effects/Doppler Forge`), **Distance Maker** (`Effects/Perspective Studio`) **MIDI Maker** (`Effects/MIDI Maker`) and **Visual Maker** (`Effects/Visual Maker`). **LFO Maker** imports it for the Kit 3 look only (palette, `u_fill_rr` / `u_soft` / `u_inset` / `u_blk` / `mk_ink`, the face pick) and keeps its own widgets, input and layout; see its `dev/README.md`.

This folder is not a ReaPack package and installs nothing by itself.

## Files

| File | What it holds |
| --- | --- |
| `maker_kit.jsfx-inc` | Palette, fonts, HiDPI drawing (`g_*`), mouse/keyboard input (`u_input_frame`), knobs, value fields, sliders, segmented controls, toggles, buttons, menus, typed values (`te_*`), panels, header, meter, hint line, note names, layout cursor (`L_*`) |
| `maker_undo.jsfx-inc` | Undo/redo and A/B snapshots for any plugin whose sound is a set of sliders plus memory ranges |
| `maker_bus.jsfx-inc` | The Maker Bus: a shared gmem namespace where Makers claim a slot by instance id and talk to Maker services |
| `service/` | The **Maker Service**: one action that runs every Maker's link service (`tRoshan_Maker Service.lua`, its start-with-REAPER toggle and `Functions/Maker Service autostart.lua`) |

## How plugins get it (the sync rule)

ReaPack installs every JSFX package into its own folder, and a JSFX can only `import` files that ship with it. So each plugin folder holds a **byte-identical copy** of the kit files it imports:

1. Edit only the files in `Effects/Maker Kit/`.
2. Run `bash .agents/sync-maker-kit.sh`. It copies each kit file into every `Effects/*/` folder whose `.jsfx` has a line `import <file>`.
3. `reaper-check` runs `sync-maker-kit.sh --check` and fails when a copy is out of date.
4. List the copies in the plugin's `//provides:` so ReaPack installs them:
   ```
   //provides:
   //  maker_kit.jsfx-inc
   //  maker_undo.jsfx-inc
   ```

The same script also copies `service/` (the Maker Service, below) into every folder that has a
`tRoshan_* - Link service.lua`.

Changing the kit changes every plugin that uses it, so re-run each plugin's UI test or screenshots after a kit edit and bump each plugin's version.

## Using it in a plugin

```
import maker_kit.jsfx-inc
import maker_undo.jsfx-inc      // only if you want undo / A/B

@init
K_ACC = 0xe0522b;               // this plugin's accent colour
mk_un_init(60000, 32);          // free memory for undo: about (128 + (2*32 + 4) * size) floats
k = 1; loop(25, k != 20 ? mk_un_slider(k); k += 1; );   // every slider that is part of the sound
mk_un_mem(SC_A, 28);            // and every memory range that is part of the sound
mk_un_ready();

@gfx 980 620
u_scale(980, 620);              // UIS = HiDPI factor x window zoom; all kit drawing multiplies by it
u_fonts();                      // the system UI face at the kit sizes
UIA = 1; strcpy(#hint_str, "");
u_input_frame();                // sets mx, my, m_cap, m_wheel, m_click, m_rclick, m_dclick, m_release, k_ch
mk_te_key(k_ch) ? k_ch = 0;     // typed value field eats keys first
te_done ? apply_typed(te_done_id, te_val);
mk_te_click_outside();
mk_un_frame_begin(m_click || m_rclick || m_wheel != 0 || k_ch > 0);
k_ch == 26 ? ((m_cap & 8) ? mk_redo() : mk_undo(); k_ch = 0;);   // Ctrl+Z / Ctrl+Shift+Z

u_colh(K_BG, 1); gfx_rect(0, 0, gfx_w, gfx_h);
x = u_header(12, 10, 956, 40, "MY MAKER", K_ACC);
u_panel(12, 58, 356, 302, "SECTION", K_ACC);
n = u_pp_knob(100, cx, cy, 20, "Decay", val_str, norm, def_norm, K_ACC, -1);   // -1 = no modulation target
...
mk_te_draw();
u_hintbar(12, 596, 956, 20, #status);
u_cursor_apply();
mk_un_frame_end((m_cap & 3) || te_id >= 0);
```

Every widget that has a hover state writes a sentence into `#hint_str`; the host may overwrite it afterwards with something more specific.

### Rules the kit relies on

- **UI thread only.** Every `u_*`, `g_*`, `L_*`, `te_*` and `mk_*` function is for `@gfx`. EEL2 function locals are shared, so calling them from `@block` or `@sample` corrupts state.
- **Logical pixels.** Widgets take coordinates in the `@gfx` design size (for example 980×620). Draw your own shapes with the `g_*` calls (`g_rect`, `g_line`, `g_circ`, `g_arc`, `g_arc_w` (thick arc), `g_tri`, `g_rrect`) and divide `gfx_measurestr` results by `UIS`.
- **Respond on mouse-down.** Buttons, segmented cells and toggles act on press, not release. Don't add easing to UI values: it makes the plugin feel slow.
- **One open menu or field at a time.** `dd_open` names the open in-window menu (draw it last, after every panel, and hide the mouse from the panels while it is open). `te_id` names the open typed field.
- **EEL2 names are case-insensitive.** `MKU_PEND` and `mku_pend` are the same variable. Never give a flag or local the same letters as a kit global.
- **Test hook.** `gmem[90..93]` (enable, x, y, mouse_cap) overrides the mouse in logical px for automated tests (screenshot y − 29 in the sandbox).

## Widgets

| Function | Returns | Use |
| --- | --- | --- |
| `u_header(x, y, w, h, name, acc)` | x after the name | Top bar with accent dot and plugin name |
| `u_panel(x, y, w, h, title, acc)` / `u_well(x, y, w, h)` | | Flat section with a small caption / recessed display area |
| `u_pp_knob(id, cx, cy, rad, label, val_str, norm, def_norm, acc, tgt)` | new norm | Knob: vertical drag, Shift fine, wheel, double-click default, Alt-click type. `tgt >= 0` adds modulation routing |
| `u_pp_val(id, x, y, w, h, label, val_str, norm, def_norm, acc, tgt)` | new norm | Compact drag field with the same gestures |
| `u_hslider(id, x, y, w, h, norm, def_norm, acc, val_str)` | new norm | Horizontal slider: click jumps, drag, Shift fine, wheel, double-click, Alt-click |
| `u_drag_pill(id, x, y, w, h, label, val, lo, hi, def, ppu, step, acc, tint)` | new value | Number pill dragged in real units |
| `u_seg_bg(x, y, w, h)` + `u_seg_cell(x, y, w, h, label, active, acc)` | 1 on press | Segmented control (mallets, modes). Size cells to their labels (`u_text_w(label, 3) + 10`) when names differ in length |
| `u_toggle(x, y, w, h, label, on, acc)` | 1 on press | Chip with an LED |
| `u_flat_btn(x, y, w, h, label, active, acc)` | 1 on press | Flat button |
| `u_confirm_btn(id, x, y, w, h, label, confirm_label, acc)` | 1 on confirm | Two-click button for destructive actions |
| `u_dropdown(id, x, y, w, h, label, acc)` + `u_menu_begin(n)`, `u_menu_item(i, label, active)`, `u_menu_end()` | 1 on pick | In-window menus that never block audio or animation; always placed fully inside the window (below, above, or pinned to the edge; rows squeeze if the window is shorter than the menu) |
| `u_meter(x, y, w, h, l, r)` | | Stereo level meter |
| `u_hintbar(x, y, w, h, status)` | | Bottom line: `#hint_str` on the left, a status string on the right |
| `te_open(id, x, y, w, init_str)`, `mk_te_key`, `mk_te_click_outside`, `mk_te_draw`, `te_parse` | `te_done`, `te_done_id`, `te_val` | Typed values. `te_parse` accepts `+3.5`, `-12 dB`, `1.5k`, `250ms`, `30L`/`30R` |
| `u_text`, `u_text_c`, `u_text_r`, `u_text_w`, `u_text_h`, `u_fit_name`, `u_caption` | | Text in the kit fonts (see "Text and scale") |
| `L_row`, `L_left`, `L_right`, `L_free` | | Simple left/right layout cursor |
| `u_cursor(id)` + `u_cursor_apply()` | | Mouse cursor shape for the frame |

**Palette:** `K_BG`, `K_SURF`, `K_SURF2`, `K_CTRL` (resting control fill), `K_WELL`, `K_LINE`, `K_TXT`, `K_SUB`, `K_DIM`, `K_TRK` (knob and slider track), `K_CAP` / `K_CAPH` (knob cap), `K_MENU` / `K_MENUL`, corner radii `R_PANEL` (9) / `R_CTRL` (6), and colours `K_CYAN`, `K_AMBER`, `K_TEAL`, `K_VIO`, `K_GRN`, `K_GOLD`, `K_ROSE`. `K_ACC` is the plugin accent; set it in `@init`.

## The Kit 3 look

Maker Kit 3 gives each Maker its own coloured world, in the spirit of a playful device family, while keeping text as large and as high-contrast as Kit 2.

- **Tinted surfaces.** `mk_pal(acc)` derives `K_BG`, `K_SURF`, `K_SURF2`, `K_CTRL`, `K_WELL`, `K_LINE`, `K_TRK`, the knob caps and the menu colours from the accent: same hue, saturation cut to about 0.65x, dark lightness. Yellow-to-green hues are pulled toward orange so a gold accent gives warm brown, not olive. `u_scale()` calls it whenever `K_ACC` changes, so a plugin only sets `K_ACC` in `@init`. Text stays at least 10:1 (`K_TXT`), 6.8:1 (`K_SUB`) and 4.6:1 (`K_DIM`) on panels and controls for every accent in the suite.
- **Solid accent fills.** Active buttons, segments, toggles, the hovered menu row and the header badge are filled with `u_blk(acc)`: the accent lifted toward white until dark text on it reads at least 6:1. Draw labels on it with `mk_ink(fill)`, which returns a dark ink or white, whichever contrasts more. Use the same pair for any selection a plugin draws itself.
- **Shapes.** `u_fill_rr` draws rounded boxes row by row with anti-aliased corners, so pills (radius = h/2) have clean ends. Buttons, segments, toggles, dropdowns and drag pills are pills.
- **Tactile depth.** `u_soft(x, y, w, h, r, fill)` is a raised fill (light top edge, dark bottom edge); `u_inset(...)` is a recessed one (wells, segment tracks, meters, slider tracks). `u_glow(x, y, w, h, r, col, a)` draws a cheap halo of a few alpha outlines for hover, drag or routing. `u_tint(c)` is `c` mixed 45% toward white, for accent-coloured text.
- **Knobs.** A thick value arc on a dark track, a raised cap with a pointer, and an accent halo while hovered or dragged. A knob whose default is the middle (bipolar) draws its arc from 12 o'clock. The value under the mouse turns accent-tinted; resting values stay white.
- **Header.** The plugin name sits in a solid accent badge with an ink "power" dot. Write the name in capitals, like the other Makers.

All of it is drawing only: hit areas, signatures, return values and gestures are the same as Kit 2, so plugin layouts and UI tests keep working.

## Text and scale

Readability comes first: every Maker has to be easy to read on a 100% Windows display, not only on a Retina Mac.

- **Font face.** `u_fonts()` picks the system UI face once: **Segoe UI** on Windows, **Helvetica Neue** on macOS, **Inter** (or the desktop's default sans) on Linux. A face counts as present when it measures differently from a made-up name. The choice is in `#mk_face`.
- **Sizes are em sizes.** REAPER's `gfx_setfont` size is the font's cell height, which differs per face, so the kit multiplies by the face's cell/em ratio (`mk_fcell`). Text has the same visual size whichever face is found:

  | Font | Use | Em size |
  | --- | --- | --- |
  | 1 | Plugin name in the header | 14.5 bold |
  | 2 | Panel titles, captions | 12 bold |
  | 3 | Buttons, values, menus, body text | 12.5 |
  | 4 | Knob labels, hints, metadata | 12 |
  | 5 | Big display text (empty states) | 20 bold |
  | 6 | Large values | 13 bold |

  For another size use `gfx_setfont(n, #mk_face, em * mk_fcell * UIS)` with n from 7 to 15 (16 is the kit's scratch slot).
- **Contrast.** `K_TXT` is for values and anything the user reads often, `K_SUB` for labels, `K_DIM` only for disabled controls or metadata. All three stay readable on `K_SURF` and `K_CTRL`.
- **Sharp text.** The kit rounds text positions to whole pixels. Do the same in plugin code (`floor(x + 0.5)`) so text never lands between pixels and blurs.
- **Window zoom.** `u_scale(design_w, design_h)` sets `UIS` to the HiDPI factor (`gfx_ext_retina`, which the kit opts into in `@init`) times a zoom that fits the design size into the window. Drag the window bigger and every control and line of text is redrawn bigger, never stretched. A window smaller than the design zooms out (down to 0.75) so nothing is clipped; the zoom keeps the backing store within 2048 px (the `gfx_setimgdim` limit), and moves in 1/16 steps. Code that sizes offscreen images must use `W * UIS` / `H * UIS` and re-create them when `UIS` changes.
- **GPU.** JSFX drawing is REAPER's software renderer (LICE); a JSFX can't draw with the GPU. It's fast enough for these UIs (the UI tests check a frame-time budget), so keep drawing cheap: no per-pixel loops over big areas each frame; cache heavy backgrounds in an offscreen image (`gfx_dest`, `gfx_blit`) and redraw them only when they change.

## Undo and A/B (`maker_undo.jsfx-inc`)

The kit snapshots the registered sliders and memory ranges instead of asking each widget to record itself:

- `mk_un_frame_begin(started)` saves a pending snapshot on the frame a gesture starts (a click, wheel or key).
- `mk_un_frame_end(busy)` pushes that snapshot once the gesture is over (`busy` false) **and** the state actually changed. Keep `busy` true while a button is held, a typed field is open, or shortly after a wheel notch, so one gesture is one step.
- `mk_undo()` / `mk_redo()` restore with `slider_automate`, so REAPER sees the change. They set `#mk_un_msg`, `mk_un_msg_t`, and `mk_un_restored = 1` for the rest of that frame, so the host can re-sync anything it derives from the restored state.
- `mk_ab_select(0 or 1)` switches A/B (the slot you leave is saved); `mk_ab_copy()` copies the current sound to the other slot.
- `mku_n` and `mku_rd` count undo and redo steps for buttons and tests. History is not saved with the project.

Leave out anything that is not part of the sound: instance ids, edit counters, playback state. Auditions (a strike, a preview) should not start a gesture, so they never fill the undo list.

## Maker Bus (`maker_bus.jsfx-inc`)

A JSFX can attach to one gmem namespace, and each older Maker has its own, so they can't see each other. The bus is one shared namespace, `tRoshanMakers`, that Makers and their Lua services use instead:

```
options:gmem=tRoshanMakers
import maker_bus.jsfx-inc

@block
mb_block(slider_id, KIND, PROTOCOL_VERSION);   // claims and beats this instance's slot (audio thread)

@gfx
a = mb_addr();                 // this instance's slot, or -1 before the first block
mb_service_on() ? ...          // a service ticked in the last 1.5 s
mb_cmd(type, a1, a2, a3, a4);  // queue a command for the service (ring of 16)
mb_str(addr, #dst);            // read a (length, bytes) string the service wrote
```

- **Slots**: 64 slots of 8192 floats from address 8192, claimed by instance id; a slot is free again 3 s after its last audio block. The service gives a copied plugin (same id) a new id.
- **Header**: 0 service heartbeat, 1 service version (0 = off), 2 owner (one service at a time), 3 layout version, 4 service time, 5 stop request. 8..127 are reserved for tests (the kit's mouse hook at 90..93 and telemetry at 40..63 live there).
- **Slot layout, commands and the list format** are documented in the include's header and in `Effects/Macro Maker/dev/README.md`.
- **Compatibility**: Makers with their own namespace keep it until they join the bus; when one joins, its old Lua protocol moves into its slot and its scripts read both for one release.

## Maker Service (`service/`)

One background helper for every Maker, so a user starts one thing, once. `tRoshan_Maker Service.lua` finds each
`tRoshan_<Maker> - Link service.lua` in the Maker folders next to its own and runs it as a part.

- **Parts are separate scripts.** A Lua script can attach one gmem namespace at a time, and REAPER drops a namespace
  nobody holds, so parts with different namespaces (LFO Maker's `WhooshLFOLink`, the bus) can't share one script: the
  segment would be emptied every time the script switched away. The service runs each part's own action instead
  (`Main_OnCommand`; registered with `AddRemoveReaScript` if ReaPack didn't), with the ext state `tRoshanMakers/part`
  = 1 so the part knows it was started by the service.
- **A part's action run by hand starts the service.** Each link service begins with a check: `part` not set means a
  person (or an old toolbar button or startup entry) ran it, so it calls `Functions/Maker Service autostart.lua`
  `start()` and ends. When the Maker Service action isn't in the action list, the part runs on its own as before.
- **One stop.** The service polls the parts' toggle states twice a second. When one ends (Stop in a Maker window), it
  ends the others (running a toggle-style action again ends it) and itself. Running the service again does the same.
- **One question.** On the first run by hand it asks once whether to start with REAPER (ext state
  `tRoshanMakers/asked_autostart`, never under `REAPER_SANDBOX_OUT`). Yes adds a marked block to `Scripts/__startup.lua`
  and removes the older per-Maker blocks. `tRoshan_Maker Service - Start with REAPER.lua` toggles it later.
- **One at a time.** Bus header 6 = the service's last tick time, 7 = its owner id; a second copy (another Maker
  folder's) sees a fresh heartbeat and ends quietly.
- **Copies.** `sync-maker-kit.sh` copies `service/` into every Maker folder that has a `tRoshan_* - Link service.lua`;
  list the three files in that Maker's `//provides:` (`[script main]` for the two actions, `[script nomain]` for the
  `Functions/` file). With two Makers installed the action shows twice in the action list; either copy works.
- **Adding a Maker**: give it a `tRoshan_<Name> - Link service.lua` with the same first-lines check (copy it from Macro
  Maker's), a toggle-style `set_action_options(1 | 4)`, and an end on its window's Stop. The service picks it up.

## Testing

- `Effects/Modal Forge/dev/ui_test.lua` is the pattern for kit UI regressions: drive the mouse hook, read telemetry the plugin writes to `gmem`, check what each gesture changed, measure frame time, and take shots.
- `Effects/Phase Sampler/dev/ui_shots.lua` takes scripted screenshots of many UI states.
- After any kit change, run both plugins' UI tests and compare screenshots before and after.
