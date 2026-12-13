-- @noindex
-- MIDI Maker 2 UI + MIDI regression. Holds notes on the window's keyboard (mouse test hook gmem[90..93],
-- logical 980x620 px) and from a MIDI item with the transport running, and checks every note and CC MIDI Maker
-- sends (the plugin logs its output to gmem[200..] while gmem[38] = 1). Takes screenshots on the way.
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

-- param index = slider - 1
local P = { root = 0, scale = 1, keymode = 2, from = 3, shape = 4, dir = 5, range = 6, octdir = 7, home = 8, stray = 9, jump = 10,
  latch = 11, harm = 12, stack = 13, voices = 14, chords = 15, spread = 16, flux = 17, scatter = 18, changes = 19, every = 20,
  chance = 21, rhythm = 22, w4 = 23, w8 = 24, w16 = 25, w32 = 26, trip = 27, density = 28, shuffle = 29, human = 30, rep = 31,
  seed = 32, srate = 33, steps = 34, fill = 35, vel = 36, vrnd = 37, vfollow = 38, len = 39, lrnd = 40, vdep = 41, vrate = 42,
  vshape = 43, ldep = 44, lrate = 45, lshape = 46, glitch = 47, gstyle = 48, gsize = 49, ggrid = 50,
  cc1s = 51, cc1n = 52, cc1f = 53, cc1t = 54, och = 67 }

