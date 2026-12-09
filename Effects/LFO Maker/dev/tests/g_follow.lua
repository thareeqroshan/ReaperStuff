-- Media for the docs (not part of the suite): frames for docs/media/demo-follow.gif and the mode-follow.png still.
-- Run: reaper-sandbox --tests g_follow, then dev/make_follow_gif.py builds the GIF from the shots.
-- A test tone plugin plays drum-like hits (a decaying 60 Hz thump twice a second) on 1/2, and a pad on 3/4.
local TONE = [[
desc:LFO Maker demo source
slider1:1<0,1,0.0001>Track level
slider2:0<0,1,0.0001>Sidechain level
in_pin:none
out_pin:1
out_pin:2
out_pin:3
out_pin:4
@init
ph = 0; t = 0; ph2 = 0;
@sample
t += 1 / srate; t >= 0.5 ? t -= 0.5;
ph += 2 * $pi * (55 + 90 * exp(-t * 40)) / srate; ph > 2 * $pi ? ph -= 2 * $pi;
s = sin(ph) * exp(-t * 9) * slider1;
spl0 = spl1 = s;
ph2 += 2 * $pi * 220 / srate; ph2 > 2 * $pi ? ph2 -= 2 * $pi;
spl2 = spl3 = sin(ph2) * slider2;
]]

return function(T)
  local dir = reaper.GetResourcePath() .. "/Effects/LfoTest"
  reaper.RecursiveCreateDirectory(dir, 0)
  local f = assert(io.open(dir .. "/demo_source.jsfx", "w")); f:write(TONE); f:close()
  local tr = T.new_track("drums")
  reaper.SetMediaTrackInfo_Value(tr, "I_NCHAN", 4)
  reaper.TrackFX_AddByName(tr, "JS:LfoTest/demo_source.jsfx", false, -1)
  local fx = T.add_lfo(tr)
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.3)
  T.click_id(16)           -- FREE
  T.click_id(28)           -- FOLLOW
  reaper.TrackFX_SetParam(tr, fx, 16, 120)  -- release 120 ms
  reaper.TrackFX_SetParam(tr, fx, 18, -36)  -- floor -36 dB
  reaper.OnPlayButton()
  T.ui_move(1, 1, 0)
  T.sleep(3.2)
  T.shot("mode-follow", "LFO Maker")
  local n = 0
  local function frames(k, dt)
    for _ = 1, k do n = n + 1; T.shot(("gif_follow_%03d"):format(n), "LFO Maker"); T.sleep(dt or 0.05) end
  end
  frames(22)
  -- Duck: the lane drops on every hit
  local x, y = T.pos(30 + 8)
  T.ui_move(x + 13, y, 0, 0.15); frames(2)
  T.ui_click(x + 13, y); frames(22)
  -- a longer release smooths it into a ducking curve
  reaper.TrackFX_SetParam(tr, fx, 16, 400); frames(22)
  reaper.OnStopButton()
  T.ui_off()
end
