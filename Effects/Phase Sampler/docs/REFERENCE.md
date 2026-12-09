# Variation Maker: Shortcuts, Reference & FAQ

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)

Quick-lookup reference for **Variation Maker v1.7** (formerly Phase Sampler). Shortcuts come first. Expand a section below for parameter ranges, modulation scales, slot settings, the loader actions, installed files and troubleshooting.

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Anywhere in the window** | Ctrl+Z · Ctrl+Shift+Z or Ctrl+Y | Undo · Redo |
| | Drop audio files | Load into the next empty slots |
| | Esc | Leave Route Mode, close a dropdown, or cancel typing |
| | Space | Play the selected slot at its root |
| | Left/Right or `[` `]` | Select the previous/next loaded slot |
| **Knobs & values** | Drag up/down · Shift+drag | Adjust · Fine adjust |
| | Double-click | Reset to default |
| | Alt-click | Type a value (`250`, `-6`, `1.5k`, `30L`). Enter applies |
| | Right-click | Clear all modulation on that control |
| **Modulation ring** (around a knob) | Drag · Alt-click · Double-click | Set depth · Type depth · Clear that route |
| **Modulator `+`** | Drag onto a control | Route that source to it |
| | Click | Route Mode: drag any glowing control for depth. **Done**, Esc or a click on the waveform finishes |
| **Waveform** | Drag start/end lines | Trim (bubble shows the time) |
| | Drag amber dots (top) | Fade in / fade out |
| | Drag bottom flags *(Loop modes)* | Loop start / end |
| | Double-click · ▶ button | Play the selected slot |
| **Slot tabs** | Click · Double-click | Select · Select and play |
| | Click the LED · Click the hover `x` | Mute/unmute · Remove the slot |
| | Mouse wheel over the strip · Chevrons | Scroll hidden tabs into view |
| **Slot pills** (Gain / Tune / Root) | Drag or wheel · Double-click · Alt-click | Adjust · Reset (Root → C4) · Type |
| **Key Map keyboard** | Click a key | Play it and select its slot |
| | Drag a numbered root | Move the selected slot's root |
| | Right-click a key | Make it the selected slot's root |
| | `Spread roots from C4` | Give every slot its own root on C4, C#4, D4 … |
| **Velocity lanes** | Hover · Click | Read the lane's range · Play that layer and select it |
| **Top bar** | Humanize · Audition | Toggle Random variation routes · Play one note through the current mode |
| | Clear all (click twice) | Remove every sample. The second click confirms |
| **Window edge** | Drag to resize | Zoom the whole interface: every control and all text grow with the window and stay sharp |

---

## Detailed Reference

