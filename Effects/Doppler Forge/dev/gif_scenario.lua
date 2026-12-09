-- @noindex
-- Records the Doppler Maker docs GIF frames (and still shots) in headless REAPER.
--   reaper-sandbox --script "Effects/Doppler Forge/dev/gif_scenario.lua" \
--     --env DM_GIF_MANIFEST=/tmp/dmgif/manifest.txt --shots-dir /tmp/dmgif/frames --timeout 1200
--   python3 "Effects/Doppler Forge/dev/make_gifs.py" /tmp/dmgif/manifest.txt /tmp/dmgif/frames "Effects/Doppler Forge/docs/media"
-- Mouse input goes through the Maker Kit @gfx test hook gmem[90..93] in 980x620 logical pixels.
-- Frames named g_<demo>_<nnn> become demo-<demo>.gif; frames named s_<name> are stills (saved as <name>.png).
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local MANIFEST = os.getenv("DM_GIF_MANIFEST") or "/tmp/dmgif/manifest.txt"
local ONLY = os.getenv("DM_GIF_ONLY")   -- optional: record only this demo (the setup still runs)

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
local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write('{"checks":[{"name":"gif frames","ok":true,"detail":"' .. shotn .. '"}],"log":[]}')
  f:close(); os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanDopplerForge")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx", false, -1)
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(1.0)
  local function P(s, v) reaper.TrackFX_SetParam(tr, fx, s - 1, v) end   -- by slider number
  local function G(s) return (reaper.TrackFX_GetParam(tr, fx, s - 1)) end
  local mf = assert(io.open(MANIFEST, "w"))
  local cur = { x = -50, y = -50, cap = 0 }
  local n = {}
  local function mouse(x, y, cap)
    cur.x, cur.y, cur.cap = x, y, cap or 0
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function frame(demo, hold)
    if ONLY and ONLY ~= demo then sleep(0.05); return end
    n[demo] = (n[demo] or 0) + 1
    local nm = string.format("g_%s_%03d", demo, n[demo])
    sleep(0.05)
    shot(nm)
    mf:write(string.format("%s %d %d %d %d\n", nm, cur.x, cur.y, cur.cap, hold or 1)); mf:flush()
  end
  local function still(nm)
    if ONLY then return end
    sleep(0.3); shot("s_" .. nm)
  end
  local function glide(demo, x0, y0, x1, y1, cap, steps)
    for i = 0, steps do
      local t = i / steps; t = t * t * (3 - 2 * t)
      mouse(math.floor(x0 + (x1 - x0) * t), math.floor(y0 + (y1 - y0) * t), cap); frame(demo)
    end
  end
  local function tap(demo, x, y, after, cap)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, cap or 1); sleep(0.1); frame(demo, 1)
    mouse(x, y, 0)
    for _ = 1, (after or 3) do frame(demo, 1) end
  end
  local function click(x, y)   -- no frames
    mouse(x, y, 0); sleep(0.15); mouse(x, y, 1); sleep(0.15); mouse(x, y, 0); sleep(0.25)
  end
  local function knob(demo, x, y, dy, steps)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, 1); frame(demo)
    for i = 1, steps do mouse(x, y - math.floor(dy * i / steps), 1); frame(demo) end
    mouse(x, y - dy, 0); frame(demo, 2)
  end
  local function hold_drag(demo, pts, steps)   -- press at pts[1], glide through the rest, release
    mouse(pts[1][1], pts[1][2], 0); sleep(0.15); mouse(pts[1][1], pts[1][2], 1); frame(demo)
    for k = 2, #pts do
      local x0, y0, x1, y1 = pts[k - 1][1], pts[k - 1][2], pts[k][1], pts[k][2]
      for i = 1, steps do
        local t = i / steps; t = t * t * (3 - 2 * t)
        mouse(math.floor(x0 + (x1 - x0) * t), math.floor(y0 + (y1 - y0) * t), 1); frame(demo)
      end
    end
    mouse(cur.x, cur.y, 0); frame(demo, 3)
  end

  local function mode_xy(i) return 211 + i * 78, 30 end
  local function preset_xy(i) return 674 + (i % 4) * 82, 103 + math.floor(i / 4) * 30 end
  local function knob_xy(i) return 670 + (i % 4) * 84, 230 + math.floor(i / 4) * 78 end
  local function exc_xy(i) return 674 + i * 81, 400 end
  local function st(nx, ny) return math.floor(312 + nx * 172 + 0.5), math.floor(293.05 - ny * 172 + 0.5) end
  local LAUNCH, MUTATE, UNDO = { 908, 30 }, { 810, 30 }, { 625, 30 }

  -- stills: anatomy and four flights
  mouse(-50, -50, 0)
  still("ui-anatomy")
  local stills = { { 1, "preset-swoop-in", 1, 0.45 }, { 2, "preset-orbit", 3, 0 }, { 5, "preset-ricochet", 2, 0 }, { 4, "preset-dive-bomb", 0, 0 } }
  for _, s in ipairs(stills) do
    click(preset_xy(s[1])); click(exc_xy(s[3])); P(22, s[4]); mouse(-50, -50, 0)
    P(10, s[1] == 4 and 60 or 35)
    still(s[2])
  end
  click(preset_xy(0)); click(exc_xy(0)); P(22, 0); P(10, 35)

  -- 1. hero: a slow One-shot flyby on the built-in jet
  P(3, 9)                       -- 9 s pass so the frames can follow it
  click(exc_xy(1))
  click(mode_xy(2))
  mouse(500, 200, 0); frame("hero", 3)
  glide("hero", 500, 200, LAUNCH[1], LAUNCH[2], 0, 5)
  tap("hero", LAUNCH[1], LAUNCH[2], 1)
  for _ = 1, 22 do frame("hero") end
  frame("hero", 6)
  P(3, 2.4)

  -- 2. presets and mutate
  click(mode_xy(0))
  mouse(500, 200, 0); frame("presets-mutate", 2)
  local px, py = preset_xy(0)
  glide("presets-mutate", 500, 200, px, py, 0, 4)
  for i = 0, 7 do
    local x, y = preset_xy(i)
    if i > 0 then glide("presets-mutate", cur.x, cur.y, x, y, 0, 2) end
    tap("presets-mutate", x, y, 2)
  end
  glide("presets-mutate", cur.x, cur.y, MUTATE[1], MUTATE[2], 0, 4)
  for _ = 1, 4 do tap("presets-mutate", MUTATE[1], MUTATE[2], 3) end
  glide("presets-mutate", cur.x, cur.y, UNDO[1], UNDO[2], 0, 3)
  tap("presets-mutate", UNDO[1], UNDO[2], 4)

  -- 3. shape the pass, then fly it by hand in Live
  click(preset_xy(0))
  P(14, -0.9); P(15, 0.35); P(16, 0); P(17, 0.25); P(18, 0.9); P(19, 0.35)
  mouse(500, 470, 0); frame("shape-live", 2)
  local sx, sy = st(-0.9, 0.35)
  glide("shape-live", 500, 470, sx, sy, 0, 4)
  hold_drag("shape-live", { { sx, sy }, { st(-0.95, -0.25) } }, 6)
  local cx, cy = st(0, 0.25)
  glide("shape-live", cur.x, cur.y, cx, cy, 0, 4)
  hold_drag("shape-live", { { cx, cy }, { st(0.05, -0.55) } }, 6)
  local lx, ly = st(G(20), G(21))
  glide("shape-live", cur.x, cur.y, lx, ly, 0, 4)
  hold_drag("shape-live", { { lx, ly }, { st(0.2, 0.05) } }, 5)
  local mx, my = mode_xy(3)
  glide("shape-live", cur.x, cur.y, mx, my, 0, 4)
  tap("shape-live", mx, my, 2)
  local pts = {}
  for k = 0, 8 do local a = k / 8 * 2 * math.pi; pts[#pts + 1] = { st(0.7 * math.cos(a), 0.55 * math.sin(a)) } end
  glide("shape-live", cur.x, cur.y, pts[1][1], pts[1][2], 0, 4)
  hold_drag("shape-live", pts, 3)
  for _ = 1, 4 do frame("shape-live") end
  frame("shape-live", 4)

  mf:close()
  reaper.gmem_write(91, 0); reaper.gmem_write(92, 0); reaper.gmem_write(93, 0); reaper.gmem_write(90, 0)
  finish()
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then
    local f = io.open(OUT .. "/result.json", "w")
    f:write('{"checks":[{"name":"gif","ok":false,"detail":"' .. tostring(err):gsub('"', "'") .. '"}],"log":[]}'); f:close()
    return
  end
  if coroutine.status(co) == "dead" then return end
  reaper.defer(step)
end
reaper.defer(step)
