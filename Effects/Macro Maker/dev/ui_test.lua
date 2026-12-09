-- @noindex
-- Macro Maker UI + link service regression. Drives the @gfx through the mouse test hook (gmem[90..93], logical
-- 980x620 px), runs the real link service in the same REAPER, fakes "last touched" through its test hook
-- (gmem[96..100]) and checks the REAPER parameter links it makes. Takes screenshots on the way.
--   reaper-sandbox --script "Effects/Macro Maker/dev/ui_test.lua" --shots-dir /tmp/mmui --sheet sheet
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local checks, logs = {}, {}
local function check(name, ok, detail) checks[#checks + 1] = { name = name, ok = ok and true or false, detail = detail or "" } end
local function log(s) logs[#logs + 1] = s end
local function sleep(s) local t = reaper.time_precise() + s repeat coroutine.yield() until reaper.time_precise() >= t end
local function wait(fn, timeout)
  local t = reaper.time_precise() + (timeout or 5)
  repeat if fn() then return true end coroutine.yield() until reaper.time_precise() >= t
  return false
end
local shotn = 0
local function shot(name)
  shotn = shotn + 1
  local req = OUT .. "/shotreq_" .. shotn .. ".txt"
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nMacro Maker\n"); f:close()
  os.rename(req .. ".tmp", req)
  wait(function() return reaper.file_exists(OUT .. "/shotack_" .. shotn .. ".txt") end, 10)
end
local function esc(s) return (tostring(s):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n")) end
local function finish()
  local parts = {}
  for _, c in ipairs(checks) do
    parts[#parts + 1] = string.format('{"name":"%s","ok":%s,"detail":"%s"}', esc(c.name), c.ok and "true" or "false", esc(c.detail))
  end
  local lg = {}
  for _, l in ipairs(logs) do lg[#lg + 1] = '"' .. esc(l) .. '"' end
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write('{"checks":[' .. table.concat(parts, ",") .. '],"log":[' .. table.concat(lg, ",") .. ']}')
  f:close(); os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

local SVC = reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Macro Maker/tRoshan_Maker Service.lua"   -- the shared Maker Service (runs every Maker's link service)

local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanMakers")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local mfx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Macro Maker/macro_maker.jsfx", false, -1)
  local rfx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx", false, -1)
  check("Macro Maker and a target plugin load", mfx == 0 and rfx == 1, string.format("macro %d target %d", mfx, rfx))
  reaper.TrackFX_Show(tr, mfx, 3)
  sleep(1.0)
  local inst = reaper.TrackFX_GetParam(tr, mfx, 25)
  reaper.gmem_write(9, inst)
  local function G(i) return (reaper.TrackFX_GetParam(tr, mfx, i)) end
  local function S(i, v) reaper.TrackFX_SetParam(tr, mfx, i, v) end
  local function gm(i) return reaper.gmem_read(i) end
  local function cfg(fx, p, k) local _, v = reaper.TrackFX_GetNamedConfigParm(tr, fx, "param." .. p .. "." .. k); return v end
  local function mouse(x, y, cap)
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function click(x, y, cap)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, cap or 1); sleep(0.15); mouse(x, y, 0); sleep(0.2)
  end
  local function drag(x0, y0, x1, y1, cap, steps)
    mouse(x0, y0, 0); sleep(0.15); mouse(x0, y0, cap or 1); sleep(0.12)
    for i = 1, steps or 8 do
      mouse(math.floor(x0 + (x1 - x0) * i / (steps or 8)), math.floor(y0 + (y1 - y0) * i / (steps or 8)), cap or 1); sleep(0.05)
    end
    mouse(x1, y1, 0); sleep(0.5)
  end
  local function dclick(x, y)
    mouse(x, y, 0); sleep(0.12); mouse(x, y, 1); sleep(0.07); mouse(x, y, 0); sleep(0.07)
    mouse(x, y, 1); sleep(0.07); mouse(x, y, 0); sleep(0.3)
  end
  local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.02) end
  local tseq = 0
  local function touch(fx, p)
    tseq = tseq + 1
    reaper.gmem_write(97, 0); reaper.gmem_write(98, fx); reaper.gmem_write(99, p); reaper.gmem_write(100, tseq); reaper.gmem_write(96, 1)
    sleep(0.4)
  end

  mouse(-50, -50, 0); sleep(0.3)
  log("slot " .. gm(49))
  check("Instance claimed a Maker Bus slot", gm(49) >= 0, "slot=" .. gm(49))
  -- first run: the guide opens by itself; Got it closes it and it stays closed
  check("The guide opens by itself the first time", wait(function() return gm(53) == 1 end, 2), "guide=" .. gm(53))
  shot("00_guide_first_run")
  click(766, 503)
  check("Got it closes the guide", gm(53) == 0, "guide=" .. gm(53))
  shot("01_service_off")
  click(539, 30)
  check("? opens the guide", gm(53) == 1, "guide=" .. gm(53))
  local s0 = G(0)
  click(84, 164)
  check("A click outside the guide closes it without touching the macros", gm(53) == 0 and near(G(0), s0, 0.001), string.format("guide=%d m1 %.2f -> %.2f", gm(53), s0, G(0)))

  -- start the link service in this REAPER
  dofile(SVC)
  check("Maker Service starts the Macro Maker part, which reports itself on the bus", wait(function() return gm(1) >= 1 end, 3), "ver=" .. gm(1))
  check("Maker Service heartbeat on the bus header", gm(7) ~= 0 and math.abs(reaper.time_precise() - gm(6)) < 1, string.format("owner %d t %.2f", gm(7), reaper.time_precise() - gm(6)))
  local function lfo_hb() reaper.gmem_attach("WhooshLFOLink"); local h, v = reaper.gmem_read(0), reaper.gmem_read(1); reaper.gmem_attach("tRoshanMakers"); return h, v end
  wait(function() local _, v = lfo_hb(); return v >= 8 end, 3)
  local h0, lv = lfo_hb(); sleep(0.5); local h1 = lfo_hb()
  check("The same Maker Service runs the LFO Maker part too", lv >= 8 and h1 > h0, string.format("lfo ver %d hb %d -> %d", lv, h0, h1))
  sleep(0.6)
  click(539, 30)
  shot("02a_guide_service_on")
  click(400, 604)
  check("Guide closes again", gm(53) == 0, "guide=" .. gm(53))
  shot("02_empty")

  -- Map: arm learning, touch two parameters of the target
  click(922, 75)
  check("+ Map arms learning for macro 1", gm(47) == 1, "lrn=" .. gm(47))
  sleep(0.3)
  touch(rfx, 2)      -- Decay
  check("Touched parameter is linked to Out 1", cfg(rfx, 2, "plink.active") == "1" and cfg(rfx, 2, "plink.effect") == "0" and cfg(rfx, 2, "plink.param") == "8",
    string.format("active=%s effect=%s param=%s", cfg(rfx, 2, "plink.active"), cfg(rfx, 2, "plink.effect"), cfg(rfx, 2, "plink.param")))
  check("Target list shows it", wait(function() return gm(48) == 1 end, 2), "n=" .. gm(48))
  touch(rfx, 0)      -- Pitch
  shot("03a_linked_toast")
  check("A second touch adds a second target", wait(function() return gm(48) == 2 end, 2), "n=" .. gm(48))
  touch(mfx, 3)      -- Macro Maker itself: refused
  check("Touching Macro Maker itself maps nothing", gm(48) == 2, "n=" .. gm(48))
  mouse(700, 120, 0); sleep(0.2)
  shot("03_mapped_learning")
  click(922, 75)     -- Done
  check("Done stops learning", gm(47) == 0, "lrn=" .. gm(47))

  -- turning the macro moves the target without a jump at the start
  local d0 = reaper.TrackFX_GetParamNormalized(tr, rfx, 2)
  drag(94, 164, 94, 100, 1, 10)
  local m1 = G(0)
  sleep(0.3)
  local d1 = reaper.TrackFX_GetParamNormalized(tr, rfx, 2)
  check("Dragging macro 1 up raises it", m1 > 25, string.format("macro1=%.1f", m1))
  check("Out 1 follows the macro", near(G(8), m1 / 100, 0.01), string.format("out1=%.3f", G(8)))
  check("The linked parameter follows Out 1", d1 > d0 + 0.02, string.format("decay %.3f -> %.3f", d0, d1))

  -- range: drag the max end of the first row to the far right
  local sc0 = tonumber(cfg(rfx, 0, "plink.scale")) or 0
  local lo0 = tonumber(cfg(rfx, 0, "mod.baseline"))
  mouse(800, 121, 0); sleep(0.3)
  shot("04_rows")
  log(string.format("row0 scale %.3f baseline %s", sc0, tostring(lo0)))
  drag(658 + 3 + 0.999 * 290, 121, 940, 121, 1, 6)   -- from the right end of the bar: grabs an end or the middle
  sleep(0.4)
  local sc1 = tonumber(cfg(rfx, 0, "plink.scale")) or 0
  check("Dragging a range end changes the link", math.abs(sc1 - sc0) > 0.01 or (tonumber(cfg(rfx, 0, "mod.baseline")) or 0) ~= lo0, string.format("scale %.3f -> %.3f", sc0, sc1))
  -- double-click the bar: full range
  dclick(700, 121)
  sleep(0.4)
  check("Double-click gives the full range", near(tonumber(cfg(rfx, 0, "plink.scale")) or 0, 1, 0.01), "scale=" .. cfg(rfx, 0, "plink.scale"))

  -- variations: store 1, randomize, store 2, recall 1
  local v1 = G(0)
  click(55, 500)
  check("Click on an empty slot stores it", gm(50) % 2 == 1, "used=" .. gm(50))
  click(932, 30)   -- Wild
  click(767, 30)   -- Rand
  sleep(0.2)
  local r1 = G(0)
  check("Rand moves the macros", math.abs(r1 - v1) > 0.5 or math.abs(G(1)) > 0.5, string.format("m1 %.1f -> %.1f m2 %.1f", v1, r1, G(1)))
  click(131, 500)
  check("Second slot stored", math.floor(gm(50) / 2) % 2 == 1, "used=" .. gm(50))
  click(55, 500)
  check("Click on a stored slot recalls it", near(G(0), v1, 0.2), string.format("m1=%.2f want %.2f", G(0), v1))
  -- undo the recall
  local u0 = gm(40)
  click(586, 30)
  check("Undo reverts the recall", near(G(0), r1, 0.2), string.format("m1=%.2f want %.2f (undo %d -> %d)", G(0), r1, u0, gm(40)))

  -- lock macro 2, then Rand: macro 2 stays
  click(12 + 8 + 151 + 149 - 15, 58 + 36 + 13)
  check("Padlock locks macro 2", math.floor(gm(51) / 2) % 2 == 1, "locks=" .. gm(51))
  local m2 = G(1)
  click(767, 30); click(767, 30)
  check("Rand leaves a locked macro alone", near(G(1), m2, 0.001), string.format("m2 %.2f -> %.2f", m2, G(1)))

  -- morph: corner A = slot 1, corner B = slot 2 (the defaults); drag the puck to the top-left and top-right
  drag(806, 499, 662, 425, 1, 6)
  check("Dragging the pad turns Morph on", near(G(16), 1), "morph=" .. G(16))
  sleep(0.3)
  check("Top-left corner gives variation 1", near(G(0), v1, 1.0) or near(G(8) * 100, v1, 1.5), string.format("out1=%.3f want %.2f", G(8), v1 / 100))
  drag(662, 425, 950, 425, 1, 6)
  sleep(0.3)
  mouse(700, 300, 0); sleep(0.2)
  shot("05_morph")
  check("Top-right corner gives variation 2", math.abs(G(8) * 100 - v1) > 1, string.format("out1=%.3f", G(8)))

  -- variation menu, then close it
  click(207, 500, 2)
  check("Right-click on a slot opens its menu", gm(43) == 40, "dd=" .. gm(43))
  mouse(240, 520, 0); sleep(0.2)
  shot("06_var_menu")
  click(500, 300)
  check("Click outside closes the menu", gm(43) == 0, "dd=" .. gm(43))

  -- unlink the first row
  click(650 + 312 - 15 + 3, 94 + 9)
  check("x unlinks a target", wait(function() return gm(48) == 1 end, 2), "n=" .. gm(48))
  check("The unlinked parameter has no link left", cfg(rfx, 0, "plink.active") ~= "1", "active=" .. tostring(cfg(rfx, 0, "plink.active")))

  -- rename field opens on double-click of the name
  dclick(60, 103)
  check("Double-click on a macro name opens the rename field", gm(52) == 2000, "te=" .. gm(52))
  mouse(60, 103, 0); sleep(0.2)
  shot("07_rename")
  click(500, 300)

  -- frame cost
  reaper.gmem_write(45, 0)
  for _ = 1, 8 do mouse(806 + math.random(-80, 80), 499, 1); sleep(0.06) end
  mouse(806, 499, 0); sleep(0.2)
  local worst = gm(45) * 1000
  check("UI frame stays cheap (< 12 ms worst case, software renderer)", worst < 12, string.format("worst %.1f ms", worst))

  -- stop the service from the bus; the window says it is off
  reaper.gmem_write(5, 1)
  check("Service stops on request", wait(function() return gm(1) == 0 end, 3), "ver=" .. gm(1))
  sleep(0.3)
  local s0 = lfo_hb(); sleep(0.5); local s1 = lfo_hb()
  check("Stopping from Macro Maker stops the whole Maker Service (LFO part too)", s1 == s0 and gm(7) == 0, string.format("lfo hb %d -> %d owner %d", s0, s1, gm(7)))
  reaper.gmem_write(90, 0)
  finish()
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then
    local f = io.open(OUT .. "/result.json", "w")
    f:write('{"checks":[{"name":"ui test","ok":false,"detail":"' .. esc(err) .. '"}],"log":[]}'); f:close()
    return
  end
  if coroutine.status(co) == "dead" then return end
  reaper.defer(step)
end
reaper.defer(step)
