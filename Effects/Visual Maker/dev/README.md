# Visual Maker: Developer Notes

| File | Role |
| --- | --- |
| `visual_maker.jsfx` | The listener: analysis in `@block`/`@sample`, window in `@gfx` (Maker Kit) |
| `video/_visual_maker_lib.eel` | What every effect starts with: waits for the sound, reads the signal, prepares the picture |
| `video/*.eel` | One effect each. `//@lib` is replaced by the library when the effect is added |
| `video/*.jpg` | Previews: 16 frames in a 4 × 4 sheet |
| `tRoshan_Visual Maker - Add video effects.lua` | Inserts effects with `TrackFX_SetNamedConfigParm(tr, fx, "VIDEO_CODE", code)` and draws their controls |

## How a frame finds its sound

REAPER asks for video at a different time than it processes audio. During playback audio runs slightly ahead. During a render **video runs up to about 0.8 s ahead of the audio** (measured, REAPER 7.86, FFmpeg sink), which is why the stock `video_sample_peeker` needs a second of latency.

Visual Maker stores the signal against project time instead: slot `floor(time * 100)`. An effect looks up its own frame's slot. If it isn't there, `vm_wait` spins until the listener writes it. That holds the video thread, not the audio thread, so a render simply lines up. It gives up when:

- the listener is stopped and nothing arrives for 0.4 s (0.06 s the next time): someone is scrubbing over an unheard part
- the listener is already past this time, or more than 4 s away
- nothing at all happens for 0.8 s: there is no listener

Each start, loop or jump begins a new *pass*, and slots carry their pass number, so a render never picks up a slot from before an edit. The tail of the previous pass stays valid for 1.5 s for the frames still on their way around a loop point.

Effects compute releases from history (`vm_value`) and particles from hit times, so most have no state and give the same picture at any frame rate and when scrubbing. Trails and Cuts keep state and reset on a jump.

Levels are divided by the loudest value heard, kept in `@serialize`. A decaying peak would make each render depend on what played before it.

## Shared memory

`options:gmem=tRoshanVisualMaker`. Listener *n* (0..3) starts at `n * 2097152`.

| Offset | Content |
| --- | --- |
| +0 | heartbeat (`time_precise`) |
| +1, +2 | block position, `play_state` |
| +3, +4 | pass number, slots written |
| +5, +6 | when the last jump happened, project time it jumped from |
| +8, +9, +10 | waveform rate, newest waveform index, loudest sample |
| +11, +12 | listener instance id, notes written |
| +100 to +1000 | free for the dev harness |
| +1024 | 1024 notes × 8: start, end (-1 while held), pitch, velocity 0..1, pass |
| +524288 | 262144 stereo waveform pairs at about 24 kHz |
| +1048576 | 16384 slots × 64 |

A slot: 0 `index + 1 + pass * 16777216`, 1 to 4 level/low/mid/high, 5 to 7 last low/mid/high hit time, 8 to 10 their strength, 11 to 13 last note time/velocity/pitch, 14 slow level, 16 to 63 spectrum bands (40 Hz to 16 kHz, 60 dB).

## Writing an effect

Copy `video/flash.eel`, the shortest. The first line must be `// Visual Maker: Name` (the window recognises effects by it) and the second a one-line description. Add it to `FX` in the window script, and to `CHOICES` when a control is a list.

- `s = vm_source()`: the picture, always canvas-sized, black when there is no video
- `v = vm_value(vm_src, rel)`: the signal, 0..1
- `t = vm_hit(vm_src)`, `vm_hit_before(vm_src, t)`: hit times going back, strength in `vm_str`, -1000 for none
- `vm_hash(x)`: a repeatable random number, usually from the hit time
- `vm_view(...)`, `vm_view_to(...)`: zoom, turn and move in one filtered blit

Video processor traps met here:

- A function with a `global(...)` list must also list `gmem`, or the effect fails to compile **silently** and the video passes through.
- A `gfx_xformblit` table must not cross a 65536 boundary; the result is black.
- `gfx_evalrect` code sees the effect's variables, but `r g b a` are the pixel.
- Per-pixel code costs far more than blits. Do soft work at half or quarter size.

## Tests

```bash
python3 "Effects/Visual Maker/dev/make_assets.py" /tmp/vm/assets          # song, clips, true hit times
S='reaper-sandbox --env VM_ASSETS=/tmp/vm/assets --env VM_REN=/tmp/vm/ren --shots-dir /tmp/vm/shots --script'
$S "Effects/Visual Maker/dev/signal_test.lua"     # hits, notes, passes, repeatable renders
$S "Effects/Visual Maker/dev/live_test.lua"       # real-time playback, scrubbing, placement
$S "Effects/Visual Maker/dev/window_test.lua"     # the window, with real mouse events
$S "Effects/Visual Maker/dev/empty_test.lua"      # no video, no listener
VM_FX=... $S "Effects/Visual Maker/dev/render_all.lua"   # renders each effect, reports speed and frames without sound
```

They can run side by side. Render times are only meaningful alone. `VM_REN` must exist.

An effect that fails to compile still loads and passes the picture through; `render_all.lua` catches that because it then counts every frame as having no sound.

## Docs media

```bash
mkdir -p /tmp/vm/ren
$S .../render_all.lua   # with these entries, split over a few parallel runs:
#   punch@city  mirrors@shapes  scope@sea  spectrum@sea:style=2  ripples@sea:amount=0.7  glitch@shapes
#   cuts@city  sparks@city  notes@city  trails@city  flash@shapes  glow@city
#   cuts@city:reframe=0.3+punch:zoom=0.25+glow:amount=0.15+spectrum:style=2;dim picture=0.1+sparks:sparks=70
python3 "Effects/Visual Maker/dev/make_media.py" /tmp/vm/ren previews
SANDBOX_SCREEN=2500x1000x24 $S .../ui_media.lua
python3 "Effects/Visual Maker/dev/make_media.py" /tmp/vm/ren gifs
```
