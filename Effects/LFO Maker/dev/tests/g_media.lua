-- Media for the docs (not part of the suite): the shots behind the README's pictures (docs/media): link-service-off.png,
-- ui-anatomy-labeled.png, ui-all-lanes.png, fx-control-side-by-side.png, hero-overview.gif, demo-linking-workflow.gif.
-- Run with room for three windows side by side, then build them:
--   SANDBOX_SCREEN=2700x1400x24 reaper-sandbox --tests g_media --shots-dir /tmp/media --timeout 400
--   python3 "Effects/LFO Maker/dev/make_media.py" /tmp/media
-- Shots: m_* stills of the LFO Maker window, m_eq / m_dly of ReaEQ / ReaDelay; link_NNN_{lfo,eq} and
-- hero_NNN_{lfo,eq,dly} the GIF frames (each frame's windows are captured one after another).
return function(T)
  reaper.gmem_attach("WhooshLFOLink")
  local tr = T.new_track("media")
  local fx = T.add_lfo(tr)                                -- first in the chain: no block of delay
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local dly = reaper.TrackFX_AddByName(tr, "ReaDelay", false, -1)
  local function pidx(f, name)
    for p = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do
      local _, n = reaper.TrackFX_GetParamName(tr, f, p)
      if n == name then return p end
    end
    T.log("no parameter", name); return 0
  end
  local function place(f, x, y)
    reaper.TrackFX_Show(tr, f, 3)
    local h; T.wait(function() h = reaper.TrackFX_GetFloatingWindow(tr, f); return h ~= nil end, 5)
    if h and reaper.JS_Window_Move then reaper.JS_Window_Move(h, x, y) end
    T.sleep(0.4)
  end
  local function away() T.ui_move(T.pos(23)) end
  reaper.TrackFX_SetParam(tr, fx, 8, 0)                  -- Free
  -- LFO 1: a mixed Whoosh with variation
  T.lane(tr, fx, 0, 0, 10, 85, { 2, 2.2, 0.3, 62, 42, 24, 18, 18, 25, 18 })
  T.open_ui(tr, fx); place(fx, 0, 0)
  T.ui_on(); T.sleep(1.0); away(); T.sleep(1.5)
  -- without the link service: the callout that says how to start it
  T.shot("m_service_off", "LFO Maker")

  -- the link service, then linking a touched knob in one click and setting its depth and base (LFO 1 as a sine)
  local cmd = reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)
  reaper.Main_OnCommand(cmd, 0)
  local hb0 = reaper.gmem_read(0)
  T.wait(function() return reaper.gmem_read(1) >= 5 and reaper.gmem_read(2) > 0 and reaper.gmem_read(0) ~= hb0 end, 4)
  T.lane(tr, fx, 0, 3, 15, 85, { 0, 0.85, 0, 50, 0 })
  place(eq, 1075, 0)
  T.sleep(1.0)
  local fq = pidx(eq, "Freq-Band 2")
  local n = 0
  local function lframes(k)
    for _ = 1, k do n = n + 1; T.shot(("link_%03d_lfo"):format(n), "LFO Maker"); T.shot(("link_%03d_eq"):format(n), "ReaEQ") end
  end
  away(); lframes(5)
  local ti = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1
  local function touch(f, p) -- what the link service publishes when a plugin knob is moved
    local _, pn = reaper.TrackFX_GetParamName(tr, f, p)
    for i = 1, #pn do reaper.gmem_write(99 + i, pn:byte(i)) end
    reaper.gmem_write(15, #pn); reaper.gmem_write(11, ti); reaper.gmem_write(12, f); reaper.gmem_write(13, p); reaper.gmem_write(10, 1)
    reaper.gmem_write(14, reaper.gmem_read(14) + 1)
  end
  for k = 1, 4 do reaper.TrackFX_SetParamNormalized(tr, eq, fq, 0.45 + k * 0.03); touch(eq, fq); lframes(1) end
  local ax, ay = T.pos(70)
  T.ui_move(ax, ay, 0); lframes(3)
  T.ui_click(ax, ay); T.wait(function() return reaper.gmem_read(31) >= 1 end, 3); T.sleep(0.4)
  lframes(6)
  local dx, dy = T.pos(101)
  T.ui_move(dx, dy, 0); lframes(2); T.ui_move(dx, dy, 1)
  for k = 1, 8 do T.ui_move(dx - k * 8, dy, 1, 0.05); lframes(1) end
  for k = 1, 12 do T.ui_move(dx - 64 + k * 4, dy, 1, 0.05); lframes(1) end -- ends near +60 %
  T.ui_move(dx - 16, dy, 0); lframes(4)
  local bx, by = T.pos(102)
  T.ui_move(bx, by, 0); lframes(2); T.ui_move(bx, by, 1)
  for k = 1, 8 do T.ui_move(bx - k * 6, by, 1, 0.05); lframes(1) end
  T.ui_move(bx - 48, by, 0); away(); lframes(8)

  -- four LFOs driving ReaEQ and ReaDelay: anatomy, all lanes, side by side, the hero
  local function link(f, p, lane, base, scale)
    local function set(k, v) reaper.TrackFX_SetNamedConfigParm(tr, f, "param." .. p .. "." .. k, tostring(v)) end
    set("mod.active", 1); set("mod.baseline", base); set("plink.active", 1); set("plink.effect", fx)
    set("plink.param", lane); set("plink.scale", scale); set("plink.offset", 0)
  end
  T.lane(tr, fx, 0, 0, 10, 85, { 2, 2.2, 0.3, 62, 42, 24, 18, 18, 25, 18 })
  T.lane(tr, fx, 1, 3, 15, 85, { 0, 0.7, 0, 50, 0 })
  T.lane(tr, fx, 2, 4, 10, 90, { 16, 0.125, 10, 0, 40, 0, 0 })
  T.lane(tr, fx, 3, 1, 20, 70, { 1.2, 50, 20, 60 })
  link(eq, fq, 0, 0.3, 0.6)                              -- the demo's link at a tidy depth
  link(dly, pidx(dly, "1: Lowpass"), 0, 0.35, 0.55)
  link(dly, pidx(dly, "1: Feedback"), 1, 0.4, 0.45)
  link(eq, pidx(eq, "Gain-Band 2"), 2, 0.4, 0.35)
  link(eq, pidx(eq, "Freq-High Shelf 4"), 3, 0.45, 0.4)
  T.wait(function() return reaper.gmem_read(31) >= 5 end, 5); T.sleep(0.5)
  T.click_id(0); T.sleep(0.3)
  place(dly, 1075, 700)
  away(); T.sleep(2.0)
  T.shot("m_anatomy", "LFO Maker")
  T.shot("m_eq", "ReaEQ"); T.shot("m_dly", "ReaDelay")
  T.click_id(20); T.sleep(0.5); away(); T.sleep(1.5)
  T.shot("m_all", "LFO Maker")
  n = 0
  for _ = 1, 48 do
    n = n + 1
    T.shot(("hero_%03d_lfo"):format(n), "LFO Maker"); T.shot(("hero_%03d_eq"):format(n), "ReaEQ"); T.shot(("hero_%03d_dly"):format(n), "ReaDelay")
  end
  T.click_id(19); T.sleep(0.3)
  T.ui_off()
  reaper.Main_OnCommand(cmd, 0)                          -- stop the service
  T.sleep(0.5)
end
