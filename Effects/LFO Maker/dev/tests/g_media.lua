-- Media for the docs (not part of the suite): the shots behind the README's pictures (docs/media): link-service-off.png,
-- ui-anatomy-labeled.png, ui-all-lanes.png, fx-control-side-by-side.png, hero-overview.gif, demo-linking-workflow.gif.
-- Run with room for three windows side by side, then build them:
--   SANDBOX_SCREEN=2700x1400x24 reaper-sandbox --tests g_media --shots-dir /tmp/media --timeout 400
--   python3 "Effects/LFO Maker/dev/make_media.py" /tmp/media
-- Shots: m_* stills of the LFO Maker window, m_eq / m_dly of ReaEQ / ReaDelay; link_NNN_{lfo,eq} and
-- hero_NNN_{lfo,eq,dly} the GIF frames (each frame's windows are captured one after another).
local function readme(T)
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

-- The tutorial's and reference's pictures (docs/TUTORIAL.md, docs/REFERENCE.md), one LFO Maker window each:
-- mode-*.png, lane-context-menu.png, envelope-presets-menu.png, modulate-lfo-*.png, destinations-warnings-fixes.png
-- (stills d_*) and demo-steps-painting / demo-envelope-editing / demo-all-lanes-sync / demo-cross-lfo-mod.gif
-- (frames steps_NNN, env_NNN, sync_NNN, cross_NNN). GIF frames are taken as fast as the harness captures (about 4
-- a second); make_media.py gives each frame the time that really passed, so the GIFs play at real-time speed.
local SVC
local function service(T, on)
  local cmd = reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)
  local running = reaper.GetToggleCommandState(cmd) == 1
  if on ~= running then reaper.Main_OnCommand(cmd, 0) end
  if on then
    local hb0 = reaper.gmem_read(0)
    T.wait(function() return reaper.gmem_read(1) >= 5 and reaper.gmem_read(2) > 0 and reaper.gmem_read(0) ~= hb0 end, 4)
  end
  SVC = on and cmd or nil
end

-- the envelope preset library the presets menu shows (written before the service loads it)
local function preset_library()
  local dir = reaper.GetResourcePath() .. "/Data/LFO Maker"
  reaper.RecursiveCreateDirectory(dir, 0)
  local f = assert(io.open(dir .. "/envelope presets.txt", "w"))
  f:write("Fast Pluck\t3\t0 0 0 0.04 1 0.55 1 0 0\n")
  f:write("Sidechain Pump\t3\t0 0 0.5 0.66 1 0 1 1 0\n")
  f:write("Slow Swell\t3\t0 0 0.35 0.75 1 -0.35 1 0 0\n")
  f:close()
end

