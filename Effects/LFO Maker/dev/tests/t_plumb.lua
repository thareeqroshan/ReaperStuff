-- Plumbing (service v7): one service at a time (a second copy stops with a message); commands find their LFO Maker
-- and parameter by id, so a command sent just before FX were reordered still reaches the right plugin; a copied
-- LFO Maker gets an id of its own; a window whose project isn't the active tab doesn't link.
return function(T)
  local dir = T.SERVICE:match("^(.*\\)")
  local cmd = reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)
  reaper.Main_OnCommand(cmd, 0)
  reaper.gmem_attach("WhooshLFOLink")
  T.wait(function() return reaper.gmem_read(1) >= 7 and reaper.gmem_read(2) > 0 end, 4)
  T.check("service v7 or later running", reaper.gmem_read(1) >= 7 and reaper.gmem_read(2) > 0, reaper.gmem_read(1))
  -- a second copy (another file, as a ReaPack install and an older local one would be) refuses to run
  local src = assert(io.open(T.SERVICE, "rb")); local code = src:read("a"); src:close()
  local cp = assert(io.open(dir .. "Link service copy.lua", "wb")); cp:write(code); cp:close()
  local cmd2 = reaper.AddRemoveReaScript(true, 0, dir .. "Link service copy.lua", true)
  local own = reaper.gmem_read(2)
  T.answer("LFO Maker link service", "button:OK")
  reaper.Main_OnCommand(cmd2, 0)
  T.sleep(2.0)
  local hb = reaper.gmem_read(0); T.sleep(0.3)
  T.check("a second copy of the service stops; the first keeps running", reaper.GetToggleCommandState(cmd2) ~= 1 and reaper.gmem_read(2) == own
    and reaper.gmem_read(0) ~= hb, ("copy toggle %d, owner %s -> %s"):format(reaper.GetToggleCommandState(cmd2), own, reaper.gmem_read(2)))
  -- ids: LFO Maker (0), ReaEQ A (1), ReaEQ B (2), both linked to lane 1
  local tr = T.new_track("plumb")
  local fx = T.add_lfo(tr)
  local eqa = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local eqb = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  reaper.TrackFX_SetNamedConfigParm(tr, eqa, "renamed_name", "EQ A"); reaper.TrackFX_SetNamedConfigParm(tr, eqb, "renamed_name", "EQ B")
  local function link(f)
    local function s(k, v) reaper.TrackFX_SetNamedConfigParm(tr, f, "param.0." .. k, tostring(v)) end
    s("mod.active", 1); s("mod.baseline", 0.3); s("plink.active", 1); s("plink.effect", fx); s("plink.param", 0); s("plink.scale", 0.5); s("plink.offset", 0)
  end
  link(eqa); link(eqb)
  T.sleep(0.3)
  local iid = reaper.TrackFX_GetParam(tr, fx, 162)
  T.check("the LFO Maker has an instance id", iid >= 1, iid)
  local ti0 = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1
  local lid, liid
  T.wait(function()
    for i = 0, reaper.gmem_read(31) - 1 do local e = T.le(i) if reaper.gmem_read(e) == ti0 and reaper.gmem_read(e + 2) == eqa then lid = reaper.gmem_read(e + 254); liid = reaper.gmem_read(e + 255) end end
    return lid ~= nil end, 4)
  T.check("links are listed with their id and their LFO Maker's id", lid and lid > 0 and liid == iid, tostring(lid))
  -- move EQ A below EQ B, and in the same moment send "mute" with EQ A's old position (now EQ B's) and EQ A's link id
  reaper.TrackFX_CopyToTrack(tr, eqa, tr, eqb, true)
  local ti = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1
  reaper.gmem_write(21, 7); reaper.gmem_write(22, ti); reaper.gmem_write(23, fx); reaper.gmem_write(24, 1); reaper.gmem_write(25, 0)
  reaper.gmem_write(26, 1); reaper.gmem_write(28, 1); reaper.gmem_write(16, iid); reaper.gmem_write(29, lid)
  reaper.gmem_write(20, reaper.gmem_read(20) + 1)
  T.sleep(0.8)
  local function nm(f) local _, n = reaper.TrackFX_GetFXName(tr, f) return n end
  local function sc(f) local _, v = reaper.TrackFX_GetNamedConfigParm(tr, f, "param.0.plink.scale") return v end
  T.check("a command sent as FX moved reaches the plugin it meant (EQ A), not the one now in its place (EQ B)",
    nm(2):find("EQ A", 1, true) and tonumber(sc(2)) == 0 and tonumber(sc(1)) == 0.5, ("%s scale %s, %s scale %s"):format(nm(1), sc(1), nm(2), sc(2)))
  -- a copied LFO Maker gets an id of its own
  reaper.TrackFX_CopyToTrack(tr, fx, tr, 3, false)
  T.wait(function() return reaper.TrackFX_GetParam(tr, 3, 162) ~= iid end, 4)
  T.check("a copied LFO Maker gets an id of its own", reaper.TrackFX_GetParam(tr, 3, 162) ~= iid and reaper.TrackFX_GetParam(tr, 0, 162) == iid,
    ("%d / %d"):format(reaper.TrackFX_GetParam(tr, 0, 162), reaper.TrackFX_GetParam(tr, 3, 162)))
  -- another project tab active: this window doesn't link
  local hwnd = T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.8)
  T.check("in the active project the window can link", T.pos(70) > 0 and T.pos(27) == -1, ("add %s, notice %s"):format(T.pos(70), T.pos(27)))
  reaper.Main_OnCommand(40859, 0) -- New project tab
  T.sleep(2.0)
  local vis = hwnd and reaper.JS_Window_IsVisible and reaper.JS_Window_IsVisible(hwnd)
  if vis then
    T.check("with another project tab active the window says so and doesn't link", T.pos(27) > 0 and T.pos(70) == -1, ("add %s, notice %s"):format(T.pos(70), T.pos(27)))
    T.shot("plumb_inactive", "LFO Maker")
  else
    T.check("with another project tab active REAPER hides the window (nothing to link from)", true, "hidden")
  end
  reaper.Main_OnCommand(40861, 0) -- previous project tab
  T.sleep(2.0)
  T.check("back in its project the window links again", T.pos(70) > 0 and T.pos(27) == -1, ("add %s, notice %s"):format(T.pos(70), T.pos(27)))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
  reaper.Main_OnCommand(cmd, 0)
end
