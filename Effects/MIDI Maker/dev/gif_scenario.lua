-- @noindex
-- Records the MIDI Maker docs GIF frames in headless REAPER. Notes are played on the window's own keyboard and
-- every control is driven through the @gfx mouse test hook gmem[90..93] (980x620 logical pixels).
--   reaper-sandbox --script "Effects/MIDI Maker/dev/gif_scenario.lua" \
--     --env MD_GIF_MANIFEST=/tmp/mdgif/manifest.txt --shots-dir /tmp/mdgif/frames --timeout 1500
--   python3 "Effects/MIDI Maker/dev/make_gifs.py" /tmp/mdgif/manifest.txt /tmp/mdgif/frames "Effects/MIDI Maker/docs/media"
-- MD_GIF_ONLY=<demo> records just one demo. MD_GIF_TEMPO sets the project tempo (default 70): frames are taken
-- about twice a second, so a slow tempo keeps the note trail readable in the GIF.
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local MANIFEST = os.getenv("MD_GIF_MANIFEST") or "/tmp/mdgif/manifest.txt"
local ONLY = os.getenv("MD_GIF_ONLY")
local TEMPO = tonumber(os.getenv("MD_GIF_TEMPO") or "70")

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
    x, y = math.floor(x), math.floor(y)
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
  -- keyboard (kb_lo = 36 = C2): 35 white keys over 940 px from x = 20
  local WK = 940 / 35
  local NW = { [0] = 0, [2] = 1, [4] = 2, [5] = 3, [7] = 4, [9] = 5, [11] = 6 }
  local function key_xy(k)
    local oc, pc = math.floor((k - 36) / 12), (k - 36) % 12
    if NW[pc] then return math.floor(20 + (oc * 7 + NW[pc] + 0.5) * WK), 262 end
    return math.floor(20 + (oc * 7 + NW[pc - 1] + 1) * WK), 236
  end
  local function hold(demo, k, frames)
    local x, y = key_xy(k)
    glide(demo, cur.x < 0 and x or cur.x, cur.y < 0 and y or cur.y, x, y, 2)
    mouse(x, y, 1)
    for _ = 1, frames do frame(demo) end
    mouse(x, y, 0); frame(demo)
  end
  local function wait_frames(demo, k) for _ = 1, k do frame(demo) end end
  local function quick(x, y) mouse(x, y, 0); sleep(0.1); mouse(x, y, 1); sleep(0.1); mouse(x, y, 0); sleep(0.2) end
  -- the tab row: Play | More, then (under More) the 7 pages from x 244 to 968
  local function tabx(i) return math.floor(244 + (i + 0.5) * 724 / 7) end
  local function moodx(i) return math.floor(24 + i * 938 / 10) + 43 end
  local function panic() quick(928, 30) end
  -- every demo starts from the "Melody" mood (the defaults), latched, on the page it shows (7 = Play)
  local function neutral(page)
    panic()
    quick(66, 301); quick(moodx(0), 383)  -- Play > Melody
    S(11, 1); S(32, 1)                    -- Latch on, seed 1
    if page ~= 7 then quick(177, 301); quick(tabx(page), 301) end
    mouse(-50, -50, 0); sleep(2.1)        -- let the "Mood: ..." hint fade
  end

  -- hero: the Play page. Hold one note, try moods, open and close the chord, a new idea, repeat, hold a knob and roll the rest
  neutral(7)
  mouse(-50, -50, 0); frame("hero", 6)
  hold("hero", 60, 2)
  wait_frames("hero", 6)
  tap("hero", moodx(3), 383, 8)                 -- Chordal
  vdrag("hero", 334, 480, -110, 6)              -- Notes down to one note
  wait_frames("hero", 3)
  vdrag("hero", 334, 480, 175, 8)               -- and back up to the whole chord
  wait_frames("hero", 4)
  tap("hero", moodx(1), 383, 7)                 -- Sparse
  tap("hero", moodx(6), 383, 8)                 -- Glitchy
  tap("hero", 902, 470, 6)                      -- New idea
  tap("hero", 162, 523, 8)                      -- Repeat every 2 bars
  tap("hero", 448, 542, 3)                      -- hold Density
  tap("hero", 902, 539, 6)                      -- Roll knobs
  tap("hero", 902, 539, 6)                      -- and again
  vdrag("hero", 676, 480, 30, 4)                -- Swing
  tap("hero", moodx(4), 383, 10)                -- Dreamy
  panic(); frame("hero", 4)

  -- notes: shapes and directions, home and stray, range
  neutral(0)
  S(9, 0); S(8, 0); sleep(0.1)
  mouse(-50, -50, 0); frame("notes", 3)
  hold("notes", 60, 2)
  wait_frames("notes", 6)
  for _, i in ipairs({ 1, 2, 4, 6 }) do tap("notes", 312 + (i % 4) * 92 + 44, 387 + math.floor(i / 4) * 74, 6) end
  tap("notes", 312 + 0 * 92 + 44, 387, 2)      -- Line
  tap("notes", 312 + 1 * 91 + 45, 537, 5)       -- Down
  tap("notes", 312 + 3 * 91 + 45, 537, 5)       -- Flip
  tap("notes", 24 + 2 * 48 + 24, 461, 5)        -- 3 octaves
  vdrag("notes", 736, 394, 30, 4)               -- Home
  wait_frames("notes", 4)
  vdrag("notes", 826, 394, 30, 4)               -- Stray
  wait_frames("notes", 5)
  tap("notes", 225, 367, 2)                     -- Your chord (shows the other source)
  wait_frames("notes", 2)
  tap("notes", 91, 367, 2)
  panic(); frame("notes", 3)

  -- harmony: interval harmony, stacks, chords, flux, chord changes
  neutral(1)
  mouse(-50, -50, 0); frame("harmony", 3)
  hold("harmony", 60, 2)
  wait_frames("harmony", 3)
  tap("harmony", 84, 347, 2)                    -- Harmony on
  tap("harmony", 24 + 1 * 45 + 22, 459, 5)      -- 2 voices
  tap("harmony", 24 + 2 * 45 + 22, 405, 5)      -- 5ths
  tap("harmony", 24 + 0 * 45 + 22, 405, 2)      -- 3rds
  tap("harmony", 24 + 3 * 45 + 22, 459, 4)      -- 4 voices
  vdrag("harmony", 418, 398, -50, 6)            -- Notes: down to one note
  wait_frames("harmony", 3)
  vdrag("harmony", 418, 398, 25, 5)             -- halfway: 2 or 3 notes
  wait_frames("harmony", 3)
  vdrag("harmony", 418, 398, 25, 5)             -- the whole chord
  vdrag("harmony", 548, 398, 25, 4)             -- Spread
  vdrag("harmony", 418, 506, 25, 4)             -- Flux
  tap("harmony", 740, 353, 2)                   -- Chord changes
  tap("harmony", 662 + 1 * 70.5 + 35, 409, 12)  -- every bar
  panic(); frame("harmony", 3)

  -- rhythm: note value weights, density, shuffle, repeat
  neutral(2)
  mouse(-50, -50, 0); frame("rhythm", 3)
  hold("rhythm", 60, 2)
  wait_frames("rhythm", 4)
  vdrag("rhythm", 110, 520, 80, 6)              -- more 1/8
  wait_frames("rhythm", 4)
  vdrag("rhythm", 230, 545, 60, 5)              -- some 1/32
  vdrag("rhythm", 290, 548, 50, 5)              -- triplets
  wait_frames("rhythm", 5)
  vdrag("rhythm", 384, 454, -30, 4)             -- density down
  vdrag("rhythm", 474, 454, 30, 4)              -- shuffle up
  tap("rhythm", 774, 367, 10)                   -- repeat 1 bar
  tap("rhythm", 843, 447, 10)                   -- New idea
  panic(); frame("rhythm", 3)

  -- steps: hand the rhythm to the grid, fill, roll, paint
  neutral(3)
  mouse(-50, -50, 0); frame("steps", 3)
  hold("steps", 60, 2)
  tap("steps", 72, 344, 4)                      -- Steps on
  path("steps", { { 700, 344 }, { 650, 344 }, { 600, 344 }, { 580, 344 } })
  wait_frames("steps", 3)
  path("steps", { { 620, 344 }, { 680, 344 }, { 720, 344 } })
  wait_frames("steps", 3)
  tap("steps", 918, 344, 6)                     -- Roll
  path("steps", { { 130 + 2 * 51 + 24, 470 }, { 130 + 6 * 51 + 24, 460 }, { 130 + 10 * 51 + 24, 470 } })
  path("steps", { { 130 + 5 * 51 + 24, 486 } })
  path("steps", { { 130 + 9 * 51 + 24, 516 } })
  tap("steps", 130 + 3 * 51 + 24, 542, 2)       -- ratchet
  tap("steps", 130 + 3 * 51 + 24, 542, 6)
  panic(); frame("steps", 3)

  -- dynamics: velocity random, LFO depth and shapes, length
  neutral(4)
  mouse(-50, -50, 0); frame("dynamics", 3)
  hold("dynamics", 60, 2)
  vdrag("dynamics", 220, 390, 40, 5)            -- velocity LFO depth
  tap("dynamics", 24 + 2 * 73.5 + 36, 474, 5)   -- ramp up
  tap("dynamics", 24 + 5 * 73.5 + 36, 474, 5)   -- random
  tap("dynamics", 24 + 1 * 63 + 31, 444, 5)     -- 1/4
  vdrag("dynamics", 699, 390, 35, 5)            -- length LFO depth
  tap("dynamics", 503 + 1 * 73.5 + 36, 474, 6)  -- triangle
  panic(); frame("dynamics", 3)

  -- glitch: amount and styles
  neutral(5)
  mouse(-50, -50, 0); frame("glitch", 3)
  hold("glitch", 60, 2)
  vdrag("glitch", 120, 416, 35, 5)
  wait_frames("glitch", 4)
  for _, i in ipairs({ 0, 1, 2, 3, 4 }) do tap("glitch", 262 + (i % 3) * 146 + 71, 387 + math.floor(i / 3) * 74, 5) end
  tap("glitch", 628, 537, 6)                    -- loose
  panic(); frame("glitch", 3)

  -- cc: a slot sends the velocity LFO to cutoff, another the velocity to the mod wheel
  neutral(6)
  S(41, 60); sleep(0.1)
  mouse(-50, -50, 0); frame("cc", 3)
  hold("cc", 60, 2)
  tap("cc", 24 + 112, 395, 2)                   -- slot 1 Send menu
  tap("cc", 24 + 112, 153 + 5 * 24, 5)          -- Velocity LFO (the menu opens upward)
  path("cc", { { 24 + 12 + 8, 502 }, { 70, 502 }, { 90, 502 } })     -- From up
  wait_frames("cc", 4)
  tap("cc", 256 + 112, 395, 2)                  -- slot 2 Send menu
  tap("cc", 256 + 112, 153 + 1 * 24, 6)         -- Velocity
  panic(); frame("cc", 3)

  -- key: fixed and follow, a scale, a custom note
  neutral(0)
  S(8, 0); S(9, 0); S(11, 0); sleep(0.1)
  mouse(-50, -50, 0); frame("key", 3)
  hold("key", 60, 5); hold("key", 62, 5)
  tap("key", 843, 74, 2)                       -- Follow
  hold("key", 62, 5); hold("key", 67, 5)
  tap("key", 918, 74, 2)                       -- Fixed
  tap("key", 892, 102, 2)         -- root A
  tap("key", 800, 132, 2)                       -- scale menu
  tap("key", 800, 186, 2)              -- Minor
  hold("key", 57, 6)
  tap("key", 816, 161, 3)         -- add a note: custom scale
  hold("key", 57, 6)
  panic(); frame("key", 3)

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