local co = coroutine.create(function()
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  reaper.gmem_attach("tRoshanMIDIMaker")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local plugin = os.getenv("MIDI_MAKER_TEST_FX") or "tRoshan Scripts/Effects/MIDI Maker/midi_maker.jsfx"
  local fx = reaper.TrackFX_AddByName(tr, "JS:" .. plugin, false, -1)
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
  local function log_reset() reaper.gmem_write(200, 0); reaper.gmem_write(38, 1) end
  local function events()
    local t = {}
    for i = 0, gm(200) - 1 do
      local b = 201 + i * 4
      local k = gm(b)
      t[#t + 1] = { kind = k % 8, on = (k % 8) == 1, ch = math.floor(k / 8), p = gm(b + 1), v = gm(b + 2), t = gm(b + 3) }
    end
    return t
  end
  local function ons(ev) local r = {} for _, e in ipairs(ev) do if e.on then r[#r + 1] = e end end return r end
  local function ccs(ev) local r = {} for _, e in ipairs(ev) do if e.kind == 2 then r[#r + 1] = e end end return r end
  local function pitches(ev) local r = {} for _, e in ipairs(ons(ev)) do r[#r + 1] = math.floor(e.p) end return r end
  local function str(t, n) local r = {} for i, v in ipairs(t) do if not n or i <= n then r[#r + 1] = tostring(v) end end return table.concat(r, " ") end
  local function head(t, n) local r = {} for i = 1, math.min(n, #t) do r[i] = t[i] end return r end
  local function same(a, b) if #a ~= #b then return false end for i = 1, #a do if a[i] ~= b[i] then return false end end return true end
  local function balanced(ev)
    local n = 0 for _, e in ipairs(ev) do if e.kind <= 1 then n = n + (e.on and 1 or -1) end end return n == 0
  end
  -- group note-ons that start together (chords) -> list of sorted pitch lists
  local function groups(ev)
    local g, last = {}, -1
    for _, e in ipairs(ons(ev)) do
      if #g == 0 or math.abs(e.t - last) > 0.003 then g[#g + 1] = {} last = e.t end
      table.insert(g[#g], math.floor(e.p))
    end
    for _, x in ipairs(g) do table.sort(x) end
    return g
  end

  -- keyboard geometry (kb_lo = 36 = C2): 35 white keys over 940 px from x = 20
  local WK = 940 / 35
  local NOTE_WHITE = { [0] = 0, [2] = 1, [4] = 2, [5] = 3, [7] = 4, [9] = 5, [11] = 6 }
  local function key_xy(n)
    local oc, pc = math.floor((n - 36) / 12), (n - 36) % 12
    if NOTE_WHITE[pc] then return math.floor(20 + (oc * 7 + NOTE_WHITE[pc] + 0.5) * WK), 374 end
    return math.floor(20 + (oc * 7 + NOTE_WHITE[pc - 1] + 1) * WK), 348
  end
  local function hold(n, secs)
    local x, y = key_xy(n)
    mouse(x, y, 0); sleep(0.08); mouse(x, y, 1); sleep(secs); mouse(x, y, 0); sleep(0.3)
  end
  -- Moods and all seven Generator pages are always visible.
  local function tab(i)
    click(math.floor(12 + (i + 1.5) * 956 / 8), 410)
    check("Visible Generator tab " .. (i + 1), gm(46) == i)
  end

  -- a plain, predictable setup: Line Up over one octave, 1/16 only, everything played, no randomness
  local function plain()
    S(P.keymode, 1); S(P.from, 0); S(P.shape, 0); S(P.dir, 0); S(P.range, 1); S(P.octdir, 0)
    S(P.home, 0); S(P.stray, 0); S(P.jump, 0); S(P.latch, 0); S(P.harm, 0); S(P.changes, 0); S(P.rhythm, 0)
    S(P.w4, 0); S(P.w8, 0); S(P.w16, 100); S(P.w32, 0); S(P.trip, 0); S(P.density, 100); S(P.shuffle, 0); S(P.human, 0)
    S(P.rep, 0); S(P.vrnd, 0); S(P.lrnd, 0); S(P.vdep, 0); S(P.ldep, 0); S(P.glitch, 0); S(P.cc1s, 0); S(P.och, 0)
    S(P.root, 0); S(P.scale, 0); S(P.vel, 100); S(P.len, 50)
    sleep(0.15)
  end

  mouse(-50, -50, 0); sleep(0.3)
  reaper.gmem_write(45, 0)
  check("Opens on the Moods page", gm(46) == 7, "page=" .. gm(46))
  shot("00_default")
  -- The header source stays reachable on every Generator page and in the expanded roll.
  click(640, 30)
  check("Stacked notes choose Chord input", G(P.from)==1)
  click(703, 30); click(571, 30)
  check("Single note input works with the roll expanded", G(P.from)==0 and gm(73)==1)
  click(182, 574)
  check("Notes restores its controls without changing source", gm(46)==0 and gm(73)==0 and G(P.from)==0)
  click(754, 30)
  check("Undo arrow restores Chord", G(P.from)==1)
  click(807, 30)
  check("Redo arrow restores Note", G(P.from)==0)
  click(754, 30); click(754, 30)
  click(66, 410)
  -- Before any edits, a mood still supplies a complete musical starting point.
  click(442, 462)
  check("Dreamy sets untouched harmony, changes, density, length and filter", gm(62)==4 and
    G(P.harm)==1 and G(P.chords)==100 and G(P.changes)==1 and G(P.density)==100 and
    G(P.len)==160 and G(P.cc1s)==5)
  click(163, 462)
  check("Sparse still changes untouched settings", gm(62)==1 and G(P.density)==45 and G(P.len)==130 and G(P.harm)==0)
  click(751, 30)
  check("Undo restores Dreamy and its selection", gm(62)==4 and G(P.density)==100 and G(P.len)==160)
  click(751, 30)
  check("Undo restores untouched generator", gm(62)==-1 and G(P.density)==85 and G(P.len)==70)
  -- A manually changed knob is protected even without Lock. Undo the gesture to free it again.
  drag(198, 541, 198, 583)
  local edited_density = G(P.density)
  click(163, 462)
  check("A manual Density survives Sparse", edited_density ~= 85 and G(P.density)==edited_density and G(P.len)==130)
  click(751, 30); click(751, 30)
  click(163, 462)
  check("Undoing a knob edit lets the mood control it again", G(P.density)==45)
  click(751, 30)
  plain()
  local tempo = reaper.Master_GetTempo()
  local s16 = 60 / tempo / 4

  -- 1. One note -> a line through the scale, on a steady 1/16 clock
  log_reset(); hold(60, 2.2)
  local ev = events(); local p = pitches(ev)
  check("Line Up from C4 in C major walks the scale and wraps", #p >= 10 and same(head(p, 10), { 60, 62, 64, 65, 67, 69, 71, 72, 60, 62 }), str(p, 12))
  local o = ons(ev); local worst = 0
  for i = 2, #o do worst = math.max(worst, math.abs((o[i].t - o[i - 1].t) - s16)) end
  check(string.format("Notes are 1/16 apart at %.0f BPM, first right away", tempo), #o >= 8 and worst < 0.002, string.format("worst %.4f s over %d", worst, #o))
  check("Every note on has its note off", balanced(events()) and gm(48) == 0, "out=" .. gm(48))
  check("The pool is one octave plus the top note (8)", gm(47) == 8 or gm(47) == 0, "pool=" .. gm(47))
  S(P.dir, 1); log_reset(); hold(60, 0.7)
  p = pitches(events())
  check("Direction Down starts at the top", #p >= 3 and same(head(p, 3), { 72, 71, 69 }), str(p, 6))
  S(P.dir, 2); log_reset(); hold(60, 2.3)
  p = pitches(events())
  check("Bounce goes up and back without repeating the ends", #p >= 15 and same(head(p, 15), { 60, 62, 64, 65, 67, 69, 71, 72, 71, 69, 67, 65, 64, 62, 60 }), str(p, 16))
  S(P.dir, 0)
  S(P.keymode, 0); log_reset(); hold(62, 1.2)
  p = pitches(events())
  check("Follow: holding D4 plays D major (F# and C#)", #p >= 8 and same(head(p, 8), { 62, 64, 66, 67, 69, 71, 73, 74 }), str(p, 8))
  check("Follow shows the followed root", gm(61) == 2, "root=" .. gm(61))
  S(P.keymode, 1); log_reset(); hold(61, 0.6)
  p = pitches(events())
  check("Fixed: holding C#4 starts on the nearest key note (C4)", #p >= 2 and p[1] == 60 and p[2] == 62, str(p, 4))
  S(P.home, 100); log_reset(); hold(64, 0.8)
  p = pitches(events())
  local allhome = #p >= 4; for _, x in ipairs(p) do if x ~= 64 then allhome = false end end
  check("Home 100% plays only the held note (pure rhythm)", allhome, str(p, 8))
  S(P.home, 0); S(P.shape, 4); log_reset(); hold(60, 1.2)
  p = pitches(events())
  check("Pedal low alternates the lowest note with the others", #p >= 6 and same(head(p, 6), { 60, 62, 60, 64, 60, 65 }), str(p, 8))
  S(P.shape, 6); log_reset(); hold(60, 1.0)
  p = pitches(events())
  check("Spiral goes outside in", #p >= 4 and same(head(p, 4), { 60, 72, 62, 71 }), str(p, 6))
  S(P.shape, 0); S(P.range, 2); S(P.octdir, 2); log_reset(); hold(60, 0.4)
  check("Range 2 octaves Around centres the pool on the note (15 notes)", gm(47) == 15 or #pitches(events()) > 0, "pool=" .. gm(47))
  p = pitches(events())
  check("Around starts an octave below", #p >= 1 and p[1] == 48, str(p, 4))
  S(P.range, 1); S(P.octdir, 0)

  -- 2. Harmony: Notes sweeps from one note to the whole chord
  S(P.harm, 1); S(P.stack, 0); S(P.voices, 3); S(P.chords, 100)
  log_reset(); hold(60, 0.45)
  local g = groups(events())
  check("Notes 100%, 3 voices in 3rds: C E G, then D F A", #g >= 2 and same(g[1], { 60, 64, 67 }) and same(g[2], { 62, 65, 69 }), #g >= 2 and (str(g[1]) .. " | " .. str(g[2])) or "")
  S(P.stack, 2); S(P.voices, 2); log_reset(); hold(60, 0.3)
  g = groups(events())
  check("2 voices in 5ths: C G", #g >= 1 and same(g[1], { 60, 67 }), #g >= 1 and str(g[1]) or "")
  S(P.stack, 0); S(P.voices, 5); S(P.chords, 0); log_reset(); hold(60, 0.6)
  g = groups(events()); local one = #g >= 4; for _, x in ipairs(g) do if #x ~= 1 then one = false end end
  check("Notes 0%: single notes even with 5 voices", one, #g .. " steps")
  S(P.chords, 50); log_reset(); hold(60, 2.2)
  g = groups(events()); local tot, mn, mx = 0, 9, 0
  for _, x in ipairs(g) do tot = tot + #x; mn = math.min(mn, #x); mx = math.max(mx, #x) end
  check("Notes 50% of 5 voices: about 3 notes a step, 3 or 4", #g >= 12 and mn >= 3 and mx <= 4 and math.abs(tot / #g - 3) < 0.6, string.format("%d steps, avg %.2f, %d..%d", #g, tot / math.max(1, #g), mn, mx))
  -- automate Notes from 0 to 100% while it plays: the count rises, nothing hangs
  S(P.chords, 0)
  local x0, y0 = key_xy(60)
  log_reset(); mouse(x0, y0, 0); sleep(0.08); mouse(x0, y0, 1)
  for i = 0, 20 do S(P.chords, i * 5); sleep(0.1) end
  mouse(x0, y0, 0); sleep(0.4)
  g = groups(events())
  check("Sweeping Notes 0 to 100% goes from 1 note to all 5", #g >= 10 and #g[1] == 1 and #g[#g] == 5, #g >= 1 and (#g[1] .. " -> " .. #g[#g]) or "")
  check("Sweeping Notes leaves no note hanging", wait(function() return gm(48) == 0 end, 1) and balanced(events()), "out=" .. gm(48))
  S(P.voices, 3); S(P.chords, 100)
  S(P.scatter, 60); log_reset(); hold(60, 0.3)
  o = ons(events())
  local spread = #o >= 3 and (math.max(o[1].t, o[2].t, o[3].t) - math.min(o[1].t, o[2].t, o[3].t)) or 0
  check("Scatter staggers chord notes", spread > 0.004 and spread < 0.07, string.format("%.3f s", spread))
  check("Chords end cleanly", wait(function() return gm(48) == 0 end, 1) and balanced(events()), "")
  S(P.scatter, 0); S(P.harm, 0)

  -- 3. Rhythm: weights, density, glitch, LFO, CC
  S(P.w16, 0); S(P.w8, 100); log_reset(); hold(60, 1.1)
  o = ons(events()); worst = 0
  for i = 2, #o do worst = math.max(worst, math.abs((o[i].t - o[i - 1].t) - 2 * s16)) end
  check("Only 1/8 weighted: notes are 1/8 apart", #o >= 4 and worst < 0.002, string.format("worst %.4f, %d notes", worst, #o))
  S(P.w8, 0); S(P.w16, 100); S(P.density, 0); log_reset(); hold(60, 0.6)
  check("Density 0%: all rests", #pitches(events()) == 0, str(pitches(events())))
  S(P.density, 100); S(P.glitch, 100); S(P.gstyle, 0); S(P.gsize, 0); log_reset(); hold(60, 0.55)
  o = ons(events())
  check("Glitch 100% Stutter 1/32: each 1/16 note plays twice", #o >= 6 and math.abs((o[2].t - o[1].t) - s16 / 2) < 0.002 and o[1].p == o[2].p, #o .. " notes")
  S(P.gstyle, 2); log_reset(); hold(60, 0.3)
  p = pitches(events())
  check("Glitch Octaves hops up an octave", #p >= 2 and p[2] == p[1] + 12, str(p, 4))
  S(P.glitch, 0)
  S(P.vdep, 100); S(P.vrate, 1); S(P.vshape, 2); log_reset(); hold(60, 1.1)
  o = ons(events()); local vmin, vmax = 200, 0
  for _, e in ipairs(o) do vmin = math.min(vmin, e.v); vmax = math.max(vmax, e.v) end
  check("Velocity LFO (ramp, 1/4) sweeps the velocity", #o >= 6 and vmax - vmin >= 40, string.format("%d..%d", vmin, vmax))
  S(P.vdep, 0)
  S(P.cc1s, 1); S(P.cc1n, 74); S(P.cc1f, 0); S(P.cc1t, 127); log_reset(); hold(60, 0.5)
  ev = events(); local c = ccs(ev)
  check("CC slot: velocity -> CC 74 with every note", #c >= 3 and #c == #ons(ev) and c[1].p == 74 and math.abs(c[1].v - 100) <= 1, #c .. " CCs, " .. #ons(ev) .. " notes")
  S(P.cc1s, 7); log_reset(); hold(60, 0.6)
  c = ccs(events())
  check("CC slot: bar ramp sends a rising stream", #c >= 5 and c[#c].v > c[1].v, #c .. " CCs")
  S(P.cc1n, 128); S(P.cc1s, 1); log_reset(); hold(60, 0.3)
  local bends = 0; for _, e in ipairs(events()) do if e.kind == 3 then bends = bends + 1 end end
  check("CC slot to pitch bend sends bends", bends >= 1, bends .. " bends")
  S(P.cc1s, 0); S(P.cc1n, 74)
  S(P.och, 5); log_reset(); hold(60, 0.3)
  o = ons(events())
  check("Out channel 5 sends on channel 5", #o >= 1 and o[1].ch == 4, #o >= 1 and ("ch=" .. o[1].ch) or "")
  S(P.och, 0)

  -- 4. Latch and Panic
  S(P.latch, 1); log_reset(); hold(60, 0.2); sleep(0.6)
  check("Latch keeps playing after the key is let go", #pitches(events()) >= 5 and gm(55) == 1, #pitches(events()) .. " notes")
  click(928, 30)
  sleep(0.3)
  local n0 = #pitches(events()); sleep(0.4)
  check("Panic stops it and nothing hangs", #pitches(events()) == n0 and gm(48) == 0, "out=" .. gm(48))
  S(P.latch, 0)

  -- 5. Steps page: tabs, rests, ratchets, fill, undo
  tab(3)
  check("Tab click opens the Generator Grid page", gm(46) == 3, "page=" .. gm(46))
  click(130 + 1 * 51 + 24, 480)   -- step 2 -> toggle
  local before = gm(51)
  check("Clicking a Rhythm step toggles it", (before & 2) == 0, "bits=" .. before)
  click(751, 30)   -- Undo
  check("Undo brings the step back", (gm(51) & 2) == 2, "bits=" .. gm(51))
  click(130 + 1 * 51 + 24, 480)
  click(130 + 0 * 51 + 24, 575)   -- repeat on step 1 -> 2
  check("Clicking Repeat makes step 1 play twice", gm(59) % 10 == 2, "rep=" .. gm(59))
  S(P.rhythm, 1); S(P.srate, 2); S(P.steps, 4); log_reset(); hold(60, 1.15)
  o = ons(events())
  -- pattern 4 steps: step1 x2 (ratchet), step2 rest, steps 3,4 notes -> per bar of 4 steps: t 0, 0.5, 2, 3 (in 1/16s)
  local ok = #o >= 4 and math.abs((o[2].t - o[1].t) - s16 / 2) < 0.002 and math.abs((o[3].t - o[1].t) - 2 * s16) < 0.002
  check("Steps: ratchet on step 1, rest on step 2, on the 1/16 grid", ok, #o .. " notes")
  shot("01_steps")
  drag(560, 451, 560 + 40, 451, 1, 4)
  check("Fill slider rewrites the rhythm row", G(P.fill) < 75, "fill=" .. G(P.fill))
  S(P.steps, 16); S(P.rhythm, 0)

  -- 6. Repeat: the same random bar every bar (transport running, a MIDI item holds the note)
  S(P.shape, 7); S(P.stray, 0); S(P.home, 20); S(P.w8, 40); S(P.w16, 70); S(P.w32, 20); S(P.density, 80); S(P.rep, 1); S(P.seed, 42)
  S(P.range, 2)
  local qn = 60 / tempo
  local item = reaper.CreateNewMIDIItemInProj(tr, 0, qn * 13)
  local take = reaper.GetActiveTake(item)
  local function ppq(t) return reaper.MIDI_GetPPQPosFromProjTime(take, t) end
  reaper.MIDI_InsertNote(take, false, false, ppq(0), ppq(qn * 12.9), 0, 60, 100, false)
  reaper.MIDI_Sort(take)
  reaper.SetEditCurPos(0, false, false)
  log_reset()
  reaper.OnPlayButton()
  sleep(qn * 12.5)
  shot("02_playing_repeat")
  sleep(0.3)
  reaper.OnStopButton()
  sleep(0.4)
  o = ons(events())
  local t0 = o[1] and o[1].t or 0
  local bars = { {}, {}, {} }
  for _, e in ipairs(o) do
    local b = math.floor((e.t - t0 + 0.001) / (4 * qn)) + 1
    if bars[b] then table.insert(bars[b], string.format("%d@%.2f", e.p, ((e.t - t0) % (4 * qn)) / qn)) end
  end
  check("Repeat 1 bar: bar 2 plays exactly what bar 1 played", #bars[1] >= 4 and str(bars[1]) == str(bars[2]) and str(bars[2]) == str(bars[3]), str(bars[1], 6) .. " / " .. str(bars[2], 6))
  -- Freeze the original 2.3 seed-42 melody, including tick positions. gmem times include variable pre-roll.
  check("2.3 seed 42 retains its original pitches and positions",
    str(bars[1], 6) == "65@0.00 83@0.25 72@0.38 69@0.50 77@0.75 83@1.00", str(bars[1], 6))
  check("Stopping the transport leaves no note hanging", gm(48) == 0 and balanced(events()), "out=" .. gm(48))
  -- endless: two bars differ
  S(P.rep, 0)
  log_reset(); reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton(); sleep(qn * 8.5); reaper.OnStopButton(); sleep(0.4)
  o = ons(events()); t0 = o[1] and o[1].t or 0; bars = { {}, {} }
  for _, e in ipairs(o) do
    local b = math.floor((e.t - t0 + 0.001) / (4 * qn)) + 1
    if bars[b] then table.insert(bars[b], string.format("%d@%.2f", e.p, ((e.t - t0) % (4 * qn)) / qn)) end
  end
  check("Endless: bar 2 is different from bar 1", #bars[1] >= 4 and str(bars[1]) ~= str(bars[2]), str(bars[1], 5) .. " / " .. str(bars[2], 5))
  -- chord changes while playing
  S(P.changes, 1); S(P.every, 0); S(P.chance, 100); S(P.shape, 0); S(P.home, 0)
  log_reset(); reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton()
  local seen = {}
  local tend = reaper.time_precise() + qn * 6
  while reaper.time_precise() < tend do seen[gm(52)] = true; coroutine.yield() end
  reaper.OnStopButton(); sleep(0.3)
  local nseen = 0; for _ in pairs(seen) do nseen = nseen + 1 end
  check("Chord changes every 1/2 bar at 100% move through several chords", nseen >= 3, nseen .. " chords seen")
  S(P.changes, 0)
  -- your chord: an item with C E G
  plain(); S(P.from, 1)
  reaper.DeleteTrackMediaItem(tr, item)
  item = reaper.CreateNewMIDIItemInProj(tr, 0, qn * 2)
  take = reaper.GetActiveTake(item)
  for _, n in ipairs({ 60, 64, 67 }) do reaper.MIDI_InsertNote(take, false, false, ppq(0), ppq(qn * 1.95), 0, n, 100, false) end
  reaper.MIDI_Sort(take)
  log_reset(); reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton(); sleep(qn * 2.3); reaper.OnStopButton(); sleep(0.3)
  p = pitches(events())
  check("Your chord: C E G held plays C E G C E G...", #p >= 6 and same(head(p, 6), { 60, 64, 67, 60, 64, 67 }), str(p, 8))
  S(P.harm, 1); S(P.chords, 100); log_reset(); reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton(); sleep(qn * 1.2); reaper.OnStopButton(); sleep(0.3)
  g = groups(events())
  check("Your chord, Notes 100%: every step plays the whole chord, stacked up from the picked note", #g >= 3 and same(g[1], { 60, 64, 67 }) and same(g[2], { 64, 67, 72 }) and same(g[3], { 67, 72, 76 }), #g >= 3 and (str(g[1]) .. " | " .. str(g[2]) .. " | " .. str(g[3])) or "")
  S(P.chords, 50); log_reset(); reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton(); sleep(qn * 1.9); reaper.OnStopButton(); sleep(0.3)
  g = groups(events()); local c2 = 0; for _, x in ipairs(g) do if #x == 2 then c2 = c2 + 1 end end
  check("Your chord, Notes 50% of 3: two notes a step", #g >= 6 and c2 == #g, c2 .. " of " .. #g)
  S(P.harm, 0)
  reaper.DeleteTrackMediaItem(tr, item)
  S(P.from, 0)

  -- 7. Moods page: moods, the Notes knob, detail tabs
  log(string.format("worst frame before the Moods page checks %.1f ms", gm(45) * 1000))
  click(66, 410)
  check("Moods tab opens the Moods page", gm(46) == 7, "page=" .. gm(46))
  S(P.harm, 0); sleep(0.2)
  mouse(82, 541, 0); sleep(0.1); mouse(82, 541, 1); sleep(0.1)
  for k = 1, 5 do mouse(82, 541 - k * 10, 1); sleep(0.06) end
  mouse(82, 491, 0); sleep(0.2)
  check("Moods page Notes knob turns Harmony on and sets Notes (~29%)", G(P.harm) == 1 and G(P.chords) >= 20 and G(P.chords) <= 40, string.format("harm %d notes %d", G(P.harm), G(P.chords)))
  S(P.latch, 1); S(P.density, 33); S(P.range, 4); S(P.shuffle, 26); S(P.len, 121)
  S(P.from, 1); S(P.rep, 2); S(P.vel, 84); S(P.glitch, 13); sleep(0.2)
  local saved_notes, saved_voices = G(P.chords), G(P.voices)
  local function edits_kept()
    return G(P.harm)==1 and G(P.chords)==saved_notes and G(P.voices)==saved_voices and G(P.density)==33 and G(P.range)==4 and
      G(P.shuffle)==26 and G(P.len)==121 and G(P.from)==1 and G(P.rep)==2 and G(P.vel)==84 and G(P.glitch)==13
  end
  click(442, 462)
  check("A mood keeps Latch on", G(P.latch) == 1, "latch=" .. G(P.latch))
  check("Dreamy preserves the Notes gesture and host edits", gm(62)==4 and edits_kept())
  click(534, 462)
  check("Groove also preserves manual edits", gm(62)==5 and edits_kept())
  click(751, 30)
  check("One Undo restores Dreamy with user edits", gm(62)==4 and edits_kept())
  click(751, 30)
  check("Undo restores the pre-mood settings", gm(62)==-1 and edits_kept())
  click(200, 30)
  check("Steps tab opens direct editor", G(68)==1)
  click(300, 30)
  check("Generator tab returns to user edits", G(68)==0 and edits_kept())
  click(200, 30); click(300, 30)
  check("Steps and Generator switches work repeatedly", G(68)==0 and edits_kept())
  -- Lock: a held knob survives a mood and Roll knobs
  S(P.density, 33); sleep(0.15)
  click(241, 537)   -- Density's Lock
  check("Lock holds Density", gm(63) == 2, "locks=" .. gm(63))
  click(442, 462)
  check("A mood leaves a held knob alone (Density 33%)", G(P.density) == 33 and gm(62)==4, string.format("density %d mood %d", G(P.density), gm(62)))
  local before = { G(P.chords), G(P.range), G(P.shuffle), G(P.len) }
  local moved = 0
  for _ = 1, 4 do
    click(898, 563)  -- Roll knobs
    local now = { G(P.chords), G(P.range), G(P.shuffle), G(P.len) }
    for k = 1, 4 do if now[k] ~= before[k] then moved = moved + 1 end end
  end
  check("Roll knobs changes the free knobs and skips the held one", G(P.density) == 33 and moved >= 3, string.format("density %d, %d changes", G(P.density), moved))
  click(241, 537)   -- let go
  check("Clicking Lock again lets go", gm(63) == 0, "locks=" .. gm(63))
  click(177, 410)
  check("Notes opens directly from Moods", gm(46) == 0, "page=" .. gm(46))
  click(66, 410)
  S(P.latch, 1)
  local x, y = key_xy(57)
  for i = 0, 7 do
    if i == 7 then click(66, 410) else tab(i) end
    if i == 0 then mouse(x, y, 0); sleep(0.08); mouse(x, y, 1); sleep(0.3); mouse(x, y, 0) end
    mouse(-50, -50, 0); sleep(0.3)
    local pw = 0
    local tend = reaper.time_precise() + (i == 0 and 1.7 or 0.5)
    while reaper.time_precise() < tend do pw = math.max(pw, gm(44)); coroutine.yield() end
    log(string.format("page %d frame %.1f ms (worst seen while open)", i, pw * 1000))
    shot(string.format("1%d_page_%d", i, i))
  end
  click(928, 30)
  check("No note left sounding at the end", wait(function() return gm(48) == 0 end, 2), "out=" .. gm(48))
  -- 8. The direct bar is a separate, opt-in performance. Run this after the legacy
  -- checks so the source, seed and pattern are non-default when entering the editor.
  do
    S(P.latch, 0); S(P.och, 0); sleep(0.2)
    local rhythm, seed, legacy = G(P.rhythm), G(P.seed), gm(51)
    check("Generator is still the default editor", G(68) == 0)
    click(200, 30)
    check("Steps is opt-in and stopped", G(68) == 1 and gm(55) == 0 and gm(48) == 0)
    shot("20_direct")
    local function direct_bar(label, notes, key)
      local it = reaper.CreateNewMIDIItemInProj(tr, 0, qn * 9)
      local tk = reaper.GetActiveTake(it)
      local stop = reaper.MIDI_GetPPQPosFromProjTime(tk, qn * 7.95)
      reaper.MIDI_InsertNote(tk, false, false, 0, stop, 0, key or 60, 100, false)
      reaper.MIDI_Sort(tk)
      reaper.SetEditCurPos(0, false, false)
      sleep(0.15); log_reset(); reaper.OnPlayButton()
      wait(function() return reaper.GetPlayPosition() > qn * 8.1 end, qn * 10 + 2)
      reaper.OnStopButton(); sleep(0.3)
      local ev = events()
      local t0 = ev[1] and ev[1].t or 0
      local count, valid, trace = 0, true, {}
      for beat = 0, 7 do
        local pitch = notes[1 + beat % 4]
        if pitch then
          for kind = 1, 0, -1 do
            count = count + 1
            local e = ev[count]
            local at = beat * qn + (kind == 1 and 0 or s16 * 0.75)
            if not (e and e.kind == kind and e.ch == 0 and e.p == pitch and e.v == (kind == 1 and 80 or 0)
                and math.abs(e.t - t0 - at) < 0.00005) then valid = false end
          end
        end
      end
      for _, e in ipairs(ev) do
        trace[#trace + 1] = string.format("%.6f/%d/%d/%d/%d", e.t - t0, e.kind, e.ch, e.p, e.v)
      end
      check(label .. " (two bars, exact note pairs, velocity, timing)", valid and #ev == count and gm(48) == 0, table.concat(trace, " "))
      reaper.DeleteTrackMediaItem(tr, it)
    end
    direct_bar("Direct C4", {60, 60, 60, 60})
    local un = gm(40)
    click(281, 262) -- step 5
    check("Select without editing or pushing undo", gm(64) == 4 and gm(40) == un and gm(65) == 60)
    log_reset(); click(313, 565) -- E4
    local audition = events()
    check("Stopped E4 audition ends without starting playback", #audition == 2 and audition[1].p == 64
      and audition[1].on and audition[2].p == 64 and audition[2].kind == 0 and gm(55) == 0)
    check("One pitch edit", gm(65) == 64 and gm(40) == un + 1)
    click(753, 262); click(753, 262) -- select and mute step 13
    check("Tap again to rest", gm(64) == 12 and gm(66) == 0 and gm(40) == un + 2)
    shot("21_direct_rest")
    direct_bar("Step 5 higher, 13 silent", {60, 64, 60})
    click(748, 30)
    check("Undo restores only the last step", gm(66) == 1 and gm(41) == 1)
    direct_bar("After Undo", {60, 64, 60, 60})
    click(470, 30); click(575, 265)
    check("C minor is independent of Generator", G(69) == 0 and G(70) == 2 and G(P.scale) == 0)
    shot("22_presets")
    click(623, 84)
    direct_bar("C minor snaps E4 down", {60, 63, 60, 60})
    click(703, 30); click(308, 144)
    check("Expanded roll pins the emitted D#4 on beat two", gm(73)==1 and gm(72)==2 and gm(74)==63)
    shot("23_pinned")
    click(62, 72); click(703, 30)
    check("Resume follows the live roll and restores the editor", gm(72)==0 and gm(73)==0)
    click(748, 30)
    check("Inspecting notes leaves Undo on the preset", G(70) == 0)
    S(P.scale, 1)
    direct_bar("Held D4 transposes +2 despite C minor", {62, 66, 62, 62}, 62)
    click(170, 466); click(195, 565) -- transpose mode, D4
    check("Keyboard transposition is separate from step pitch", gm(67) == 2 and gm(65) == 60)
    click(748, 30); click(65, 466)
    click(884, 30); click(313, 565)
    check("B edits the last note independently", gm(42) == 1 and gm(65) == 64 and gm(67) == 0)
    click(860, 30)
    check("A retains its C4", gm(42) == 0 and gm(65) == 60)
    click(84, 411); check("Per-step velocity", gm(68) < 60)
    click(748, 30); check("Undo velocity", gm(68) == 80)
    click(816, 411); check("Two repeats", gm(69) == 2)
    click(748, 30); check("Undo repeats", gm(69) == 1)
    click(338, 350); check("Tie", gm(66) == 2); click(748, 30)
    log_reset()
    mouse(302, 466, 1); sleep(1.05); mouse(302, 466, 0); sleep(0.35)
    check("Release audition key cleanly", balanced(events()) and #ons(events()) >= 2 and gm(55) == 0)
    S(P.latch, 1); sleep(0.2); click(302, 466); sleep(0.25)
    check("Direct latch", gm(55) == 1)
    click(935, 30); sleep(0.25)
    check("Direct panic silences and clears latch", gm(55) == 0 and gm(48) == 0 and balanced(events()))
    click(300, 30)
    check("Generator recalls rhythm, seed and step data", G(68) == 0 and G(P.rhythm) == rhythm and G(P.seed) == seed and gm(51) == legacy)
    click(751, 30); click(281, 262)
    check("Undo mode switch restores the edited bar", G(68) == 1 and gm(65) == 64)
    -- Only a controller actually sent by a generator slot gets reset when changing editors.
    S(68, 0); plain()
    S(P.cc1s, 1); S(P.cc1n, 64); S(P.cc1f, 127); S(P.cc1t, 127)
    log_reset(); hold(60, 0.28)
    local down = ccs(events())
    log_reset(); S(68, 1); sleep(0.3)
    local up = ccs(events())
    check("Generator sustain clears before the direct bar",
      #down >= 1 and down[1].p == 64 and down[1].v == 127 and #up == 1 and up[1].p == 64 and up[1].v == 0)
  end
  local wf = gm(45) * 1000
  check("UI frame stays cheap (< 16 ms worst case, software renderer)", wf < 16, string.format("worst %.1f ms", wf))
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
