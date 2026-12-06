-- Slew: a square wave jumps without it and is smoothed with it.
return function(T)
  local tr = T.new_track("slew")
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0)    -- FREE
  local L = 1
  T.lane(tr, fx, L, 3, 0, 100, { 4, 3, 0, 50 }) -- lane 2: Wave, square, 3 Hz
  local function maxjump(dur)
    local s = T.sample(tr, fx, { L }, dur, 0.01)[1]
    local m = 0
    for i = 2, #s.vals do m = math.max(m, math.abs(s.vals[i] - s.vals[i - 1])) end
    return m, s
  end
  T.sleep(0.2)
  local m0, s0 = maxjump(1.2)
  T.check("square wave jumps without slew", m0 > 0.95, ("max jump %.3f"):format(m0))
  reaper.TrackFX_SetParam(tr, fx, 146 + L, 120) -- Slew 120 ms (slider SW + L = 147 + L -> param 146 + L)
  T.sleep(0.4)
  local m1, s1 = maxjump(1.2)
  T.check("slew 120 ms smooths the jumps", m1 < 0.45 and s1.max - s1.min > 0.4, ("max jump %.3f, range %.2f..%.2f"):format(m1, s1.min, s1.max))
  local hwnd = T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.3)
  T.add_lane() -- LFO 2 on show (selected)
  T.click_id(1) -- lane 2 row
  T.sleep(0.4)
  T.shot("slew_ui", "LFO Maker")
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
