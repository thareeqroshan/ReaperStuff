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
| LFO Maker | A JSFX with eight LFOs (Whoosh, Random, Envelope, Wave, Steps) that modulate plugin parameters and each other, plus the link service action that links them from its window |
| Phase Sampler | A Phase Plant-inspired 16-slot multi-sample and round-robin sampler with built-in modulators (Amp/Mod ADSR, LFO, Per-Voice Random, Velocity, Note/Key, Macros), inline knob modulation routing, SVF filter, drag-and-drop, and Timeline / Media Explorer loader actions |
| Doppler Forge | An apex-locked physical Doppler and 2D kinetic motion JSFX with Hermite fractional delay, inverse-square attenuation, air absorption, ITD stereo panning, ground bounce, built-in audition exciters, interactive vector flight-deck radar, and timeline apex/variation companion scripts |
| Modal Forge | A 28-mode physical-modeling modal resonator JSFX with Exciter/Body split, 4-corner Material Morph pad, playable Strike & Rub Chladni surface, paintable 28-bar Modal Harp, FFT Material Capture from timeline items, and surface-variation companion scripts |
| Perspective Studio | An interactive spatial-context, distance/occlusion, and post-production worldizer JSFX with a 2D architectural blueprint stage, real-time wall occlusion/diffraction rays, distance-driven FDN space, 8 perspective scenes, scene-cut automation snapping, and Wwise/FMOD attenuation table export |

## Requirements

REAPER 7. Most scripts need nothing else — these are the exceptions:

