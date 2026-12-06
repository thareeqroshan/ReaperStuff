-- Knob drags, through the test input like the other window tests: a vertical drag turns a knob (up = more, 220 px for
-- the whole range), Shift makes it fine (900 px), a double-click restores its default, and Undo / Redo take a drag or
-- a reset back and bring it back.
return function(T)
  local PAUSE = 1.5 -- REAPER merges FX edits made within about a second into one undo step (see t_undo)
  local P_LOW = 11  -- LFO 1's Low (%): 0..100, default 10, the first knob in the Range box (test position 30)
  local tr = T.new_track("knob")
  local fx = T.add_lfo(tr)
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.4)
  local kx, ky = T.pos(30)
  local function low() return reaper.TrackFX_GetParam(tr, fx, P_LOW) end
  local function undo() reaper.Main_OnCommand(40029, 0); T.sleep(0.5) end
  local function redo() reaper.Main_OnCommand(40030, 0); T.sleep(0.5) end
  -- press on the knob, move dy px up in steps (dur s), hold, release, then rest the pointer on the hint line
  local function drag(dy, cap, dur)
    cap = cap or 1
    local n = 8
    T.ui_move(kx, ky, cap & ~3); T.ui_move(kx, ky, cap)
    for i = 1, n do T.ui_move(kx, ky - dy * i / n, cap, (dur or 0.5) / n) end
    T.ui_move(kx, ky - dy, cap, 0.2)
    T.ui_move(kx, ky - dy, 0, 0.15)
    T.ui_move(T.pos(23)); T.sleep(PAUSE)
  end
  T.sleep(PAUSE)
  local v0 = low()
  T.check("Low starts at its default (10 %)", T.near(v0, 10), v0)

  drag(66)
  local v1 = low()
  T.check("dragging up 66 px turns the knob up 30 % (220 px = the whole range)", math.abs(v1 - (v0 + 30)) <= 1, ("%.1f -> %.1f"):format(v0, v1))
  undo()
  T.check("Undo takes the drag back", T.near(low(), v0), low())
  redo()
  T.check("Redo brings it back", T.near(low(), v1), low())
  T.sleep(PAUSE)

  drag(66, 1 | 8)
  local v2 = low()
  local d1, d2 = v1 - v0, v2 - v1
  T.check("with Shift the same drag is fine (about a quarter: 900 px = the whole range)", d2 > 0 and math.abs(d2 - 30 * 220 / 900) <= 1,
    ("%.1f -> %.1f (+%.1f, without Shift +%.1f)"):format(v1, v2, d2, d1))
  undo()
  T.check("Undo takes the fine drag back", T.near(low(), v1), low())
  redo(); T.sleep(PAUSE)

  drag(-44)
  local v3 = low()
  T.check("dragging down turns it down (44 px = 20 %)", math.abs(v3 - (v2 - 20)) <= 1, ("%.1f -> %.1f"):format(v2, v3))

  drag(110, 1, 2.5)
  local v4 = low()
  T.check("a slow drag (2.5 s) turns it too (110 px = 50 %)", math.abs(v4 - (v3 + 50)) <= 1, ("%.1f -> %.1f"):format(v3, v4))
  undo()
  T.check("Undo takes a slow drag back in one step", T.near(low(), v3), ("%.1f, before the drag %.1f"):format(low(), v3))
  redo(); T.sleep(PAUSE)

  T.ui_dclick(kx, ky); T.ui_move(T.pos(23)); T.sleep(PAUSE)
  T.check("double-click restores the default", T.near(low(), 10), ("%.1f -> %.1f"):format(v4, low()))
  undo()
  T.check("Undo takes the reset back", T.near(low(), v4), low())
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
