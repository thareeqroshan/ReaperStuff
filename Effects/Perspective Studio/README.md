# Distance Maker

Place a sound in a room. Move a wall between the source and listener to hear what gets through.

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.6](https://img.shields.io/badge/version-1.6-3ec6b8?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

## Hear the difference

1. Add **JS: Distance Maker** to a track. Play a dry sound, or press **Repeat** to use the built-in voice.
2. Drag the green source on the map. Drag along the distance curve to move it straight toward or away from the listener.
3. Press **Block path**, then **Clear path**. The source stays put. Switch between wood, glass and concrete to hear what gets through.
4. Choose a **Room**. Adjust **Reverb** to blend in the reflections. Stop Repeat before rendering your track.

The path turns green when clear, amber when sound bends around an edge, and pink when it goes through the wall. Drag either end of the wall to change its length and angle. Turn the ring around **L** to face the listener in a different direction.

## Draw the attenuation

Open **Edit curves** (**Curves** in portrait). Start a loop or press **Repeat**, then select one property. The white line follows the source. Move **Distance** to listen along the curve without changing its shape.

| Curve | What you hear |
| --- | --- |
| Volume | The direct level before the wall, from −80 to 0 dB |
| Low-pass | How much top end reaches the listener before wall and head filtering |
| High-pass | How much bass disappears with distance. Set the point to 0 Hz for Off |
| Spread | How far the sound opens across stereo. Try a source on one side |
| Reverb send | How strongly the source feeds the selected room. Choose a room other than Dry |

Drag a point or tap empty space to add one. Select a point to type metres and a value, or choose **Remove**. **Smooth** rounds the transitions. **Reset curve** restores just that property. Each curve holds up to six points including its two ends.

## Go further

- **Fine tune** opens **Falloff & wall** for the shape of the curve, air loss and minimum obstruction. **Tone & mix** has the colour, stereo field, effect mix, output and test signal. **Done** takes you back.
- **Preset** recalls a whole setup. Try **Behind a door** or **Down the hall**. An asterisk marks changes. Choose **Save as custom** to recall them later. **Randomise** replaces Custom with a new setup.
- **A/B** compares two settings. Right-click A or B to copy the current setting into the other slot. Use **Undo** to back out of a drag or a preset change.
- Narrow windows stack the controls below the map. Drag the distance slider to change range. Reverb is under **Fine tune** → **Tone & mix**.

## Working in REAPER

Installing Distance Maker through ReaPack also installs two actions. **Snap perspective to scene cuts** turns markers or regions into stepped preset changes. **Export attenuation table** copies the curve for Wwise or FMOD. Both work without ReaImGui.

Existing projects keep their preset numbers, Custom setting and parameter positions. Game Bed has been removed. Projects that used it no longer generate that background audio. Its two parameter slots are inactive.

[Sound design recipes](docs/TUTORIAL.md) · [Shortcuts and parameter reference](docs/REFERENCE.md) · [Developer notes](dev/README.md)
