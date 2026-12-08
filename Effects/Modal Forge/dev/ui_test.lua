-- @noindex
-- Resonance Maker UI regression: drives the @gfx through the mouse test hook (gmem[90..93], logical
-- 980x620 px), checks the parameters each gesture should change, and takes screenshots.
--   reaper-sandbox --script "Effects/Modal Forge/dev/ui_test.lua" --shots-dir /tmp/rmui --sheet sheet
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
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\nResonance Maker\n"); f:close()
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
  reaper.gmem_attach("tRoshanModalForge")
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx", false, -1)
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(1.0)
  local inst = reaper.TrackFX_GetParam(tr, fx, 19)
  reaper.gmem_write(9, inst); reaper.gmem_write(23, inst)
  local function G(i) return (reaper.TrackFX_GetParam(tr, fx, i)) end
  local function S(i, v) reaper.TrackFX_SetParam(tr, fx, i, v) end
  local function gm(i) return reaper.gmem_read(i) end
  local function mouse(x, y, cap)
    reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1)
  end
  local function click(x, y, cap)
    mouse(x, y, 0); sleep(0.15); mouse(x, y, cap or 1); sleep(0.15); mouse(x, y, 0); sleep(0.2)
  end
  local function drag(x0, y0, x1, y1, cap, steps)
    mouse(x0, y0, 0); sleep(0.15); mouse(x0, y0, cap or 1); sleep(0.12)
    for i = 1, steps or 8 do
      mouse(math.floor(x0 + (x1 - x0) * i / (steps or 8)), math.floor(y0 + (y1 - y0) * i / (steps or 8)), cap or 1); sleep(0.05)
    end
    mouse(x1, y1, 0); sleep(0.6)
  end
  local function near(a, b, tol) return math.abs(a - b) <= (tol or 0.02) end

  mouse(-50, -50, 0); sleep(0.4)
  log("undo at start " .. gm(40) .. " size " .. G(24) .. " shape " .. G(23))
  shot("01_default")

  -- Shape strip (7 cells of 304/7 px from x=656): String, then Drum, then drag between Plate and Shell
  click(938, 119)
  check("String cell turns the string fully on", near(G(25), 100, 0.5) and near(G(23), 5), string.format("string=%.1f shape=%.3f", G(25), G(23)))
  click(851, 119)
  log("undo after shape click " .. gm(40) .. " size " .. G(24))
  check("Shape cell click sets Drum and turns the string off", near(G(23), 4) and near(G(25), 0, 0.5), string.format("shape=%.3f string=%.1f", G(23), G(25)))
  drag(760, 119, 785, 119, 1, 6)
  log("undo after shape drag " .. gm(40) .. " size " .. G(24))
  local sh = G(23)
  check("Shape drag blends between shapes", sh > 2.05 and sh < 2.95, string.format("shape=%.3f", sh))
  mouse(-50, -50, 0); sleep(0.2)
  check("Shape edits become undo steps", gm(40) >= 2, "undo=" .. gm(40))

  -- Size: click near the right end
  click(660 + math.floor(296 * 0.85), 167)
  local sz = G(24)
  sleep(0.3); log("undo after size click " .. gm(40))
  check("Size slider jumps to the click", near(sz, 70, 3), string.format("size=%.1f", sz))
  reaper.gmem_write(11, 0); reaper.gmem_write(21, 0.4); reaper.gmem_write(20, 0.9); sleep(0.3)
  mouse(-50, -50, 0); sleep(0.2)
  shot("02_drum_large_struck")

  -- Undo / redo through the header buttons
  local n0 = gm(40)
  click(663, 30)
  check("Undo reverts Size", near(G(24), 0, 0.5), string.format("size=%.1f undo=%d", G(24), gm(40)))
  click(713, 30)
  check("Redo restores Size", near(G(24), sz, 0.5), string.format("size=%.1f", G(24)))
  check("Undo count is stable after undo+redo", gm(40) == n0, string.format("%d vs %d", gm(40), n0))

  -- Strike taps are auditions, not edits
  local sc0, u0 = gm(13), gm(40)
  click(120, 160); click(250, 260)
  check("Surface taps strike", gm(13) >= sc0 + 2, string.format("strikes %d -> %d", sc0, gm(13)))
  check("Surface taps add no undo steps", gm(40) == u0, string.format("undo %d -> %d", u0, gm(40)))

  -- A/B: B starts as a copy; change B, back to A keeps A
  local szA = G(24)
  click(785, 30)
  check("A/B switches to B", gm(42) == 1, "ab=" .. gm(42))
  click(660 + math.floor(296 * 0.15), 167)
  local szB = G(24)
  click(759, 30)
  check("A recalls its own Size", near(G(24), szA, 0.5), string.format("A=%.1f now=%.1f", szA, G(24)))
  click(785, 30)
  check("B recalls its own Size", near(G(24), szB, 0.5), string.format("B=%.1f now=%.1f", szB, G(24)))
  click(759, 30)

  -- Play mode: Strike | Bow segmented control in the Exciter header
  click(930, 383)
  check("Bow cell switches Play Mode to Bow", near(G(28), 1), string.format("mode=%.0f", G(28)))
  click(870, 383)
  check("Strike cell switches Play Mode back", near(G(28), 0), string.format("mode=%.0f", G(28)))

  -- Corner material menu
  click(444, 100)
  check("Corner chip opens the material menu", gm(43) == 10, "dd=" .. gm(43))
  mouse(444, 118 + 11 + 22 * 9, 0); sleep(0.3)
  shot("03_material_menu")
  click(444, 118 + 11 + 22 * 9)
  check("Menu item sets corner A to Bronze Bell", math.floor(G(13) + 0.5) == 9, string.format("A=%.0f", G(13)))
  check("Menu closes after a pick", gm(43) == 0, "dd=" .. gm(43))

  -- Sculpt the partials, then Flat
  drag(41, 440, 300, 540, 1, 14)
  mouse(200, 500, 0); sleep(0.3)
  shot("04_sculpted_hover")
  local un = gm(40)
  click(603, 383)
  check("Flat is one undo step", gm(40) == un + 1, string.format("undo %d -> %d", un, gm(40)))

  -- Hover help and typed entry field
  mouse(690, 234, 0); sleep(0.3)
  shot("05_knob_hover")
  click(690, 234, 17)
  sleep(0.2)
  shot("06_typed_entry")
  reaper.gmem_write(90, 0); sleep(0.2)

  click(400, 600) -- close the typed field (a click outside commits it)
  -- Inspire, then undo it: the corner and the Inspired material come back
  local corner_before = {}
  for i = 13, 16 do corner_before[#corner_before + 1] = math.floor(G(i) + 0.5) end
  local ic = gm(33)
  click(850, 30); sleep(0.6)
  check("Inspire rolls a material", gm(33) > ic, string.format("inspire %d -> %d", ic, gm(33)))
  mouse(-50, -50, 0); sleep(0.5)
  click(663, 30); sleep(0.4)
  local same = true
  for i = 13, 16 do if math.floor(G(i) + 0.5) ~= corner_before[i - 12] then same = false end end
  check("Undo after Inspire restores the corners", same, "")
  mouse(-50, -50, 0); sleep(0.3)
  shot("07_after_undo")
  -- Tube + small, struck
  S(23, 5); S(24, -60); sleep(0.3)
  reaper.gmem_write(21, 0.5); reaper.gmem_write(20, 0.8); sleep(0.25)
  shot("08_tube_small")
  reaper.gmem_write(90, 0)
  -- frame cost while ringing (the Chladni field and partials are redrawn every frame)
  reaper.gmem_write(45, 0)
  for _ = 1, 6 do reaper.gmem_write(21, 0.5); reaper.gmem_write(20, 1); sleep(0.25) end
  local worst = gm(45) * 1000
  check("UI frame stays cheap while ringing (< 12 ms worst case, software renderer)", worst < 12, string.format("worst %.1f ms", worst))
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
