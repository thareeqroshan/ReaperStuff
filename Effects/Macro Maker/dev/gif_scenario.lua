-- @noindex
-- Records the Macro Maker docs GIF frames in headless REAPER (Macro Maker + Resonance Maker + Distance Maker on one
-- track, the real link service running, "last touched" faked through the service's test hook gmem[96..100]).
--   reaper-sandbox --script "Effects/Macro Maker/dev/gif_scenario.lua" \
--     --env MM_GIF_MANIFEST=/tmp/mmgif/manifest.txt --shots-dir /tmp/mmgif/frames --timeout 1200
--   python3 "Effects/Macro Maker/dev/make_gifs.py" /tmp/mmgif/manifest.txt /tmp/mmgif/frames "Effects/Macro Maker/docs/media"
-- Mouse input goes through the @gfx test hook gmem[90..93] in 980x620 logical pixels.
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local MANIFEST = os.getenv("MM_GIF_MANIFEST") or "/tmp/mmgif/manifest.txt"
local ONLY = os.getenv("MM_GIF_ONLY")   -- optional: record only this demo (the setup still runs)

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
local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write('{"checks":[{"name":"gif frames","ok":true,"detail":"' .. shotn .. '"}],"log":[]}')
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
  local dfx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx", false, -1)
  reaper.TrackFX_Show(tr, mfx, 3)
  sleep(1.0)
  reaper.gmem_write(9, reaper.TrackFX_GetParam(tr, mfx, 25))
  local function P(i, v) reaper.TrackFX_SetParam(tr, mfx, i, v) end
  local mf = assert(io.open(MANIFEST, "w"))
  local cur = { x = -50, y = -50, cap = 0 }
  local n = {}
  local demo_on = true
  local function mouse(x, y, cap)
    cur.x, cur.y, cur.cap = x, y, cap or 0
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function frame(demo, hold)
    if ONLY and ONLY ~= demo then sleep(0.05); return end
    n[demo] = (n[demo] or 0) + 1
    local name = string.format("g_%s_%03d", demo, n[demo])
    sleep(0.05)
    shot(name)
    mf:write(string.format("%s %d %d %d %d\n", name, cur.x, cur.y, cur.cap, hold or 1)); mf:flush()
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
  local function knob(demo, x, y, dy, steps)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, 1); frame(demo)
    for i = 1, steps do mouse(x, y - math.floor(dy * i / steps), 1); frame(demo) end
    mouse(x, y - dy, 0); frame(demo, 2)
  end
  local function hdrag(demo, x0, y, x1, steps)
    mouse(x0, y, 0); sleep(0.15); mouse(x0, y, 1); frame(demo)
    for i = 1, steps do mouse(math.floor(x0 + (x1 - x0) * i / steps), y, 1); frame(demo) end
    mouse(x1, y, 0); frame(demo, 2)
  end
  local tseq = 0
  local function touch(fx, p)
    tseq = tseq + 1
    reaper.gmem_write(97, 0); reaper.gmem_write(98, fx); reaper.gmem_write(99, p); reaper.gmem_write(100, tseq); reaper.gmem_write(96, 1)
    sleep(0.35)
  end
  local function cell(m) return 20 + (m % 4) * 151 + 74, 94 + math.floor(m / 4) * 140 + 70 end
  local function name_xy(m) return 20 + (m % 4) * 151 + 40, 94 + math.floor(m / 4) * 140 + 12 end
  local function slot(s) return 20 + s * 76 + 35, 500 end
  local MAP = { 922, 75 }

  -- 0. guide: opens by itself the first time; the amber pill reopens it; step 1 ticks off when the service starts
  local GOT = { 766, 503 }
  mouse(-50, -50, 0); frame("guide", 14)
  glide("guide", 500, 360, GOT[1], GOT[2], 0, 5)
  tap("guide", GOT[1], GOT[2], 6)
  glide("guide", GOT[1], GOT[2], 245, 30, 0, 6)
  frame("guide", 6)
  tap("guide", 245, 30, 4)
  dofile(SVC)
  sleep(0.6)
  frame("guide", 4)
  for _ = 1, 4 do frame("guide", 3) end
  glide("guide", 245, 30, GOT[1], GOT[2], 0, 6)
  tap("guide", GOT[1], GOT[2], 6)

  -- 1. map: two macros, five parameters by touch
  mouse(-50, -50, 0); frame("map", 4)
  glide("map", 500, 300, MAP[1], MAP[2], 0, 5)
  tap("map", MAP[1], MAP[2], 3)
  touch(rfx, 2); frame("map", 4)          -- Resonance Maker › Decay
  touch(rfx, 5); frame("map", 4)          -- Resonance Maker › Exciter Brightness
  touch(dfx, 1); frame("map", 5)          -- Distance Maker › Source Distance
  tap("map", MAP[1], MAP[2], 2)            -- Done
  local x2, y2 = name_xy(1)
  glide("map", MAP[1], MAP[2], x2, y2, 0, 5)
  tap("map", x2, y2, 2)
  glide("map", x2, y2, MAP[1], MAP[2], 0, 5)
  tap("map", MAP[1], MAP[2], 2)
  touch(dfx, 11); frame("map", 4)         -- Distance Maker › Occlusion Amount
  touch(dfx, 19); frame("map", 5)         -- Distance Maker › Space Amount
  tap("map", MAP[1], MAP[2], 2)
  local kx, ky = cell(1)
  glide("map", MAP[1], MAP[2], kx, ky, 0, 5)
  knob("map", kx, ky, 70, 8)
  frame("map", 6)

  -- 2. range: macro 1's targets
  local nx, ny = name_xy(0)
  mouse(nx, ny, 0); sleep(0.15); mouse(nx, ny, 1); sleep(0.12); mouse(nx, ny, 0); sleep(0.3)
  P(0, 50); sleep(0.3)
  mouse(800, 230, 0); frame("range", 3)
  -- row 1 (Decay): pull the max end to the right
  local function end_x(row, which)
    local a = reaper.gmem_read(49)
    local base = 8192 + a * 8192 + 192
    -- rows of macro 1 are entries 0..2 (sorted by macro, FX, param)
    local v = reaper.gmem_read(base + row * 96 + (which == "hi" and 2 or 1))
    return math.floor(661 + v * 290 + 0.5)
  end
  glide("range", 800, 230, end_x(0, "hi"), 121, 0, 4)
  hdrag("range", end_x(0, "hi"), 121, 948, 8)
  glide("range", 948, 121, end_x(1, "lo"), 159, 0, 4)
  hdrag("range", end_x(1, "lo"), 159, 700, 6)
  -- row 3 (Source Distance): invert by pulling the min end past the max
  glide("range", 700, 159, end_x(2, "lo"), 197, 0, 4)
  hdrag("range", end_x(2, "lo"), 197, 930, 10)
  -- turn the macro: every tick moves
  local k1x, k1y = cell(0)
  glide("range", 930, 197, k1x, k1y, 0, 5)
  knob("range", k1x, k1y, 60, 8)
  mouse(k1x, k1y, 0); sleep(0.15); mouse(k1x, k1y, 1)
  for i = 1, 10 do mouse(k1x, k1y - 60 + math.floor(120 * i / 10), 1); frame("range") end
  mouse(k1x, k1y + 60, 0); frame("range", 6)

  -- 3. variations: store, roll, store, recall
  P(23, 350)   -- Glide 350 ms so the recall is visible
  mouse(-50, -50, 0); sleep(0.3)
  frame("variations", 3)
  local sx, sy = slot(0)
  glide("variations", 400, 300, sx, sy, 0, 5)
  tap("variations", sx, sy, 3)
  for s = 1, 3 do
    glide("variations", cur.x, cur.y, 767, 30, 0, 4)
    tap("variations", 767, 30, 2)
    sx, sy = slot(s)
    glide("variations", 767, 30, sx, sy, 0, 4)
    tap("variations", sx, sy, 2)
  end
  for _, s in ipairs({ 0, 2, 1 }) do
    sx, sy = slot(s)
    glide("variations", cur.x, cur.y, sx, sy, 0, 3)
    tap("variations", sx, sy, 6)
  end
  frame("variations", 6)

  -- 4. morph: drag the puck between the four corners
  P(23, 60); sleep(0.2)
  mouse(-50, -50, 0); frame("morph", 3)
  glide("morph", 400, 400, 806, 499, 0, 5)
  mouse(806, 499, 1); frame("morph")
  local pts = { { 680, 440 }, { 930, 440 }, { 930, 560 }, { 680, 560 }, { 806, 499 } }
  local px, py = 806, 499
  for _, p in ipairs(pts) do
    glide("morph", px, py, p[1], p[2], 1, 7)
    px, py = p[1], p[2]
  end
  for i = 0, 16 do
    local a = i / 16 * 2 * math.pi
    mouse(math.floor(806 + 110 * math.cos(a)), math.floor(499 + 55 * math.sin(a)), 1); frame("morph")
  end
  mouse(cur.x, cur.y, 0); frame("morph", 6)

  -- 5. rand + lock
  local lx, ly = 20 + 151 * 0 + 149 - 15, 94 + 13
  reaper.TrackFX_SetParam(tr, mfx, 16, 0); sleep(0.2)
  mouse(-50, -50, 0); frame("randlock", 3)
  glide("randlock", 400, 300, lx, ly, 0, 5)
  tap("randlock", lx, ly, 3)
  glide("randlock", lx, ly, 880, 30, 0, 5)
  tap("randlock", 880, 30, 2)   -- Vary
  glide("randlock", 880, 30, 767, 30, 0, 3)
  for _ = 1, 4 do tap("randlock", 767, 30, 4) end
  glide("randlock", 767, 30, 586, 30, 0, 5)
  tap("randlock", 586, 30, 5)   -- Undo
  frame("randlock", 6)

  -- 6. hero: turn a macro, roll, recall, morph
  P(23, 200)
  mouse(-50, -50, 0); frame("hero", 4)
  local hx, hy = cell(1)
  glide("hero", 400, 300, hx, hy, 0, 4)
  knob("hero", hx, hy, -50, 6)
  glide("hero", hx, hy, 767, 30, 0, 5)
  tap("hero", 767, 30, 4)
  sx, sy = slot(2)
  glide("hero", 767, 30, sx, sy, 0, 5)
  tap("hero", sx, sy, 5)
  glide("hero", sx, sy, 806, 499, 0, 5)
  mouse(806, 499, 1); frame("hero")
  for i = 0, 14 do
    local a = i / 14 * 2 * math.pi
    mouse(math.floor(806 + 100 * math.cos(a)), math.floor(499 + 50 * math.sin(a)), 1); frame("hero")
  end
  mouse(cur.x, cur.y, 0); frame("hero", 6)

  mf:close()
  reaper.gmem_write(90, 0)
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
