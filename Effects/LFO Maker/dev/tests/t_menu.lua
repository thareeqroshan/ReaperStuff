-- Menus are drawn inside the window (REAPER's own pop-up menus are modal: the window stopped drawing and the waveforms
-- stopped moving while one was open). While one is open the waveform keeps moving; clicking an item picks it, a greyed
-- item does nothing, a click outside closes it without reaching what is under it, Esc closes it, and a submenu opens
-- beside its name. The Modulate LFO panel is tested in t_mod. Test positions: 189 the menu, 190 + i its item i.
return function(T)
  local path = T.SERVICE
  local cmd = reaper.AddRemoveReaScript(true, 0, path, true)
  local started = reaper.GetToggleCommandState(cmd) ~= 1
  if started then reaper.Main_OnCommand(cmd, 0) end
  reaper.gmem_attach("WhooshLFOLink")
  T.wait(function() return reaper.gmem_read(1) >= 3 end, 3)
  local tr = T.new_track("menu")
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0)                         -- Free: live
  T.lane(tr, fx, 0, 3, 10, 90, { 0, 1, 0, 50 })                 -- a 1 Hz sine
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.0)
  local function shown() return T.pos(189) > 0 end
  -- the LFO menu (right-click an LFO): Copy, Paste (greyed: nothing copied), New seed, Reset, -, Remove (greyed: one LFO)
  T.ui_menu(-1); T.ui_rclick(T.pos(0)); T.sleep(0.4)
  T.check("right-clicking an LFO shows its menu inside the window", shown(), T.pos(189))
  local f0, vals, t1 = reaper.gmem_read(98), {}, reaper.time_precise() + 1.0
  repeat vals[("%.3f"):format(reaper.gmem_read(84))] = true; T.sleep(0.03) until reaper.time_precise() >= t1
  local nv = 0 for _ in pairs(vals) do nv = nv + 1 end
  local fr = reaper.gmem_read(98) - f0
  T.check("while it is open the window keeps drawing and the waveform keeps moving", fr >= 15 and nv >= 10, ("%d frames, %d values in 1 s"):format(fr, nv))
  T.ui_move(T.pos(192)); T.sleep(0.3)
  T.shot("menu_lfo", "LFO Maker")
  T.ui_click(T.pos(191)); T.sleep(0.3)                          -- Paste into LFO 1: greyed
  T.check("a greyed item does nothing (the menu stays open)", shown())
  local seed = reaper.TrackFX_GetParam(tr, fx, 13)
  T.ui_click(T.pos(192)); T.sleep(0.4)                          -- New seed
  local seed2 = reaper.TrackFX_GetParam(tr, fx, 13)
  T.check("clicking New seed rolls a new seed and closes the menu", seed2 ~= seed and not shown(), seed .. " -> " .. seed2)
  -- a click outside closes it, and doesn't reach what is under it (Add LFO)
  T.ui_menu(-1); T.ui_rclick(T.pos(0)); T.sleep(0.3)
  T.click_id(24); T.sleep(0.4)
  T.check("a click outside closes the menu without reaching what is under it (no LFO added)", not shown() and T.pos(1) == -1, T.pos(1))
  T.ui_menu(-1); T.ui_rclick(T.pos(0)); T.sleep(0.3)
  T.key(27); T.sleep(0.3)
  T.check("Esc closes the menu", not shown(), T.pos(189))
  -- the envelope menu: shapes, then Load preset (a submenu: the presets, or a greyed placeholder) and Save as preset
  T.click_id(12); T.sleep(0.4)                                  -- Envelope
  T.ui_menu(-1); T.ui_rclick(T.g(0.89, 0.95)); T.sleep(0.4)
  T.check("right-clicking the envelope shows its menu in the window", shown(), T.menu_text():sub(1, 40))
  T.ui_move(T.pos(199)); T.sleep(0.3)                           -- Load preset (item 9)
  T.check("pointing at Load preset opens its submenu beside the menu", T.pos(200) > 0, T.pos(199) .. " / " .. T.pos(200))
  T.shot("menu_envelope", "LFO Maker")
  T.ui_click(T.pos(191)); T.sleep(0.4)                          -- Rise
  local e = T.env(T.ser(tr), 0)
  T.check("clicking Rise sets the envelope to Rise", e[0] == 2 and T.near(e[4], 1) and T.near(e[5], 1) and not shown(), ("%s points"):format(e[0]))
  T.ui_off()
  if started then reaper.Main_OnCommand(cmd, 0) end
end