<details>
<summary><strong>Parameters, ranges and defaults</strong> (33 sliders, all hidden in REAPER's generic UI)</summary>

| # | Name | Range | Default | Note |
| :-: | --- | --- | --- | --- |
| 1 | Master Gain | −24 … +12 dB | 0 | ALL SLOTS |
| 2 | Master Pan | −100 … +100 % | 0 | Shown as `30L` / `C` / `30R` |
| 3 | Pitch | −24 … +24 st | 0 | Master Pitch |
| 4 | Fine Tune | −100 … +100 ct | 0 | |
| 5 | Sample Start | 0 … 100 % | 0 | Offset inside each slot's trim |
| 6 | Filter Mode | Off, Lowpass, Highpass, Bandpass, Notch | Lowpass | State-variable filter |
| 7 | Filter Cutoff | 20 … 20000 Hz | 20000 | Logarithmic knob |
| 8 | Filter Resonance | 0 … 95 % | 10 | |
| 9 | Drive | 0 … 100 % | 0 | Soft saturation |
| 10 | Play Mode | One-Shot, Gate, Loop Fwd, Loop Ping-Pong | One-Shot | |
| 11 | Slot Mode | Shuffle, Round Robin, No-Repeat, Random, Velocity, Key Map, Stack | Shuffle | Named "Multi-Sample Mode" before 1.4 |
| 12 | Keytrack Pitch | Off / On | On | Pitch follows key distance from the slot's root |
| 13 | Polyphony | 1 … 16 | 12 | Oldest voice is stolen with a 3 ms fade |
| 14 | Amp Attack | 0.5 … 4000 ms | 1 | |
| 15 | Amp Decay | 1 … 5000 ms | 250 | |
| 16 | Amp Sustain | 0 … 100 % | 100 | |
| 17 | Amp Release | 1 … 5000 ms | 120 | Dimmed in One-Shot |
| 18 | Mod Env Attack | 0.5 … 4000 ms | 5 | |
| 19 | Mod Env Decay | 1 … 5000 ms | 300 | |
| 20 | Mod Env Sustain | 0 … 100 % | 0 | |
| 21 | Mod Env Release | 1 … 5000 ms | 200 | |
| 22 | LFO Shape | Sine, Tri, Saw, Square, S&H | Sine | |
| 23 | LFO Rate | 0.05 … 20 Hz | 2 | In Sync mode, picks a note division instead |
| 24 | LFO Sync | Free / Sync | Free | |
| 25 | LFO Retrig | Free / Retrig | Retrig | Retrig restarts the LFO on each note |
| 26 | LFO Amount | 0 … 100 % | 100 | LFO Depth |
| 27 | Macro 1 | 0 … 100 % | 0 | Automate it to drive its routes |
| 28 | Macro 2 | 0 … 100 % | 0 | |
| 29 | Vel to Amp | 0 … 100 % | 50 | 0 % = every velocity plays at full level |
| 30 | Edit Count | — | — | Internal: bumps on every edit so REAPER saves and undoes the state |
| 31 | Selected Slot | 0 … 15 | 0 | |
| 32 | Random Mode | Bipolar / Unipolar | Bipolar | |
| 33 | Instance ID | — | — | Internal: lets the loaders target one instance |

</details>

<details>
<summary><strong>Per-slot settings</strong> (saved with the project, not automatable)</summary>

| Setting | Range | Default |
| --- | --- | --- |
| Trim start / end | 0 … 100 % of the file | From the loader (item trim) or the whole file |
| Fade in / fade out | 0 … 50 % of the trimmed length | From the item fades, or 2 ms / 5 ms |
| Loop start / end | Inside the trim | Whole trim |
| Gain | −24 … +12 dB | From item × take volume |
| Pan | −100 … +100 % | From the item/take pan |
| Tune | −24 … +24 st | From the take pitch |
| Root | MIDI note 0 … 127 | C4 (60) |
| Reverse · Normalize (to −1 dBFS) · On | toggles | From the take · off · on |

</details>

<details>
<summary><strong>Modulation sources, targets and depth scales</strong></summary>

**Sources** (each has a colour used for its `+`, rings and Route Mode):

| # | Source | Value range |
| :-: | --- | --- |
| 0 | Mod Env | 0 … 1 (ADSR per voice) |
| 1 | LFO | −1 … +1 × LFO Depth |
| 2 | Random | New value per note: −1 … +1 (Bipolar) or 0 … 1 (Unipolar) |
| 3 | Velocity | 0 … 1 |
| 4 | Note | Key distance from the slot's root over ±36 semitones → −1 … +1 |
| 5 / 6 | Macro 1 / 2 | 0 … 1 |

Amp Env shapes each voice's volume and is not a routable source.

**Targets:** Master Pitch (100 % = ±24 st), Start (set at note start), Master Gain, Pan, Cutoff, Reso, Drive, Amp Attack, Amp Decay, Amp Release, Mod Env Decay, LFO Rate, LFO Depth. Depth runs from −100 % to +100 %, and several sources on one target add up.

**Humanize** sets Random → Pitch ±1.5 st, Start +3 %, Gain ±1.5 dB, Pan ±14 %, Cutoff ±12 %. Clicking it again clears only those five routes.

</details>

<details>
<summary><strong>Slot Mode rules</strong> (exact behaviour)</summary>

| Mode | Rule |
| --- | --- |
| Shuffle | Fisher-Yates shuffle of the active slots. When a round ends, a new one starts. If its first slot equals the last one played, it is swapped with another |
| Round Robin | Cycles active slots in slot order |
| No-Repeat | Random active slot, redrawn (up to 8 times) if it equals the previous slot |
| Random | Uniform random active slot |
| Velocity | Lane = ⌊velocity × active slots⌋, in slot order |
| Key Map | Highest root ≤ note. Below the lowest root, the lowest slot. Shared roots alternate. If every active slot has the same root: note 60 + i plays the i-th active slot, wrapping outside that run |
| Stack | Every active slot starts a voice |

"Active" means loaded and not muted.

</details>

<details>
<summary><strong>LFO sync divisions</strong></summary>

1/32, 1/16, 1/8T, 1/8, 1/8., 1/4, 1/4., 1/2, 1 bar, 2 bars, 4 bars.

</details>

<details>
<summary><strong>Loader actions</strong></summary>

| Action | Does |
| --- | --- |
| `tRoshan_Variation Maker - Create from selection.lua` | Adds a track named after the first sample, arms it for all MIDI inputs, adds Variation Maker, opens it, and loads the selection into slots 1 … |
| `tRoshan_Variation Maker - Load selection into sampler.lua` | Uses the focused Variation Maker, else one on a selected track, else adds one to the selected track (or a new track), then appends the selection into empty slots |

Both read the selected **Timeline items** first, or the selected **Media Explorer** files when no items are selected (needs js_ReaScriptAPI). Up to 16 entries per run. Instances saved under the old name "Phase Sampler" are found too.

</details>

<details>
<summary><strong>Installed files</strong> (relative to REAPER's resource path)</summary>

| File | Purpose |
| --- | --- |
| `Effects/tRoshan Scripts/Effects/Phase Sampler/phase_sampler.jsfx` | The plugin (the path keeps its old name so existing projects load) |
| `…/phase_sampler_ui.jsfx-inc`, `…/phase_sampler_edit.jsfx-inc` | UI widgets and the undo engine |
| `Scripts/tRoshan Scripts/Effects/Phase Sampler/tRoshan_Variation Maker - *.lua` | The two actions |
| `Scripts/tRoshan Scripts/Effects/Phase Sampler/Functions/Variation Maker loader.lua` | Shared loader helper |

Samples are referenced by path. Variation Maker doesn't copy audio into the project.

</details>

---

## FAQ & Troubleshooting

<details>
<summary><strong>The text is too small to read comfortably</strong></summary>

Drag the plugin window bigger (its edge or corner, or widen the FX chain's plugin pane). The interface zooms to fit the window and is redrawn sharp at the new size, so text, knobs and buttons all grow together. On Windows, the text uses Segoe UI, and on macOS, Helvetica Neue. On HiDPI or scaled displays, REAPER draws the window at full resolution.

</details>

<details>
<summary><strong>I updated and "Phase Sampler" is gone from the FX browser</strong></summary>

It is now called **Variation Maker**. It is the same file, so existing projects keep loading it with all their settings. The actions are now `tRoshan_Variation Maker - …`. Re-assign any shortcuts or toolbar buttons that pointed at the old action names.

</details>

<details>
<summary><strong>Notes play nothing</strong></summary>

Check that the track is armed and its input is set to MIDI (Create from selection does this for you), and that at least one slot is loaded and not muted (its tab LED is lit). In **Key Map**, every key plays something: notes below the lowest root use the lowest slot.

</details>

<details>
<summary><strong>The same sample keeps repeating</strong></summary>

You are probably in **Random**, which allows repeats, or only one slot is active (muted slots leave the rotation). Switch to **Shuffle** or **No-Repeat**.

</details>

<details>
<summary><strong>Long notes cut off, or don't stop</strong></summary>

**One-Shot** always plays the whole trimmed slot and ignores note-off. Use **Gate** to stop on note-off (with the Amp Env release), or **Loop** to hold a sound for as long as the note.

</details>

<details>
<summary><strong>Pitch changes when I play different keys</strong></summary>

That is **Keytrack**: each slot plays at original pitch only on its root. Turn Keytrack off for a drum-kit style map, or set the slot's **Root** to the key you play.

</details>

<details>
<summary><strong>A sample went missing after moving files</strong></summary>

Slots store the file path. Reload the sample (drop it again, or use the loader actions) after moving or renaming files. Undoing a removed slot reloads from the same path.

</details>

<details>
<summary><strong>Loading from the Media Explorer does nothing</strong></summary>

Install **js_ReaScriptAPI** through ReaPack. Timeline items load without it.

</details>

<details>
<summary><strong>Undo doesn't undo a load</strong></summary>

Loads from the actions or a drop are not undo steps. Every edit made in the window is: knobs, routing, trims, slot settings and removing slots.

</details>

<sub>[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)</sub>
