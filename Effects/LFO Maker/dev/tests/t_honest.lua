-- Honest UI (service v6): Base is kept in the parameter's own range (a JSFX target with a 0..100 slider keeps its value
-- when linked); a sweep that runs past the parameter's range shows Clips, and Fit picks the largest depth that stays
-- inside; a plugin above the LFO Maker shows "1 block late" and the fix moves the LFO Maker above it with its links
-- intact; an LFO faster than the parameter updates (once per audio block) shows a badge.
return function(T)
  local path = T.SERVICE
  local cmd = reaper.AddRemoveReaScript(true, 0, path, true)
  reaper.Main_OnCommand(cmd, 0)
  reaper.gmem_attach("WhooshLFOLink")
  T.wait(function() return reaper.gmem_read(1) >= 6 end, 3)
  T.check("service v6 or later", reaper.gmem_read(1) >= 6, reaper.gmem_read(1))
  local tr = T.new_track("honest")
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)      -- 0: above the LFO Maker
  local fx = T.add_lfo(tr)                                          -- 1
  local rg = reaper.TrackFX_AddByName(tr, "JS:Probe/probe_range.jsfx", false, -1) -- 2
  T.check("test target with a 0..100 slider", rg == 2, rg)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- Free
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.0)
  local ti = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1
  local function touch(f, p)
    -- the service follows REAPER's last touched knob (setting a value through the API counts); wait until it publishes it
    reaper.TrackFX_SetParam(tr, f, p, reaper.TrackFX_GetParam(tr, f, p))
    if T.wait(function() return reaper.gmem_read(10) == 1 and reaper.gmem_read(11) == ti and reaper.gmem_read(12) == f and reaper.gmem_read(13) == p end, 1.5) then return end
    local _, pn = reaper.TrackFX_GetParamName(tr, f, p)
    for i = 1, #pn do reaper.gmem_write(99 + i, pn:byte(i)) end
    reaper.gmem_write(15, #pn); reaper.gmem_write(11, ti); reaper.gmem_write(12, f); reaper.gmem_write(13, p); reaper.gmem_write(10, 1)
    reaper.gmem_write(14, reaper.gmem_read(14) + 1)
  end
  local function n() local c = 0 for i = 0, reaper.gmem_read(31) - 1 do if reaper.gmem_read(T.le(i)) == ti then c = c + 1 end end return c end
  local function cfg(f, p, k) local _, v = reaper.TrackFX_GetNamedConfigParm(tr, f, "param." .. p .. "." .. k); return v end
  -- this track's list entry for FX f (the project may hold other tracks' links)
  local function ent(f) for i = 0, reaper.gmem_read(31) - 1 do local e = T.le(i) if reaper.gmem_read(e) == ti and reaper.gmem_read(e + 2) == f then return e end end return T.le(511) end
  -- 1: units
  reaper.TrackFX_SetParam(tr, rg, 0, 50)
  touch(rg, 0); T.sleep(0.3); T.click_id(70)
  T.wait(function() return n() == 1 end, 3); T.sleep(0.5)
  T.check("a JSFX knob at 50 (range 0..100) keeps 50 as its base when linked", math.abs((tonumber(cfg(rg, 0, "mod.baseline")) or -1) - 50) < 0.2
    and math.abs(reaper.gmem_read(ent(rg) + 252) - 0.5) < 0.005, ("baseline %s, shown %.3f"):format(cfg(rg, 0, "mod.baseline"), reaper.gmem_read(ent(rg) + 252)))
  -- 2: base 50 % + depth 100 % x High 80 % runs past the top: Clips, Fit -> depth 0.62
  T.check("a sweep past the parameter's range shows Clips · Fit", T.pos(140) > 0, T.pos(140))
  T.ui_move(T.pos(23)); T.sleep(0.4)
  T.shot("honest_clips", "LFO Maker")
  T.click_id(140); T.sleep(0.6)
  T.check("Fit: the largest depth that keeps the sweep inside", math.abs((tonumber(cfg(rg, 0, "plink.scale")) or 0) - 0.62) < 0.006, cfg(rg, 0, "plink.scale"))
  T.sleep(0.4)
  T.check("and Clips goes away", T.pos(140) == -1, T.pos(140))
  -- 3: a plugin above the LFO Maker follows one block late: the fix moves the LFO Maker up, the links keep working
  touch(eq, 0); T.sleep(0.3); T.click_id(70)
  T.wait(function() return n() == 2 end, 3); T.sleep(0.5)
  T.check("a plugin above the LFO Maker shows \"1 block late\"", T.pos(140) > 0 and reaper.gmem_read(ent(eq) + 253) == 1, ("fix at %s, flag %s"):format(T.pos(140), reaper.gmem_read(ent(eq) + 253)))
  T.click_id(140)
  T.wait(function() local _, nm = reaper.TrackFX_GetFXName(tr, 0) return nm:find("LFO Maker", 1, true) ~= nil end, 3); T.sleep(0.6)
  local _, n0 = reaper.TrackFX_GetFXName(tr, 0)
  T.check("the fix moves the LFO Maker above what it drives", n0:find("LFO Maker", 1, true) ~= nil, n0)
  T.check("and both links point at its new place", cfg(1, 0, "plink.effect") == "0" and cfg(2, 0, "plink.effect") == "0" and cfg(1, 0, "plink.active") == "1",
    ("eq %s / %s, target %s"):format(cfg(1, 0, "plink.effect"), cfg(1, 0, "plink.active"), cfg(2, 0, "plink.effect")))
  local s = T.sample(tr, 1, { 0 }, 0.8)[1]
  T.check("the moved links still move their parameters", s.changes > 3, s.changes .. " changes")
  T.wait(function() return reaper.gmem_read(ent(eq) + 253) == 0 and reaper.gmem_read(ent(rg) + 253) == 0 end, 3)
  T.check("nothing is late any more", reaper.gmem_read(ent(eq) + 253) == 0 and reaper.gmem_read(ent(rg) + 253) == 0)
  -- 4: an LFO faster than the parameter updates
  T.lane(tr, 0, 0, 3, 0, 100, { 0, 1, 0, 50 }); T.sleep(0.4)
  T.check("a 1 Hz wave shows no speed warning", T.pos(26) == -1, T.pos(26))
  T.lane(tr, 0, 0, 3, 0, 100, { 0, 20, 0, 50 }); T.sleep(0.4)
  T.check("a 20 Hz wave warns it is faster than the parameter updates", T.pos(26) > 0, T.pos(26))
  T.ui_move(T.pos(26)); T.sleep(0.4)
  T.shot("honest_fast", "LFO Maker")
  T.ui_off()
  reaper.TrackFX_Show(tr, 0, 2)
  reaper.Main_OnCommand(cmd, 0)
end