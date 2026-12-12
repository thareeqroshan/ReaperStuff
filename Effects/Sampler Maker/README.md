# Sampler Maker

Play a recording across a keyboard. Choose **Round robin** and play D4 several times to alternate the two included glass strikes. The orange line follows the last take. The blue slot stays selected for editing. Click a slot to audition it without advancing the sequence.

[Play it on the website](https://thareeqroshan.com/makers/?maker=sampler)

## Install

In REAPER 7, [import tRoshan Scripts into ReaPack](../../README.md#installation) and install **Sampler Maker**. Insert **JS: Sampler Maker** on an instrument track. For live MIDI, arm the track, select the input and enable monitoring.

For a manual install, copy the JSFX, its seven `.jsfx-inc` files and both WAVs to `Effects/tRoshan Scripts/Effects/Sampler Maker/` inside the REAPER resource directory. Copy the three action scripts and their `Functions` folder to `Scripts/tRoshan Scripts/Effects/Sampler Maker/`. Load the three action scripts from the Actions window and rescan the FX browser.

The original Variation Maker package retains its original path and parameters for saved projects. Add Sampler Maker as a separate FX to use the new instrument.

## Use your own recordings

- Drop files onto the instrument to replace the demonstration bank. Drop more to append, drop one on a slot to replace it, or drop on a piano key to assign successive notes. Drop several files on **Round robin** to cycle through them.
- Use **Sampler Maker - Create from selection** to create a monitored instrument track from selected audio items in timeline order. Use **Load selection into sampler** to append to the focused instance or selected track. With no timeline audio selected, these actions can read a Media Explorer selection through the optional js_ReaScriptAPI extension.
- **Load files or instrument** opens a file picker. With js_ReaScriptAPI it can select several files at once. Choose a single `.smkit` saved in the web sampler to import its complete bank, edits, mapping and modulation. Save your REAPER project first so the extracted WAVs go into its media folder.
- Use mono or stereo clips from 5 ms to 60 seconds each, up to 16 slots and 160 seconds total, subject to the available sample memory. A short selection from a longer file can be loaded on its own. Glue items first to bake take effects, stretches or complex edits.
- The REAPER project stores edits and paths to the media. Keep the sources and extracted WAVs when moving projects. The synced LFO follows project tempo. For a portable player, the web sampler also exports a stand-alone REAPER project with a reduced set of controls.

## Play and edit

- Click the keys or play **A W S E D F T G Y H U J K** with the FX focused. **Z** and **X** shift octaves. **Space** triggers the bank. **Escape** stops it. REAPER may reserve keys for its own shortcuts.
- Drag the orange tabs to trim. Drag the circles horizontally to set fade times and vertically to shape the fades. Loop and Ping-pong reveal loop points. Use Slice to turn a recording into playable regions.
- Drag a dial vertically. Hold Shift to fine tune, double-click to reset, or click the value to enter a number. Undo and Redo keep up to 32 edit steps.
- Choose **Mapping** to move and resize zones. With four files, **Soft / loud** alternates between the first pair below velocity 64 and the second pair above it. Use **More** for shuffle, random, stack and velocity modes.
- Choose **Modulation** and drag a source onto a dial. Adjust the depth of the route, or use Macro 1 and Macro 2 to control several destinations together. The amp envelope applies to every voice.

## Development

Run the following from the repository root in the [REAPER sandbox](../../AGENTS.md). Both scripts require a disposable REAPER session. The first captures the instrument and measures live audio. The second exercises the loader actions, validation and project recall.

```sh
reaper-sandbox --script "Effects/Sampler Maker/dev/test_instrument.lua" --shots-dir /tmp/sampler-ui
reaper-sandbox --script "Effects/Sampler Maker/dev/test_loader.lua"
```

The two included glass notes are excerpts from the original glass motif on thareeqroshan.com.
