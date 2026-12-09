# Macro Maker — Shortcuts, Reference & FAQ

> [← Back to README](../README.md) · **[Tutorial & Recipes](TUTORIAL.md)** · **[Developer Notes](../dev/README.md)**

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| Macro knob | Drag up/down | Turn it (Shift = fine) |
| | Wheel | Nudge 3% (Shift = 0.5%) |
| | Double-click | Reset to 0% |
| | Alt-click | Type a value in % |
| Macro name | Click | Select the macro (show its targets) |
| | Double-click | Rename (Enter applies, Esc cancels, a click outside applies) |
| Macro cell | Right-click | Menu: Rename, Lock/Unlock, Reset to 0%, Unlink all targets |
| Padlock | Click | Lock / unlock (Rand skips locked macros) |
| **+ Map** / **Done** | Click | Start / stop mapping by touch for the selected macro |
| Target range bar | Drag an end | Set where the macro starts (left handle) or stops (notched handle); Shift = fine |
| | Drag the middle | Move the whole range |
| | Drag an end past the other | Invert |
| | Double-click | Full range |
| Target row | Right-click | Menu: Invert range, Full range, Unlink |
| | **×** | Unlink (the parameter stays where it is) |
| Variation slot | Click | Store (empty slot) or recall (stored slot) |
| | Shift-click | Store over a stored slot |
| | Right-click | Menu: Store, Recall, Clear, Put on morph corner A–D |
| Glide | Drag / wheel / double-click / Alt-click | Set / nudge / 40 ms / type |
| Morph pad | Drag | Move the puck (turns Morph on) |
| | Double-click | Centre the puck |
| Corner chip | Click | Choose the variation on that corner |
| Morph **On** | Click | Hand the macros to the pad, or back to the knobs |
| **Rand** | Click | Roll every unlocked macro by the chosen amount |
| **Nudge / Vary / Wild** | Click | Rand amount |
| **A/B** | Click / right-click | Switch state / copy this state to the other slot |
| **Maker Service on** | Right-click | Stop the Maker Service |
| **Start the Maker Service · How?** (amber) | Click | Open the guide (shown while the service isn't running) |
| **?** | Click | Open / close the 3-step guide |
| Guide | **Got it**, **×**, Esc or a click outside | Close it |
| Keyboard | Ctrl+Z / Ctrl+Shift+Z (or Ctrl+Y) | Undo / redo |
| | Esc | Close the guide, else a menu, else stop mapping |
| **Window edge** | Drag to resize | Zoom the whole interface: every control and all text grow with the window and stay sharp |

---

## Detailed Reference

### Parameters
All parameters are hidden from REAPER's default slider view (Macro Maker has its own window) but are normal, automatable REAPER parameters. Parameter index = slider − 1.

| Param | Name | Range | Default | Notes |
| --- | --- | --- | --- | --- |
| 0–7 | **Macro 1–8 (%)** | 0 – 100 | 0 | The knobs. Automate these. |
| 8–15 | **Out 1–8** | 0 – 1 | follows | What targets link to: the macro (or the morph) after Glide. Written by Macro Maker every audio block; don't automate. |
| 16 | **Morph** | Off / On | Off | On: the macros follow the morph pad |
| 17 | **Morph X** | 0 – 1 | 0.5 | Left (A, C) → right (B, D) |
| 18 | **Morph Y** | 0 – 1 | 0.5 | Bottom (C, D) → top (A, B) |
| 19–22 | **Corner A–D Variation** | 1 – 8 | 1, 2, 3, 4 | Which slot sits on each corner |
| 23 | **Glide (ms)** | 0 – 2000 | 40 | 0 = off. Time constant of the output smoothing |
| 24 | **Rand Amount** | Nudge / Vary / Wild | Vary | ±8%, ±25%, anywhere |
| 25 | **Instance ID** | integer | random | Identifies this Macro Maker to the Maker Service. Don't automate |

### What is saved with the project
- The parameters above (REAPER saves them with the FX).
- In the plugin's state: the 8 variation slots, the locks, the macro names, the selected macro, and whether the guide was closed (so it opens by itself only once).
- The mappings are REAPER parameter links on the *target* parameters (Parameter modulation › Link from **Macro Maker › Out n**, base value and scale), so they are saved with the target plugins.

Undo history and A/B are not saved with the project.

### How a target follows a macro
A target's value is `min + (max − min) × Out`, where `min` and `max` are the ends of its range bar (as fractions of the parameter's range). Macro Maker stores this as REAPER's link base value (`min`) and scale (`max − min`; negative = inverted) with offset 0. REAPER clamps the result to the parameter's range.

### Morph blend
With the puck at (X, Y), the corner weights are A = (1 − X)·Y, B = X·Y, C = (1 − X)·(1 − Y), D = X·(1 − Y). Corners whose slot is empty drop out and the rest are renormalised. With no stored corner, the macros keep their knob values.

