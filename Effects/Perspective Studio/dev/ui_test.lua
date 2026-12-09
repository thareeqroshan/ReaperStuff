-- @noindex
-- Distance Maker UI regression. Drives the Maker Kit @gfx through the mouse test hook (gmem[90..93], logical
-- 980x620 px) and reads its telemetry (gmem[39] = 1 turns it on: 40 undo, 41 redo, 42 A/B, 43 drag, 44-45 frame
-- time, 46 open menu, 47 last scene, 48 ray state, 49 typed field). Takes screenshots on the way.
--   reaper-sandbox --script "Effects/Perspective Studio/dev/ui_test.lua" --shots-dir /tmp/dzui --sheet sheet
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
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nDistance Maker\n"); f:close()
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
  reaper.gmem_attach("tRoshanPerspectiveStudio")
  reaper.gmem_write(39, 1)
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx", false, -1)
  check("Distance Maker loads", fx == 0, "fx=" .. fx)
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
  -- stage mapping (same as dz_stage): well centre (292, 257), 544 px across = Stage View metres
  local function stage_xy(wx, wy) local ppm = 544 / G(31); return 292 + wx * ppm, 257 - wy * ppm end
  local function source_world()
    local d, az = G(2), math.rad(G(3))
    return G(4) + d * math.sin(az), G(5) + d * math.cos(az)
  end
  local UNDO, REDO, A, B, DICE = { 739, 30 }, { 789, 30 }, { 835, 30 }, { 861, 30 }, { 674, 30 }

  mouse(-50, -50, 0); sleep(0.3)
  check("Opens on Mid Room", near(G(1), 2, 0.01) and near(G(2), 4.5), string.format("scene %.0f dist %.2f", G(1), G(2)))
  shot("01_open")

  -- scenes, undo, redo
  click(911, 103)   -- Hallway
  check("Clicking a scene card recalls it", near(G(1), 4, 0.01) and near(G(2), 24, 0.05), string.format("scene %.0f dist %.2f", G(1), G(2)))
  check("Scene change is one undo step", gm(40) == 1, "undo=" .. gm(40))
  shot("02_hallway")
  click(UNDO[1], UNDO[2])
  sleep(0.3)
  check("Undo puts the old scene and its values back", near(G(1), 2, 0.01) and near(G(2), 4.5), string.format("scene %.0f dist %.2f", G(1), G(2)))
  check("The audio thread doesn't re-apply the scene over an undo", gm(47) == 2, "last_scene=" .. gm(47))
  click(REDO[1], REDO[2])
  check("Redo brings Hallway back", near(G(1), 4, 0.01) and near(G(2), 24, 0.05), string.format("scene %.0f dist %.2f", G(1), G(2)))
  click(UNDO[1], UNDO[2])

  -- drag the source straight north of the listener, 6 m away
  local swx, swy = source_world()
  local sx, sy = stage_xy(swx, swy)
  local tx, ty = stage_xy(G(4), G(5) + 6)
  drag(math.floor(sx + 0.5), math.floor(sy + 0.5), math.floor(tx + 0.5), math.floor(ty + 0.5), 1, 10)
  check("Dragging the source sets distance and direction", near(G(2), 6, 0.3) and near(G(3), 0, 4), string.format("dist %.2f az %.1f", G(2), G(3)))
  check("The drag is one undo step", gm(40) == 1, "undo=" .. gm(40))
  shot("03_source_dragged")

  -- turn the listener's head with the ring
  local lx, ly = stage_xy(G(4), G(5))
  drag(math.floor(lx + 22), math.floor(ly), math.floor(lx + 22), math.floor(ly - 30), 1, 6)
  check("Dragging the facing ring turns the head", math.abs(G(6)) > 20, string.format("facing %.1f", G(6)))

  -- wall material
  click(828, 210)   -- Concrete
  check("Wall material cell sets the material", near(G(11), 4, 0.01), string.format("material %.0f", G(11)))

  -- click the distance graph
  click(776, 348)
  check("Clicking the distance graph sets the distance", near(G(2), 20, 0.8), string.format("dist %.2f", G(2)))
  shot("04_concrete_far")

  -- room dropdown and menu
  click(683, 488)
  check("Room dropdown opens its menu", gm(46) == 61, "open=" .. gm(46))
  shot("05_room_menu")
  click(683, 399)   -- Large Hall
  check("Picking from the menu sets the room", near(G(19), 4, 0.01) and gm(46) == 0, string.format("room %.0f open %d", G(19), gm(46)))

  -- value pill
  local r0 = G(20)
  drag(637, 520, 637, 480, 1, 8)
  check("Dragging the Room pill up raises it", G(20) > r0 + 20, string.format("room amount %.1f -> %.1f", r0, G(20)))

  -- zoom
  local v0 = G(31)
  click(551, 73)
  check("Zoom + narrows the stage view", near(G(31), v0 * 0.8, 0.2), string.format("view %.1f -> %.1f", v0, G(31)))

  -- A/B compare
  local dA = G(2)
  click(B[1], B[2])
  check("B selects the second slot", gm(42) == 1, "ab=" .. gm(42))
  click(638, 133)   -- Exterior on B
  check("A scene on B", near(G(1), 5, 0.01) and near(G(2), 62, 0.1), string.format("scene %.0f dist %.2f", G(1), G(2)))
  shot("06_b_exterior")
  click(A[1], A[2])
  check("A brings the first perspective back", gm(42) == 0 and near(G(2), dA, 0.05) and gm(47) == math.floor(G(1) + 0.5),
    string.format("ab %d dist %.2f scene %.0f last %d", gm(42), G(2), G(1), gm(47)))

  -- dice
  local d0 = G(2)
  click(DICE[1], DICE[2])
  check("Dice rolls a new perspective and keeps it as Custom", near(G(1), 0, 0.01) and not near(G(2), d0, 0.01), string.format("scene %.0f dist %.2f", G(1), G(2)))
  shot("07_dice")

  -- test sound
  local tc = gm(15)
  click(154, 533)
  check("Play fires the test sound", wait(function() return gm(15) > tc end, 2), string.format("trig %d -> %d", tc, gm(15)))

  -- typed value on the Length slider
  click(780, 264, 17)
  check("Alt-click on a slider opens the typed field", gm(49) == 409, "te=" .. gm(49))
  mouse(780, 264, 0); sleep(0.2)
  shot("08_typed")
  click(300, 600)
  check("Clicking elsewhere closes it", gm(49) < 0, "te=" .. gm(49))

  -- frame cost
  reaper.gmem_write(45, 0)
  for _ = 1, 8 do mouse(292 + math.random(-120, 120), 257 + math.random(-80, 80), 0); sleep(0.06) end
  sleep(0.2)
  local worst = gm(45) * 1000
  check("UI frame stays cheap (< 12 ms worst case, software renderer)", worst < 12, string.format("worst %.1f ms", worst))
  mouse(-50, -50, 0); sleep(0.2)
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
