# Visual Maker: Every Effect and Control

[Overview](../README.md) · [Tutorial & Recipes](TUTORIAL.md)

- [The listener](#the-listener) · [The window](#the-window) · [Sources](#sources) · [Effects](#effects) · [Speed](#speed) · [Troubleshooting](#troubleshooting)

## The listener

**JS: Visual Maker** goes on the track you want to follow. Audio and MIDI pass through unchanged, with no latency.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **Listener** | 1 | 1 to 4 | The number effects use to find it |
| **Low / Mid / High hits sensitivity** | 50% | 0 to 100% | How small a jump counts as a hit. 0 switches hits off |
| **Low below** | 120 Hz | 40 to 300 Hz | Top of the Low band. In REAPER's parameter list, not in the window |
| **High above** | 5000 Hz | 2 to 12 kHz | Bottom of the High band. In the parameter list |
| **Relearn** | | | Forgets the loudest moment heard, so levels are measured afresh |

It listens while the transport runs, playing or recording, and while rendering. What it heard stays for scrubbing for about the last 2 minutes 40 seconds (the waveform for the last 10 seconds) until REAPER closes.

## The window

Run **tRoshan_Visual Maker - Add video effects** from the Actions list.

| Action | How |
| --- | --- |
| Preview an effect | Hover its picture |
| Add it to the selected track | Click its picture |
| Show an effect's controls | Click its name on the right |
| Switch it off or on | Click its dot |
| Remove it | Click its **×** |
| Reset a slider | Double-click it |
| Fine steps | Ctrl-drag (Cmd-drag on macOS) |
| Play or stop | Space |
| Undo / redo | Ctrl+Z / Ctrl+Shift+Z |

The window follows the selected track and grows when you resize it. The same controls are in each effect's own FX window as knobs, where choices show as numbers.

## Sources

| Source | What it follows |
| --- | --- |
| **Level** | The whole sound |
| **Low, Mid, High** | The loudness of each band |
| **Low hits** | Kicks and bass attacks |
| **Mid hits** | Snares, claps, consonants, plucks |
| **High hits** | Hats and other bright attacks |
| **Notes** | MIDI note-ons, scaled by velocity |
| **Beat** | Every quarter note at the project tempo. Works without a listener |

## Effects

### Punch

<img src="media/fx-punch.gif" width="420" alt="Punch">

Zooms, shakes and twists the picture on every hit.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Low hits | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Zoom** | 0.35 | 0 to 1 | How far it jumps in on a hit |
| **Shake** | 0.3 | 0 to 1 | Camera shake after the hit |
| **Twist** | 0.2 | 0 to 1 | Turn, left or right by chance on each hit |
| **Smear** | 0.4 | 0 to 1 | Zoom blur while the picture moves |
| **Release** | 0.35 | 0.05 to 2 | Seconds to settle |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Glitch

<img src="media/fx-glitch.gif" width="420" alt="Glitch">

Tears the picture into slices, splits its colours and drops blocks on every hit.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Mid hits | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Tear** | 0.4 | 0 to 1 | How far slices slide sideways |
| **Colour split** | 0.4 | 0 to 1 | Distance between the red and blue pictures |
| **Blocks** | 0.35 | 0 to 1 | Number of enlarged blocks dropped in |
| **Slices** | 14 | 2 to 40 | How many slices the picture is cut into |
| **Release** | 0.3 | 0.05 to 2 | Seconds until the picture is clean again |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Trails

<img src="media/fx-trails.gif" width="420" alt="Trails">

Leaves glowing echoes that fly outward, turn and change colour with the sound.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Low | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Length** | 0.8 | 0 to 1 | How long echoes last. 0 is off |
| **Fly** | 0.45 | -1 to 1 | Echoes grow outward (above 0) or shrink inward (below 0) |
| **Twist** | 0.15 | -1 to 1 | Echoes turn as they go |
| **Colour drift** | 0.25 | 0 to 1 | Echoes change hue as they age |
| **Release** | 0.4 | 0.05 to 2 | Seconds for the push from the sound to settle |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Flash

<img src="media/fx-flash.gif" width="420" alt="Flash">

Flashes, inverts, over-exposes or gates the picture. Can trigger photosensitive viewers: keep it gentle in public work.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Mid hits | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Amount** | 0.6 | 0 to 1 | Strength |
| **Mode** | 0 | 0 to 3 | 0 Flash, 1 Invert, 2 Expose, 3 Gate (dark between hits) |
| **Hue** | 40 | 0 to 360 | Flash colour, in degrees |
| **Colour** | 0.15 | 0 to 1 | 0 is white, 1 is the full colour |
| **Release** | 0.25 | 0.05 to 2 | Seconds to fade |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Mirrors

<img src="media/fx-mirrors.gif" width="420" alt="Mirrors">

Folds the picture into a kaleidoscope that turns and breathes with the sound.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Low | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Segments** | 6 | 2 to 24 | Number of folds |
| **Breathe** | 0.4 | 0 to 1 | How much the sound zooms and turns the pattern |
| **Spin** | 0.15 | -1 to 1 | Steady turning, either way |
| **Zoom** | 0 | -1 to 1 | Closer or further into the picture |
| **Release** | 0.5 | 0.05 to 2 | Seconds to settle |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Ripples

<img src="media/fx-ripples.gif" width="420" alt="Ripples">

Every hit drops a stone in the picture; rings of refraction run out from it.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Low hits | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Amount** | 0.45 | 0 to 1 | How strongly rings bend the picture |
| **Ring size** | 0.5 | 0.05 to 1 | Width of a ring |
| **Speed** | 0.5 | 0.05 to 2 | How fast rings run out |
| **Scatter** | 0.4 | 0 to 1 | 0 starts every ring in the centre, 1 anywhere |
| **Release** | 1.2 | 0.1 to 4 | Seconds until a ring has calmed |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Glow

<img src="media/fx-glow.gif" width="420" alt="Glow">

Bright parts of the picture bloom with the sound.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Level | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Amount** | 0.4 | 0 to 1 | Bloom added by the sound |
| **At rest** | 0.1 | 0 to 1 | Bloom that is always there |
| **Threshold** | 0.45 | 0 to 1 | How bright a part must be to bloom |
| **Size** | 0.5 | 0 to 1 | How far the bloom spreads |
| **Tint** | 0 | 0 to 1 | 0 keeps the picture’s own colours |
| **Tint hue** | 30 | 0 to 360 | Tint colour, in degrees |
| **Release** | 0.4 | 0.05 to 2 | Seconds to fade |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Cuts

<img src="media/fx-cuts.gif" width="420" alt="Cuts">

Cuts between the video tracks, or between framings of one clip, in time with the sound.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Low hits | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Order** | 0 | 0 to 1 | 0 In turn, 1 Random |
| **Shortest shot** | 0.4 | 0.05 to 4 | Hits closer to the last cut than this many seconds are ignored |
| **Reframe** | 0.35 | 0 to 1 | Crops each shot differently, up to this much |
| **Drift** | 0.25 | 0 to 1 | A slow push in while a shot lasts |
| **Own video** | 1 | 0 to 1 | 1 also uses the video on this track, 0 only the tracks below |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Spectrum

<img src="media/fx-spectrum.gif" width="420" alt="Spectrum">

The spectrum as bars, mirrored bars, a ring or a mountain line, over the picture.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **Style** | 0 | 0 to 3 | 0 Bars, 1 Mirror, 2 Ring, 3 Mountain |
| **Height** | 0.5 | 0.05 to 1 | Height of the loudest bar |
| **Bar width** | 0.7 | 0.1 to 1 | Bar thickness against the gap |
| **Position** | 0.95 | 0 to 1 | Moves the drawing up or down |
| **Hue** | 190 | 0 to 360 | Colour of the lowest notes, in degrees |
| **Hue range** | 110 | -360 to 360 | How far the colour travels toward the highest |
| **Dim picture** | 0.35 | 0 to 1 | Darkens the video behind |
| **Release** | 0.35 | 0.05 to 2 | Seconds for a bar to fall |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Scope

<img src="media/fx-scope.gif" width="420" alt="Scope">

The waveform itself as a glowing line, a ring or a stereo figure.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **Style** | 0 | 0 to 2 | 0 Line, 1 Ring, 2 Stereo figure |
| **Gain** | 0.5 | 0 to 1 | Height of the wave |
| **Window** | 0.03 | 0.005 to 0.2 | Seconds of sound shown |
| **Thickness** | 0.3 | 0.05 to 1 | Line thickness |
| **Glow** | 0.6 | 0 to 1 | Halo around the line |
| **Hue** | 165 | 0 to 360 | Line colour, in degrees |
| **Colour** | 0.6 | 0 to 1 | 0 is white, 1 is the full colour |
| **Dim picture** | 0.35 | 0 to 1 | Darkens the video behind |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Sparks

<img src="media/fx-sparks.gif" width="420" alt="Sparks">

A burst of glowing sparks flies out on every hit.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **React to** | Low hits | 9 sources | What moves the effect: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes, Beat |
| **Sparks** | 90 | 5 to 200 | Sparks per hit. Softer hits throw fewer |
| **Speed** | 0.7 | 0.05 to 1.5 | How fast they leave |
| **Size** | 0.5 | 0.05 to 1 | Spark size |
| **Fall** | 0.35 | -1 to 1 | Above 0 they fall, below 0 they rise |
| **Hue** | 28 | 0 to 360 | Main colour, in degrees |
| **Hue range** | 50 | 0 to 360 | Spread of colours around it |
| **Scatter** | 0.35 | 0 to 1 | 0 bursts in the centre, 1 anywhere |
| **Life** | 1.1 | 0.1 to 3 | Seconds the longest-lived sparks last |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

### Notes

<img src="media/fx-notes.gif" width="420" alt="Notes">

MIDI notes as glowing bars that leave the keys as you play them.

| Control | Default | Range | What it does |
| --- | --- | --- | --- |
| **Direction** | 0 | 0 to 1 | 0 Rise from the bottom, 1 Scroll left from the right |
| **Seconds shown** | 4 | 1 to 12 | Time a note takes to cross the frame |
| **Lowest note** | 36 | 0 to 108 | MIDI note at one edge (36 = C2) |
| **Highest note** | 84 | 12 to 127 | MIDI note at the other edge (84 = C6) |
| **Hue** | 200 | 0 to 360 | Colour of the lowest note, in degrees |
| **Hue range** | 160 | -360 to 360 | How far the colour travels toward the highest |
| **Glow** | 0.6 | 0 to 1 | Flare as a note starts and while it is held |
| **Dim picture** | 0.45 | 0 to 1 | Darkens the video behind |
| **Listener** | 1 | 1 to 4 | Which Visual Maker it follows, 1 to 4 |

## Speed

Video effects run on the processor, and cost grows with picture size. On a 4-core cloud machine without a graphics card, Punch and Glow took about 15 ms per frame at 1920 × 1080; a frame at 30 fps lasts 33 ms. If playback stutters:

- Work at 1280 × 720 or smaller in **Project Settings › Video** and raise it for the render. The effects scale with the picture.
- Switch effects off with their dots while you work on others.
- Rendering is never affected: it takes as long as it needs.

## Troubleshooting

| What you see | Why, and what to do |
| --- | --- |
| Nothing moves | Play at least once with **JS: Visual Maker** on a track that makes sound. Its window should say **Listening**. Check that the **Listener** numbers match |
| Everything moves a little, all the time | The hits are too sensitive, or **React to** is a level. Try one of the hits sources |
| Hits are missed in quiet parts | Raise **Hit sensitivity** |
| Effects became weak after turning the track down | Press **Relearn** in the listener and play through once |
| The picture hesitates on the first scrub | You are somewhere the listener has not heard. Play that part once |
| Notes stays empty | Put Visual Maker before the synth, and check the note range |
| The first render differs a little from the next | The listener was still learning the loudest moment. Play the song through once first |
| "Another track uses this number" | Two listeners share a number. Change one of them |
| The video window is empty | **View › Video**, and check that REAPER can play the clip without effects |

Effects are copied into the project when you add them, so updating Visual Maker never changes a finished project. Remove and add an effect again to get a newer version.
