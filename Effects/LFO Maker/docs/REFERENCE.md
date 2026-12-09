# LFO Maker — Shortcuts, Reference & FAQ

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)

Quick-lookup reference for **LFO Maker v1.2**. Shortcuts are shown up front; expand any section below for detailed tables and troubleshooting.

---

## Mouse & Keyboard Shortcuts

| Where | Gesture | Action |
| --- | --- | --- |
| **Knobs** | Drag up/down · `Shift`/`Ctrl` drag | Adjust value · Fine adjustment |
| | Wheel · `Shift`/`Ctrl` wheel | Nudge (1 note value when synced) · Fine nudge |
| | Double-click | Reset to default (`1/4` synced Length/Rate; `0` synced Gap) |
| **Choice Icons** *(Shape, Play, Wave)* | Click · Wheel | Pick directly · Cycle choices |
| **Seed Die** | Click · Drag or wheel | Roll random seed · Step through seeds |
| **Lane Rail** | Click · Double-click *(All lanes)* | Select LFO · Open in One-lane view |
| | Power icon · Right-click | Turn LFO on/off · Open Lane menu |
| **Envelope Graph** | Click · Drag · `Ctrl` + drag | Add point · Move · Snap (`1/16` time, `5%` level) |
| | Double/Right-click point | Delete interior point |
| | Drag / Double-click midpoint circle | Bend segment curve · Reset straight |
| | Right-click empty space | Shapes, Flip/Reverse & Envelope presets |
| **Steps Graph** | Click / drag · `Ctrl` + drag | Paint steps · Snap to `5%` |
| | Double-click · Right-click | Reset step to `50%` · Patterns & transforms |
| **Destinations** | Drag/wheel **Depth** · Double-click | Set sweep `-100%..+100%` (`Shift`/`Ctrl` fine) · Reset `+100%` |
| | Drag/wheel **Base** · Hover row | Set resting value · Show that FX's units on graph |
| | Power icon · `×` · Header wheel | Mute (rests at Base) · Unlink · Scroll overflowing rows |
| **Cross-LFO Mod** | Drag/wheel **Amount** · Double-click | Set amount (`Shift`/`Ctrl` fine) · Reset default |
| | Click graph chip (`Rate ← LFO n`) | Jump to modulating source LFO |
| **Menus & Undo** | Click outside or `Esc` · `Ctrl+Z` | Close menu/panel · REAPER Undo / Redo |

---

## Detailed Reference

<details>
<summary><strong>Parameter Ranges & Defaults</strong> (Range + all 6 modes)</summary>

### Range (All Modes)
| Control | Range | Default | Note |
| --- | --- | --- | --- |
| **Low** | `0%` – `100%` | `10%` | `Low > High` inverts output |
| **High** | `0%` – `100%` | `80%` | |
| **Slew** | `off` – `2000 ms` | `off` | One-pole lag after Range & Depth/Offset mod |

### Whoosh
| Control | Range | Default | Synced Default |
| --- | --- | --- | --- |
| **Shape** | `Single`, `Double`, `Mixed` | `Single` | — |
| **Length** | `0.20 s` – `20.0 s` | `3.00 s` | `1/4` |
| **Gap** | `0 s` – `10.0 s` | `0.50 s` | `0` |
| **Peak at** | `5%` – `95%` | `60%` | — |
| **Curve** | `-100` – `+100` | `+40` | — |
| **Variation** | `Peak` `30%` · `Length` `30%` · `Position` `30%` · `Gap` `50%` · `Curve` `25%` (`0–100%`) · `Seed` `1–999` | | |

### Random
| Control | Range | Default | Synced Default |
| --- | --- | --- | --- |
| **Rate** | `0.05 Hz` – `20.0 Hz` | `2.00 Hz` | `1/4` |
| **Smooth** | `0%` – `100%` | `60%` | — |
| **Variation** | `Timing` `20%` · `Jump` `60%` (`0–100%`) · `Seed` `1–999` | | |

### Envelope
| Control | Range | Default | Synced Default |
| --- | --- | --- | --- |
| **Length** | `0.05 s` – `30.0 s` | `2.00 s` | `1/4` |
| **Gap** | `0 s` – `10.0 s` | `0 s` | `0` |
| **Play** | `Loop`, `One-shot` | `Loop` | — |
| **Variation** | `Level` `0%` · `Time` `0%` (`0–100%`) · `Seed` `1–999` | | |

