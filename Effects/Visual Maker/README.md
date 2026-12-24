# Visual Maker

**Video effects for REAPER that move to your music. Put Visual Maker on the track you want to hear, click an effect onto your video, press play.**

![REAPER 7](https://img.shields.io/badge/REAPER-7.x-2d3138?style=flat-square)
![Version 1.0](https://img.shields.io/badge/version-1.0-a58bf5?style=flat-square)
![License GPL v3](https://img.shields.io/badge/license-GPL%20v3-c4a072?style=flat-square)

<p align="center">
  <img src="docs/media/demo-hero.gif" alt="Two clips cutting on the kick with a punch zoom, a spectrum ring and sparks on every hit" width="100%">
</p>

**JS: Visual Maker** listens to a track and works out what is happening in it: how loud the lows, mids and highs are, when the kick, snare and hats hit, the spectrum, the waveform and any MIDI notes. Twelve video effects follow what it hears. Everything runs inside REAPER, on REAPER's own video processor, and what you see while playing is what you get in the render.

> **Docs:** **[Tutorial & Recipes](docs/TUTORIAL.md)** · **[Every Effect and Control](docs/REFERENCE.md)** · **[Developer Notes](dev/README.md)**

---

## The effects

| | | |
| --- | --- | --- |
| ![Punch](docs/media/fx-punch.gif) **Punch**: zoom, shake and twist on every hit | ![Glitch](docs/media/fx-glitch.gif) **Glitch**: tears, colour split and blocks | ![Trails](docs/media/fx-trails.gif) **Trails**: echoes that fly out and turn |
| ![Flash](docs/media/fx-flash.gif) **Flash**: flash, invert, over-expose or gate | ![Mirrors](docs/media/fx-mirrors.gif) **Mirrors**: a kaleidoscope that breathes | ![Ripples](docs/media/fx-ripples.gif) **Ripples**: rings run through the picture |
| ![Glow](docs/media/fx-glow.gif) **Glow**: bright parts bloom | ![Cuts](docs/media/fx-cuts.gif) **Cuts**: cut between clips in time | ![Spectrum](docs/media/fx-spectrum.gif) **Spectrum**: bars, mirror, ring or mountain |
| ![Scope](docs/media/fx-scope.gif) **Scope**: the waveform as a glowing line | ![Sparks](docs/media/fx-sparks.gif) **Sparks**: a burst on every hit | ![Notes](docs/media/fx-notes.gif) **Notes**: MIDI notes as rising bars |

> **Flashing pictures:** Flash, Glitch and Cuts can flicker fast enough to affect people with photosensitive epilepsy. Keep them gentle, or warn your audience, in anything public.

---

## Why Visual Maker?

- **Reacts to the parts, not just the volume.** Send the kick to Punch, the snare to Flash and the hats to Sparks. Each effect has one **React to** control: Level, Low, Mid, High, Low hits, Mid hits, High hits, Notes or Beat.
- **Renders match playback.** REAPER renders video up to a second ahead of the audio, which usually throws audio-reactive effects out of time. Here each frame waits for its own sound. No latency is added to your track.
- **You can scrub.** What was heard stays on the timeline, so you can stop on a kick and adjust the effect while looking at that exact frame.
- **Four listeners.** Put Visual Maker on several tracks, give each a number, and let the vocal light one layer while the drums shake another.
- **Everything automates.** Every control is a normal REAPER parameter: draw envelopes, or drive it from LFO Maker or Macro Maker.
- **No video needed.** Spectrum, Scope, Sparks and Notes also draw on black, so a song alone can become a visualiser.

---

## Quick Start

### 1. Install via ReaPack
In REAPER, go to **Extensions › ReaPack › Import repositories…** and paste:
```text
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```
Then open **Browse packages**, install **`Visual Maker`**, and click **Apply**.

<details>
<summary>What gets installed</summary>

- **JS: Visual Maker**: the listener, in REAPER's FX Browser, with the shared `maker_kit.jsfx-inc`.
- **Script: tRoshan_Visual Maker - Add video effects.lua**: the window that adds the effects and holds their controls.
- **video/**: the twelve effects and their previews, next to the script.

</details>

### 2. Listen
1. Open the video window: **View › Video**.
2. In the Actions list (press **?**), run **`tRoshan_Visual Maker - Add video effects`**.
3. Select the track with your music and click **Listen to selected track**.

### 3. Add effects
Select the track with your video and click a picture. Hover first to see it move. The effect lands at the end of the track's FX chain, and its controls appear on the right.

<p align="center">
  <img src="docs/media/demo-window.gif" alt="Hovering effects to preview them, clicking three onto the video track and changing their controls" width="100%">
</p>

Press play. If nothing moves, see [Troubleshooting](docs/REFERENCE.md#troubleshooting).

### 4. Check what it hears
Open **JS: Visual Maker** on the music track. Each bright line is a hit. Too many? Lower **Hit sensitivity** for that lane. Missing some? Raise it.

<p align="center">
  <img src="docs/media/demo-listener.gif" alt="The listener window: a coloured spectrum above scrolling lanes for low, mid, high and notes with a bright line at each hit" width="760">
</p>

**Play the song through once before you render.** Visual Maker measures levels against the loudest moment it has heard. After one full pass it knows that moment, saves it with the project, and every later render comes out the same.

---

## Where to put an effect

| Put it on | It changes |
| --- | --- |
| The track that holds the video | That video |
| An empty track above your video tracks | Everything on the tracks below, like an adjustment layer |
| The master track | The whole picture |

---

## Documentation

| Guide | What's Inside |
| --- | --- |
| **[Tutorial & Recipes](docs/TUTORIAL.md)** | A first video from a song and one clip, choosing what each effect reacts to, stems and listeners, cutting between clips, MIDI, rendering, and recipes |
| **[Every Effect and Control](docs/REFERENCE.md)** | All controls of the listener and the twelve effects with ranges and defaults, the window, speed, troubleshooting |
| **[Developer Notes](dev/README.md)** | How frames wait for their sound, the shared-memory layout, writing a new effect, test and media tooling |

<sub>GPL v3 · Part of <a href="../../README.md">tRoshan Scripts</a></sub>
