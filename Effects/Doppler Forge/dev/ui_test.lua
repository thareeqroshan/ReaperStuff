-- @noindex
-- Doppler Maker UI regression. Drives the Maker Kit @gfx through the mouse test hook (gmem[90..93], logical
-- 980x620 px) and reads its telemetry (gmem[39] = 1 turns it on: 40 undo, 41 redo, 42 A/B, 43 drag, 44-45 frame
-- time) plus the audio telemetry at gmem[0..17]. Takes screenshots on the way.
--   reaper-sandbox --script "Effects/Doppler Forge/dev/ui_test.lua" --shots-dir /tmp/dmui --sheet sheet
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
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nDoppler Maker\n"); f:close()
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


local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanDopplerForge")
  reaper.gmem_write(39, 1)
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx", false, -1)
  check("Doppler Maker loads", fx == 0, "fx=" .. fx)
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(1.0)
  local function G(s) return (reaper.TrackFX_GetParam(tr, fx, s - 1)) end   -- by slider number
  local function gm(i) return reaper.gmem_read(i) end
  local function mouse(x, y, cap)
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function click(x, y, cap)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, cap or 1); sleep(0.15); mouse(x, y, 0); sleep(0.25)
  end
  local function drag(x0, y0, x1, y1, cap, steps)
    mouse(x0, y0, 0); sleep(0.15); mouse(x0, y0, cap or 1); sleep(0.12)
    for i = 1, steps or 8 do
      mouse(math.floor(x0 + (x1 - x0) * i / (steps or 8)), math.floor(y0 + (y1 - y0) * i / (steps or 8)), cap or 1); sleep(0.05)
    end
    mouse(x1, y1, 0); sleep(0.5)
  end
  local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.02) end
  -- stage mapping (same as dm_stage): centre (312, 293.05), one normalised unit = 172 px
  local function stage_xy(nx, ny) return 312 + nx * 172, 293.05 - ny * 172 end
  local UNDO, REDO, A, B, MUTATE, LAUNCH = { 625, 30 }, { 675, 30 }, { 721, 30 }, { 747, 30 }, { 810, 30 }, { 908, 30 }
  local function mode_xy(i) return 211 + i * 78, 30 end
  local function preset_xy(i) return 674 + (i % 4) * 82, 103 + math.floor(i / 4) * 30 end

  mouse(-50, -50, 0); sleep(0.3)
  check("Opens on Timeline mode, Flyby", near(G(1), 0, 0.01) and near(G(12), 0, 0.01), string.format("mode %.0f preset %.0f", G(1), G(12)))
  shot("01_open")

  -- flight presets, undo, redo
  click(preset_xy(2))   -- Orbit
  check("Clicking a flight sets it", near(G(12), 2, 0.01), string.format("preset %.0f", G(12)))
  check("Flight change is one undo step", gm(40) == 1, "undo=" .. gm(40))
  shot("02_orbit")
  click(UNDO[1], UNDO[2])
  check("Undo puts Flyby and its path back", near(G(12), 0, 0.01), string.format("preset %.0f", G(12)))
  click(REDO[1], REDO[2])
  check("Redo brings Orbit back", near(G(12), 2, 0.01), string.format("preset %.0f", G(12)))
  click(UNDO[1], UNDO[2])

  -- knob: Doppler amount
  local dop0 = G(4)
  drag(838, 230, 838, 180, 1, 8)
  check("Dragging the Doppler knob up raises it", G(4) > dop0 + 10, string.format("doppler %.0f -> %.0f", dop0, G(4)))

  -- drag the Start node
  local sx, sy = stage_xy(G(14), G(15))
  local tx, ty = stage_xy(-0.6, 0.5)
  drag(math.floor(sx + 0.5), math.floor(sy + 0.5), math.floor(tx + 0.5), math.floor(ty + 0.5), 1, 10)
  check("Dragging S moves the start point", near(G(14), -0.6, 0.02) and near(G(15), 0.5, 0.02), string.format("S %.3f, %.3f", G(14), G(15)))
  shot("03_start_moved")

  -- modes
  click(mode_xy(3))
  check("Live mode", near(G(1), 3, 0.01), string.format("mode %.0f", G(1)))
  drag(312, 200, 420, 260, 1, 10)
  shot("04_live")
  click(mode_xy(2))
  check("One-shot mode", near(G(1), 2, 0.01), string.format("mode %.0f", G(1)))
  click(LAUNCH[1], LAUNCH[2])
  check("Launch flies one pass", wait(function() return gm(16) >= 0.5 end, 2), "active=" .. gm(16))
  sleep(0.3)
  shot("05_flying")
  click(mode_xy(0))

  -- mutate
  local n0, p14, p16 = gm(40), G(14), G(16)
  click(MUTATE[1], MUTATE[2])
  sleep(0.4)
  check("Mutate rolls a new path", not (near(G(14), p14, 0.0001) and near(G(16), p16, 0.0001)), string.format("S.x %.3f -> %.3f", p14, G(14)))
  check("Mutate is one undo step", gm(40) == n0 + 1, string.format("undo %d -> %d", n0, gm(40)))

  -- source exciter
  click(755, 400)
  check("Jet source", near(G(11), 1, 0.01), string.format("exciter %.0f", G(11)))

  -- A/B
  local prA, sA = G(12), G(14)
  click(B[1], B[2])
  check("B selects the second slot", gm(42) == 1, "ab=" .. gm(42))
  click(preset_xy(6))   -- Spiral on B
  check("A flight on B", near(G(12), 6, 0.01), string.format("preset %.0f", G(12)))
  shot("06_b_spiral")
  click(A[1], A[2])
  check("A brings the first flight back", gm(42) == 0 and near(G(12), prA, 0.01) and near(G(14), sA, 0.0001),
    string.format("ab %d preset %.0f S.x %.3f", gm(42), G(12), G(14)))

  -- typed value on a knob (Alt-click), then click away
  click(670, 230, 17)
  mouse(670, 230, 0); sleep(0.2)
  shot("07_typed")
  click(300, 560)

  -- frame cost
  reaper.gmem_write(45, 0)
  for _ = 1, 8 do mouse(312 + math.random(-150, 150), 293 + math.random(-100, 100), 0); sleep(0.06) end
  sleep(0.2)
  local worst = gm(45) * 1000
  check("UI frame stays cheap (< 12 ms worst case, software renderer)", worst < 12, string.format("worst %.1f ms", worst))

  -- 1.x scripts still work: with the mouse hook off, gmem[91] launches
  click(mode_xy(2))
  sleep(1.5)
  reaper.gmem_write(91, 0); reaper.gmem_write(92, 0); reaper.gmem_write(93, 0); reaper.gmem_write(90, 0)
  wait(function() return gm(16) < 0.5 end, 4)
  reaper.gmem_write(91, 1)
  check("Legacy launch address (gmem[91]) still works with the hook off", wait(function() return gm(16) >= 0.5 end, 2), "active=" .. gm(16))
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
