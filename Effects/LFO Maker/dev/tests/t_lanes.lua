-- Lanes: copy / paste / reset carry Sync, Slew and the steps; an LFO Maker saved by the previous version (state v3,
-- 138 sliders) loads into this one with its envelopes and settings.
return function(T)
  local tr = T.new_track("lanes")
  local fx = T.add_lfo(tr)
  T.lane(tr, fx, 0, 4, 20, 70, { 8, 0.25, 30 })
  reaper.TrackFX_SetParam(tr, fx, 138, 1); reaper.TrackFX_SetParam(tr, fx, 146, 50) -- lane 1 sync, slew 50 ms
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.4)
  T.add_lane(); T.add_lane(); T.click_id(0); T.sleep(0.3)    -- LFOs 2 and 3 on show, LFO 1 selected
  T.ui_menu(1); T.ui_rclick(T.g(0.5, 0.4)); T.sleep(0.3)          -- steps: ramp up
  local tab = function(l) return T.pos(l) end
  T.ui_menu(1); T.ui_rclick(tab(0)); T.sleep(0.3)            -- Copy lane 1
  T.ui_menu(2); T.ui_rclick(tab(2)); T.sleep(0.3)            -- Paste into lane 3
  local v = T.ser(tr, fx)
  local q1, q3 = T.seq(v, 0), T.seq(v, 2)
  local same = true; for i = 0, 31 do if q1[i] ~= q3[i] then same = false end end
  T.check("paste copies mode, range, sync, slew and steps", reaper.TrackFX_GetParam(tr, fx, 42) == 4 and reaper.TrackFX_GetParam(tr, fx, 43) == 20
    and reaper.TrackFX_GetParam(tr, fx, 140) == 1 and reaper.TrackFX_GetParam(tr, fx, 148) == 50 and same and T.near(q3[7], 1),
    ("mode %s sync %s slew %s"):format(reaper.TrackFX_GetParam(tr, fx, 42), reaper.TrackFX_GetParam(tr, fx, 140), reaper.TrackFX_GetParam(tr, fx, 148)))
  T.ui_menu(4); T.ui_rclick(tab(2)); T.sleep(0.3)            -- Reset lane 3
  v = T.ser(tr, fx)
  T.check("reset clears sync, slew and steps", reaper.TrackFX_GetParam(tr, fx, 42) == 0 and reaper.TrackFX_GetParam(tr, fx, 140) == 0
    and reaper.TrackFX_GetParam(tr, fx, 148) == 0 and T.near(T.seq(v, 2)[0], 0.9))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
  -- previous version -> this one
  local old = reaper.TrackFX_AddByName(tr, "JS:" .. T.JSFX_DIR .. "/lfo_maker_v3.jsfx", false, -1)
  T.check("previous version available", old >= 0)
  if old < 0 then return end
  reaper.TrackFX_SetParam(tr, old, 10, 2); reaper.TrackFX_SetParam(tr, old, 27, 33); reaper.TrackFX_SetParam(tr, old, 28, 66)
  T.sleep(0.3)
  local vo = T.ser(tr, 1)
  T.check("previous version saves state v3", vo[1] == 3 and #vo == 1034, ("v%s, %d values"):format(tostring(vo[1]), #vo))
  local _, ch = reaper.GetTrackStateChunk(tr, "", false)
  local n
  ch, n = ch:gsub('lfo_maker_v3%.jsfx', 'lfo_maker.jsfx')
  reaper.SetTrackStateChunk(tr, ch, false)
  T.sleep(0.6)
  local np = reaper.TrackFX_GetNumParams(tr, 1)
  local vn = T.ser(tr, 1)
  local envsame = true; for i = 3, 514 do if vn[i] ~= vo[i] then envsame = false end end
  T.check("loads into this version: 214 params, envelopes kept, now saved as v4", np == 214 and envsame and vn[1] == 4 and #vn == 1418, ("%d params, v%s"):format(np, tostring(vn[1])))
  T.check("old settings kept, new ones default", reaper.TrackFX_GetParam(tr, 1, 10) == 2 and reaper.TrackFX_GetParam(tr, 1, 27) == 33
    and reaper.TrackFX_GetParam(tr, 1, 28) == 66 and reaper.TrackFX_GetParam(tr, 1, 138) == 0 and reaper.TrackFX_GetParam(tr, 1, 146) == 0
    and T.near(T.seq(vn, 0)[0], 0.9) and reaper.TrackFX_GetParam(tr, 1, 154) == 1 and reaper.TrackFX_GetParam(tr, 1, 161) == 1)
  reaper.TrackFX_SetParam(tr, 1, 8, 0) -- Free: runs while stopped (an old "Restart on play" is now Timeline, which holds)
  local s = T.sample(tr, 1, { 1 }, 0.8)
  T.log("upgraded: enabled", reaper.TrackFX_GetEnabled(tr, 1), "offline", reaper.TrackFX_GetOffline(tr, 1), "L2 mode/low/high",
    reaper.TrackFX_GetParam(tr, 1, 26), reaper.TrackFX_GetParam(tr, 1, 27), reaper.TrackFX_GetParam(tr, 1, 28),
    "Out1", reaper.TrackFX_GetParam(tr, 1, 0), "fx0 Out2", reaper.TrackFX_GetParam(tr, 0, 1), "audio", reaper.Audio_IsRunning())
  T.check("and it runs (Out 2 between 33 % and 66 %)", s[1].changes > 3 and s[1].min >= 0.33 - 1e-3 and s[1].max <= 0.66 + 1e-3,
    ("%d changes, %.3f..%.3f"):format(s[1].changes, s[1].min, s[1].max))
end