### Wave
| Control | Range | Default | Synced Default |
| --- | --- | --- | --- |
| **Wave** | `Sine`, `Triangle`, `Saw up`, `Saw down`, `Square` | `Sine` | — |
| **Rate** | `0.01 Hz` – `20.0 Hz` | `1.00 Hz` | `1/4` |
| **Phase** | `0°` – `360°` | `0°` | — |
| **Width** | `2%` – `98%` | `50%` | — |
| **Bend** | `-100` – `+100` | `0` | — |
| **Variation** | `Rate` `0%` · `Depth` `0%` (`0–100%`) · `Seed` `1–999` | | |

### Steps
| Control | Range | Default | Synced Default |
| --- | --- | --- | --- |
| **Steps** | `1` – `32` | `8` | — |
| **Step length** | `0.02 s` – `5.00 s` | `0.25 s` | `1/4` |
| **Glide** | `0%` – `100%` | `0%` | — |
| **Swing** | `0%` – `75%` | `0%` | — |
| **Variation** | `Level` `0%` · `Time` `0%` · `Skip` `0%` (`0–100%`) · `Seed` `1–999` | | |

### Follow
| Control | Range | Default |
| --- | --- | --- |
| **Listen to** | `Track` (inputs 1/2) · `Sidechain` (inputs 3/4) | `Track` |
| **Attack** | `0.1 ms` – `500 ms` | `10 ms` |
| **Release** | `5 ms` – `5000 ms` | `200 ms` |
| **Gain** | `−24 dB` – `+24 dB` | `0 dB` |
| **Floor** | `−72 dB` – `−6 dB` | `−48 dB` |
| **Move** | `Rise` · `Duck` | `Rise` |

Peak follower on the louder channel of the pair; output = `Low + (High − Low) × (level dB + Gain − Floor) / −Floor`, clamped (turned over for Duck). One audio block of latency. No seed, no variation; Sync has no effect.

### Cross-LFO Modulation Defaults
| Target | Range | Default | Effect |
| --- | --- | --- | --- |
| **Rate** | `-100%` – `+100%` | `+33%` | Speed × $2^{3 \cdot \text{amount} \cdot v}$ (`×0.125` to `×8`) |
| **Depth** | `-100%` – `+100%` | `+100%` | Scales movement above target's `Low` |
| **Offset** | `-100%` – `+100%` | `+50%` | Adds `amount × modulator` (clamped `0–100%`) |

</details>

<details>
<summary><strong>Tempo Sync Divisions</strong> (all 18 note values)</summary>

| Division | Beats | Division | Beats | Division | Beats |
| :-: | :-: | :-: | :-: | :-: | :-: |
| `1/64` | 0.0625 | `1/8` | 0.5 | `1/2` | 2.0 |
| `1/32` | 0.125 | `1/4T` | 0.667 | `1/2D` | 3.0 |
| `1/16T` | 0.167 | `1/8D` | 0.75 | `1/1` | 4.0 |
| `1/16` | 0.25 | `1/4` *(def)* | 1.0 | `2/1` | 8.0 |
| `1/8T` | 0.333 | `1/2T` | 1.333 | `4/1` | 16.0 |
| `1/16D` | 0.375 | `1/4D` | 1.5 | `8/1` | 32.0 |

*(Synced Gap knobs also include `0` for no gap.)*

</details>

<details>
<summary><strong>Context Menus</strong> (all in-window, non-freezing)</summary>

- **Lane Menu** *(right-click rail row)*: `Copy LFO` · `Paste into LFO` · `New seed` · `Reset LFO` · `Remove LFO`
- **Envelope Menu** *(right-click empty graph)*: `Whoosh`, `Rise`, `Fall`, `Triangle`, `Gate` · `Flip vertically`, `Reverse in time` · `Load preset ▸`, `Save as preset…`, `Delete preset ▸`
- **Steps Menu** *(right-click steps graph)*: `Ramp up`, `Ramp down`, `Triangle`, `Alternate`, `Random`, `All 50%` · `Flip vertically`, `Reverse`, `Shift left`, `Shift right`
- **Modulate LFO Panel** *(Destinations header)*: `Rate` / `Depth` / `Offset` toggles per visible LFO + `New LFO`

</details>

