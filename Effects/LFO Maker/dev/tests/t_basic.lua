-- Baseline: compiles (outputs move), parameter count, window renders, test input reaches the window.
return function(T)
  local tr = T.new_track("basic")
  local fx = T.add_lfo(tr)
  local np = reaper.TrackFX_GetNumParams(tr, fx)
  T.check("param count (211 sliders + 3)", np == 214, np)
  T.check("a new LFO Maker follows the timeline (Trigger = Timeline)", reaper.TrackFX_GetParam(tr, fx, 8) == 1)
  reaper.TrackFX_SetParam(tr, fx, 8, 0)    -- Free: the lanes run while stopped
  T.sleep(0.3)
  local st = T.sample(tr, fx, { 0, 1, 2, 3, 4, 5, 6, 7 }, 1.5)
  for i = 1, 8 do
    local s = st[i]
    T.check(("Out %d moves within 0..1"):format(i), s.changes > 3 and s.min >= 0 and s.max <= 1,
      ("changes %d, %.3f..%.3f"):format(s.changes, s.min, s.max))
  end
  local v = T.ser(tr, fx)
  T.check("serialize v4 (1418 values)", v[1] == 4 and #v == 1418, ("ser_v %s, %d values"):format(tostring(v[1]), #v))
  T.check("default step pattern", T.near(T.seq(v, 0)[0], 0.9) and T.near(T.seq(v, 7)[7], 0.25))
  local hwnd = T.open_ui(tr, fx)
  T.check("window opens", hwnd ~= nil)
  T.ui_on()
  T.sleep(0.3)
  T.shot("basic_ui", "LFO Maker")
  T.click_id(18)
  T.check("test click on MIDI sets Trigger = 2", reaper.TrackFX_GetParam(tr, fx, 8) == 2, reaper.TrackFX_GetParam(tr, fx, 8))
  T.click_id(16)
  T.check("test click on FREE sets Trigger = 0", reaper.TrackFX_GetParam(tr, fx, 8) == 0, reaper.TrackFX_GetParam(tr, fx, 8))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
