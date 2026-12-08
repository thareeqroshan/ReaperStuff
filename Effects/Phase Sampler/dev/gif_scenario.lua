-- Records frame sequences for docs GIFs. Manifest: name mx my cap per frame.
return function(E)
  local mf = assert(io.open(os.getenv("PS_GIF_MANIFEST") or "/tmp/gif/manifest.txt", "w"))
  local cur = { x = -50, y = -50, cap = 0 }
  local n = {}
  local function frame(demo, hold)
    n[demo] = (n[demo] or 0) + 1
    local name = string.format("g_%s_%03d", demo, n[demo])
    E.sleep(0.06)
    local a = E.shot(name, "Variation Maker")
    mf:write(string.format("%s %d %d %d %d\n", name, cur.x, cur.y, cur.cap, hold or 1)); mf:flush()
  end
  local function mv(x, y, cap) cur.x, cur.y, cur.cap = x, y, cap or 0; E.mouse(x, y, cap or 0) end
  local function glide(demo, x0, y0, x1, y1, cap, steps)
    for i = 0, steps do
      local t = i / steps; t = t * t * (3 - 2 * t)
      mv(math.floor(x0 + (x1 - x0) * t), math.floor(y0 + (y1 - y0) * t), cap); frame(demo)
    end
  end
  local function press(demo, x, y, cap) mv(x, y, 0); E.sleep(0.05); mv(x, y, cap or 1); frame(demo, 2) end
  local function release(demo, x, y) mv(x, y, 0); frame(demo, 3) end

  -- 1. Loading: empty plugin, then six variations land; shuffle auditions flash the tabs
  E.create(1, 1); reaper.TrackFX_SetParam(E.tr, 0, 30, 0)
  -- clear to show empty state first
  mv(-50, -50, 0); E.mouse(-50, -50, 0)
  E.click(919, 254); E.release(); cur.x, cur.y = -50, -50
  frame("load", 6)
  E.add(1, 6); frame("load", 4)
  for i = 1, 6 do E.audition(); E.sleep(0.12); frame("load", 2) end

  -- 2. Trim and fades on the waveform (slot 1 selected)
  E.param(30, 0); E.sleep(0.2)
  glide("trim", 500, 160, 24, 160, 0, 4)
  press("trim", 24, 160); glide("trim", 24, 160, 170, 160, 1, 6); release("trim", 170, 160)
  glide("trim", 170, 160, 955, 160, 0, 5)
  press("trim", 955, 160); glide("trim", 955, 160, 790, 160, 1, 6); release("trim", 790, 160)
  glide("trim", 790, 160, 171, 103, 0, 5)
  press("trim", 171, 103); glide("trim", 171, 103, 250, 103, 1, 5); release("trim", 250, 103)
  glide("trim", 250, 103, 789, 103, 0, 5)
  press("trim", 789, 103); glide("trim", 789, 103, 690, 103, 1, 5); release("trim", 690, 103)
  glide("trim", 690, 103, 40, 219, 0, 4); press("trim", 40, 219); release("trim", 40, 219)
  E.release()

  -- 3. Key Map: legacy layout, Spread roots, drag a root, pick a slot and right-click a key
  E.param(10, 5); E.param(30, 0); E.sleep(0.3)
  mv(600, 260, 0); frame("keymap", 5)
  glide("keymap", 600, 260, 876, 214, 0, 5); press("keymap", 876, 214); release("keymap", 876, 214)
  frame("keymap", 5)
  glide("keymap", 876, 214, 497, 224, 0, 6); frame("keymap", 3)
  press("keymap", 497, 224); glide("keymap", 497, 224, 400, 224, 1, 6); release("keymap", 400, 224); frame("keymap", 3)
  glide("keymap", 400, 224, 525, 254, 0, 5); press("keymap", 525, 254); release("keymap", 525, 254)
  glide("keymap", 525, 254, 720, 215, 0, 5); press("keymap", 720, 215, 2); release("keymap", 720, 215); frame("keymap", 3)
  glide("keymap", 720, 215, 300, 205, 0, 8); frame("keymap", 4)
  E.release()

  -- 4. Velocity lanes
  E.param(10, 4); E.sleep(0.3)
  glide("velocity", 40, 214, 940, 214, 0, 14); frame("velocity", 3)
  press("velocity", 400, 214); release("velocity", 400, 214); frame("velocity", 3)
  E.release()

  -- 5. Drag-to-route: Random '+' onto Cutoff, Pan and Master Pitch, then Route Mode depth + Done
  E.param(10, 0); E.sleep(0.2)
  mv(900, 380, 0); frame("route", 3)
  glide("route", 900, 380, 761, 416, 0, 5); frame("route", 2)
  press("route", 761, 416); glide("route", 761, 416, 605, 326, 1, 8); frame("route", 3); release("route", 605, 326); frame("route", 4)
  glide("route", 605, 326, 761, 416, 0, 5)
  press("route", 761, 416); glide("route", 761, 416, 381, 326, 1, 8); release("route", 381, 326); frame("route", 3)
  glide("route", 381, 326, 761, 416, 0, 5)
  press("route", 761, 416); release("route", 761, 416); frame("route", 4)
  glide("route", 761, 416, 705, 326, 0, 5)
  press("route", 705, 326); glide("route", 705, 326, 705, 296, 1, 6); release("route", 705, 296); frame("route", 3)
  glide("route", 705, 296, 821, 606, 0, 7); press("route", 821, 606); release("route", 821, 606); frame("route", 4)
  E.release()

  -- 6. Humanize: one click, then repeated hits show per-note random values
  mv(500, 380, 0); frame("humanize", 2)
  glide("humanize", 500, 380, 775, 29, 0, 6); press("humanize", 775, 29); release("humanize", 775, 29)
  for i = 1, 8 do E.audition(); E.sleep(0.15); frame("humanize", 3) end
  E.release()

  -- 7. Undo / Redo
  glide("undo", 775, 29, 605, 326, 0, 5)
  press("undo", 605, 326); glide("undo", 605, 326, 605, 370, 1, 6); release("undo", 605, 370); frame("undo", 3)
  glide("undo", 605, 370, 1005 - 1005 + 820, 326, 0, 4)
  press("undo", 820, 326); glide("undo", 820, 326, 820, 290, 1, 5); release("undo", 820, 290); frame("undo", 3)
  glide("undo", 820, 290, 642, 29, 0, 6)
  press("undo", 642, 29); release("undo", 642, 29); frame("undo", 4)
  press("undo", 642, 29); release("undo", 642, 29); frame("undo", 4)
  glide("undo", 642, 29, 693, 29, 0, 3); press("undo", 693, 29); release("undo", 693, 29); frame("undo", 5)
  E.release()

  -- 8. Type a value: Alt-click Cutoff, type 1.5k, Enter
  glide("typein", 693, 29, 605, 326, 0, 6)
  press("typein", 605, 326, 17); release("typein", 605, 326); frame("typein", 3)
  frame("typein", 8)
  E.release()
  E.mouse(-50, -50, 0); E.click(300, 560); E.release()

  -- 9. Slot strip with 16 samples: scroll, select, mute
  E.add(7, 16); E.param(30, 0); E.sleep(0.3)
  mv(300, 380, 0); frame("slots", 4)
  for i = 1, 4 do glide("slots", cur.x, cur.y, 561, 254, 0, 3); press("slots", 561, 254); release("slots", 561, 254) end
  frame("slots", 3)
  glide("slots", 561, 254, 400, 254, 0, 4); press("slots", 400, 254); release("slots", 400, 254); frame("slots", 3)
  glide("slots", 400, 254, 344, 254, 0, 3); press("slots", 344, 254); release("slots", 344, 254); frame("slots", 4)
  glide("slots", 344, 254, 30, 254, 0, 5)
  for i = 1, 4 do press("slots", 30, 254); release("slots", 30, 254) end
  frame("slots", 5)
  E.release()
end
