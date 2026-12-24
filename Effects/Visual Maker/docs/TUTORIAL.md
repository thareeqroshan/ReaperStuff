# Visual Maker: Tutorial & Recipes

[Overview](../README.md) · [Every Effect and Control](REFERENCE.md)

## Your first video

You need a song on one track and a clip on another.

1. Open the video window with **View › Video**, and run **tRoshan_Visual Maker - Add video effects** from the Actions list.
2. Select the song track. Click **Listen to selected track**. This adds **JS: Visual Maker** to it; your audio passes through unchanged.
3. Select the video track. Click **Punch**. Press play: the picture jumps on the kick.
4. Click **Glow**. It follows the overall level, so the picture brightens as the song gets louder.
5. Stop on a kick and drag **Zoom** in Punch. The picture updates while stopped, because the sound at that moment is remembered.

![Adding effects](media/demo-window.gif)

## Choosing what an effect reacts to

**React to** is the control that matters most. There are three kinds of source:

| Source | Feels like | Good for |
| --- | --- | --- |
| **Level, Low, Mid, High** | Flowing: follows the sound up and down | Glow, Trails, Mirrors |
| **Low hits, Mid hits, High hits, Notes** | Rhythmic: jumps, then settles over **Release** | Punch, Flash, Glitch, Sparks, Ripples, Cuts |
| **Beat** | Steady: one hit per quarter note at the project tempo, whatever is playing | Any effect when the music has no clear hits |

**Release** sets how long an effect takes to settle. Short (0.1 to 0.3) feels tight and percussive, long (1 and up) feels like it floats.

Give each effect its own source. Three effects on the same kick read as one big thump; the same three on kick, snare and hats read as a band.

## Setting up the listener

![The listener](media/demo-listener.gif)

- Pink is **Low**, amber is **Mid**, blue is **High**. The filled shape is the level, a bright line is a hit.
- **Hit sensitivity** decides how small a jump counts. Set it by eye while the busiest part plays: one line per drum hit is right.
- On a full mix, the snare lane also catches loud synths and voices. For clean triggers, put Visual Maker on the drum stem instead.
- Levels are measured against the loudest moment heard. If you turn the track down later, press **Relearn** and play through once.

## Using stems

Put one Visual Maker on each stem and give each its own number, 1 to 4, at the top of its window. In an effect's controls, choose the matching **Listener**.

- Drums on listener 1, driving Punch and Sparks
- Vocal on listener 2, driving Glow
- Bass on listener 3, driving Ripples

If two tracks share a number, the listener window says so in amber.

## Cutting between clips

![Cuts](media/fx-cuts.gif)

**Cuts** switches to another video track on each hit.

1. Put each clip on its own track, one below the other.
2. Add **Cuts** to the top one.
3. **Order** plays them in turn or at random. **Shortest shot** ignores hits that come too soon after a cut, so a drum fill doesn't turn into a strobe.
4. **Reframe** crops each shot differently. With a single clip, this alone gives you jump cuts.

To keep Cuts on an empty track above all the clips, set **Own video** to *Leave out*. 

## MIDI

![Notes](media/fx-notes.gif)

Visual Maker reads MIDI on its own track. Put it **before** the synth in the FX chain, because most synths don't pass notes on.

- **Notes** draws every note as a bar. Set **Lowest note** and **Highest note** to the range of the part so the bars fill the frame.
- Any other effect can react to **Notes** too: harder notes hit harder.

## Without any video

Add **Spectrum** or **Scope** to an empty track. With no video below it, it draws on black. Set the picture size in **Project Settings › Video**. Then stack Glow, Trails and Mirrors after it: they treat the drawing as their picture.

## Rendering

1. Play the song through once so the listener knows its loudest moment.
2. **File › Render**, choose a video format, and render as usual.

Each video frame waits for the sound that belongs to it, so the picture stays in time at any render speed. Rendering the video track on its own (as a stem) also needs the listening track to run; render the master mix if effects stay still.

## Recipes

**Lyric-video backdrop.** One slow clip. *Glow* on Level with **Amount** 0.3 and **Release** 1.5, then *Punch* on Low hits with **Zoom** 0.12, **Shake** 0 and **Twist** 0.

**Club loop.** *Mirrors* on Low with 8 **Segments**, then *Trails* on Low with **Length** 0.9 and **Colour drift** 0.6.

**Broken tape.** *Glitch* on Mid hits with **Tear** 0.7, then *Flash* in Gate mode on Level with **Amount** 0.4.

**Trailer hits.** *Ripples* on Low hits with **Amount** 0.8 and **Release** 2.5, then *Flash* in Expose mode on the same source with **Release** 0.8.

**Visualiser from nothing.** On an empty track: *Spectrum* in Ring style, then *Sparks* on Low hits, then *Trails* on Level with **Fly** 0.6.

**One-clip music video.** *Cuts* on Mid hits with **Reframe** 0.7 and **Shortest shot** 0.8, then *Punch* on Low hits.