| Requirement | Needed by |
| --- | --- |
| [ReaImGui](https://github.com/cfillion/reaimgui) | Video Scene Detect, Randomise Take Files by Group, Item Properties Randomizer, Rename Selected Regions / Tracks, Create Regions From Selected Items; *(optional)* Perspective Studio companion dialogs |
| [PySceneDetect](https://www.scenedetect.com/) ([CLI reference](https://www.scenedetect.com/cli/)) | Video Scene Detect |
| js_ReaScriptAPI *(optional)* | Track Navigation (scroll-into-view), Phase Sampler (loading directly from Media Explorer selection) |
| LFO Maker - Link service *(installed with LFO Maker)* | LFO Maker, only to link parameters from its window and to save envelope presets |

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

Installing **LFO Maker** through ReaPack adds the effect **JS: LFO Maker** and two actions:
**Script: tRoshan_LFO Maker - Link service.lua** and
**Script: tRoshan_LFO Maker - Start link service with REAPER.lua**.

1. Start the link service when you want to link parameters from the LFO Maker window:
   **Actions › Show action list**, search `LFO Maker - Link service.lua`, **Run**. The window shows
   these steps in **Destinations** while the service isn't running. It runs in the background until
   you click **Stop** in the **Destinations** header or run the action again. A toolbar button for it
   lights up while it runs. Links you made keep working without it: you only need it to add or
   change links from the window and for envelope presets. Run only one link service at a time: if
   you also have a copy you installed by hand, stop it. The service doesn't start while another one
   is running. After updating LFO Maker, run the action twice (stop, then start) so the new version
   runs.
   It never starts by itself. To start it whenever REAPER starts, run **Start link service with
   REAPER** once; run it again to turn that off. It adds three marked lines to `Scripts\__startup.lua`
   in REAPER's resource folder (creating the file if needed; anything else in it stays as it is),
   and shows on or off in the Action List, menus and toolbars. It doesn't start or stop the service
   itself.
2. Add **JS: LFO Maker** to the track whose plugins you want to modulate. It can only drive
   parameters of plugins on the same track.
3. Pick an LFO in the rail on the left (**Add LFO** shows another, up to eight), choose its mode in
   the top bar and shape it with the settings under the graph. **Sync** turns lengths and rates
   into note values at the project tempo. **Timeline** (the default) makes every LFO follow the
   project position, so playback from any point and renders sound the same; while stopped, an LFO
   waits at its value at the edit cursor. **Free** runs the LFOs all the time and **MIDI**
   restarts them on each MIDI note.
4. Touch a plugin knob, then click **Add** in **Destinations** to link it to the selected LFO. Or
   click **Add parameter** and move the knob you want. One LFO can drive any number of
   parameters. Each one has **Depth** (how far and which way the LFO moves it), **Base** (where
   it rests), an on/off switch that mutes it, and **×** to unlink it.
5. To make the selected LFO move another LFO's **Rate**, **Depth** or **Offset**, click
   **Modulate LFO** in **Destinations** and pick the LFO and what to modulate. Each modulation is
   a row with its **Amount**, an on/off switch and **×**. This happens inside the LFO Maker, so it
   needs no link service.

Links are REAPER parameter modulation saved with the project, so they keep working when the
service isn't running; you only need it to add or change them from the LFO Maker window. You can
also link a parameter yourself with **Parameter modulation > Link from MIDI or FX parameter**,
choosing the LFO Maker's **Out 1** to **Out 8**. Envelope presets are shared by every project and
stored in `Data\LFO Maker\envelope presets.txt` in REAPER's resource folder.

## Doppler Forge

Installing **Doppler Forge** through ReaPack adds the effect **JS: Doppler Forge** and two actions:
**Script: tRoshan_Doppler Forge - Pin apex to cursor.lua** and
**Script: tRoshan_Doppler Forge - Create flyby variations.lua**.

1. Add **JS: Doppler Forge** to the track with your source audio (or to an empty track if you want
   to design a pass first using the built-in **Audition Exciter**: `Jet Noise`, `Eng Saw`, or
   `Sci-Fi`).
2. Choose a **Motion Mode** in the top bar. **Timeline Apex** (the default) locks the path's Closest
   Point of Approach (CPA) to **Apex Time** on the project timeline, so playback from any position
   and offline renders hit the exact same frame. **Loop / Free** cycles continuously, **One-Shot**
   fires on **LAUNCH FLYBY** or a MIDI note (velocity scales exciter level, note pitch sets exciter
   pitch), and **Live Fly** lets you drag the orb directly around the listener for real-time
   velocity-derived Doppler.
3. Shape the trajectory on the radar by dragging **Start `[S]`**, **Curve `[C]`** (or **Shift+Click**
   anywhere on the radar to grab `[C]`), **End `[E]`**, or the **Listener**. Pick one of the 8
   **Flight Presets** (*Classic Flyby*, *Swoop-In*, *Orbit*, *Whip-Pan*, *Dive-Bomb*, *Ricochet*,
   *Spiral*, *Hover-Dart*) or click **MUTATE** to generate a randomized path. Hold **Shift** while
   dragging knobs for fine adjustment, and **right-click** any knob or bar to reset it to its
   default.
4. To frame-lock a pass to picture or an item, select the audio item (or track), place the item's
   **Snap Offset** or the **Edit Cursor** at the exact apex frame, and run
   **tRoshan_Doppler Forge - Pin apex to cursor.lua**. It inserts or reuses Doppler Forge, matches
   **Pass Duration** to the time selection or selected item span, switches to **Timeline Apex**, and
   pins **Apex Time** to that frame.
5. To build a batch of flyby variations, select one or more source items and run
   **tRoshan_Doppler Forge - Create flyby variations.lua**. With one item selected it creates four
   staggered variation tracks below the source (alternating L→R and R→L with varied presets, radii,
   heights, and speeds, each apex-locked to its item); with multiple items selected it creates one
   variation track per item at each item's original position. The spawned items are left selected
   for batch rendering.

## Modal Forge

Installing **Modal Forge** through ReaPack adds the effect **JS: Modal Forge** and two actions:
**Script: tRoshan_Modal Forge - Capture material from selected item.lua** and
**Script: tRoshan_Modal Forge - Create surface variations.lua**.

1. Add **JS: Modal Forge** to a track with dry impacts, footsteps, hits, or tonal material — or onto
   an empty track to play it directly as a physical-modeling surface.
2. Click the **Strike / Rub Surface** to trigger a built-in mallet hit (**Hard**, **Soft**,
   **Metal**, or **Wood** in the header; horizontal position sets **Strike Position** from center to
   edge, vertical position sets velocity from soft at the bottom to hard at the top). Drag across
   the surface for continuous stick-slip rub and scrape excitation.
3. Morph between four materials in the **Material Morph** pad by dragging the puck (**double-click**
   to re-center). Click any of the four corner chips to assign any of the 12 built-in physical
   recipes (*Hollow Wood*, *Steel Plate*, *Crystal Glass*, *Sci-Fi Hull*, *Stone Cavern*,
   *Shattered Glass*, *Ceramic Pot*, *Anvil*, *Tension Wire*, *Bronze Bell*, *Plastic Hollow*,
   *Sci-Fi Armor*) plus **Captured Custom** and **Inspired**. Click **INSPIRE** in the header to
   generate a new procedural material into the nearest corner and glide the puck toward it.
4. Sculpt individual partials on the 28-bar **Modal Harp**: **left-drag** across the bars to shape
   partial levels, **right-drag** or **Shift-drag** to shape per-mode decay times, and
   **double-click** or click **FLAT** to reset. Knobs support **Shift+drag** for fine control,
   mouse wheel nudging, and **double-click** to reset. All custom harp sculpting, captured
   materials, and inspired recipes save with the REAPER project.
5. To capture a real recording as a playable material, select an audio item on the timeline and run
   **tRoshan_Modal Forge - Capture material from selected item.lua**. It analyzes the item with an
   8192-point FFT and two-window decay estimator, loads up to 28 extracted modes into the
   **Captured Custom** slot at its exact pitch, and assigns it to Corner A.
6. To generate quick material layers from dry impacts or footsteps, select one or more items and run
   **tRoshan_Modal Forge - Create surface variations.lua**. It duplicates the selected item(s) onto
   four color-coded tracks (**Wood**, **Metal**, **Stone**, **Glass**), each pre-dialed with Modal
   Forge.

## Perspective Studio

Installing **Perspective Studio** through ReaPack adds the effect **JS: Perspective Studio** and two
actions: **Script: tRoshan_Perspective Studio - Snap perspective to scene cuts.lua** and
**Script: tRoshan_Perspective Studio - Export attenuation table.lua**.

1. Add **JS: Perspective Studio** to a dialogue, SFX, or foley track. On the 2D blueprint stage,
   drag the **Sound Source**, drag the **Listener** (hold **Shift** to move Source and Listener
   together; drag the outer ring around the Listener to rotate head facing), and drag the
   **Wall / Door** obstacle (drag the middle to move it, or either end handle to resize and rotate
   it). Scroll the mouse wheel over the stage or click **[-]** / **[+]** to zoom **Stage View**.
2. Watch the live acoustic rays switch between **Emerald** (clear line of sight), **Amber** (edge
   diffraction / grazing), and **Coral** (occluded through the wall) across seven wall materials
   (*Open*, *Glass*, *Wood Door*, *Drywall*, *Concrete*, *Heavy Steel*, *Underwater*). Shape
   distance falloff with the four **Rolloff Curve** modes (*Logarithmic*, *Linear*, *S-Curve*,
   *Custom Exponential*) and scrub the graph horizontally to audition distance directly.
3. Click any of the 8 **Perspective Scenes** (*Intimate / Close*, *Mid Room*, *Next Room*,
   *Down Hallway*, *Distant Exterior*, *Car Cabin*, *Helmet / Comms*, *Underwater*) for instant
   context recalls, click **STORE CUSTOM** to save your current layout to slot `0: CUSTOM`
   (persisted with the project), or click **EXPLORE / DICE** to audition randomized spatial setups.
   Use the bottom audition bar (**TEST BURST**, **VOICE SPAM**, and non-spatialized **Background
   Bed** mixes — *Room Tone*, *Battle Rumble*, *Crowd Walla*) to check whether an asset reads
   through a mix at distance or behind cover.
4. To automate perspective changes across picture cuts, add project markers or regions (for example
   using **Video Scene Detect**), select the track, and run
   **tRoshan_Perspective Studio - Snap perspective to scene cuts.lua**. It matches marker/region
   names to scenes (`0..8`) and writes clean square-step automation on the **Perspective Scene**
   parameter (opens a compact ReaImGui picker when ReaImGui is installed, or applies directly
   otherwise).
5. To move your attenuation curve into game middleware, focus or select the track and run
   **tRoshan_Perspective Studio - Export attenuation table.lua**. It evaluates the active rolloff
   curve, air-absorption LPF, and reverb wet send across distance breakpoints, copies a
   Wwise/FMOD-ready TSV table to the clipboard, and lets you copy CSV/Markdown or save
   `Perspective_Studio_Attenuation.csv` to the project folder.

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
