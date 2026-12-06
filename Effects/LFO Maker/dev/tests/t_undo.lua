-- Does Undo (Ctrl+Z) restore envelope / step edits (@serialize data) made in the window? Edits go through the
-- window's own code paths (click adds a point, drag moves it, shape menu, step painting), each ending in commit().
-- REAPER merges FX edits made within about a second into one undo step (it saves the step's state once that
-- second has passed), so the test pauses like a person would after each edit.
return function(T)
  local PAUSE = 1.5
  local tr = T.new_track("undo")
  local fx = T.add_lfo(tr)
  T.lane(tr, fx, 0, 2, 10, 80, { 2 }) -- lane 1 -> Envelope, 2 s loop, no gap
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.4)
  local function st() return T.ser(tr, fx) end
  local _, s0 = st()
  local e0 = reaper.TrackFX_GetParam(tr, fx, 9)
  T.ui_click(T.g(0.31, 0.65)); T.sleep(PAUSE) -- empty spot in the envelope graph: adds a point
  local v1, s1 = st()
  local e1 = reaper.TrackFX_GetParam(tr, fx, 9)
  T.check("click adds an envelope point", s1 ~= s0 and T.env(v1, 0)[0] == 4, "points " .. tostring(T.env(v1, 0)[0]))
  T.check("commit() bumps Edit count", e1 == e0 + 1, e0 .. " -> " .. e1)
  reaper.Main_OnCommand(40029, 0); T.sleep(0.5) -- Edit: Undo
  local _, s2 = st()
  T.check("Undo restores the envelope", s2 == s0, s2 == s1 and "still the edited envelope" or "")
  T.check("Undo restores Edit count", reaper.TrackFX_GetParam(tr, fx, 9) == e0)
  reaper.Main_OnCommand(40030, 0); T.sleep(0.5) -- Edit: Redo
  local v3, s3 = st()
  T.check("Redo brings the point back", s3 == s1, "points " .. tostring(T.env(v3, 0)[0]))
  -- drag the new point down, undo just the drag
  local ax, ay = T.g(0.31, 0.65); local bx_, by_ = T.g(0.31, 0.27); T.ui_drag(ax, ay, bx_, by_); T.sleep(PAUSE)
  local _, s4 = st()
  T.check("drag moves the point", s4 ~= s3)
  reaper.Main_OnCommand(40029, 0); T.sleep(0.5)
  T.check("Undo after a drag returns to before the drag", select(2, st()) == s3)
  -- shape from the right-click menu (2 = Rise)
  T.ui_menu(2); T.ui_rclick(T.g(0.89, 0.95)); T.sleep(PAUSE)
  local v5 = st()
  T.check("menu shape Rise", T.env(v5, 0)[0] == 2 and T.near(T.env(v5, 0)[5], 1), T.env(v5, 0)[0])
  reaper.Main_OnCommand(40029, 0); T.sleep(0.5)
  T.check("Undo after a menu shape", select(2, st()) == s3)
  -- step painting
  T.lane(tr, fx, 0, 4, 10, 80, { 8, 0.25 }); T.sleep(0.3)
  local _, q0 = st()
  T.ui_click(T.g(0.5 / 8, 0.98)); T.sleep(PAUSE) -- step 1 to ~98 %
  local vq, q1 = st()
  T.check("click sets step 1", q1 ~= q0 and T.seq(vq, 0)[0] > 0.9, T.seq(vq, 0)[0])
  reaper.Main_OnCommand(40029, 0); T.sleep(0.5)
  T.check("Undo restores the steps", select(2, st()) == q0)
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
end
