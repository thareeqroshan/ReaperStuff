-- @noindex
-- Distance Maker UI regression. Drives the Maker Kit @gfx through the mouse test hook (gmem[90..93], logical
-- 980x620 px) and reads its telemetry (gmem[39] = 1 turns it on: 40 undo, 41 redo, 42 A/B, 43 drag, 44-45 frame
-- time, 46 open menu, 47 last scene, 48 ray state, 49 typed field, 50 panel, 51 source y). Takes screenshots on the way.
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
  -- stage mapping (same as dz_stage): well centre (317, 275), 610 px across = Stage View metres
  local function stage_xy(wx, wy) local ppm = 610 / G(31); return 317 + wx * ppm, 275 - wy * ppm end
  local function source_world()
    local d, az = G(2), math.rad(G(3))
    return G(4) + d * math.sin(az), G(5) + d * math.cos(az)
  end
  local UNDO, REDO, A, B = { 739, 30 }, { 789, 30 }, { 859, 30 }, { 927, 30 }

  mouse(-50, -50, 0); sleep(0.3)
  check("Opens on Across the room", near(G(1), 2, 0.01) and near(G(2), 4.5), string.format("scene %.0f dist %.2f", G(1), G(2)))
  shot("01_open")

  -- Compare the path without moving the listener, source or changing distance.
  click(876, 359)
  check("Block path crosses the ray", gm(48) > 0 and gm(5) > 50 and near(G(2), 4.5) and near(G(3), -38))
  shot("01_block")
  click(876, 359)
  check("Clear path removes the wall at the same distance", G(11) == 0 and near(gm(5), 0) and near(G(2), 4.5))
  click(876, 359)
  check("Block path restores wood", G(11) == 2 and gm(5) > 50)
  for _ = 1, 3 do click(UNDO[1], UNDO[2]) end
  check("Undo restores original wall", near(G(7), 4.2) and near(G(8), 2.2) and gm(40) == 0)
  click(336, 160)
  check("Empty stage places the source", near(G(2), 6, 0.1) and near(G(3), 0, 0.1))
  click(UNDO[1], UNDO[2])
  check("Main view opens without an editor", gm(50) == 0)

  -- scenes, undo, redo
  click(400, 29)
  check("Preset list opens", gm(46) == 60)
  shot("01_presets")
  click(400, 136)   -- Down the hall
  check("Choosing a preset recalls it", near(G(1), 4, 0.01) and near(G(2), 24, 0.05), string.format("scene %.0f dist %.2f", G(1), G(2)))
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
  click(714, 360)
  click(714, 492)   -- Concrete
  check("Wall material cell sets the material", near(G(11), 4, 0.01), string.format("material %.0f", G(11)))

  -- click the distance graph
  click(802, 137)
  check("The distance ruler moves the source", near(G(2), 20, 0.8), string.format("dist %.2f", G(2)))
  shot("04_concrete_far")

  -- room dropdown and menu
  click(830, 432)
  check("Room dropdown opens its menu", gm(46) == 61, "open=" .. gm(46))
  shot("05_room_menu")
  click(830, 341)   -- Large Hall
  check("Picking from the menu sets the room", near(G(19), 4, 0.01) and gm(46) == 0, string.format("room %.0f open %d", G(19), gm(46)))

  -- room slider
  local r0 = G(20)
  drag(808, 487, 843, 487, 1, 8)
  check("Dragging the Room slider right raises it", G(20) > r0 + 20, string.format("room amount %.1f -> %.1f", r0, G(20)))

  -- zoom
  local v0 = G(31)
  click(604, 558)
  check("Zoom + narrows the stage view", near(G(31), v0 * 0.8, 0.2), string.format("view %.1f -> %.1f", v0, G(31)))

  click(556, 558)
  check("Fit brings the distant source back", G(31) > v0 * 0.8)
  click(890, 558)
  click(917, 145)
  check("Exponential mode exposes both Air and Exponent", G(13) == 3 and gm(50) == 1)
  shot("06_curve")
  -- A/B compare
  click(890, 558)
  local dA = G(2)
  click(B[1], B[2])
  check("B selects the second slot", gm(42) == 1, "ab=" .. gm(42))
  click(400, 29)
  click(400, 160)   -- Across a field on B
  check("A scene on B", near(G(1), 5, 0.01) and near(G(2), 62, 0.1), string.format("scene %.0f dist %.2f", G(1), G(2)))
  check("Exterior keeps the source in view", gm(51) >= 79 and gm(51) < 471, "y=" .. gm(51))
  shot("06_b_exterior")
  click(A[1], A[2])
  check("A brings the first perspective back", gm(42) == 0 and near(G(2), dA, 0.05) and gm(47) == math.floor(G(1) + 0.5),
    string.format("ab %d dist %.2f scene %.0f last %d", gm(42), G(2), G(1), gm(47)))

  click(739, 30)
  check("Undoing a switch restores the sound and its slot", gm(42) == 1 and near(G(2), 62, 0.1))
  click(B[1], B[2]); click(A[1], A[2])
  check("Reselecting B cannot erase A", gm(42) == 0 and near(G(2), dA, 0.05))

  -- dice
  local d0 = G(2)
  click(400, 29)
  click(400, 304)
  check("Randomise starts an unsaved variation", near(G(1), 0, 0.01) and not near(G(2), d0, 0.01), string.format("scene %.0f dist %.2f", G(1), G(2)))
  shot("07_dice")
  click(400, 29); click(400, 256)
  check("Randomise leaves saved Custom intact", near(G(2), 4.5))

  -- test sound
  local tc = gm(15)
  click(58, 551)
  check("Test fires the test sound", wait(function() return gm(15) > tc end, 2), string.format("trig %d -> %d", tc, gm(15)))

  -- typed value on the Length slider
  click(890, 558)
  click(780, 409, 17)
  check("Alt-click on a slider opens the typed field", gm(49) == 409, "te=" .. gm(49))
  mouse(780, 409, 0); sleep(0.2)
  shot("08_typed")
  click(300, 600)
  check("Clicking elsewhere closes it", gm(49) < 0, "te=" .. gm(49))

  click(878, 90)
  check("Tone and mix opens", gm(50) == 2)
  shot("09_tone")
  click(890, 558)
  check("Back restores the map", gm(50) == 0)
  -- Old projects can still write these two indices. They cannot inject audio.
  reaper.TrackFX_SetParam(tr, fx, 28, 2)
  reaper.TrackFX_SetParam(tr, fx, 29, -12)
  reaper.TrackFX_SetParam(tr, fx, 30, 32)
  sleep(2.4)
  reaper.gmem_write(20, 1)
  sleep(0.35)
  check("Legacy slots are silent and zoom has its original index", gm(10) < 0.0001 and near(G(31), 32), "peak=" .. gm(10))
  -- One curve at a time, in metres and the same units as the audio thread.
  click(400, 29); click(400, 88)
  click(616, 28)
  check("Curves opens on volume", gm(50) == 3 and gm(52) == 0 and G(32) == 0)
  check("Nearest point selected at 4.5 m", gm(54) == 1)
  shot("10_curves")
  click(320, 271)
  click(465, 310)
  drag(465, 207, 467, 208)
  check("Padding, duplicate distance and pointer jitter do not convert the factory curve", G(32) == 0 and gm(54) == 1)
  drag(930, 286, 930, 330)
  reaper.TrackFX_SetParam(tr, fx, 1, 1); sleep(0.35)
  check("Changing the far endpoint preserves the 1 m level", near(gm(2), 0, 0.01), "dB=" .. gm(2))
  reaper.TrackFX_SetParam(tr, fx, 1, 4.5); sleep(0.35)
  click(876, 95)
  drag(465, 207, 465, 264)
  check("Dragging a volume handle sets the loss at 4.5 m", near(gm(2), -40, 0.15), "dB=" .. gm(2))
  reaper.TrackFX_SetParam(tr, fx, 1, 40); sleep(0.35)
  check("The end of the factory rolloff stays at 40 m", near(gm(2), -48, 0.01), "dB=" .. gm(2))
  reaper.TrackFX_SetParam(tr, fx, 1, 4.5); sleep(0.35)
  click(739, 30)
  check("Undo restores the original curve", G(32) == 0 and near(gm(2), -19.57, 0.15))
  click(789, 30)
  check("Redo restores custom volume", G(32) > 0 and near(gm(2), -40, 0.15))
  click(770, 95)
  check("Smooth interpolates only the selected curve", G(62) == 1)
  click(781, 302)
  check("Click adds a fifth point", gm(53) == 5 and G(36) > 0)
  click(690, 228)
  check("Six points fit", gm(53) == 6 and G(37) > 0)
  local before = gm(54)
  click(532, 320)
  check("A full graph keeps its selection on a seventh tap", gm(53) == 6 and gm(54) == before)
  click(601, 435)
  check("Remove deletes only the selected point", gm(53) == 5 and G(37) == 0)
  click(85, 214)
  drag(465, 157, 465, 264)
  check("Low-pass sets the air filter", near(gm(63), 1414, 55) and near(gm(2), -40, 0.15), "LP=" .. gm(63))
  click(85, 282)
  drag(465, 375, 465, 264)
  check("High-pass opens independently", near(gm(60), 447, 15), "HP=" .. gm(60))
  click(85, 349)
  drag(465, 375, 465, 153)
  check("Full spread centres lateral panning", gm(61) > 0.99 and math.abs(gm(9)) < 0.01, "spread=" .. gm(61))
  click(85, 411)
  drag(465, 239, 465, 320)
  check("Reverb send follows its own curve", near(gm(62), 0.25, 0.035), "send=" .. gm(62))
  shot("11_send")
  local helper = dofile(reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Perspective Studio/Functions/Perspective Studio helper.lua")
  local params = helper.read_curve_params(tr, fx)
  local function matches_export(d)
    local row = helper.compute_attenuation_table(params, { d })[1]
    return near(row.gain_db, gm(2), 0.02) and near(row.air_lpf_hz, gm(63), 0.2)
      and near(row.highpass_hz, gm(60), 0.2) and near(row.spread_pct, 100 * gm(61), 0.1)
      and near(row.send_pct, 100 * gm(62), 0.1)
  end
  check("Export matches the audio thread at a handle", matches_export(4.5))
  reaper.TrackFX_SetParam(tr, fx, 1, 13.4); sleep(0.35)
  check("Export matches smooth and straight interpolation", matches_export(13.4))
  reaper.TrackFX_SetParam(tr, fx, 1, 4.5); sleep(0.35)
  local rows = helper.compute_attenuation_table(params)
  local has_point = false
  for _, row in ipairs(rows) do if near(row.distance_m, 4.5) then has_point = true end end
  check("Export samples custom breakpoints and both ends", has_point and near(rows[#rows].distance_m, 80))
  check("Table formats carry filter, spread and send",
    helper.format_table_tsv(rows, params):find("Highpass_Hz") and helper.format_table_csv(rows):find("Spread_Pct")
    and helper.format_table_markdown(rows, params):find("Send", 1, true))

  click(401, 29); click(401, 280)
  check("Custom stores active curves", G(1) == 0 and G(32) > 0)
  click(404, 29); click(404, 136)
  check("Stock preset restores unedited sound", G(1) == 4 and G(32) == 0 and G(62) == 0)
  click(400, 29); click(400, 256)
  check("Recall restores five independent curves", near(gm(2), -40, 0.15) and G(38) > 0 and G(44) > 0 and G(50) > 0 and G(56) > 0 and G(62) == 1)
  -- Check a second instance loaded from the project state, not just live UI memory.
  reaper.TrackFX_CopyToTrack(tr, fx, tr, 1, false)
  sleep(0.35)
  local function copied(n) return (reaper.TrackFX_GetParam(tr, 1, n - 1)) end
  reaper.TrackFX_SetParam(tr, 1, 0, 3); sleep(0.25)
  reaper.TrackFX_SetParam(tr, 1, 0, 0); sleep(0.25)
  check("Custom curves survive serializing into a second instance",
    copied(32) > 0 and copied(32) == G(32) and copied(57) == G(57) and copied(62) == 1)
  reaper.TrackFX_Delete(tr, 1)
  sleep(0.3)
  click(876, 95)
  check("Reset affects only Reverb send", G(56) == 0 and G(50) > 0 and G(62) == 1)
  click(927, 30); click(859, 30)
  check("A/B keeps curve data", G(32) > 0 and near(gm(2), -40, 0.15))
  click(630, 497)
  check("Audition slider moves the source", near(G(2), 20.375, 0.5), "d=" .. G(2))
  click(510, 28)
  check("Map exits curves", gm(50) == 0)
  shot("12_return")
  click(800, 227)
  check("Preview reopens Reverb send without moving the source", gm(50) == 3 and gm(52) == 4 and near(G(2), 20.375, 0.5))
  click(510, 28)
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
