-- Follow mode: a lane follows the level of the track (inputs 1/2) or a sidechain (3/4): range, gain, floor, duck,
-- source, settings kept when switching modes, audio passed through, UI.
-- A test tone plugin (written into the sandbox's Effects folder) plays a 100 Hz sine at a set peak on 1/2 and on 3/4.
local TONE = [[
desc:LFO Maker test tone
slider1:0<0,1,0.0001>Track peak
slider2:0<0,1,0.0001>Sidechain peak
in_pin:none
out_pin:1
out_pin:2
out_pin:3
out_pin:4
@init
ph = 0;
@sample
ph += 2 * $pi * 100 / srate; ph > 2 * $pi ? ph -= 2 * $pi;
s = sin(ph);
spl0 = spl1 = s * slider1;
spl2 = spl3 = s * slider2;
]]

return function(T)
  local dir = reaper.GetResourcePath() .. "/Effects/LfoTest"
  reaper.RecursiveCreateDirectory(dir, 0)
  local f = assert(io.open(dir .. "/follow_tone.jsfx", "w")); f:write(TONE); f:close()
  local tr = T.new_track("follow")
  reaper.SetMediaTrackInfo_Value(tr, "I_NCHAN", 4)
  local tone = reaper.TrackFX_AddByName(tr, "JS:LfoTest/follow_tone.jsfx", false, -1)
  T.check("test tone loads", tone == 0, tone)
  local fx = T.add_lfo(tr)
  local hwnd = T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.3)
  T.click_id(16)           -- FREE
  T.click_id(28)           -- FOLLOW mode button
  T.sleep(0.2)
  local P = function(i) return reaper.TrackFX_GetParam(tr, fx, i) end
  T.check("FOLLOW button switches lane 1 to Follow", P(10) == 5, P(10))
  T.check("Follow defaults: track, 10 ms, 200 ms, 0 dB, -48 dB floor, rise",
    P(14) == 0 and T.near(P(15), 10, 1e-3) and T.near(P(16), 200, 1e-3) and P(17) == 0 and T.near(P(18), -48, 1e-3) and P(19) == 0,
    ("%g %g %g %g %g %g"):format(P(14), P(15), P(16), P(17), P(18), P(19)))
  local function level(dur, settle)
    T.sleep(settle or 0.6)
    local s = T.sample(tr, fx, { 0 }, dur or 0.4, 0.02)[1]
    return s
  end
  local function tone_set(a, b) reaper.TrackFX_SetParam(tr, tone, 0, a); reaper.TrackFX_SetParam(tr, tone, 1, b or 0) end
  reaper.OnPlayButton()
  -- Low 10 %, High 80 %: 0 dB peak -> High, -24 dB -> halfway (floor -48 dB), silence -> Low
  tone_set(1)
  local s = level()
  T.check("0 dB peak -> High", T.near(s.min, 0.8, 0.012) and s.max <= 0.8 + 1e-4, ("%.4f..%.4f"):format(s.min, s.max))
  T.shot("follow_ui", "LFO Maker")
  tone_set(10 ^ (-24 / 20))
  s = level(0.4, 1.5)
  T.check("-24 dB peak -> halfway between Low and High", T.near(s.min, 0.45, 0.015) and T.near(s.max, 0.45, 0.015), ("%.4f..%.4f"):format(s.min, s.max))
  reaper.TrackFX_SetParam(tr, fx, 17, 6)
  s = level()
  T.check("Gain +6 dB lifts the level", T.near(s.min, 0.1 + 0.7 * 30 / 48, 0.015), ("%.4f"):format(s.min))
  reaper.TrackFX_SetParam(tr, fx, 17, 0); reaper.TrackFX_SetParam(tr, fx, 18, -24)
  s = level()
  T.check("Floor -24 dB: -24 dB sits at Low", T.near(s.max, 0.1, 0.015), ("%.4f"):format(s.max))
  reaper.TrackFX_SetParam(tr, fx, 18, -48)
  tone_set(0)
  s = level(0.4, 1.2)
  T.check("silence -> Low", T.near(s.max, 0.1, 0.002), ("%.4f"):format(s.max))
  -- release: after the tone stops the lane falls over about the release time, not at once
  tone_set(1); T.sleep(0.5)
  reaper.TrackFX_SetParam(tr, fx, 16, 1000)
  T.sleep(0.2)
  tone_set(0)
  s = T.sample(tr, fx, { 0 }, 0.5, 0.02)[1]
  T.check("a long release falls slowly", s.max > 0.6 and s.min > 0.3 and s.changes > 5, ("%.3f..%.3f, %d changes"):format(s.min, s.max, s.changes))
  reaper.TrackFX_SetParam(tr, fx, 16, 200)
  -- Duck turns it over
  tone_set(1)
  reaper.TrackFX_SetParam(tr, fx, 19, 1)
  s = level()
  T.check("Duck: 0 dB peak -> Low", T.near(s.max, 0.1, 0.012), ("%.4f"):format(s.max))
  tone_set(0)
  s = level(0.4, 1.2)
  T.check("Duck: silence -> High", T.near(s.min, 0.8, 0.002), ("%.4f"):format(s.min))
  reaper.TrackFX_SetParam(tr, fx, 19, 0)
  -- the sidechain (inputs 3/4) instead of the track
  reaper.TrackFX_SetParam(tr, fx, 14, 1)
  tone_set(1, 0)
  s = level(0.4, 1.2)
  T.check("Sidechain: the track's level is ignored", T.near(s.max, 0.1, 0.002), ("%.4f"):format(s.max))
  tone_set(0, 1)
  s = level()
  T.check("Sidechain: follows inputs 3/4", T.near(s.min, 0.8, 0.012), ("%.4f"):format(s.min))
  T.shot("follow_sidechain", "LFO Maker")
  -- the audio passes through untouched (the track's peak meter still shows the tone)
  tone_set(0.5, 0)
  T.sleep(0.5)
  local pk = reaper.Track_GetPeakInfo(tr, 0)
  T.check("audio passes through", pk > 0.4 and pk < 0.6, ("peak %.3f"):format(pk))
  reaper.OnStopButton()
  -- Follow settings are kept per lane when switching modes (stash)
  reaper.TrackFX_SetParam(tr, fx, 15, 50)
  T.click_id(13); T.sleep(0.2)                 -- WAVE
  T.check("switching away leaves Follow", P(10) == 3, P(10))
  T.click_id(28); T.sleep(0.2)                 -- back to FOLLOW
  T.check("Follow settings come back", P(10) == 5 and T.near(P(15), 50, 1e-3) and P(14) == 1, ("%g %g"):format(P(15), P(14)))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
