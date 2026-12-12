# tRoshan Scripts

[![check](https://github.com/thareeqroshan/ReaperStuff/actions/workflows/check.yml/badge.svg)](https://github.com/thareeqroshan/ReaperStuff/actions/workflows/check.yml)

REAPER scripts for game audio and sound design work, distributed via ReaPack.

## Installation

In REAPER, go to **Extensions > ReaPack > Import repositories** and paste this URL:

```
https://github.com/thareeqroshan/ReaperStuff/raw/master/index.xml
```

Then install what you want from **Extensions > ReaPack > Browse packages**.

## Packages

| Package | What it does |
| --- | --- |
| Track Navigation | Eight actions to select, extend and shrink the track selection, skipping hidden tracks |
| Select only direct children | Replaces the track selection with the immediate children of the selected tracks |
| Video Scene Detect | Detects scene cuts in the selected video item and creates markers or regions |
| Create New Sound | Sets up an sfx session for game audio |
| Randomise Take Files by Group | Groups selected items by asset name and swaps the active take source |
| Item Properties Randomizer | Randomises properties across the selected items |
| Rename Selected Regions | Includes region and track renaming actions with prefix, suffix, literal find/replace, full-name replacement, numbering, and a live preview |
| Create Regions From Selected Items | Creates one region per selected item with take or track naming, a colour picker, and track or parent render routing |
| Create Folder From Selected Tracks | Wraps the selected tracks in a folder |
| Create Four Child Tracks | Turns each selected track into a folder with four new children and moves its media items to the first child |
| Copy FX parameters from the last focused FX | Copies the last focused FX's parameters |
| Paste FX parameters to the last focused FX | Applies previously copied parameters to the last focused FX |
| Pan item 10 units to the left / right | Pans the selected items and shows the take pan envelope |
| [LFO Maker](Effects/LFO%20Maker/README.md) | A JSFX with eight LFOs (Whoosh, Random, Envelope, Wave, Steps) that modulate plugin parameters and each other, plus the link service action that links them from its window |
| [Sampler Maker](Effects/Sampler%20Maker/README.md) | Play and edit up to 16 recordings with round robin, loops, slices, velocity layers and drag-to-route modulation. Open instruments saved on the website. |
| [Variation Maker](Effects/Phase%20Sampler/README.md) | Legacy sampler for existing projects and actions |
| [Doppler Maker](Effects/Doppler%20Forge/README.md) | An apex-locked physical Doppler and 2D kinetic motion JSFX with Hermite fractional delay, inverse-square attenuation, air absorption, ITD stereo panning, ground bounce, built-in audition sources, a draggable flight-path stage with undo and A/B, and timeline apex/variation companion scripts |
| [Resonance Maker](Effects/Modal%20Forge/README.md) | Makes any sound ring like wood, metal, glass or stone: 28 modes of twin resonators with smooth glides and real hit dynamics, Shimmer and Tension, a playable Strike & Rub surface, MIDI strikes with Key Track, 4-corner Material Morph, paintable Modal Harp, material capture from timeline items, and surface-variation scripts |
| [Macro Maker](Effects/Macro%20Maker/README.md) | Eight macro knobs that each drive any parameters on the track: map by touch, a range per target, 8 variation slots, a 4-corner morph pad, Rand with locks and Glide, plus the link service action that maps from its window |
| [MIDI Maker](Effects/MIDI%20Maker/README.md) | A MIDI generator: hold one note (or a chord) and it plays an endless, ever-changing line in key and in time. Eight shapes, harmony and chord changes, a note-value generator or a 16-step grid with chance and ratchets, velocity and length LFOs, glitch bursts, four CC outputs, repeatable loops from a seed, 41 scales |
| [Distance Maker](Effects/Perspective%20Studio/README.md) | An interactive spatial-context, distance/occlusion, and post-production worldizer JSFX with a draggable top-down stage, real-time wall occlusion/diffraction paths, undo and A/B, distance-driven FDN space, 8 perspective scenes, scene-cut automation snapping, and Wwise/FMOD attenuation table export |

## Requirements

REAPER 7. Most scripts need nothing else — these are the exceptions:

| Requirement | Needed by |
| --- | --- |
| [ReaImGui](https://github.com/cfillion/reaimgui) | Video Scene Detect, Randomise Take Files by Group, Item Properties Randomizer, Rename Selected Regions / Tracks, Create Regions From Selected Items; *(optional)* Distance Maker companion dialogs |
| [PySceneDetect](https://www.scenedetect.com/) ([CLI reference](https://www.scenedetect.com/cli/)) | Video Scene Detect |
| js_ReaScriptAPI *(optional)* | Track Navigation (scroll-into-view), Sampler Maker and Variation Maker (loading directly from Media Explorer selection) |
| LFO Maker - Link service *(installed with LFO Maker)* | LFO Maker, only to link parameters from its window and to save envelope presets |
| Macro Maker - Link service *(installed with Macro Maker)* | Macro Maker, only to map parameters by touch and to list and edit them in its window |

ReaImGui and js_ReaScriptAPI both install through ReaPack. For PySceneDetect, use the
[Windows installer](https://www.scenedetect.com/download/) (no Python needed) or, if you already
have Python, `pip install --upgrade scenedetect`.

## Creating a parent folder

Select adjacent tracks or folders at the level you want to wrap, under the same existing
parent. Selecting a folder includes its entire existing subtree; its children do not need
to be individually selected. Nested folders and closing depths are preserved, including
when the final selected track is itself a folder parent.

Unselected sibling gaps, selections crossing an existing parent's boundary, and folders
without a closing track are rejected with a message before anything changes. No tracks are
moved, and unrelated tracks retain their existing folder membership.

## Create Four Child Tracks

Select one or more non-folder tracks and run **tRoshan_Create_Four_Child_Tracks.lua**.
Each selected track becomes a folder with four new child tracks directly beneath it.
Its media items move to the first child without changing their timeline positions;
the other three children contain no media items. FX and track settings stay on the parent.

If any selected track is already a folder, the entire action is rejected before anything
changes. Existing surrounding folder boundaries are preserved, including when a selected
track closes one or more folders. The entire batch is one undo step.

## FX parameter copy/paste

The copy and paste actions support regular-track, master-track, and take FX, including
non-active takes, input/monitoring FX, and individual plug-ins inside containers. Focus the
intended plug-in window before running the action. REAPER can also report the last focused FX
after focus moves away while its window remains open. Whole containers are not copied:
focus the individual plug-in instead.

Paste requires the same plug-in identity and parameter layout (count, names, and ranges);
renaming an FX instance does not change its identity. Invalid or incompatible clipboard data
is rejected before any parameters change. A failed copy keeps the previous clipboard.
Only parameter values are copied, not a plug-in's full preset/state.

Update both actions to version 1.1 or later and make a fresh copy after upgrading. Older
clipboard contents lack the metadata needed for safe compatibility checks. The actions
remain independently installable ReaPack packages with no shared helper dependency, and the
clipboard lasts only for the current REAPER session.

## Rename Selected Regions and Tracks

Install or update **Rename Selected Regions** through ReaPack. Version 1.1 also includes
**Rename Selected Tracks** and the shared dialog helper; no separate package is required.
Both actions use paired Find/Replace and Prefix/Suffix fields, optional numbering controls,
and a preview that expands with the window. Unchanged preview names are dimmed.

Select tracks and run **tRoshan_Rename_Selected_Tracks.lua** to rename them in top-to-bottom
track order. Only selected regular tracks are renamed. Media items, FX, routing, and folder
structure stay intact; the Master track is excluded.

The region action requires a recent REAPER build exposing the native region selection APIs
(`GetRegionOrMarker`, `GetRegionOrMarkerInfo_Value`, and `GetSetRegionOrMarkerInfo_String`).
Older builds show an update prompt instead of renaming a different selection.

Select regions in REAPER, run **tRoshan_Rename_Selected_Regions.lua**, review the preview,
then click **Apply**. The preview follows the current region selection in the active project;
markers and unselected regions are never renamed. A time selection alone does not select regions.

Operations run in this order: optional full-name replacement, case-sensitive literal find/replace,
prefix, optional numbering, suffix. An empty Find field skips replacement; an empty Replace with
field removes matches. Region numbering follows timeline order (internal order breaks ties);
track numbering follows track order. Both have a configurable start, minimum digit count, and
separator. Blank resulting names are allowed. Each Apply is one undo step. Apply again to
repeat the operations on the current names; Reset clears the controls without changing names.
The preview follows the current selection in the active project. Region IDs, positions, and
colours stay intact.

## Create Regions From Selected Items

Select media items and run **tRoshan_Create_Regions_From_Selected_Items.lua**. Choose active take
names or item track names, pick a colour, and choose the item track or its immediate folder parent
as the Region Render Matrix destination. A top-level track uses Master as its parent destination.
This changes region render assignments, not track sends or audio routing.

The preview follows the selected items in the active project. **Create regions** creates one region
spanning each item's exact bounds, including overlapping items, and closes the window. Existing
regions are left untouched. The entire batch is one undo step. Missing active takes block creation
in take-name mode; track-name mode also supports empty items. Items with no positive duration block
creation in either mode. Names are used as-is, including file extensions and blank names.

## LFO Maker

**8-lane visual modulator** (`Whoosh`, `Random`, `Envelope`, `Wave`, `Steps`) for driving track FX parameters and other LFOs with exact timeline lock.

> **[Product README & Quick Start](Effects/LFO%20Maker/README.md)** · **[Tutorial & Sound Design Recipes](Effects/LFO%20Maker/docs/TUTORIAL.md)** · **[Shortcuts, Reference & FAQ](Effects/LFO%20Maker/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/LFO%20Maker/README.md">
    <img src="Effects/LFO%20Maker/docs/media/hero-overview.gif" alt="LFO Maker controlling ReaEQ and ReaDelay live in REAPER" width="100%">
  </a>
</p>

1. Add **JS: LFO Maker** to your track (above the plugins you want to modulate).
2. Run **Actions › `LFO Maker - Link service.lua`** when you want to link parameters from the window, then touch any knob on the track and click **Add** (or **Add parameter** to learn).
3. Click **`+ Add LFO`** for up to 8 lanes, toggle **Sync** for musical note values, or click **Modulate LFO** to route one LFO into another's **Rate**, **Depth**, or **Offset** (no Link service needed).

<details>
<summary>Link service, auto-start & manual linking notes</summary>

- Installing **LFO Maker** via ReaPack adds **JS: LFO Maker**, **Script: tRoshan_LFO Maker - Link service.lua**, and **Script: tRoshan_LFO Maker - Start link service with REAPER.lua**.
- Stop the service anytime via **Stop** in **Destinations** (or run the action again). Existing links are native REAPER parameter modulation and keep working without it. After updating LFO Maker, restart the service (stop, then start). Run only one copy at a time.
- Run **Start link service with REAPER** once to opt in to auto-start (adds 3 marked lines to `Scripts/__startup.lua`, leaving other lines untouched); run again to turn off.
- You can also link manually via **Parameter modulation › Link from MIDI or FX parameter › LFO Maker › Out 1–8**. Shared envelope presets live in `Data/LFO Maker/envelope presets.txt`.

</details>

## Doppler Maker

**Apex-locked physical Doppler & 2D kinetic motion engine** (`Timeline`, `Loop`, `One-shot`, `Live`) with Hermite fractional-delay Doppler, inverse-square attenuation, air absorption, micro-ITD panning, ground bounce, and built-in audition sources.

> **[Product README & Quick Start](Effects/Doppler%20Forge/README.md)** · **[Tutorial & Sound Design Recipes](Effects/Doppler%20Forge/docs/TUTORIAL.md)** · **[Shortcuts, Reference & FAQ](Effects/Doppler%20Forge/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/Doppler%20Forge/README.md">
    <img src="Effects/Doppler%20Forge/docs/media/hero-overview.gif" alt="Doppler Maker live flyby pass with wavefront rings, telemetry, and S-curve pitch scope" width="100%">
  </a>
</p>

1. Add **JS: Doppler Maker** to your track (or an empty track with the `Jet`, `Engine`, or `Sci-Fi` source) and click **Launch** (or press Space) to preview.
2. Drag **`S`**, **`C`**, **`E`**, or the **Listener** on the stage, pick from 8 **flights**, or click **Mutate** to generate fresh trajectories. `Ctrl+Z` undoes anything, and **A/B** compares two flights.
3. Run **Actions › `Doppler Maker - Pin apex to cursor.lua`** to lock **Apex Time** to an item's Snap Offset or Edit Cursor, or **`Create flyby variations.lua`** to spawn staggered L↔R variation tracks ready for batch rendering.

<details>
<summary>Installed actions & modes notes</summary>

- Installing **Doppler Maker** via ReaPack adds **JS: Doppler Maker**, **Script: tRoshan_Doppler Maker - Pin apex to cursor.lua**, and **Script: tRoshan_Doppler Maker - Create flyby variations.lua**.
- **Timeline** (default) locks the Closest Point of Approach (CPA) to `Apex Time` on REAPER's timeline so playback from any bar and offline renders always match.
- **One-shot** also responds to MIDI Note-On (pitch & velocity drive built-in exciters; MIDI passes through). Custom handle positions save automatically with your project.

</details>

## Resonance Maker

**Makes any sound ring like wood, metal, glass or stone.** 28 modes of twin resonators with smooth glides and real hit dynamics (engine 2.0), **Shimmer** and **Tension**, MIDI strikes with **Key Track**, a playable **Strike / Rub** Chladni surface, 4-corner **Material Morph** pad (12 physical recipes + `Captured Custom` + `Inspired`), paintable 28-bar **Modal Harp**, and FFT material capture.

> **[Product README & Quick Start](Effects/Modal%20Forge/README.md)** · **[Tutorial & Sound Design Recipes](Effects/Modal%20Forge/docs/TUTORIAL.md)** · **[Shortcuts, Reference & FAQ](Effects/Modal%20Forge/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/Modal%20Forge/README.md">
    <img src="Effects/Modal%20Forge/docs/media/hero-overview.gif" alt="Resonance Maker live mallet strikes morphing across materials with animated Chladni sand field and Modal Harp" width="100%">
  </a>
</p>

1. Add **JS: Resonance Maker** to dry footsteps/impacts (or an empty track) and click or drag the **Strike / Rub Surface** to trigger **Hard**, **Soft**, **Metal**, or **Wood** mallets and friction, or play it from a MIDI item (note-ons strike with velocity).
2. Drag the **Material Morph** puck across four assignable corners (or hit **INSPIRE** for procedural recipes), and paint per-mode levels (**left-drag**) or decays (**right-drag** / **Shift-drag**) on the 28-bar **Modal Harp**.
3. Run **Actions › `Resonance Maker - Capture material from selected item.lua`** to extract resonant partials from any timeline audio item via FFT, or **`Create surface variations.lua`** to build four pre-dialed surface tracks (**Wood**, **Metal**, **Stone**, **Glass**).

<details>
<summary>Installed actions & persistence notes</summary>

- Installing **Resonance Maker** via ReaPack adds **JS: Resonance Maker**, **Script: tRoshan_Resonance Maker - Capture material from selected item.lua**, and **Script: tRoshan_Resonance Maker - Create surface variations.lua**.
- Complex resonator poles ramp convexly inside the unit circle for unconditional stability across fast morphs and extreme inharmonicity.
- All Modal Harp sculpting, `Captured Custom` partials, and `Inspired` recipes persist automatically inside the REAPER project.

</details>

## Distance Maker

**Interactive 2D spatial-context, distance/occlusion simulator & post-production worldizer** with live green / amber / rose sound paths, 4 rolloff curves, distance-driven FDN space, 8 one-click scenes, Dice, undo and A/B, and Wwise/FMOD export.

> **[Product README & Quick Start](Effects/Perspective%20Studio/README.md)** · **[Tutorial & Sound Design Recipes](Effects/Perspective%20Studio/docs/TUTORIAL.md)** · **[Shortcuts, Reference & FAQ](Effects/Perspective%20Studio/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/Perspective%20Studio/README.md">
    <img src="Effects/Perspective%20Studio/docs/media/hero-overview.gif" alt="Distance Maker sweeping a sound source from a clear path, round a concrete wall's edge, to behind the wall" width="100%">
  </a>
</p>

1. Add **JS: Distance Maker** to a dialogue, SFX, or foley track and drag the **Source**, **Listener** (its ring turns the head), and **Wall / Door** obstacle on the stage.
2. Pick from 8 **scenes** (*Intimate* through *Underwater*), keep your own with **Save**, roll new ones with **Dice** (`Ctrl+Z` undoes), and audition with **Play** / **Repeat** against non-spatialized game beds (*Room*, *Battle*, *Crowd*).
3. Run **Actions › `Distance Maker - Snap perspective to scene cuts.lua`** to write square-step Scene automation from timeline markers/regions, or **`Export attenuation table.lua`** to copy/save Wwise & FMOD breakpoint tables (TSV/CSV/Markdown).

<details>
<summary>Installed actions & ReaImGui notes</summary>

- Installing **Distance Maker** via ReaPack adds **JS: Distance Maker**, **Script: tRoshan_Distance Maker - Snap perspective to scene cuts.lua**, and **Script: tRoshan_Distance Maker - Export attenuation table.lua**.
- Both companion scripts open clean ReaImGui dialogs when ReaImGui is installed and fall back automatically to direct apply / clipboard + console output otherwise.
- Switch **Background Bed** back to **No Bed** before rendering final stems.

</details>

## Macro Maker

**Eight macro knobs for the whole track:** map any plugin parameter by touch, give each target its own range (inverted if you like), store variations, morph between four of them on an XY pad, and roll Rand with per-macro locks. Mappings are REAPER parameter links, so they play in renders and work without the helper script.

> **[Product README & Quick Start](Effects/Macro%20Maker/README.md)** · **[Tutorial & Sound Design Recipes](Effects/Macro%20Maker/docs/TUTORIAL.md)** · **[Shortcuts, Reference & FAQ](Effects/Macro%20Maker/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/Macro%20Maker/README.md">
    <img src="Effects/Macro%20Maker/docs/media/demo-hero.gif" alt="Turning a macro, rolling Rand, recalling a variation and circling the morph pad" width="100%">
  </a>
</p>

1. Add **JS: Macro Maker** at the top of a track's FX chain.
2. Run **Actions › `Macro Maker - Link service.lua`**, press **+ Map** in the window and move any knob of any plugin on the track.
3. Drag each target's range, store variations, morph between them, or press **Rand**.

<details>
<summary>Installed actions notes</summary>

- Installing **Macro Maker** via ReaPack adds **JS: Macro Maker** and **Script: tRoshan_Macro Maker - Link service.lua**.
- Run the action again (or right-click **Link service on** in the window) to stop the service. Existing mappings keep working without it.

</details>

## MIDI Maker

**A MIDI generator for one finger.** Hold a note (or a chord) and MIDI Maker plays an endless, ever-changing line from it, in key and locked to the project grid: eight melodic shapes, stacked harmonies and chord changes through the key, a rhythm generator that weights note values (or a 16-step grid with per-step chance, pitch and ratchets and a Fill slider), velocity and length LFOs, glitch bursts, and four CC slots that move your synth with it. **Repeat** loops the same random line every 1 to 8 bars; **New idea** rolls another.

> **[Product README & Quick Start](Effects/MIDI%20Maker/README.md)** · **[Tutorial & Sound Design Recipes](Effects/MIDI%20Maker/docs/TUTORIAL.md)** · **[Controls, Parameters & FAQ](Effects/MIDI%20Maker/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/MIDI%20Maker/README.md">
    <img src="Effects/MIDI%20Maker/docs/media/demo-hero.gif" alt="The Play page: holding one note while MIDI Maker plays a line, trying moods, opening and closing the chord with Notes, a new idea and Repeat" width="100%">
  </a>
</p>

1. Add **JS: MIDI Maker** above the instrument on a MIDI track.
2. Hold a note (keyboard, a MIDI item, or click a key with **Latch** on).
3. On the **Play** page pick a **mood** (Melody, Sparse, Rolling, Chordal, Dreamy, Groove, Glitchy, Sparkle, Gated, Ratchet), then shape it with **Notes**, **Density**, **Range**, **Swing**, **Length**, **Repeat** and **New idea**. **More** opens every detail: **Notes**, **Harmony**, **Rhythm**, **Steps**, **Dynamics**, **Glitch**, **CC Out**. **Ctrl+Z** undoes anything.

<details>
<summary>Installed files</summary>

- Installing **MIDI Maker** via ReaPack adds **JS: MIDI Maker** and its Maker Kit files. No scripts or background service are needed.
- 2.0 replaces the 1.x Key/Chord/Arp/Feel device; a project saved with 1.x opens with 2.0's defaults.

</details>

## Sampler Maker

Insert **JS: Sampler Maker** and play the keyboard. Click **Round robin** to alternate the two included strikes. Drop your own audio onto the instrument or use **Sampler Maker - Create from selection** on selected timeline items.

[Play in your browser](https://thareeqroshan.com/makers/?maker=sampler) · [Controls, loading and project recall](Effects/Sampler%20Maker/README.md)

Save an instrument as a .smkit in the browser and open it with **Sampler Maker - Load files or instrument** in REAPER. The original Variation Maker remains available for projects that use it.

## Variation Maker (legacy)

*(Formerly Phase Sampler.)* **16-slot multi-sample & round-robin sampler** for game audio and sound design: Shuffle / Round Robin / No-Repeat / Random / Velocity / Key Map / Stack modes, drag-to-route modulators (Mod Env, LFO, per-voice Random, Velocity, Note, two Macros), one-click Humanize, undo/redo, and Timeline / Media Explorer loader actions.

> **[Product README & Quick Start](Effects/Phase%20Sampler/README.md)** · **[Tutorial & Sound Design Recipes](Effects/Phase%20Sampler/docs/TUTORIAL.md)** · **[Shortcuts, Reference & FAQ](Effects/Phase%20Sampler/docs/REFERENCE.md)**

<p align="center">
  <a href="Effects/Phase%20Sampler/README.md">
    <img src="Effects/Phase%20Sampler/docs/media/hero-overview.gif" alt="Variation Maker going from an empty drop target to six loaded variations, Key Map, Velocity lanes and Route Mode" width="100%">
  </a>
</p>

1. Select a few takes on the Timeline (footsteps, impacts, foley) and run **Actions › `Variation Maker - Create from selection.lua`**, or drag audio files onto **JS: Variation Maker**.
2. Play MIDI: every note picks a different slot. Switch **Multi-Sample Mode** to **Key Map** or **Velocity** to map slots to keys or velocity layers.
3. Click **Humanize**, or drag any modulator's **`+`** onto a knob, for per-hit variation.

<details>
<summary>Installed actions notes</summary>

- Installing **Variation Maker** via ReaPack adds **JS: Variation Maker**, **Script: tRoshan_Variation Maker - Create from selection.lua**, and **Script: tRoshan_Variation Maker - Load selection into sampler.lua**.
- Loading from the Media Explorer needs **js_ReaScriptAPI**. Timeline items work without it.

</details>

## Development

`index.xml` is generated by [reapack-index](https://github.com/cfillion/reapack-index) in GitHub
Actions. **Do not edit it by hand** — your changes will be overwritten.

To release a change: edit the script, bump `* Version:` in its header, then commit and push to
`master`. The `deploy` workflow regenerates `index.xml` and commits it. Package metadata
(version, description, changelog, bundled files) all lives in the script headers — see the
[packaging documentation](https://github.com/cfillion/reapack-index/wiki/Packaging-Documentation).

`deploy` also uploads `index.xml` to the `index` release, so it can be downloaded from
`https://github.com/thareeqroshan/ReaperStuff/releases/download/index/index.xml`. The original
`raw/master/index.xml` link still works. GitHub can temporarily serve an older copy from either
link, so a successful deploy does not guarantee immediate visibility in ReaPack.

Packages that ship several scripts use a `@metapackage` file listing them under `@provides`; see
[Track Navigation](ReaScripts/Track%20Navigation/tRoshan_Track%20Navigation.lua). Every file
bundled that way needs `@noindex` so it isn't also published as a standalone package.

An effect package can bundle scripts too: [LFO Maker](Effects/LFO%20Maker/lfo_maker.jsfx) lists
its link service and its start-with-REAPER action as `[script main]` under `provides:`, which
installs them under `Scripts` and adds them to the Action List, and their shared helper as
`[script nomain]` (installed, not added). JSFX headers use `//key: value` lines and must end with a
blank line.

To validate locally before pushing (optional, needs Ruby):

```
bundle install
bundle exec reapack-index --check
```

`.reapack-index.conf`, which reapack-index reads in both workflows and locally, makes it skip the
cached gems in `vendor/bundle` and the JSFX development folders (`Effects/*/dev`). An
`--ignore` on the command line replaces that list instead of adding to it.

Developer notes and sandbox test harnesses live under each JSFX package's `dev/` folder (ignored by ReaPack):
- [Effects/LFO Maker/dev/README.md](Effects/LFO%20Maker/dev/README.md)
- [Effects/Doppler Forge/dev/README.md](Effects/Doppler%20Forge/dev/README.md)
- [Effects/Modal Forge/dev/README.md](Effects/Modal%20Forge/dev/README.md)
- [Effects/Perspective Studio/dev/README.md](Effects/Perspective%20Studio/dev/README.md)
- [Effects/Phase Sampler/dev/README.md](Effects/Phase%20Sampler/dev/README.md)

Both workflows use `.github/actions/setup-reapack` to cache the gems pinned in `Gemfile.lock`.
An exact cache hit skips Bundler installation and configures it through environment variables;
the key includes the lockfile, Ruby version, OS version and architecture. When only the lockfile
changes, compatible cached gems are reused and Bundler installs missing versions and removes
unused ones. With no compatible cache, compiling `rugged` (libgit2) can take over a minute.
GitHub evicts caches unused for 7 days, so `check` runs twice a week on `master` to keep it warm.
To upgrade reapack-index, run `bundle update reapack-index` and commit the new `Gemfile.lock`.

Focused folder, FX, and region regressions use a small mocked REAPER API and Lua 5.4, without opening
or changing a live REAPER project. From the repository root on Windows, run:

```
lua tests\reascript_regressions.lua
```

Append `folder`, `FX`, or `Regions` to run only that group. The mocks cover hierarchy/routing boundaries,
FX target dispatch, clipboard compatibility, region creation and render assignments, and failure handling; they do not replace
testing plug-in behavior inside REAPER.

## Licence

GPL v3 unless a script header states otherwise.