-- a track with the LFO Maker first, then ReaEQ, ReaDelay and ReaComp; LFOs 1..n as in the tutorial
local function demo(T, n, opts)
  opts = opts or {}
  T.clear(); T.sleep(0.3)
  local tr = T.new_track("demo")
  local fx = T.add_lfo(tr)
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local dly = reaper.TrackFX_AddByName(tr, "ReaDelay", false, -1)
  local comp = reaper.TrackFX_AddByName(tr, "ReaComp", false, -1)
  local function pidx(f, name)
    for p = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do
      local _, nm = reaper.TrackFX_GetParamName(tr, f, p)
      if nm == name then return p end
    end
    for p = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do
      local _, nm = reaper.TrackFX_GetParamName(tr, f, p)
      if nm:find(name, 1, true) then return p end
    end
    T.log("no parameter", name); return 0
  end
  local function link(f, p, lane, base, scale)
    local function set(k, v) reaper.TrackFX_SetNamedConfigParm(tr, f, "param." .. p .. "." .. k, tostring(v)) end
    set("mod.active", 1); set("mod.baseline", base); set("plink.active", 1); set("plink.effect", fx)
    set("plink.param", lane); set("plink.scale", scale); set("plink.offset", 0)
  end
  local sync = opts.sync and 1 or 0
  reaper.TrackFX_SetParam(tr, fx, 8, opts.trig or 0)
  local function seed(L, v) reaper.TrackFX_SetParam(tr, fx, 10 + L * 16 + 3, v) end
  -- 1: a mixed Whoosh on ReaEQ's band 2 frequency and ReaDelay's lowpass
  T.lane(tr, fx, 0, 0, 10, 85, { 2, opts.sync and 2 or 2.2, opts.sync and 0.5 or 0.35, 62, 44, 24, 18, 18, 28, 18 }); seed(0, 285)
  link(eq, pidx(eq, "Freq-Band 2"), 0, 0.3, 0.62)
  link(dly, pidx(dly, "1: Lowpass"), 0, 0.35, 0.56)
  if n >= 2 then -- 2: a sculpted sine (width, bend, slew) on ReaDelay's feedback
    T.lane(tr, fx, 1, 3, 15, 85, { 0, opts.sync and 1 or 0.9, 0, 36, 34, 0, 0 }); seed(1, 512)
    reaper.TrackFX_SetParam(tr, fx, 146 + 1, 35)
    link(dly, pidx(dly, "1: Feedback"), 1, 0.3, 0.58)
  end
  if n >= 3 then -- 3: 16 steps on ReaEQ's band 2 gain
    T.lane(tr, fx, 2, 4, 12, 88, { 16, opts.sync and 0.25 or 0.14, 24, 22, 0, 0, 0 }); seed(2, 341)
    link(eq, pidx(eq, "Gain-Band 2"), 2, 0.45, 0.42)
  end
  if n >= 4 then -- 4: Random on ReaComp's threshold
    T.lane(tr, fx, 3, 1, 18, 82, { opts.sync and 0.5 or 2.4, 62, 22, 55 }); seed(3, 417)
    link(comp, pidx(comp, "Thresh"), 3, 0.55, 0.46)
  end
  if n >= 5 then -- 5: an envelope on ReaEQ's high shelf frequency
    T.lane(tr, fx, 4, 2, 10, 90, { opts.sync and 2 or 1.8, opts.sync and 0.5 or 0.45, 0, 0, 0 }); seed(4, 892)
    link(eq, pidx(eq, "Freq-High Shelf 4"), 4, 0.25, 0.62)
  end
  for L = 0, n - 1 do reaper.TrackFX_SetParam(tr, fx, 138 + L, sync) end
  T.wait(function() return reaper.gmem_read(31) >= n + 1 end, 5)
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.0)
  for L = 0, n - 1 do if T.pos(L) <= 0 then T.add_lane() end end
  T.click_id(0); T.sleep(0.3)
  return tr, fx
end

local function away(T) T.ui_move(T.pos(23)) end
-- the index of the open menu's item with this label (test positions 190 + i)
local function mitem(T, label)
  local i = 0
  for it in (T.menu_text() .. "|"):gmatch("([^|]*)|") do
    if it:gsub("^[<>#!]+", "") == label then return i end
    i = i + 1
  end
  T.log("no menu item", label, T.menu_text()); return 0
end
local function recorder(T, prefix)
  local n = 0
  return function(k, dt)
    for _ = 1, k or 1 do n = n + 1; T.shot(("%s_%03d"):format(prefix, n), "LFO Maker"); if dt then T.sleep(dt) end end
  end