### The Maker Service
**Script: tRoshan_Maker Service.lua** is one background helper for every Maker. It starts each installed Maker's link service (Macro Maker's and LFO Maker's) as its parts:

- Run it to start, run it again to stop (or right-click **Maker Service on** in any Macro Maker window, or Stop in an LFO Maker window). Stopping from any Maker stops all of it. Only one copy runs at a time.
- It works quietly: no windows and no console output. The only question it ever asks is the one below, once.
- The old action **tRoshan_Macro Maker - Link service** still works: it starts the Maker Service (if it isn't running) and ends, so toolbar buttons and startup entries made for it keep working.
- The Macro Maker part maps the parameter you touch while a window is in Map mode, lists every link from each Macro Maker's Out 1–8 on its track (also links you made by hand), applies range edits and unlinks, and makes a REAPER undo point for each change.
- It watches the active project only. It finds each Macro Maker by its Instance ID; a copied Macro Maker gets a new ID automatically.
- The first time you run it by hand, it asks once whether to start with REAPER. **Yes** adds a marked block to `Scripts/__startup.lua` in REAPER's resource folder that runs the service when REAPER starts (the rest of that file is kept as it is; the older per-Maker startup blocks are replaced by this one). **Script: tRoshan_Maker Service - Start with REAPER.lua** turns this on and off later; its toggle state shows whether it is on.
- It talks to the plugins through the **Maker Bus** (shared memory `tRoshanMakers`); see the [developer notes](../dev/README.md).

### Installed files
| File | Where |
| --- | --- |
| `macro_maker.jsfx` | `Effects/tRoshan Scripts/Effects/Macro Maker/` |
| `maker_kit.jsfx-inc`, `maker_undo.jsfx-inc`, `maker_bus.jsfx-inc` | same folder (shared Maker Kit copies) |
| `tRoshan_Macro Maker - Link service.lua` | `Scripts/tRoshan Scripts/Effects/Macro Maker/` (in the Actions list) |
| `tRoshan_Maker Service.lua`, `tRoshan_Maker Service - Start with REAPER.lua` | same folder (in the Actions list; shared with the other Makers) |
| `Functions/Maker Service autostart.lua` | same folder (used by the actions above) |

---

## FAQ & Troubleshooting

**The header says "Start the Maker Service".**
Press **?** in REAPER (Show action list), type `maker service` and run **tRoshan_Maker Service**. Say **Yes** when it asks to start with REAPER. Without it, the window can't map by touch or list targets, but existing mappings still work.

**The text is too small to read comfortably.**
Drag the plugin window bigger (its edge or corner, or widen the FX chain's plugin pane). The interface zooms to fit the window and is redrawn sharp at the new size, so text, knobs and buttons all grow together. On Windows, the text uses Segoe UI, and on macOS, Helvetica Neue. On HiDPI or scaled displays, REAPER draws the window at full resolution.

**I don't want to run the service by hand every time.**
Run **tRoshan_Maker Service - Start with REAPER** once (or say Yes when the Maker Service first asks). It starts the service now and whenever REAPER starts. Run it again to turn that off.

**I see "tRoshan_Maker Service" twice in the Actions list.**
Each Maker package ships its own copy, so with both Macro Maker and LFO Maker installed there are two. They are the same: run either. Only one runs at a time.

**How do I see the guide again?**
Click **?** in the header.

**The header says "Maker Service can't see this".**
The service runs, but this Macro Maker's project tab isn't the active one. Switch to its tab.

**I touched a knob and nothing happened.**
Check the hint line: Macro Maker only maps plugins in the same track's FX chain (not other tracks, not take FX, not itself). Some plugins only report a touch when you drag their knob in their own window or REAPER's parameter list; moving a hardware control doesn't count as a touch. Also make sure **+ Map** shows **Done** (mapping is on).

**A target follows late or steps.**
It is above Macro Maker in the chain (the amber dot): move Macro Maker to the top. REAPER updates links once per audio block; lower the buffer size for finer steps, and use Glide to smooth them.

**A parameter jumps when I map it.**
It sat at an extreme of its range while the macro was mid-way. Undo in REAPER, set the macro to 0% (or 100%), and map again. Or drag its range ends afterwards.

**I moved a mapped knob in the plugin and its range changed.**
That is REAPER's behaviour for linked parameters: moving the parameter itself moves the link's base value, which is the range's 0% end. Set the range from Macro Maker's bar instead.

**Can one parameter follow two macros?**
No, a REAPER parameter follows one link source. Map it to the macro that matters most, or chain: link a macro to another Macro Maker's macro.

**Does it work with LFO Maker?**
Yes. An LFO Maker lane can drive a macro (link it to *Macro n (%)*) or *Morph X / Y*, and Macro Maker can drive LFO Maker's own parameters. A parameter can't follow both at once.

**Does it cost CPU?**
Almost none: the audio thread only computes eight smoothed values per block and passes audio through untouched.

---

> [← Back to README](../README.md) · **[Tutorial & Recipes](TUTORIAL.md)**
