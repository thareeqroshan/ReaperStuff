-- Undo / redo across two window edits: A (click adds a point), B (drag it), then undo, undo, redo, redo.
-- Also a knob nudge (wheel) for comparison.
return function(T)
  local tr = T.new_track("undo2")
  local fx = T.add_lfo(tr)
  T.lane(tr, fx, 0, 2, 10, 80, { 2 })
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.4)
  local function st() return select(2, T.ser(tr, fx)) end
  local function ec() return reaper.TrackFX_GetParam(tr, fx, 9) end
  local s0 = st()
  T.ui_click(T.g(0.31, 0.65)); T.sleep(1.5)
  local sA = st()
  local ax, ay = T.g(0.31, 0.65); local bx_, by_ = T.g(0.345, 0.31); T.ui_drag(ax, ay, bx_, by_); T.sleep(1.5)
  local sB = st()
  T.check("A and B are different edits", s0 ~= sA and sA ~= sB, "edit count " .. ec())
  local function name(s) return s == s0 and "s0" or s == sA and "sA" or s == sB and "sB" or "other" end
  local seq = {}
  reaper.Main_OnCommand(40029, 0); T.sleep(0.4); seq[1] = name(st()) .. "/" .. ec()
  reaper.Main_OnCommand(40029, 0); T.sleep(0.4); seq[2] = name(st()) .. "/" .. ec()
  reaper.Main_OnCommand(40030, 0); T.sleep(0.4); seq[3] = name(st()) .. "/" .. ec()
  reaper.Main_OnCommand(40030, 0); T.sleep(0.4); seq[4] = name(st()) .. "/" .. ec()
  local got = table.concat(seq, " ")
  T.check("undo, undo, redo, redo = sA s0 sA sB", seq[1]:match("^sA") and seq[2]:match("^s0") and seq[3]:match("^sA") and seq[4]:match("^sB"), got)
  -- knob: wheel over the LOW knob (RANGE panel, first knob) nudges Low; undo / redo
  local low0 = reaper.TrackFX_GetParam(tr, fx, 11)
  local kx, ky = T.pos(30); T.ui_move(kx, ky, 0); reaper.gmem_write(94, 1); T.sleep(1.5)
  local low1 = reaper.TrackFX_GetParam(tr, fx, 11)
  reaper.Main_OnCommand(40029, 0); T.sleep(0.4)
  local low2 = reaper.TrackFX_GetParam(tr, fx, 11)
  reaper.Main_OnCommand(40030, 0); T.sleep(0.4)
  local low3 = reaper.TrackFX_GetParam(tr, fx, 11)
  T.check("knob nudge: undo / redo", low1 ~= low0 and low2 == low0 and low3 == low1, ("%.1f -> %.1f, undo %.1f, redo %.1f"):format(low0, low1, low2, low3))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
