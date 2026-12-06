-- Links: the service lists a link to a lane; the lane tab shows the parameter name without "Plugin › " (after_sep).
return function(T)
  local path = T.SERVICE
  local cmd = reaper.AddRemoveReaScript(true, 0, path, true)
  reaper.Main_OnCommand(cmd, 0)
  reaper.gmem_attach("WhooshLFOLink")
  T.wait(function() return reaper.gmem_read(1) >= 3 end, 3)
  local tr = T.new_track("links")
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- Free: runs while stopped (Timeline holds at the cursor)
  local function set(p, k, v) reaper.TrackFX_SetNamedConfigParm(tr, eq, "param." .. p .. "." .. k, tostring(v)) end
  set(0, "mod.active", 1); set(0, "mod.baseline", 0.3); set(0, "plink.active", 1); set(0, "plink.effect", fx)
  set(0, "plink.param", 1); set(0, "plink.scale", 0.5); set(0, "plink.offset", 0)
  T.check("service lists the link", T.wait(function() return reaper.gmem_read(31) == 1 end, 4), reaper.gmem_read(31))
  local function gstr(base, len) local t = {} for i = 0, len - 1 do t[#t + 1] = string.char(math.floor(reaper.gmem_read(base + i)) & 255) end return table.concat(t) end
  local nm = gstr(T.le(0) + 6, reaper.gmem_read(T.le(0) + 5))
  local _, pn = reaper.TrackFX_GetParamName(tr, eq, 0)
  T.check("link on lane 2 named 'Plugin › Param'", reaper.gmem_read(T.le(0) + 250) == 1 and nm:find(" › " .. pn, 1, true) ~= nil, nm .. " / lane " .. reaper.gmem_read(T.le(0) + 250))
  local sampled = T.sample(tr, eq, { 0 }, 1.0)[1]
  T.check("linked ReaEQ param follows lane 2", sampled.changes > 3, ("%d changes, %.3f..%.3f"):format(sampled.changes, sampled.min, sampled.max))
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.0)
  T.click_id(1) -- lane 2 row
  T.sleep(0.5)
  T.shot("links_ui", "LFO Maker")
  T.log("tab should read '" .. pn .. "' (not '" .. nm .. "')")
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
  reaper.Main_OnCommand(cmd, 0)
end
