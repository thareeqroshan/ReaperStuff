-- @noindex
-- Records the Distance Maker docs GIF frames (and still shots) in headless REAPER.
--   reaper-sandbox --script "Effects/Perspective Studio/dev/gif_scenario.lua" \
--     --env DZ_GIF_MANIFEST=/tmp/dzgif/manifest.txt --shots-dir /tmp/dzgif/frames --timeout 1200
--   python3 "Effects/Perspective Studio/dev/make_gifs.py" /tmp/dzgif/manifest.txt /tmp/dzgif/frames "Effects/Perspective Studio/docs/media"
-- Mouse input goes through the Maker Kit @gfx test hook gmem[90..93] in 980x620 logical pixels.
-- Frames named g_<demo>_<nnn> become demo-<demo>.gif; frames named s_<name> are stills (saved as <name>.png).
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local MANIFEST = os.getenv("DZ_GIF_MANIFEST") or "/tmp/dzgif/manifest.txt"
local ONLY = os.getenv("DZ_GIF_ONLY")   -- optional: record only this demo (the setup still runs)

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
local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write('{"checks":[{"name":"gif frames","ok":true,"detail":"' .. shotn .. '"}],"log":[]}')
  f:close(); os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanPerspectiveStudio")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx", false, -1)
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

  local function scene_xy(s) local i = s - 1; return 638 + (i % 4) * 91, 103 + math.floor(i / 4) * 30 end
  local function st(wx, wy) local ppm = 544 / G(31); return math.floor(292 + wx * ppm + 0.5), math.floor(257 - wy * ppm + 0.5) end
  local function put_source(wx, wy)   -- source at a room position, by distance and azimuth from the listener
    local dx, dy = wx - G(4), wy - G(5)
    P(2, math.sqrt(dx * dx + dy * dy)); P(3, math.deg(math.atan(dx, dy)))
  end
  local UNDO, REDO, A, B, DICE, PLAY = { 739, 30 }, { 789, 30 }, { 835, 30 }, { 861, 30 }, { 674, 30 }, { 154, 533 }

  mouse(-50, -50, 0)
  still("ui-anatomy")

  -- the hero geometry: Mid Room with a concrete wall between the source's path and the listener
  local function hero_setup()
    click(scene_xy(2)); sleep(0.3)
    P(11, 4); P(7, 1.5); P(8, 1.0); P(9, 14); P(10, 0); P(31, 20)
    put_source(-6.5, -0.8)
  end
  hero_setup()
  mouse(-50, -50, 0)
  still("state-clear-los")
  put_source(-4.5, 3.0); still("state-diffracted")
  put_source(1.5, 4.5); still("state-occluded-wall")
  click(scene_xy(7)); P(27, 1); P(28, 1); mouse(-50, -50, 0); sleep(0.6)
  still("scene-helmet-comms")
  P(28, 0)

  -- 1. hero: sweep the source behind the wall (green, amber, rose), then turn the head
  hero_setup()
  P(27, 1); P(28, 1)
  mouse(500, 470, 0); frame("hero", 3)
  local sx, sy = st(-6.5, -0.8)
  glide("hero", 500, 470, sx, sy, 0, 4)
  hold_drag("hero", { { sx, sy }, { st(-4.5, 3.0) }, { st(1.5, 4.5) }, { st(4.0, 3.5) } }, 6)
  frame("hero", 3)
  local lx, ly = st(G(4), G(5))
  glide("hero", cur.x, cur.y, lx + 22, ly, 0, 4)
  hold_drag("hero", { { lx + 22, ly }, { lx + 10, ly - 26 }, { lx - 20, ly - 14 } }, 4)
  frame("hero", 5)
  P(28, 0)

  -- 2. scenes
  click(scene_xy(2)); P(27, 1); P(28, 1)
  mouse(500, 470, 0); frame("scenes-walkthrough", 2)
  local x0, y0 = scene_xy(1)
  glide("scenes-walkthrough", 500, 470, x0, y0, 0, 4)
  for s = 1, 8 do
    local x, y = scene_xy(s)
    if s > 1 then glide("scenes-walkthrough", cur.x, cur.y, x, y, 0, 2) end
    tap("scenes-walkthrough", x, y, 3)
  end
  frame("scenes-walkthrough", 4)
  P(28, 0); P(27, 0)

  -- 3. dice, undo, A/B
  click(scene_xy(2))
  mouse(500, 300, 0); frame("dice-undo", 2)
  glide("dice-undo", 500, 300, DICE[1], DICE[2], 0, 4)
  for _ = 1, 3 do tap("dice-undo", DICE[1], DICE[2], 3) end
  glide("dice-undo", cur.x, cur.y, UNDO[1], UNDO[2], 0, 3)
  tap("dice-undo", UNDO[1], UNDO[2], 3)
  tap("dice-undo", UNDO[1], UNDO[2], 3)
  glide("dice-undo", cur.x, cur.y, B[1], B[2], 0, 3)
  tap("dice-undo", B[1], B[2], 2)
  local hx, hy = scene_xy(4)
  glide("dice-undo", cur.x, cur.y, hx, hy, 0, 4)
  tap("dice-undo", hx, hy, 3)
  glide("dice-undo", cur.x, cur.y, A[1], A[2], 0, 4)
  tap("dice-undo", A[1], A[2], 3)
  tap("dice-undo", B[1], B[2], 3)
  tap("dice-undo", A[1], A[2], 4)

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
