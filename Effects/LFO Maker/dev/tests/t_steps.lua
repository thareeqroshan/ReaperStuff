-- Steps mode: output follows the drawn steps, painting / pattern menu / glide, UI.
return function(T)
  local tr = T.new_track("steps")
  local fx = T.add_lfo(tr)
  local hwnd = T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.3)
  T.click_id(16)           -- FREE
  T.click_id(14)           -- STEPS mode button
  T.sleep(0.2)
  T.check("STEPS button switches lane 1 to Steps", reaper.TrackFX_GetParam(tr, fx, 10) == 4, reaper.TrackFX_GetParam(tr, fx, 10))
  T.check("Steps defaults: 8 steps of 0.25 s", reaper.TrackFX_GetParam(tr, fx, 14) == 8 and T.near(reaper.TrackFX_GetParam(tr, fx, 15), 0.25, 1e-3))
  local function levels(dur)
    local s = T.sample(tr, fx, { 0 }, dur, 0.01)[1]
    return s
  end
  local pat = { 0.9, 0.2, 0.6, 0.35, 0.8, 0.1, 0.5, 0.25 }
  local s = levels(2.2)
  local ok, seen = 0, {}
  for _, x in ipairs(s.vals) do
    for i, p in ipairs(pat) do if T.near(x, 0.1 + 0.7 * p, 0.003) then ok = ok + 1; seen[i] = true end end
  end
  local nseen = 0; for _ in pairs(seen) do nseen = nseen + 1 end
  T.check("output = Low + (High-Low) x step level", ok >= #s.vals * 0.97 and nseen >= 7, ("%d/%d samples on a step level, %d levels seen"):format(ok, #s.vals, nseen))
  T.shot("steps_ui", "LFO Maker")
  -- paint all 8 steps to 100 % in one drag
  local dx0, dy0 = T.g(0.5 / 8, 1); local dx1, dy1 = T.g(7.5 / 8, 1); T.ui_drag(dx0, dy0, dx1, dy1, 14)
  T.sleep(0.3)
  local q = T.seq(T.ser(tr, fx), 0)
  local all1 = true; for i = 0, 7 do if not T.near(q[i], 1, 1e-3) then all1 = false end end
  T.check("dragging across paints every step", all1, ("%.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f"):format(q[0], q[1], q[2], q[3], q[4], q[5], q[6], q[7]))
  s = levels(0.6)
  T.check("painted steps drive the output", T.near(s.min, 0.8, 0.003) and T.near(s.max, 0.8, 0.003), ("%.3f..%.3f"):format(s.min, s.max))
  -- pattern menu: 1 = Ramp up
  T.ui_menu(1); T.ui_rclick(T.g(0.5, 0.4)); T.sleep(0.3)
  q = T.seq(T.ser(tr, fx), 0)
  T.check("Ramp up pattern", T.near(q[0], 0) and T.near(q[7], 1) and T.near(q[3], 3 / 7), ("%.2f %.2f %.2f"):format(q[0], q[3], q[7]))
  T.check("pattern menu text", T.menu_text():find("Ramp up|Ramp down", 1, true) ~= nil, T.menu_text():sub(1, 60))
  -- glide 100 %: the output glides between steps (many distinct values)
  reaper.TrackFX_SetParam(tr, fx, 16, 100)
  s = levels(1.2)
  local distinct = {}; for _, x in ipairs(s.vals) do distinct[string.format("%.3f", x)] = true end
  local nd = 0; for _ in pairs(distinct) do nd = nd + 1 end
  T.check("glide makes the output continuous", nd > 25, nd .. " distinct values")
  -- 32 steps of 0.05 s + swing
  reaper.TrackFX_SetParam(tr, fx, 14, 32); reaper.TrackFX_SetParam(tr, fx, 15, 0.05)
  reaper.TrackFX_SetParam(tr, fx, 17, 50); reaper.TrackFX_SetParam(tr, fx, 16, 0)
  T.ui_menu(5); T.ui_rclick(T.g(0.5, 0.4)); T.sleep(0.4)
  T.shot("steps_32_swing", "LFO Maker")
  s = levels(1.0)
  T.check("32 steps run", s.changes > 10 and s.min >= 0.1 - 1e-3 and s.max <= 0.8 + 1e-3, ("changes %d"):format(s.changes))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
