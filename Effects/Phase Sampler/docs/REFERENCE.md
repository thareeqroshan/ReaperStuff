# Phase Sampler: Shortcuts, Reference & FAQ

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)

Quick-lookup reference for **Phase Sampler v1.3**. Shortcuts come first; expand a section below for parameters, modulation targets, the loader actions and troubleshooting.

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Anywhere** | Ctrl+Z · Ctrl+Shift+Z (or Ctrl+Y) | Undo · Redo |
| | Drop audio files | Load into the next empty slots |
| | Esc | Leave Route Mode / close a dropdown / cancel typing |
| **Knobs & values** | Drag up/down · Shift+drag | Adjust · Fine adjust |
| | Double-click | Reset to default |
| | Alt-click | Type a value (`250`, `-6`, `1.5k`, `30L`), Enter applies |
| | Right-click | Clear modulation on that control |
| **Modulation ring** | Drag · Alt-click · Double-click | Set depth · Type depth · Clear route |
| **Modulator `+`** | Drag onto a control | Route that source to it |
| | Click | Route Mode: drag any glowing control for depth, **Done**/Esc to finish |
| **Waveform** | Drag orange flags · amber dots | Trim start/end · Set fade in/out |
| | Space · Double-click · ▶ button | Play the selected slot at its root |
| **Slot tabs** | Click · Double-click | Select · Select and play |
| | Click LED · Click hover `x` | Mute/unmute · Remove slot |
| | Left/Right or `[` `]` · Wheel over strip | Step slots · Scroll the strip |
| **Slot pills** (Gain/Tune/Root) | Drag or scroll · Double-click · Alt-click | Adjust · Reset (Root → C4) · Type |
| **Key Map keyboard** | Click key · Drag numbered root · Right-click key | Play (selects its slot) · Move that root · Make it the selected slot's root |
| **Velocity lanes** | Click lane | Play that layer and select its slot |
| **Clear all** | Click twice | Remove every sample (second click confirms) |

---

## Detailed Reference

<details>
<summary><strong>Parameters, ranges and defaults</strong> (automatable sliders)</summary>

| # | Name | Range | Default | Note |
| :-: | --- | --- | --- | --- |
| 1 | Master Gain | −24 … +12 dB | 0 | ALL SLOTS |
| 2 | Master Pan | −100 … +100 % | 0 | |
| 3 | Pitch | −24 … +24 st | 0 | Master Pitch |
| 4 | Fine Tune | −100 … +100 ct | 0 | |
| 5 | Sample Start | 0 … 100 % | 0 | Offset inside each slot's trim |
| 6 | Filter Mode | Off, Lowpass, Highpass, Bandpass, Notch | Lowpass | State-variable filter |
| 7 | Filter Cutoff | 20 … 20000 Hz | 20000 | |
| 8 | Filter Resonance | 0 … 95 % | 10 | |
| 9 | Drive | 0 … 100 % | 0 | |
| 10 | Play Mode | One-Shot, Gate, Loop Fwd, Loop Ping-Pong | One-Shot | |
| 11 | Multi-Sample Mode | Shuffle, Round Robin, No-Repeat, Random, Velocity, Key Map, Stack | Shuffle | |
| 12 | Keytrack Pitch | Off / On | On | Pitch follows key distance from the slot's root |
| 13 | Polyphony | 1 … 16 | 12 | |
| 14–17 | Amp Attack / Decay / Sustain / Release | 0.5–4000 ms / 1–5000 ms / 0–100 % / 1–5000 ms | 1 / 250 / 100 / 120 | |
| 18–21 | Mod Env A / D / S / R | same ranges | 5 / 300 / 0 / 200 | |
| 22 | LFO Shape | Sine, Tri, Saw, Square, S&H | Sine | |
| 23 | LFO Rate | 0.05 … 20 Hz | 2 | |
| 24 | LFO Sync | Free / Sync | Free | |
| 25 | LFO Retrig | Free / Retrig | Retrig | |
| 26 | LFO Amount | 0 … 100 % | 100 | |
| 27–28 | Macro 1 / Macro 2 | 0 … 100 % | 0 | |
| 29 | Vel to Amp | 0 … 100 % | 50 | |
| 30 | Edit Count | — | — | Internal: bumps on every edit so REAPER saves the state |
| 31 | Selected Slot | 0 … 15 | 0 | |
| 32 | Random Mode | Bipolar / Unipolar | Bipolar | |
| 33 | Instance ID | — | — | Internal: targets loader messages at one instance |

Per-slot settings (trim, fades, gain, pan, tune, reverse, normalize, on/off, root) and the modulation matrix are saved with the project, not as sliders.

</details>

<details>
<summary><strong>Modulation sources and targets</strong></summary>

**Sources:** Mod Env, LFO, Random (one value per note, Bipolar or Unipolar), Velocity, Note (key position), Macro 1, Macro 2. Amp Env shapes the volume of each voice and is not a routable source.

**Targets:** Master Pitch, Start, Master Gain, Pan, Cutoff, Reso, Drive, Amp Attack, Amp Decay, Amp Release, Mod Env Decay, LFO Rate, LFO Depth.

**Humanize** sets Random → Pitch ±1.5 st, Start +3 %, Gain ±1.5 dB, Pan ±14 %, Cutoff ±12 %.

</details>

<details>
<summary><strong>Loader actions</strong></summary>

| Action | Does |
| --- | --- |
| `tRoshan_Phase Sampler - Create from selection.lua` | New track named after the first sample, armed for all MIDI inputs, Phase Sampler added and opened, selection loaded into slots 1… |
| `tRoshan_Phase Sampler - Load selection into sampler.lua` | Finds the focused or selected track's Phase Sampler (adds one if needed) and appends the selection into empty slots |

Both read selected **Timeline items** first (item start offset and length become the slot trim, plus fades, item × take volume, pan, take pitch and reverse), or selected **Media Explorer** files when no items are selected (needs js_ReaScriptAPI). Up to 16 entries.

</details>

## FAQ & Troubleshooting

<details>
<summary><strong>Notes play nothing</strong></summary>

Check that the track is armed and its input is set to MIDI (Create from selection does this for you), and that at least one slot is loaded and not muted. In **Key Map**, look at the keyboard: notes below the lowest root use the lowest slot, so every key should play something.

</details>

<details>
<summary><strong>The same sample keeps repeating</strong></summary>

You are probably in **Random** mode, or only one slot is active (muted slots leave the rotation). Switch to **Shuffle** or **No-Repeat**.

</details>

<details>
<summary><strong>A moved sample file shows as missing</strong></summary>

Slots store the file path. Reload the sample (drop it again, or use the loader actions) after moving files. Undo of a removed slot reloads from the same path.

</details>

<details>
<summary><strong>Media Explorer loading does nothing</strong></summary>

Install **js_ReaScriptAPI** through ReaPack. Timeline items load without it.

</details>

<sub>[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)</sub>