<details>
<summary><strong>Installed Files & Data Paths</strong> (relative to REAPER Resource Path)</summary>

| Path | Purpose |
| --- | --- |
| `Effects/tRoshan Scripts/Effects/LFO Maker/lfo_maker.jsfx` | Main `JS: LFO Maker` plugin |
| `Scripts/tRoshan Scripts/Effects/LFO Maker/tRoshan_LFO Maker - Link service.lua` | Background Link & preset service |
| `Scripts/tRoshan Scripts/Effects/LFO Maker/tRoshan_LFO Maker - Start link service with REAPER.lua` | Older opt-in startup toggle action (its entry starts the Maker Service) |
| `Scripts/tRoshan Scripts/Effects/LFO Maker/tRoshan_Maker Service.lua` | The Maker Service: one background helper that runs every Maker's link service |
| `Scripts/tRoshan Scripts/Effects/LFO Maker/tRoshan_Maker Service - Start with REAPER.lua` | Start-with-REAPER toggle for the Maker Service |
| `Scripts/tRoshan Scripts/Effects/LFO Maker/Functions/LFO Maker autostart.lua` | Helper managing `__startup.lua` |
| `Data/LFO Maker/envelope presets.txt` | Shared Envelope preset library (max 64 presets) |
| `Scripts/__startup.lua` | Only edited if you opt in via Start with REAPER (3 marked lines; existing content preserved) |

</details>

---

## FAQ & Troubleshooting

<details>
<summary><strong><code>+ Add parameter</code> is greyed out — why?</strong></summary>

The Link service isn't running yet. Open **Actions › Show action list**, search **`LFO Maker - Link service.lua`** (or `maker service`), and click **Run**. It starts the Maker Service, which runs LFO Maker's and Macro Maker's link services together and asks once whether to start with REAPER.

</details>

<details>
<summary><strong>My Follow lane stays at Low (or High with Duck) — why?</strong></summary>

It hears silence. With **Listen to = Track**, LFO Maker must come **after** the sound on the track (a synth or sampler before it, or audio items). With **Sidechain**, the track needs **4 channels** and a send into channels **3/4**; check the pins (**4 in 2 out** button in the FX window) map inputs 3/4 to track channels 3/4. If the sound is quiet, raise **Gain** or the **Floor**.

</details>

<details>
<summary><strong>Do my links keep working if I stop the Link service or share the project?</strong></summary>

**Yes.** Links are native REAPER Parameter Modulation (`plink`) saved inside the `.rpp` project. You only need the service running while adding or editing links in LFO Maker's window, viewing plugin units on the graph, or saving/deleting Envelope presets.

</details>

<details>
<summary><strong>Can LFO Maker modulate plugins on another track, or in Take FX / Containers?</strong></summary>

REAPER's native Parameter Modulation only links FX within the **same track's main FX chain**. Add an instance of `JS: LFO Maker` directly to each track you want to modulate.

</details>

<details>
<summary><strong>Why do outputs freeze when I click outside REAPER?</strong></summary>

REAPER closes its audio device when stopped and unfocused by default (`Preferences › Audio › Close audio device when stopped and application is inactive`). Outputs resume as soon as REAPER regains focus or starts playing.

</details>

<details>
<summary><strong>What does <code>1 block late · Move LFO up</code> mean?</strong></summary>

The modulated plugin sits *above* `JS: LFO Maker` in the FX chain, so it receives each block's modulation one audio block late. Click **`Move LFO up`** to move LFO Maker above its targets while keeping every link intact.

</details>

<details>
<summary><strong>It says <code>Restart the link service</code> after a ReaPack update</strong></summary>

Click **Stop** in Destinations (or run `LFO Maker - Link service.lua` once to stop it), then run it again to launch the updated version.

</details>

<details>
<summary><strong>It says <code>This project isn't the active tab</code></strong></summary>

The Link service operates on the currently active REAPER project tab. Switch back to that tab to add or edit links (existing links keep playing normally).

</details>

<details>
<summary><strong>When is Timeline cross-LFO rate modulation exact under tempo changes?</strong></summary>

Unsynced→unsynced and synced→synced (without Slew) are exact under **any tempo map**. Mixing synced/unsynced LFOs (or slewing a synced modulator) is exact at constant tempo.

</details>

---

[← Overview](../README.md) · [← Tutorial & Recipes](TUTORIAL.md)
