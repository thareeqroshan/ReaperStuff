# Macro Maker — Tutorial & Sound Design Guide

> [← Back to README](../README.md) · **[Controls, Shortcuts & FAQ](REFERENCE.md)** · **[Developer Notes](../dev/README.md)**

This guide walks through Macro Maker from an empty track to a chain you can play with one hand, then gives recipes for common sound design jobs. Every step is live: nothing renders until you render.

---

## 1. Setting up

1. Put **JS: Macro Maker** at the **top** of the track's FX chain. REAPER passes a parameter link on within the same audio block only to plugins *below* the source; a plugin above Macro Maker follows one block (about 20 ms at 1024 samples) late. The target row marks such a plugin with an amber dot, and its hint says so.
2. Start the Maker Service: press **?** in REAPER (Show action list), type `maker service` and run **`tRoshan_Maker Service`**. Until it runs, the header shows an amber **Start the Maker Service · How?** pill; click it for the step-by-step guide. Once it runs, the header changes to **● Maker Service on**.
   - The Maker Service is one quiet background helper for every Maker: it runs Macro Maker's and LFO Maker's link services together. If you already started it for LFO Maker, there is nothing to do.
   - The first time you run it, it asks whether to start with REAPER from now on. Say **Yes** and it is always ready. Change your mind later with the action **`tRoshan_Maker Service - Start with REAPER`** (a toggle; it adds or removes a marked block in `Scripts/__startup.lua` in REAPER's resource folder and leaves the rest of that file alone).
   - The service is what lets the window map by touch, list each macro's targets and edit their ranges. It runs in the background until you run the action again or right-click **Maker Service on › Stop the Maker Service** (that stops it for every Maker).
   - Mappings themselves don't need it. They are REAPER parameter links and keep working in renders, after a restart, and with the service stopped.
3. Add the plugins you want to control below Macro Maker. Any plugin works: REAPER's own (ReaEQ, ReaVerb, ReaDelay), VST/VST3/CLAP/AU plugins and JSFX, including the other Makers.

If the header says **Maker Service can't see this** (amber), the service is running but this Macro Maker is in a project tab that isn't the active one. Switch to its tab.

### The guide
The first time you open a Macro Maker, a guide with three steps opens over the window: **Start the Maker Service**, **Map a knob**, **Turn the macro**. The step you're on is raised and edged in gold with its number on a solid gold disc; each one ticks itself off (a green disc with a tick and a **done** pill) when you've done it (the service is running, the macro has a target, you turned a macro that drives something). Close it with **Got it**, **Esc** or a click outside, and reopen it any time with **?** in the header. Once closed, it stays closed for that Macro Maker (saved with the project).

<p align="center">
  <img src="media/demo-guide.gif" alt="The guide opening, closing, reopening from the amber pill and ticking off step 1" width="100%">
</p>

---

## 2. Mapping by touch

1. Click a macro cell (its name or empty space) to select it. Its targets appear on the right.
2. Press **+ Map**. The knob gets a pulsing ring and the targets panel says *Move any knob on this track*.
3. Move any knob of any plugin on the track. A row appears for it at once, flashing green, and a green **Linked** pill names the parameter at the bottom of the list. While mapping, the macro's card and the target list are outlined and lit in the macro's colour.
4. Move another knob to add it as well. Keep going: one macro can drive many parameters.
5. Press **Done** or **Esc**.

<p align="center">
  <img src="media/demo-map.gif" alt="Mapping three parameters to Decay and two to Occlusion Amount, then turning it" width="100%">
</p>

What happens when you map:

- **No jump.** The parameter's range is set so the macro's current position lands exactly on the parameter's current value, sweeping up to half of the parameter's range. (If the parameter sits at an extreme and the macro is mid-way, a small move is unavoidable; set the macro to 0% first to avoid it.)
- **Auto naming.** A macro still called *Macro n* takes the name of the first parameter it drives (`Decay (s)` becomes **Decay**). Double-click the name to rename it.
- **Map mode follows the selection.** While mapping, click another macro cell and the next touched knob goes to that macro instead. This is the quickest way to set up several macros in one pass.
- **One macro per parameter.** A parameter can follow one source. Touching a parameter that already follows another macro moves it to this one. Touching a parameter linked to something else (an LFO Maker lane, another plugin) replaces that link, and the hint line tells you.
- **What can't be mapped.** A knob on another track, Macro Maker's own controls, and take FX. The hint line explains each refusal.

---

## 3. Ranges, inversion and units

Each target row has a bar:

| Part | Meaning |
| --- | --- |
| **Left handle** (a pill in the macro's colour) | Where the parameter sits when the macro is at **0%** |
| **Notched handle** | Where it sits at **100%** |
| **Shaded band** | The part of the parameter's range the macro sweeps, in the macro's colour |
| **White tick** | Where the parameter is now |
| **Text, top right** | Both ends in the parameter's own units, for example `1.8 s – 14 s` |

Gestures on the bar:

- **Drag an end** to move it. **Shift** drags finely.
- **Drag one end past the other** to invert: the macro now turns the parameter down as it goes up. The hint line shows *(inverted)*.
- **Drag the middle** to move the whole span without changing its size.
- **Double-click** for the full range (0% → 100% of the parameter).
- **Right-click the row** for **Invert range**, **Full range** and **Unlink**.
- **×** unlinks the parameter. It stays where it is.

<p align="center">
  <img src="media/demo-range.gif" alt="Pulling range ends, inverting Source Distance, then sweeping the macro" width="100%">
</p>

Inverted ranges are what make one macro feel like a single gesture. A **Distance** macro can raise *Source Distance* while lowering a filter's cutoff and a dry level, all in the right direction.

Mapping and range edits are REAPER project changes: undo them with REAPER's own **Edit › Undo** (each is one step named *Macro Maker: ...*). Ctrl+Z inside the Macro Maker window undoes macro values, variations, locks and the morph.

---

## 4. Variations

The **Variations** panel holds eight snapshots of the eight macro values.

- **Click an empty slot** (a recessed well with a **+**) to store the current macros there; it becomes a raised card with a bar graph of the eight macros.
- **Click a stored slot** to recall it. The slot whose values match the macros right now is tinted and glows in gold.
- **Shift-click** a stored slot to store over it.
- **Right-click** a slot for **Store the macros here**, **Recall**, **Clear**, and **Put on morph corner A–D**.

Each slot draws its eight values as small bars in the macro colours, so you can compare slots without recalling them.

<p align="center">
  <img src="media/demo-variations.gif" alt="Storing four variations with Rand in between, then recalling 1, 3 and 2" width="100%">
</p>

### Glide

**Glide** (top right of the panel) sets how long the targets take to reach a new value after a recall, a roll or a morph move: drag it, use the wheel, or double-click for the default 40 ms. Set it to a few hundred milliseconds to turn a variation recall into a smooth sweep you can record, or to *off* for instant switches. The knob shows the new value at once; a small white dot on its ring shows the output catching up.

Glide also smooths knob moves and automation, which removes zipper noise on parameters that click when stepped.

---

## 5. The morph pad

The four corners of the pad each hold a variation. By default corner **A** is slot 1, **B** slot 2, **C** slot 3 and **D** slot 4; click a corner chip to choose another slot. The tiles in the Variations panel show which corner they sit on.

- **Drag the puck** and the macros blend between the corners (bilinear: the middle is an equal mix of all four). Dragging turns **Morph** on.
- **Double-click** the pad to centre the puck.
- **On** hands the macros to the pad. Click it again (or turn any macro knob) to hand them back to the knobs. The knobs keep the values the pad gave them, so nothing jumps.
- A corner whose slot is empty drops out of the blend. With two filled corners the pad is a crossfade.

<p align="center">
  <img src="media/demo-morph.gif" alt="Visiting each corner, then circling the pad" width="100%">
</p>

**Morph X** and **Morph Y** are ordinary parameters: write automation for them, link them to an LFO Maker lane, or MIDI-learn them to an XY pad on a controller.

---

## 6. Rand and locks

**Rand** in the header rolls every macro that isn't locked. Choose how far:

| Amount | What it does |
| --- | --- |
| **Nudge** | Small moves (±8%) around the current values: a humanised version of the same sound |
| **Vary** | Medium moves (±25%): a sibling of the sound |
| **Wild** | Anywhere: a new sound from the same chain |

Click a macro's **padlock** to lock it (or right-click the cell › **Lock**). A locked padlock sits on a solid round chip in the macro's colour, and locked macros keep their value whatever you roll. A good habit: lock the macro that sets the level or the pitch, then roll the character.

<p align="center">
  <img src="media/demo-randlock.gif" alt="Locking Decay, rolling Vary four times, then undoing the last roll" width="100%">
</p>

Every roll is one undo step, so **Ctrl+Z** brings back the one before. Rand while morphing first hands the macros back to the knobs.

---

## 7. Undo, A/B and typed values

- **Ctrl+Z** / **Ctrl+Shift+Z** (or **Undo** / **Redo**) step through macro moves, rolls, recalls, stores, locks, corner choices, Glide and the morph. Each gesture is one step.
- **A/B** keeps two complete states (macros, variations, locks, morph). Click **B** to start B as a copy of A, change it, and click between them to compare. Right-click A/B to copy the current state to the other slot.
- **Alt-click** a macro knob or Glide to type a value (`64`, `250ms`).
- **Double-click** a knob to reset it to 0%.

---

## 8. Automating macros

Each macro is a REAPER parameter (**Macro 1 (%)** … **Macro 8 (%)**). Arm automation, show the envelope in the track's **Envelopes** list, and draw. Because every target follows the macro, one lane moves the whole chain, and Glide smooths stepped automation.

Also automatable: **Morph**, **Morph X**, **Morph Y**, the four corner choices, **Glide** and **Rand Amount**.

---

## 9. Without the Maker Service

The service is for comfort, not for sound. Without it you can still link anything by hand:

1. In the target plugin's window click **Param › FX parameter list › Parameter modulation/MIDI link** and pick the parameter (or touch it and use **Param › Parameter modulation/MIDI link** for the last touched one).
2. Tick **Link from MIDI or FX parameter** and choose **Macro Maker › Out n**.
3. Set the base value and scale as you like.

Macro Maker drives those links exactly like the ones it makes. When you start the service later, it lists them under the right macros and you can edit their ranges from the window.

---

## 10. Sound Design Recipes

### One-knob distance
Map a **Distance** macro to Distance Maker's *Source Distance* (range near → far), a low-pass cutoff on an EQ (inverted: open → closed) and a reverb's wet level (low → high). One knob now walks a sound away from the listener. Store **near**, **mid** and **far** as variations and morph between them for a fly-away.

### Impact designer
Put Resonance Maker and a transient shaper or compressor below Macro Maker. Map **Weight** to Resonance Maker *Size* and *Body Mix*, **Material** to *Morph X*, **Snap** to the compressor's attack (inverted) and *Exciter Brightness*. Store a light, medium and heavy hit and use **Rand › Nudge** to get round-robin variations of each before you print them.

### Whoosh builder
Map **Speed** to Doppler Maker's speed and a band-pass cutoff, **Size** to a reverb size and a pitch shifter (inverted), and **Air** to a noise layer's level. Draw automation on **Speed** only and the rest follows.

### UI sound families
Map **Pitch**, **Brightness**, **Length** and **Grit** across a synth or a sampler, an EQ and a saturator. Build one good click, store it, then **Rand › Vary** with **Pitch** locked to make a family of siblings: confirm, cancel, hover, error.

### Creature morph
Put four creature vocal treatments on the morph corners (a pitch-and-formant shift, a ring modulator, a vocoder blend, a growl distortion), each stored as a variation of the same macros. Ride the morph puck while the voice actor plays and record the automation.

### Live ambience mixer
Map one macro per ambience layer's level (room tone, wind, distant traffic, birds). Store *calm*, *busy*, *storm* and *night*, put them on the corners, and automate **Morph X / Y** across a scene. Glide at 1–2 s makes every change a slow, natural crossfade.

---

> [← Back to README](../README.md) · **[Controls, Shortcuts & FAQ](REFERENCE.md)**
