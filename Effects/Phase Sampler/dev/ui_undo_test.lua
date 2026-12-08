-- Undo/redo regression scenario for ui_shots.lua:
--   reaper-sandbox --script "Effects/Phase Sampler/dev/ui_shots.lua" --env PS_SCEN="$PWD/Effects/Phase Sampler/dev/ui_undo_test.lua" --shots-dir /tmp/shots
return function(E)
  E.create(1, 1); E.param(5, 1); E.sleep(0.3)
  local function cut() return reaper.TrackFX_GetParam(E.tr, 0, 6) end
  local function snap() local t = {} for i = 0, 28 do t[#t+1] = reaper.TrackFX_GetParam(E.tr, 0, i) end return t end
  local function same(a, b) for i = 1, #a do if math.abs(a[i] - b[i]) > 0.01 then return false, i - 1 end end return true end
  local s0 = snap()
  E.mouse(605, 326, 0); E.sleep(0.1); E.mouse(605, 326, 1); E.sleep(0.1)
  for i = 1, 8 do E.mouse(605, 326 + i * 5, 1); E.sleep(0.05) end
  E.mouse(605, 366, 0); E.sleep(0.2)
  local s1 = snap()
  E.check("drag changed cutoff", math.abs(s1[7] - s0[7]) > 1, string.format("%.0f -> %.0f", s0[7], s1[7]))
  E.shot("u1_after_drag", "Variation Maker")
  E.click(642, 29); E.sleep(0.2)
  local ok, bad = same(snap(), s0)
  E.check("undo restores every param", ok, bad and ("param " .. bad .. " differs") or "")
  E.shot("u2_after_undo", "Variation Maker")
  E.click(693, 29); E.sleep(0.2)
  ok, bad = same(snap(), s1)
  E.check("redo reapplies the drag", ok, bad and ("param " .. bad .. " differs") or "")
  E.click(919, 254); E.sleep(0.3)
  E.check("Remove clears the slot", E.loaded() == 0, "loaded=" .. E.loaded())
  E.click(642, 29); E.sleep(0.5)
  E.check("undo reloads the removed sample", E.loaded() == 1, "loaded=" .. E.loaded())
  E.shot("u3_after_remove_undo", "Variation Maker")
  E.release()
end
