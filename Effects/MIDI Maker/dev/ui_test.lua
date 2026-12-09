-- @noindex
-- MIDI Maker UI + MIDI regression. Plays notes through the window's keyboard (mouse test hook gmem[90..93],
-- logical 980x620 px) and from a MIDI item with the transport running, and checks every note MIDI Maker sends
-- (the plugin logs its output to gmem[200..] while gmem[38] = 1). Takes screenshots on the way.
--   reaper-sandbox --script "Effects/MIDI Maker/dev/ui_test.lua" --shots-dir /tmp/mdui --sheet sheet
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
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nMIDI Maker\n"); f:close()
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

-- slider numbers (param index = slider - 1)
local P = { key = 0, root = 1, scale = 2, fold = 3, chord = 4, shape = 5, voicing = 6, inv = 7, bass = 8, strum = 9,
  arp = 10, mode = 11, rate = 12, gate = 13, swing = 14, oct = 15, steps = 16, latch = 17,
  feel = 18, vlo = 19, vhi = 20, chance = 21, wander = 22, timing = 23, vjit = 24, och = 25 }

local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanMIDIMaker")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/MIDI Maker/midi_maker.jsfx", false, -1)
  check("MIDI Maker loads", fx == 0, "fx " .. fx)
  reaper.TrackFX_Show(tr, fx, 3)
  reaper.gmem_write(39, 1); reaper.gmem_write(45, 0)
  sleep(1.0)
  local function G(i) return (reaper.TrackFX_GetParam(tr, fx, i)) end
  local function S(i, v) reaper.TrackFX_SetParam(tr, fx, i, v) end
  local function gm(i) return reaper.gmem_read(i) end
  local function mouse(x, y, cap)
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function click(x, y, cap)
    mouse(x, y, 0); sleep(0.12); mouse(x, y, cap or 1); sleep(0.12); mouse(x, y, 0); sleep(0.2)
  end
  local function drag(x0, y0, x1, y1, cap, steps)
    mouse(x0, y0, 0); sleep(0.12); mouse(x0, y0, cap or 1); sleep(0.1)
    for i = 1, steps or 8 do
      mouse(math.floor(x0 + (x1 - x0) * i / (steps or 8)), math.floor(y0 + (y1 - y0) * i / (steps or 8)), cap or 1); sleep(0.04)
    end
    mouse(x1, y1, 0); sleep(0.4)
  end
  -- MIDI log
  local function log_reset() reaper.gmem_write(200, 0); reaper.gmem_write(38, 1) end
  local function events()
    local t = {}
    for i = 0, gm(200) - 1 do
      local b = 201 + i * 4
      local k = gm(b)
      t[#t + 1] = { on = (k % 2) == 1, ch = math.floor(k / 2), p = gm(b + 1), v = gm(b + 2), t = gm(b + 3) }
    end
    return t
  end
  local function ons(ev) local r = {} for _, e in ipairs(ev) do if e.on then r[#r + 1] = e end end return r end
  local function pitches(ev) local r = {} for _, e in ipairs(ons(ev)) do r[#r + 1] = math.floor(e.p) end return r end
  local function str(t) local r = {} for i, v in ipairs(t) do r[i] = tostring(v) end return table.concat(r, " ") end
  local function sorted(t) local r = { table.unpack(t) } table.sort(r) return r end
  local function same(a, b) if #a ~= #b then return false end for i = 1, #a do if a[i] ~= b[i] then return false end end return true end
  local function balanced(ev)
    local n = 0 for _, e in ipairs(ev) do n = n + (e.on and 1 or -1) end return n == 0
  end

  -- keyboard geometry (kb_lo = 36 = C2): white key i of 35, black key just right of white key i
  local WK = 936 / 35
  local function white_x(i) return math.floor(22 + (i + 0.5) * WK) end
  local NOTE_WHITE = { [0] = 0, [2] = 1, [4] = 2, [5] = 3, [7] = 4, [9] = 5, [11] = 6 }
  local function key_xy(n)
    local oc, pc = math.floor((n - 36) / 12), (n - 36) % 12
    if NOTE_WHITE[pc] then return white_x(oc * 7 + NOTE_WHITE[pc]), 138 end
    return math.floor(22 + (oc * 7 + NOTE_WHITE[pc - 1] + 1) * WK), 104
  end
  local function play(n, hold)
    local x, y = key_xy(n)
    mouse(x, y, 0); sleep(0.08); mouse(x, y, 1); sleep(hold or 0.25); mouse(x, y, 0); sleep(0.3)
  end

  mouse(-50, -50, 0); sleep(0.3)
  reaper.gmem_write(45, 0)   -- frame budget from here (the first frames pick fonts)
  check("Keyboard view starts at C2", gm(49) == 36, "kb_lo=" .. gm(49))
  shot("00_default")

  -- 1. Key: C major, a wrong note moves to a scale note
  log_reset(); play(61)
  local p = pitches(events())
  check("Key Near: C#4 plays C4 (ties go down)", same(p, { 60 }), str(p))
  check("Every note on has its note off", balanced(events()), "")
  click(92, 354)   -- Up
  check("Click Up sets Out-of-key Notes to Up", G(P.fold) == 1, "fold=" .. G(P.fold))
  log_reset(); play(61)
  p = pitches(events())
  check("Key Up: C#4 plays D4", same(p, { 62 }), str(p))
  S(P.fold, 3); log_reset(); play(61)
  check("Key Drop: C#4 plays nothing", #events() == 0, str(pitches(events())))
  S(P.fold, 0)
  click(185, 177)   -- Key off
  check("Key On toggle turns it off", G(P.key) == 0, "key=" .. G(P.key))
  log_reset(); play(61)
  check("Key off: C#4 passes through", same(pitches(events()), { 61 }), str(pitches(events())))
  S(P.key, 1)
  shot("01_key")

  -- 2. Chord: scale stacks
  click(399, 177)   -- Chord on
  check("Chord On toggle", G(P.chord) == 1, "chord=" .. G(P.chord))
  log_reset(); play(62)
  p = sorted(pitches(events()))
  check("Triad on D4 in C major is D minor (D F A)", same(p, { 62, 65, 69 }), str(p))
  log_reset(); play(71)
  p = sorted(pitches(events()))
  check("Triad on B4 is B diminished (B D F)", same(p, { 71, 74, 77 }), str(p))
  click(305, 226)   -- 7th
  log_reset(); play(62)
  p = sorted(pitches(events()))
  check("7th on D4 is Dm7 (D F A C)", same(p, { 62, 65, 69, 72 }), str(p))
  S(P.root, 9); S(P.scale, 1)   -- A minor
  sleep(0.2)
  log_reset(); play(64)
  p = sorted(pitches(events()))
  check("7th on E4 in A minor is Em7 (E G B D)", same(p, { 64, 67, 71, 74 }), str(p))
  S(P.root, 0); S(P.scale, 0); S(P.shape, 0)
  click(306, 354)   -- 1st inversion
  log_reset(); play(60)
  p = sorted(pitches(events()))
  check("1st inversion of C: E G C", same(p, { 64, 67, 72 }), str(p))
  S(P.inv, 0); S(P.bass, 1)
  log_reset(); play(60)
  p = sorted(pitches(events()))
  check("+ Bass adds the root an octave down", same(p, { 48, 60, 64, 67 }), str(p))
  S(P.bass, 0); S(P.strum, 60)
  log_reset(); play(60, 0.4)
  local ev = ons(events())
  check("Strum 60 ms spaces the chord notes", #ev == 3 and math.abs((ev[3].t - ev[1].t) - 0.12) < 0.03,
    #ev == 3 and string.format("spread %.3f s", ev[3].t - ev[1].t) or tostring(#ev))
  check("Strummed notes all end", balanced(events()), "")
  S(P.strum, 0)
  S(P.root, 2); S(P.scale, 0)
  mouse(-50, -50, 0); sleep(0.2)
  local x, y = key_xy(62)
  mouse(x, y, 0); sleep(0.08); mouse(x, y, 1); sleep(0.15)
  shot("02_chord_held")
  mouse(x, y, 0); sleep(0.3)
  S(P.root, 0)

  -- 3. Arp (transport stopped: free-running at the project tempo)
  S(P.chord, 1); S(P.shape, 0)
  click(697, 177)   -- Arp on
  check("Arp On toggle", G(P.arp) == 1, "arp=" .. G(P.arp))
  S(P.rate, 6); S(P.gate, 50)
  local tempo = reaper.Master_GetTempo()
  local step = 60 / tempo / 4
  log_reset(); play(64, 1.05)
  ev = ons(events()); p = pitches(events())
  check("Arp Up on E4 triad plays E G B E G B ...", #p >= 6 and same({ p[1], p[2], p[3], p[4], p[5], p[6] }, { 64, 67, 71, 64, 67, 71 }), str(p))
  local okt, worst = #ev >= 4, 0
  for i = 2, #ev do worst = math.max(worst, math.abs((ev[i].t - ev[i - 1].t) - step)) end
  check(string.format("Steps are 1/16 apart at %.0f BPM (%.3f s), first note right away", tempo, step), okt and worst < 0.002, string.format("worst error %.4f s, %d notes", worst, #ev))
  check("Arp leaves no note hanging", balanced(events()) and gm(48) == 0, "out=" .. gm(48))
  S(P.mode, 1); log_reset(); play(64, 0.45)
  p = pitches(events())
  check("Arp Down starts at the top", #p >= 3 and same({ p[1], p[2], p[3] }, { 71, 67, 64 }), str(p))
  S(P.mode, 2); S(P.oct, 2); log_reset(); play(64, 1.4)
  p = pitches(events())
  check("Up-Down over 2 octaves turns around without repeating the ends", #p >= 11 and same({ p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10], p[11] }, { 64, 67, 71, 76, 79, 83, 79, 76, 71, 67, 64 }), str(p))
  S(P.mode, 7); S(P.oct, 1); log_reset(); play(64, 0.4)
  ev = ons(events())
  check("Chord mode plays the whole chord on a step", #ev >= 3 and math.abs(ev[3].t - ev[1].t) < 0.001, #ev .. " notes")
  S(P.mode, 0)

  -- pattern: paint a pitch on step 2 and a rest on step 3
  drag(216, 556, 216, 541, 1, 4)
  check("Painting the Pitch lane moves step 2 up the scale", gm(52) >= 500, "pp0+100*pp1=" .. gm(52))
  click(267, 472)
  check("Clicking a Rhythm step makes it a rest", gm(51) % 8 < 4, "pg=" .. gm(51))
  S(P.chord, 0); log_reset(); play(60, 0.62)
  p = pitches(events())
  check("Pitch lane moves in scale steps and rests skip", #p >= 3 and p[1] == 60 and p[2] > 60 and p[3] == 60 and gm(52) >= 500, str(p))
  local n_undo = gm(40)
  click(751, 30)   -- Undo (the rest)
  click(751, 30)   -- Undo (the pitch)
  check("Undo takes pattern edits back", gm(51) % 8 >= 4 and gm(52) == 0, string.format("pg=%d pp=%d undo %d -> %d", gm(51), gm(52), n_undo, gm(40)))
  click(109, 472)   -- Roll rhythm
  check("Roll writes a new rhythm (step 1 always plays)", gm(51) % 2 == 1, "pg=" .. gm(51))
  click(751, 30)
  check("Undo brings the rolled rhythm back to all notes", gm(51) == 15, "pg=" .. gm(51))

  -- latch: the arp keeps going after letting go; Panic stops it
  S(P.latch, 1); log_reset(); play(60, 0.2)
  sleep(0.5)
  local n1 = #ons(events())
  check("Latch keeps the arp playing after the key is released", n1 >= 4 and gm(47) > 0, n1 .. " notes, pool " .. gm(47))
  S(P.rate, 2); sleep(0.05); local nr = #ons(events()); sleep(1.1)
  ev = ons(events())
  local gap = #ev >= nr + 2 and (ev[#ev].t - ev[#ev - 1].t) or 0
  check("Changing the rate while it plays goes straight to the new grid (1/4 = 0.5 s)", #ev - nr >= 2 and math.abs(gap - 0.5) < 0.003, string.format("%d new notes, gap %.3f", #ev - nr, gap))
  S(P.rate, 6)
  click(927, 30)   -- Panic
  sleep(0.3)
  local n2 = #ons(events()); sleep(0.4)
  check("Panic stops a latched arp and every note", #ons(events()) == n2 and gm(47) == 0 and gm(48) == 0, string.format("pool %d out %d", gm(47), gm(48)))
  S(P.latch, 0)

  -- 4. Feel: velocity range, chance
  S(P.arp, 0); S(P.chord, 0); S(P.vlo, 100); S(P.vhi, 100)
  log_reset(); play(60)
  ev = ons(events())
  check("Velocity range 100-100 fixes every velocity at 100", #ev == 1 and ev[1].v == 100, #ev == 1 and ("v=" .. ev[1].v) or "")
  S(P.vlo, 1); S(P.vhi, 127); S(P.chance, 0)
  log_reset(); play(60)
  check("Chance 0% plays nothing", #events() == 0, "")
  S(P.chance, 100); S(P.och, 5)
  log_reset(); play(60)
  ev = ons(events())
  check("Out channel 5 sends on channel 5", #ev == 1 and ev[1].ch == 4, #ev == 1 and ("ch=" .. ev[1].ch) or "")
  S(P.och, 0)

  -- 5. A MIDI item with the transport running: steps land on the project grid
  S(P.arp, 1); S(P.chord, 1); S(P.mode, 0); S(P.rate, 4)
  local qn = 60 / tempo
  local item = reaper.CreateNewMIDIItemInProj(tr, 0, qn * 4)
  local take = reaper.GetActiveTake(item)
  local function ppq(t) return reaper.MIDI_GetPPQPosFromProjTime(take, t) end
  reaper.MIDI_InsertNote(take, false, false, ppq(qn * 1), ppq(qn * 3), 0, 57, 100, false)   -- A3 from beat 2 to 4
  reaper.MIDI_Sort(take)
  reaper.SetEditCurPos(0, false, false)
  log_reset()
  reaper.OnPlayButton()
  sleep(qn * 4 + 0.6)
  reaper.OnStopButton()
  sleep(0.3)
  ev = ons(events())
  local t0 = ev[1] and ev[1].t or 0
  local grid_ok = #ev >= 3
  for i = 2, #ev do if math.abs((ev[i].t - t0) - (i - 1) * qn / 2) > 0.003 then grid_ok = false end end
  check("Item notes play as 1/8 steps on the grid (A minor triad over 2 beats = 4 steps)", grid_ok and #ev == 4 and same(pitches(events()), { 57, 60, 64, 57 }), str(pitches(events())) .. string.format(" first at %.3f", t0))
  check("Stopping the transport leaves no note hanging", gm(48) == 0 and balanced(events()), "out=" .. gm(48))
  reaper.DeleteTrackMediaItem(tr, item)

  -- 6. Recipes menu and screenshots of the main states
  click(660, 30)
  check("Recipes menu opens", gm(43) == 10, "dd=" .. gm(43))
  shot("03_recipes_menu")
  click(700, 132)   -- 4th item: Rising melody
  check("A recipe sets up the modules (Rising melody: arp Up-Down, 2 octaves)", G(P.arp) == 1 and G(P.mode) == 2 and G(P.oct) == 2, string.format("arp %d mode %d oct %d", G(P.arp), G(P.mode), G(P.oct)))
  S(P.chord, 1)
  x, y = key_xy(57)
  mouse(x, y, 0); sleep(0.08); mouse(x, y, 1); sleep(0.55)
  shot("04_arp_playing")
  mouse(x, y, 0); sleep(0.4)
  mouse(560, 556, 0); sleep(0.3)
  shot("05_hint_pitch")
  check("No note left sounding at the end", wait(function() return gm(48) == 0 end, 2), "out=" .. gm(48))
  local wf = gm(45) * 1000
  check("UI frame stays cheap (< 12 ms worst case, software renderer)", wf < 12, string.format("worst %.1f ms", wf))
  reaper.gmem_write(90, 0); reaper.gmem_write(38, 0)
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