end
-- a drag with the left button through the points pts (each {x, y}), one frame after each move
local function stroke(T, fr, pts, cap)
  T.ui_move(pts[1][1], pts[1][2], 0, 0.05); T.ui_move(pts[1][1], pts[1][2], cap or 1, 0.05); fr()
  for i = 2, #pts do T.ui_move(pts[i][1], pts[i][2], cap or 1, 0.03); fr() end
  T.ui_move(pts[#pts][1], pts[#pts][2], 0, 0.05)
end
local function sv(v) return (v - 12) / 76 end   -- a step level (as the graph labels it, 12..88) to a graph height
local function stx(i) return (i - 0.5) / 16 end  -- step i (1..16) across the graph

local function modes(T)
  local tr, fx = demo(T, 4)
  -- Whoosh, with the readout under the pointer
  T.sleep(1.5); T.ui_move(T.g(0.43, 0.32)); T.sleep(1.0)
  T.shot("d_mode_whoosh", "LFO Maker")
  T.click_id(3); T.sleep(0.4); away(T); T.sleep(1.5)
  T.shot("d_mode_random", "LFO Maker")
  T.click_id(1); T.sleep(0.4); away(T); T.sleep(1.5)
  T.shot("d_mode_wave", "LFO Maker")
  -- right-click an LFO: its menu, pointing at New seed
  T.ui_menu(-1); T.ui_rclick(T.pos(1)); T.sleep(0.4)
  T.ui_move(T.pos(190 + mitem(T, "New seed"))); T.sleep(0.6)
  T.shot("d_lane_menu", "LFO Maker")
  T.key(27); T.sleep(0.3)
  -- Steps: a hand-drawn sequence, the readout on step 5
  T.click_id(2); T.sleep(0.4)
  local lv = { 77, 35, 59, 29, 82, 46, 67, 26, 73, 41, 62, 33, 84, 52, 42, 27 }
  for i, v in ipairs(lv) do T.ui_click(T.g(stx(i), sv(v))) end
  T.ui_move(T.g(stx(5), sv(60))); T.sleep(1.2)
  T.shot("d_mode_steps", "LFO Maker")
  -- the painting GIF: from the Triangle pattern, draw two humps, then Flip vertically from the menu
  T.ui_menu(3); T.ui_rclick(T.g(0.5, 0.5)); T.sleep(0.5)
  local fr = recorder(T, "steps")
  T.ui_move(T.g(stx(9), sv(70))); fr(4)
  T.ui_move(T.g(stx(11), sv(50))); fr(2)
  T.ui_move(T.g(stx(1), sv(30))); fr(2)
  local function pts(list) local t = {} for _, p in ipairs(list) do local x, y = T.g(stx(p[1]), sv(p[2])); t[#t + 1] = { x, y } end return t end
  stroke(T, fr, pts({ { 1, 12 }, { 2, 60 } })); fr(2)
  stroke(T, fr, pts({ { 3, 41 }, { 4, 45 }, { 5, 60 }, { 6, 73 }, { 7, 80 }, { 8, 66 }, { 9, 48 }, { 10, 33 }, { 11, 28 } })); fr(2)
  stroke(T, fr, pts({ { 12, 45 }, { 13, 65 }, { 13.5, 69 }, { 14, 64 }, { 15, 54 }, { 16, 48 } })); fr(3)
  T.ui_move(T.g(stx(10), sv(40))); fr(2)
  T.ui_menu(-1); T.ui_rclick(T.g(stx(10), sv(40))); T.sleep(0.1); fr(3)
  local fl = mitem(T, "Flip vertically")
  for _, lab in ipairs({ "Ramp down", "Triangle", "Alternate", "Random", "All 50%" }) do local x, y = T.pos(190 + mitem(T, lab)); T.ui_move(x, y, 0, 0.02); fr() end
  T.ui_move(T.pos(190 + fl)); fr(3)
  T.ui_click(T.pos(190 + fl)); fr(2)
  T.ui_move(T.g(stx(11), sv(50))); fr(4)
  away(T); fr(10)
  T.ui_off()
end

local function envelope(T)
  local tr, fx = demo(T, 5)
  T.click_id(4); T.sleep(0.5)
  local function ep(t, v) return T.g(t / 2.25, (v - 10) / 80) end -- a point in the envelope graph: seconds (of 1.8 + 0.45 gap), %
  T.ui_move(ep(0.72, 90)); T.sleep(1.2)
  T.shot("d_mode_envelope", "LFO Maker")
  -- the menu, Load preset's submenu open
  T.ui_menu(-1); T.ui_rclick(ep(1.12, 50)); T.sleep(0.4)
  T.ui_move(T.pos(190 + mitem(T, "Load preset"))); T.sleep(0.8)
  T.shot("d_env_presets", "LFO Maker")
  T.key(27); T.sleep(0.4)
  -- the editing GIF: add a point on the falling side and raise it, pull the peak earlier, add a dip, load a preset
  local fr = recorder(T, "env")
  away(T); fr(3)
  local function drag(p0, p1, steps)
    local x0, y0 = ep(p0[1], p0[2]); local x1, y1 = ep(p1[1], p1[2])
    local t = {} for i = 0, steps do t[#t + 1] = { x0 + (x1 - x0) * i / steps, y0 + (y1 - y0) * i / steps } end
    stroke(T, fr, t)
  end
  T.ui_move(ep(1.22, 28)); fr(2)
  T.ui_click(ep(1.22, 28)); fr(2)
  drag({ 1.22, 28 }, { 1.17, 72 }, 8); fr(3)
  T.ui_move(ep(0.72, 90)); fr(2)
  drag({ 0.72, 90 }, { 0.49, 84 }, 6); fr(3)
  T.ui_move(ep(0.82, 74)); fr(2)
  T.ui_click(ep(0.82, 74)); fr(2)
  drag({ 0.82, 74 }, { 0.82, 63 }, 4); fr(3)
  away(T); fr(3)
  T.ui_menu(-1); T.ui_rclick(ep(1.6, 60)); T.sleep(0.1); fr(2)
  for _, lab in ipairs({ "Rise", "Fall", "Triangle", "Gate", "Flip vertically", "Reverse in time" }) do local x, y = T.pos(190 + mitem(T, lab)); T.ui_move(x, y, 0, 0.02); fr() end
  T.ui_move(T.pos(190 + mitem(T, "Load preset"))); fr(3)
  local sp = mitem(T, "Sidechain Pump")
  local x, y = T.pos(190 + sp)
  local lx, ly = T.pos(190 + mitem(T, "Load preset"))
  for k = 1, 3 do T.ui_move(lx + (x - lx) * k / 3, ly + (y - ly) * k / 3, 0, 0.02); fr() end
  fr(2)
  T.ui_click(x, y); fr(2)
  away(T); fr(10)
  T.ui_off()
end

local function sync(T)
  local tr, fx = demo(T, 5, { sync = true, trig = 1 })
  T.click_id(4); T.sleep(0.3)
  T.ui_menu(9); T.ui_rclick(T.g(0.95, 0.9)); T.sleep(0.4) -- Load preset > Sidechain Pump (as the editing GIF left it)
  T.click_id(20); T.sleep(0.5)
  T.click_id(0); T.sleep(0.3); away(T)
  reaper.SetEditCurPos(1.5, false, false)
  reaper.OnPlayButton(); T.sleep(1.0)
  local fr = recorder(T, "sync")
  fr(6)
  for L = 1, 4 do T.click_id(L); away(T); fr(5) end
  T.click_id(0); away(T); fr(6)
  reaper.OnStopButton()
  T.click_id(19); T.sleep(0.3)
  T.ui_off()
end

local function modulate(T)
  local function ms(L, k) return 163 + L * 3 + k end
  local function ma(L, k) return 187 + L * 3 + k end
  -- three LFOs: 1 a slow sine driving nothing yet, 2 a sine on ReaEQ's band 2 frequency, 3 a Whoosh
  local function setup(trig)
    T.clear(); T.sleep(0.3)
    local tr = T.new_track("mod")
    local fx = T.add_lfo(tr)
    local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
    reaper.TrackFX_SetParam(tr, fx, 8, trig)
    T.lane(tr, fx, 0, 3, 0, 100, { 0, 0.35, 0, 50, 0 }); reaper.TrackFX_SetParam(tr, fx, 13, 285)
    T.lane(tr, fx, 1, 3, 10, 90, { 0, 1.5, 0, 50, 0 }); reaper.TrackFX_SetParam(tr, fx, 29, 512)
    T.lane(tr, fx, 2, 0, 10, 85, { 0, 0.9, 0.3, 30, 30 }); reaper.TrackFX_SetParam(tr, fx, 45, 618)
    local p
    for i = 0, reaper.TrackFX_GetNumParams(tr, eq) - 1 do local _, nm = reaper.TrackFX_GetParamName(tr, eq, i) if nm == "Freq-Band 2" then p = i end end
    local function set(k, v) reaper.TrackFX_SetNamedConfigParm(tr, eq, "param." .. p .. "." .. k, tostring(v)) end
    set("mod.active", 1); set("mod.baseline", 0.25); set("plink.active", 1); set("plink.effect", fx)
    set("plink.param", 1); set("plink.scale", 0.72); set("plink.offset", 0)
    T.wait(function() return reaper.gmem_read(31) >= 1 end, 5)
    T.open_ui(tr, fx)
    T.ui_on(); T.sleep(1.0)
    for L = 0, 2 do if T.pos(L) <= 0 then T.add_lane() end end
    T.click_id(0); T.sleep(0.3)
    return tr, fx
  end
  -- the GIF: Modulate LFO, LFO 2's Rate, then Depth; the Rate amount turned up; LFO 2 with its chips
  local tr, fx = setup(0)
  away(T); T.sleep(2.0)
  local fr = recorder(T, "cross")
  fr(4)
  local mx, my = T.pos(71)
  T.ui_move(mx, my); fr(2)
  T.ui_click(mx, my); fr(3)
  T.ui_move(T.pos(160)); fr(3)
  T.ui_click(T.pos(160)); fr(4)
  T.ui_move(T.pos(161)); fr(3)
  T.ui_click(T.pos(161)); fr(4)
  T.key(27); away(T); fr(6)
  local vi
  for i = 0, 3 do if not vi and T.pos(101 + i * 4) > 0 then vi = i end end
  local ax, ay = T.pos(101 + (vi or 0) * 4)
  T.ui_move(ax, ay); fr(2)
  stroke(T, fr, { { ax, ay }, { ax + 6, ay }, { ax + 12, ay }, { ax + 18, ay }, { ax + 24, ay }, { ax + 30, ay }, { ax + 36, ay } })
  fr(2)
  T.ui_move(T.g(0.35, 0.5)); fr(5)
  away(T); fr(4)
  T.ui_move(T.pos(1)); fr(2)
  T.click_id(1); away(T); fr(16)
  T.ui_off()
  -- the stills: on the timeline, stopped; LFO 1 moves LFO 2's rate and depth, LFO 3 its offset
  tr, fx = setup(1)
  reaper.TrackFX_SetParam(tr, fx, ms(1, 0), 1); reaper.TrackFX_SetParam(tr, fx, ma(1, 0), 62)
  reaper.TrackFX_SetParam(tr, fx, ms(1, 1), 1); reaper.TrackFX_SetParam(tr, fx, ma(1, 1), 78)
  reaper.TrackFX_SetParam(tr, fx, ms(1, 2), 3); reaper.TrackFX_SetParam(tr, fx, ma(1, 2), 50)
  reaper.SetEditCurPos(4.4, false, false); T.sleep(0.8)
  T.click_id(71); T.sleep(0.4)
  T.ui_move(T.pos(161)); T.sleep(1.0)
  T.shot("d_mod_panel", "LFO Maker")
  T.key(27); T.sleep(0.3)
  reaper.SetEditCurPos(2.0, false, false)
  T.click_id(1); away(T); T.sleep(1.2)
  T.shot("d_mod_chips", "LFO Maker")
  reaper.SetEditCurPos(0, false, false)
  T.ui_off()
end

-- one fast sine on ReaEQ (above the LFO Maker: one block late) and on ReaDelay's feedback (runs past its range)
local function warnings(T)
  T.clear(); T.sleep(0.3)
  local tr = T.new_track("warn")
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local fx = T.add_lfo(tr)
  local dly = reaper.TrackFX_AddByName(tr, "ReaDelay", false, -1)
  reaper.TrackFX_SetParam(tr, fx, 8, 0)
  T.lane(tr, fx, 0, 3, 10, 90, { 0, 16, 0, 50, 0 })
  local function link(f, name, base, scale)
    local p
    for i = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do local _, nm = reaper.TrackFX_GetParamName(tr, f, i) if nm == name then p = i end end
    local function set(k, v) reaper.TrackFX_SetNamedConfigParm(tr, f, "param." .. p .. "." .. k, tostring(v)) end
    set("mod.active", 1); set("mod.baseline", base); set("plink.active", 1); set("plink.effect", fx)
    set("plink.param", 0); set("plink.scale", scale); set("plink.offset", 0)
  end
  link(eq, "Freq-Band 2", 0.3, 0.45)
  link(dly, "1: Feedback", 0.55, 0.85)
  T.wait(function() return reaper.gmem_read(31) >= 2 end, 5)
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(2.5); away(T); T.sleep(1.0)
  T.shot("d_warnings", "LFO Maker")
  T.ui_off()
end

return function(T)
  local parts = os.getenv("MEDIA_PARTS") or "readme,modes,envelope,sync,modulate,warnings"
  local function want(p) return ("," .. parts .. ","):find("," .. p .. ",", 1, true) ~= nil end
  if want("readme") then readme(T) end
  reaper.gmem_attach("WhooshLFOLink")
  preset_library()
  service(T, true)
  if want("modes") then modes(T) end
  if want("envelope") then envelope(T) end
  if want("sync") then sync(T) end
  if want("modulate") then modulate(T) end
  if want("warnings") then warnings(T) end
  service(T, false)
  T.sleep(0.5)
end
