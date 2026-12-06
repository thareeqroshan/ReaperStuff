-- The window and the link service: without the service, the Destinations panel says how to start it (a callout) and
-- Add parameter is unavailable; with it (v8) the header shows it's on and offers Stop. Stop sends command 12 and the
-- service ends as when its action runs again (toggle off, owner cleared, heartbeat stops); the callout comes back and
-- the links made keep moving their parameters.
return function(T)
  local cmd = reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)
  reaper.gmem_attach("WhooshLFOLink")
  local function running() return reaper.GetToggleCommandState(cmd) == 1 end
  local tr = T.new_track("svc test")
  local fx = T.add_lfo(tr)
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- Free: runs while stopped
  T.lane(tr, fx, 0, 3, 0, 100, { 0, 2 }) -- LFO 1: a 2 Hz sine over the whole range, driving ReaEQ's first parameter
  local function set(k, v) reaper.TrackFX_SetNamedConfigParm(tr, eq, "param.0." .. k, tostring(v)) end
  set("mod.active", 1); set("mod.baseline", 0.3); set("plink.active", 1); set("plink.effect", fx); set("plink.param", 0)
  set("plink.scale", 0.5); set("plink.offset", 0)
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(2.0)
  local function where() return ("callout %s, add %s / unavailable %s, stop %s"):format(T.pos(73), T.pos(70), T.pos(74), T.pos(72)) end
  T.check("without the service the callout says how to start it, Add parameter is unavailable and there's no Stop",
    not running() and T.pos(73) > 0 and T.pos(74) > 0 and T.pos(70) == -1 and T.pos(72) == -1, where())
  T.shot("service_off", "svc test")
  reaper.Main_OnCommand(cmd, 0)
  T.wait(function() return reaper.gmem_read(1) >= 8 and reaper.gmem_read(2) > 0 end, 5)
  T.sleep(1.5)
  T.check("with the service (v8) the header shows it's on with Stop, Add parameter works, no callout",
    reaper.gmem_read(1) == 8 and T.pos(72) > 0 and T.pos(70) > 0 and T.pos(73) == -1 and T.pos(74) == -1, where())
  T.shot("service_on", "svc test")
  T.click_id(72)
  local stopped = T.wait(function() return not running() end, 3)
  local hb = reaper.gmem_read(0); T.sleep(0.5)
  T.check("Stop ends the service as its action would: toggle off, owner cleared, no heartbeat",
    stopped and reaper.GetToggleCommandState(cmd) == 0 and reaper.gmem_read(2) == 0 and reaper.gmem_read(0) == hb,
    ("toggle %d, owner %s"):format(reaper.GetToggleCommandState(cmd), reaper.gmem_read(2)))
  T.sleep(1.0)
  T.check("the window shows the callout again", T.pos(73) > 0 and T.pos(72) == -1 and T.pos(70) == -1, where())
  local s = T.sample(tr, eq, { 0 }, 1.5)[1]
  local _, act = reaper.TrackFX_GetNamedConfigParm(tr, eq, "param.0.plink.active")
  T.check("the link keeps moving its parameter without the service", act == "1" and s.changes > 5 and s.max - s.min > 0.2,
    ("plink.active %s, %d changes, %.3f..%.3f"):format(act, s.changes, s.min, s.max))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
  -- the search the window gives finds the service, and only it (not "Start link service with REAPER") in the Action List
  reaper.AddRemoveReaScript(true, 0, T.TOGGLE, true)
  local jf = assert(io.open(reaper.GetResourcePath() .. "\\Effects\\" .. T.JSFX_DIR:gsub("/", "\\") .. "\\lfo_maker.jsfx", "rb"))
  local src = jf:read("a"); jf:close()
  local texts = {}
  for q in src:gmatch("search “(.-)”") do texts[q] = true end
  reaper.ShowActionList(nil, nil)
  local al; T.wait(function() al = reaper.JS_Window_Find("Actions", true); return al ~= nil end, 3); T.sleep(0.5)
  local edit, lv
  for _, c in ipairs(al and T.children(al) or {}) do
    if c.class == "Edit" and not edit then edit = c.h end
    if c.class == "SysListView32" and not lv then lv = c.h end
  end
  local n = 0
  for q in pairs(texts) do
    n = n + 1
    local rows = {}
    if edit and lv then
      reaper.JS_Window_SetTitle(edit, q); T.sleep(1.0)
      for i = 0, reaper.JS_ListView_GetItemCount(lv) - 1 do rows[#rows + 1] = reaper.JS_ListView_GetItemText(lv, i, 1) end
    end
    T.check("the Action List search “" .. q .. "” finds only the link service",
      #rows == 1 and rows[1] == "Script: tRoshan_LFO Maker - Link service.lua", table.concat(rows, " ; "))
  end
  T.check("the window gives one search text", n == 1, n)
  if edit then reaper.JS_Window_SetTitle(edit, "") end
  if al then reaper.JS_WindowMessage_Send(al, "WM_CLOSE", 0, 0, 0, 0) end
  T.sleep(0.3)
end
