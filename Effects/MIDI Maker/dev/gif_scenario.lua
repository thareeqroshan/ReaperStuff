-- @noindex
-- Records the MIDI Maker docs GIF frames in headless REAPER. Notes are played on the window's own keyboard and
-- every control is driven through the @gfx mouse test hook gmem[90..93] (980x620 logical pixels).
--   reaper-sandbox --script "Effects/MIDI Maker/dev/gif_scenario.lua" \
--     --env MD_GIF_MANIFEST=/tmp/mdgif/manifest.txt --shots-dir /tmp/mdgif/frames --timeout 1500
--   python3 "Effects/MIDI Maker/dev/make_gifs.py" /tmp/mdgif/manifest.txt /tmp/mdgif/frames "Effects/MIDI Maker/docs/media"
-- MD_GIF_ONLY=<demo> records just one demo. MD_GIF_TEMPO sets the project tempo (default 60): frames are taken
-- about twice a second, so a slow tempo keeps the arp's playhead readable in the GIF.
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local MANIFEST = os.getenv("MD_GIF_MANIFEST") or "/tmp/mdgif/manifest.txt"
local ONLY = os.getenv("MD_GIF_ONLY")
local TEMPO = tonumber(os.getenv("MD_GIF_TEMPO") or "60")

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
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nMIDI Maker\n"); f:close()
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
  reaper.gmem_attach("tRoshanMIDIMaker")
  reaper.SetCurrentBPM(0, TEMPO, false)
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/MIDI Maker/midi_maker.jsfx", false, -1)
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(1.0)
  local function S(i, v) reaper.TrackFX_SetParam(tr, fx, i, v) end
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
    local name = string.format("g_%s_%03d", demo, n[demo])
    sleep(0.03)
    shot(name)
    mf:write(string.format("%s %d %d %d %d\n", name, cur.x, cur.y, cur.cap, hold or 1)); mf:flush()
  end
  local function glide(demo, x0, y0, x1, y1, steps)
    for i = 0, steps do
      local t = i / steps; t = t * t * (3 - 2 * t)
      mouse(math.floor(x0 + (x1 - x0) * t), math.floor(y0 + (y1 - y0) * t), 0); frame(demo)
    end
  end
  local function tap(demo, x, y, after, cap)
    glide(demo, cur.x < 0 and x or cur.x, cur.y < 0 and y or cur.y, x, y, 3)
    mouse(x, y, cap or 1); sleep(0.06); frame(demo, 1)
    mouse(x, y, 0)
    for _ = 1, (after or 2) do frame(demo, 1) end
  end
  local function vdrag(demo, x, y, dy, steps)
    glide(demo, cur.x < 0 and x or cur.x, cur.y < 0 and y or cur.y, x, y, 3)
    mouse(x, y, 1); frame(demo)
    for i = 1, steps do mouse(x, y - math.floor(dy * i / steps), 1); frame(demo) end
    mouse(x, y - dy, 0); frame(demo, 2)
  end
  local function path(demo, pts, cap)
    glide(demo, cur.x < 0 and pts[1][1] or cur.x, cur.y < 0 and pts[1][2] or cur.y, pts[1][1], pts[1][2], 3)
    for _, p in ipairs(pts) do mouse(p[1], p[2], cap or 1); frame(demo) end
    mouse(pts[#pts][1], pts[#pts][2], 0); frame(demo, 2)
  end
  -- keyboard (kb_lo = 36 = C2)
  local WK = 936 / 35
  local NW = { [0] = 0, [2] = 1, [4] = 2, [5] = 3, [7] = 4, [9] = 5, [11] = 6 }
  local function key_xy(k)
    local oc, pc = math.floor((k - 36) / 12), (k - 36) % 12
    if NW[pc] then return math.floor(22 + (oc * 7 + NW[pc] + 0.5) * WK), 136 end
    return math.floor(22 + (oc * 7 + NW[pc - 1] + 1) * WK), 104
  end
  local function hold(demo, k, frames)
    local x, y = key_xy(k)
    glide(demo, cur.x < 0 and x or cur.x, cur.y < 0 and y or cur.y, x, y, 2)
    mouse(x, y, 1)
    for _ = 1, frames do frame(demo) end
    mouse(x, y, 0); frame(demo)
  end
  local function panic() mouse(927, 30, 0); sleep(0.1); mouse(927, 30, 1); sleep(0.1); mouse(927, 30, 0); sleep(0.2) end
  local function neutral()
    panic()
    -- Recipes > Plain arp resets the pattern (rhythm all notes, soft accents, no pitch steps)
    for _, p in ipairs({ { 660, 30 }, { 700, 60 } }) do
      mouse(p[1], p[2], 0); sleep(0.12); mouse(p[1], p[2], 1); sleep(0.12); mouse(p[1], p[2], 0); sleep(0.2)
    end
    mouse(-50, -50, 0); sleep(2.1)   -- let the "Recipe: ..." hint fade
    local d = { [0] = 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 6, 60, 0, 1, 16, 0, 1, 1, 127, 100, 0, 0, 0, 0 }
    for i = 0, 25 do S(i, d[i]) end
    sleep(0.2)
  end
  local step_x = function(i) return 140 + 51 * i + 24 end

  -- hero: a recipe, a chord into the arp, rolling the melody while it plays
  neutral()
  mouse(-50, -50, 0); frame("hero", 6)
  tap("hero", 660, 30, 2)                       -- Recipes
  tap("hero", 700, 60 + 3 * 24, 3)              -- Rising melody
  tap("hero", 399, 177, 1)                      -- Chord on
  tap("hero", 491, 387, 1)                      -- Latch
  hold("hero", 57, 6)                           -- A3: A minor chord, arpeggiated
  for _ = 1, 4 do frame("hero") end
  tap("hero", 97, 556, 5)                       -- Roll pitch
  tap("hero", 97, 556, 5)
  tap("hero", 551, 252, 5)                      -- Random
  tap("hero", 97, 472, 6)                       -- Roll rhythm
  hold("hero", 53, 6)                           -- F3 replaces the latched chord
  tap("hero", 685, 252, 6)                      -- Chord mode
  tap("hero", 618, 226, 6)                      -- back to Up-Down
  panic(); frame("hero", 4)

  -- key: wrong notes pass, then snap into the key; change the key
  neutral()
  S(0, 0); sleep(0.1)
  mouse(-50, -50, 0); frame("key", 4)
  hold("key", 61, 3); hold("key", 66, 3); hold("key", 70, 3)
  tap("key", 185, 177, 2)                       -- Key on
  hold("key", 61, 3); hold("key", 66, 3); hold("key", 70, 3)
  tap("key", 131, 252, 2)                       -- root A
  tap("key", 115, 302, 3)                       -- scale menu
  tap("key", 140, 248 + 3 + 10 * 24 + 12, 3)     -- Minor Pentatonic
  for k = 57, 72 do local x, y = key_xy(k); mouse(x, y, 1); sleep(0.05); frame("key"); end
  mouse(cur.x, cur.y, 0); frame("key", 2)
  tap("key", 184, 354, 2)                       -- Drop
  for k = 57, 72 do local x, y = key_xy(k); mouse(x, y, 1); sleep(0.05); frame("key"); end
  mouse(cur.x, cur.y, 0); frame("key", 4)
  tap("key", 46, 354, 2)                        -- Near

  -- chord: a progression from single keys, then 7ths, open voicing, strum
  neutral()
  mouse(-50, -50, 0); frame("chord", 4)
  tap("chord", 399, 177, 2)                     -- Chord on
  for _, k in ipairs({ 60, 65, 67, 69 }) do hold("chord", k, 3) end
  tap("chord", 305, 226, 2)                     -- 7th
  for _, k in ipairs({ 62, 67, 60, 69 }) do hold("chord", k, 3) end
  tap("chord", 328, 302, 2)                     -- Open
  tap("chord", 306, 354, 2)                     -- 1st inversion
  hold("chord", 65, 3); hold("chord", 60, 3)
  vdrag("chord", 374, 387, 70, 6)               -- Strum
  hold("chord", 64, 4); hold("chord", 69, 4)
  panic(); frame("chord", 3)

  -- arp: modes, rate, octaves, swing
  neutral()
  S(4, 1); S(17, 1); sleep(0.1)
  mouse(-50, -50, 0); frame("arp", 3)
  tap("arp", 697, 177, 1)                       -- Arp on
  hold("arp", 60, 4)
  for _ = 1, 4 do frame("arp") end
  tap("arp", 618, 226, 5)                       -- Up-Down
  tap("arp", 618, 252, 5)                       -- Converge
  tap("arp", 685, 252, 5)                       -- Chord
  tap("arp", 484, 226, 3)                       -- Up
  vdrag("arp", 685, 320, 40, 5)                 -- Octaves
  for _ = 1, 4 do frame("arp") end
  vdrag("arp", 484, 320, -24, 4)                -- Rate down
  for _ = 1, 4 do frame("arp") end
  vdrag("arp", 618, 320, 40, 5)                 -- Swing
  for _ = 1, 4 do frame("arp") end
  panic(); frame("arp", 3)

  -- pattern: paint rests and ties, accents, a melody in scale steps, Roll, length
  neutral()
  S(4, 1); S(10, 1); S(17, 1); sleep(0.1)
  mouse(-50, -50, 0); frame("pattern", 3)
  hold("pattern", 57, 3)
  path("pattern", { { step_x(2), 472 }, { step_x(3), 472 } })        -- rests
  path("pattern", { { step_x(6), 472 } })
  tap("pattern", step_x(10), 472, 2, 9)          -- Shift-click: tie
  path("pattern", { { step_x(1), 500 }, { step_x(5), 506 }, { step_x(7), 512 }, { step_x(9), 500 }, { step_x(11), 512 }, { step_x(13), 506 }, { step_x(15), 512 } })
  path("pattern", { { step_x(4), 545 } })
  path("pattern", { { step_x(8), 549 } })
  path("pattern", { { step_x(12), 541 } })
  path("pattern", { { step_x(14), 565 } })
  for _ = 1, 4 do frame("pattern") end
  tap("pattern", 97, 510, 4)                    -- Roll velocity
  tap("pattern", 97, 556, 4)                    -- Roll pitch
  vdrag("pattern", 918, 432, 30, 4)              -- Steps
  for _ = 1, 5 do frame("pattern") end
  panic(); frame("pattern", 3)

  -- feel: velocity range, chance and wander on a running arp
  neutral()
  S(4, 1); S(10, 1); S(17, 1); S(15, 2); sleep(0.1)
  mouse(-50, -50, 0); frame("feel", 3)
  hold("feel", 60, 3)
  path("feel", { { 753, 226 }, { 790, 226 }, { 830, 226 }, { 850, 226 } })   -- velocity low end
  path("feel", { { 954, 226 }, { 930, 226 }, { 910, 226 } })                -- high end
  for _ = 1, 3 do frame("feel") end
  vdrag("feel", 775, 290, 30, 4)                -- Chance down
  for _ = 1, 4 do frame("feel") end
  vdrag("feel", 827, 290, -30, 4)               -- Wander up
  for _ = 1, 5 do frame("feel") end
  vdrag("feel", 879, 290, -20, 3)               -- Timing
  for _ = 1, 3 do frame("feel") end
  panic(); frame("feel", 3)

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
