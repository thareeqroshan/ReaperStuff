-- @noindex
-- Records the Resonance Maker docs GIF frames in headless REAPER.
--   reaper-sandbox --script "Effects/Modal Forge/dev/gif_scenario.lua" \
--     --env RM_GIF_MANIFEST=/tmp/rmgif/manifest.txt --shots-dir /tmp/rmgif/frames --timeout 900
--   python3 "Effects/Modal Forge/dev/make_gifs.py" /tmp/rmgif/manifest.txt /tmp/rmgif/frames "Effects/Modal Forge/docs/media"
-- Mouse input goes through the @gfx test hook gmem[90..93] in 980x620 logical pixels.
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local MANIFEST = os.getenv("RM_GIF_MANIFEST") or "/tmp/rmgif/manifest.txt"
local checks, logs = {}, {}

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
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nResonance Maker\n"); f:close()
  os.rename(req .. ".tmp", req)
  local ack = OUT .. "/shotack_" .. shotn .. ".txt"
  wait(function() return reaper.file_exists(ack) end, 10)
end
local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write('{"checks":[{"name":"gif frames","ok":true,"detail":"' .. shotn .. '"}],"log":[]}')
  f:close(); os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanModalForge")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx", false, -1)
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(1.0)
  local function P(i, v) reaper.TrackFX_SetParam(tr, fx, i, v) end
  local mf = assert(io.open(MANIFEST, "w"))
  local cur = { x = -50, y = -50, cap = 0 }
  local n = {}
  local function mouse(x, y, cap)
    cur.x, cur.y, cur.cap = x, y, cap or 0
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function frame(demo, hold)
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
  local function tap(demo, x, y, after)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, 1); sleep(0.1); frame(demo, 1)
    mouse(x, y, 0)
    for _ = 1, (after or 4) do frame(demo, 1) end
  end
  local function knob(demo, x, y, dy, steps)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, 1); frame(demo)
    for i = 1, steps do mouse(x, y - math.floor(dy * i / steps), 1); frame(demo) end
    mouse(x, y - dy, 0); frame(demo, 2)
  end
  local function strike(v, pos) reaper.gmem_write(21, pos or 0.3); reaper.gmem_write(20, v) end
  local function reset_ui() reaper.gmem_write(90, 0); cur.x, cur.y, cur.cap = -50, -50, 0; sleep(0.4) end

  -- 1. hero: tap hard, morph a little, tap soft, rub
  P(11, 0.15); P(12, 0.2); P(17, 2)
  mouse(-50, -50, 0); frame("hero", 4)
  glide("hero", 480, 450, 160, 130, 0, 5)
  tap("hero", 160, 130, 7)
  glide("hero", 160, 130, 502, 210, 0, 5)
  mouse(502, 210, 1); frame("hero")
  glide("hero", 502, 210, 590, 140, 1, 6)
  mouse(590, 140, 0); frame("hero")
  glide("hero", 590, 140, 250, 300, 0, 5)
  tap("hero", 250, 300, 6)
  glide("hero", 250, 300, 120, 200, 0, 3)
  mouse(120, 200, 1); frame("hero")
  for i = 1, 16 do
    local a = i / 16 * math.pi * 2
    mouse(math.floor(190 + 90 * math.cos(a + math.pi)), math.floor(215 + 70 * math.sin(a + math.pi)), 1); frame("hero")
  end
  mouse(120, 215, 0); for _ = 1, 4 do frame("hero") end
  reset_ui()

  -- 2. strike dynamics: hard (top) -> medium -> soft (bottom); soft hits are quieter and darker
  P(11, 1); P(12, 0); P(17, 0)
  mouse(-50, -50, 0); frame("strike", 3)
  glide("strike", 480, 450, 190, 110, 0, 4)
  tap("strike", 190, 110, 8)
  glide("strike", 190, 110, 190, 220, 0, 3)
  tap("strike", 190, 220, 8)
  glide("strike", 190, 220, 190, 330, 0, 3)
  tap("strike", 190, 330, 8)
  reset_ui()

  -- 3. bow: a slow stroke low on the pad (light), then faster strokes high up (heavy pressure)
  P(11, 0); P(12, 1); P(16, 4)
  mouse(-50, -50, 0); frame("bow", 3)
  glide("bow", 480, 450, 60, 300, 0, 4)
  mouse(60, 300, 1); frame("bow")
  glide("bow", 60, 300, 320, 300, 1, 14)
  glide("bow", 320, 300, 60, 130, 1, 5)
  glide("bow", 60, 130, 320, 130, 1, 6)
  glide("bow", 320, 130, 60, 130, 1, 6)
  mouse(60, 130, 0); for _ = 1, 6 do frame("bow") end
  -- Bow mode in the Exciter header: MIDI notes and input audio bow instead of strike
  glide("bow", 60, 130, 930, 383, 0, 5)
  tap("bow", 930, 383, 3)
  tap("bow", 870, 383, 2)
  reset_ui()

  -- 4. shimmer + tension on a metal hit
  P(11, 1); P(12, 0); P(17, 2); P(20, 0); P(21, 0)
  mouse(-50, -50, 0); frame("shimmer-tension", 3)
  strike(1, 0.4); for _ = 1, 5 do frame("shimmer-tension") end
  glide("shimmer-tension", 480, 450, 690, 308, 0, 4)
  knob("shimmer-tension", 690, 308, 60, 6)
  strike(1, 0.4); for _ = 1, 6 do frame("shimmer-tension") end
  glide("shimmer-tension", 690, 248, 769, 308, 0, 3)
  knob("shimmer-tension", 769, 308, 70, 6)
  strike(1, 0.4); for _ = 1, 8 do frame("shimmer-tension") end
  reset_ui()

  -- 5. morph + inspire
  P(11, 0.5); P(12, 0.5); P(17, 3); P(20, 35); P(21, 0)
  mouse(-50, -50, 0); frame("morph-inspire", 3)
  glide("morph-inspire", 480, 450, 502, 210, 0, 4)
  mouse(502, 210, 1); frame("morph-inspire")
  local pts = { {420, 140}, {600, 150}, {600, 290}, {420, 280}, {500, 210} }
  local px, py = 502, 210
  for k, p in ipairs(pts) do
    glide("morph-inspire", px, py, p[1], p[2], 1, 4); px, py = p[1], p[2]
    strike(0.8, 0.35)
  end
  mouse(px, py, 0); frame("morph-inspire")
  glide("morph-inspire", px, py, 850, 30, 0, 5)
  tap("morph-inspire", 850, 30, 2); strike(0.9, 0.35); for _ = 1, 5 do frame("morph-inspire") end
  tap("morph-inspire", 850, 30, 2); strike(0.9, 0.35); for _ = 1, 5 do frame("morph-inspire") end
  reset_ui()

  -- 6. MIDI key track: a melody plays from a MIDI item; switch Key Track on
  P(13, 9); P(11, 0); P(12, 0); P(17, 0); P(22, 0)
  local it = reaper.CreateNewMIDIItemInProj(tr, 0, 8, false)
  local tk = reaper.GetActiveTake(it)
  local notes = { 60, 64, 67, 72, 67, 64, 60, 55, 60, 64, 67, 72, 76, 72, 67, 64 }
  for i, nn in ipairs(notes) do
    local t0 = (i - 1) * 0.42
    reaper.MIDI_InsertNote(tk, false, false, reaper.MIDI_GetPPQPosFromProjTime(tk, t0), reaper.MIDI_GetPPQPosFromProjTime(tk, t0 + 0.3), 0, nn, 100, true)
  end
  reaper.MIDI_Sort(tk)
  reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton()
  mouse(-50, -50, 0)
  for _ = 1, 8 do frame("midi") end
  glide("midi", 480, 450, 495, 30, 0, 4)
  tap("midi", 495, 30, 16)
  reaper.OnStopButton()
  reset_ui()

  -- 7. shape and size: the same strike through Bar, Plate, Shell, Drum, Tube, then small -> huge
  P(11, 0); P(12, 0); P(13, 1); P(17, 0); P(20, 35); P(21, 0); P(22, 0); P(23, 0); P(24, 0)
  mouse(-50, -50, 0); frame("shape-size", 3)
  local cells = { 721, 765, 808, 851, 895 }
  local lx, ly = 480, 450
  for _, cx in ipairs(cells) do
    glide("shape-size", lx, ly, cx, 119, 0, 3); lx, ly = cx, 119
    tap("shape-size", cx, 119, 1); strike(0.9, 0.35); for _ = 1, 5 do frame("shape-size") end
  end
  glide("shape-size", lx, ly, 808, 167, 0, 3)
  mouse(808, 167, 1); frame("shape-size")
  glide("shape-size", 808, 167, 680, 167, 1, 4); strike(0.9, 0.35); for _ = 1, 4 do frame("shape-size") end
  glide("shape-size", 680, 167, 940, 167, 1, 6); strike(0.9, 0.35); for _ = 1, 7 do frame("shape-size") end
  mouse(940, 167, 0); frame("shape-size", 2)
  reset_ui()

  -- 8. string: the String cell, a few plucks along the string, then a bowed stroke
  P(11, 0); P(12, 0); P(13, 1); P(17, 0); P(23, 0); P(24, 0); P(25, 0); P(0, -12)
  mouse(-50, -50, 0); frame("string", 3)
  glide("string", 480, 450, 938, 119, 0, 4)
  tap("string", 938, 119, 2)
  glide("string", 938, 119, 120, 150, 0, 4)
  tap("string", 120, 150, 5)
  glide("string", 120, 150, 260, 150, 0, 3)
  tap("string", 260, 150, 5)
  glide("string", 260, 150, 70, 220, 0, 3)
  mouse(70, 220, 1); frame("string")
  glide("string", 70, 220, 320, 200, 1, 14)
  mouse(320, 200, 0); for _ = 1, 6 do frame("string") end
  reset_ui()

  -- 9. rattle: a drum, then turn Rattle up between hits; the hits start to buzz like snare wires
  P(0, 0); P(25, 0); P(23, 4); P(24, 20); P(27, 0); P(11, 0); P(12, 0)
  mouse(-50, -50, 0); frame("rattle", 3)
  strike(1, 0.3); for _ = 1, 5 do frame("rattle") end
  glide("rattle", 480, 450, 769, 530, 0, 4)
  knob("rattle", 769, 530, 50, 6)
  strike(1, 0.3); for _ = 1, 6 do frame("rattle") end
  knob("rattle", 769, 530 - 50, 40, 5)
  strike(1, 0.3); for _ = 1, 6 do frame("rattle") end
  strike(0.5, 0.3); for _ = 1, 6 do frame("rattle") end
  reset_ui()

  mf:close()
  finish()
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then
    local f = io.open(OUT .. "/result.json", "w")
    f:write('{"checks":[{"name":"gif scenario","ok":false,"detail":' .. string.format("%q", tostring(err)):gsub("\\\n", "\\n") .. '}],"log":[]}'); f:close()
    return
  end
  if coroutine.status(co) == "dead" then return end
  reaper.defer(step)
end
reaper.defer(step)
