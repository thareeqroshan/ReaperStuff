-- UI: every view and graph renders (screenshots for review), the window keeps a usable frame rate, the linked plugin's
-- values reach the graph, and the all-lanes view selects / edits / opens lanes.
return function(T)
  local path = T.SERVICE
  local cmd = reaper.AddRemoveReaScript(true, 0, path, true)
  reaper.Main_OnCommand(cmd, 0)
  reaper.gmem_attach("WhooshLFOLink")
  -- running = it holds its owner id and its heartbeat moves (the version alone may be left over from an earlier test)
  local hb0 = reaper.gmem_read(0)
  T.wait(function() return reaper.gmem_read(1) >= 5 and reaper.gmem_read(2) > 0 and reaper.gmem_read(0) ~= hb0 end, 3)
  T.check("service v5 or later", reaper.gmem_read(1) >= 5, reaper.gmem_read(1))
  local tr = T.new_track("ui")
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local fx = T.add_lfo(tr)
  local function link(p, lane, base, scale)
    local function set(k, v) reaper.TrackFX_SetNamedConfigParm(tr, eq, "param." .. p .. "." .. k, tostring(v)) end
    set("mod.active", 1); set("mod.baseline", base); set("plink.active", 1); set("plink.effect", fx)
    set("plink.param", lane); set("plink.scale", scale); set("plink.offset", 0)
  end
  link(0, 0, 0.25, 0.6)                                   -- lane 1 -> Freq-Low Shelf
  T.wait(function() return reaper.gmem_read(31) == 1 end, 4)
  local function gs(base) local t = {} for i = 1, reaper.gmem_read(base) do t[#t + 1] = string.char(math.floor(reaper.gmem_read(base + i)) & 255) end return table.concat(t) end
  local a0, a40 = gs(T.lax(0, 0)), gs(T.lax(0, 40))
  T.check("service publishes the target's values (0 % and 100 %)", a0 ~= "" and a40 ~= "" and a0 ~= a40, a0 .. " .. " .. a40)
  T.check("service publishes the audible position", math.abs(reaper.gmem_read(45) - reaper.time_precise()) < 0.5)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- FREE
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.5)
  local function fps(dur) local f0, t0 = reaper.gmem_read(98), reaper.time_precise(); T.sleep(dur); return (reaper.gmem_read(98) - f0) / (reaper.time_precise() - t0) end
  local function away() T.ui_move(T.pos(23)) end -- the hint line: hovering it does nothing
  local f1 = fps(2)
  T.check("one-lane view keeps >= 20 fps", f1 >= 20, ("%.1f fps"):format(f1))
  away(); T.sleep(0.2)
  T.shot("ui_1_focus", "LFO Maker")
  T.ui_move(T.g(0.42, 0.5)); T.sleep(0.3)
  T.shot("ui_2_hover", "LFO Maker")
  -- more lanes in use: wave with slew (lane 2, linked), steps (lane 3), random (lane 4)
  T.lane(tr, fx, 1, 3, 15, 85, { 0, 1.5, 0, 35, 30 }); reaper.TrackFX_SetParam(tr, fx, 147, 40)
  link(2, 1, 0.5, -0.4)
  T.lane(tr, fx, 2, 4, 10, 90, { 16, 0.125, 25, 20 })
  T.lane(tr, fx, 3, 1, 20, 70, { 4, 40, 20, 60 })
  T.wait(function() return reaper.gmem_read(31) == 2 end, 4); T.sleep(0.3) -- the window has read the new link
  T.add_lane(); T.add_lane()                              -- LFOs 3 and 4 on show (LFO 2 is, it is linked)
  T.click_id(2); T.sleep(0.3)                             -- lane 3: steps
  T.ui_menu(3); T.ui_rclick(T.g(0.5, 0.4)); T.sleep(0.3)  -- triangle pattern
  T.click_id(3); T.sleep(0.3)                             -- lane 4 now in use (selected), then back to lane 2
  T.click_id(1); away(); T.sleep(0.6)
  T.shot("ui_3_focus_lanes", "LFO Maker")
  -- lane 2 is a Wave: its shape is a row of pictures (control 3: Low, High, Slew, Wave), the seed a die (control 10)
  local wx, wy = T.pos(33)
  T.ui_click(wx + 26, wy); T.sleep(0.3)
  T.check("clicking the 4th wave picture picks Saw down", reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 4) == 3, reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 4))
  T.ui_click(wx - 52, wy); T.sleep(0.3)
  T.check("clicking the 1st picks Sine again", reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 4) == 0, reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 4))
  local s0 = reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 3)
  T.click_id(40); T.sleep(0.3)
  T.check("clicking the die rolls a new seed", reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 3) ~= s0, s0 .. " -> " .. reaper.TrackFX_GetParam(tr, fx, 10 + 16 + 3))
  away(); T.sleep(0.3)
  -- envelope on lane 1: hover a point, drag it (frame rate while editing)
  T.lane(tr, fx, 0, 2, 10, 80, { 1.5, 0.5 })
  T.click_id(0); T.sleep(0.5)
  local px, py = T.g(0.75 * 0.4, 1)
  T.ui_move(px, py + 2); T.sleep(0.3)
  T.shot("ui_4_envelope_point", "LFO Maker")
  T.ui_move(px, py, 0); T.ui_move(px, py, 1)
  local f0, t0 = reaper.gmem_read(98), reaper.time_precise()
  for i = 1, 20 do T.ui_move(px + i * 3, py + i * 4, 1, 0.05) end
  local f2 = (reaper.gmem_read(98) - f0) / (reaper.time_precise() - t0)
  T.ui_move(px + 60, py + 80, 0, 0.3)
  T.check("dragging an envelope point keeps >= 20 fps", f2 >= 20, ("%.1f fps"):format(f2))
  -- steps hover
  T.click_id(2); T.sleep(0.3)
  T.ui_move(T.g(5.5 / 16, 0.5)); T.sleep(0.3)
  T.shot("ui_5_steps_hover", "LFO Maker")
  -- all lanes: the graph goes, the settings stay; click selects, double-click opens the lane
  T.click_id(20); T.sleep(0.4)
  reaper.gmem_write(19042, -1); T.sleep(0.3)
  T.check("all lanes hides the graph", reaper.gmem_read(19042) == -1)
  away(); T.sleep(0.4)
  T.shot("ui_6_all_lanes", "LFO Maker")
  local f3 = fps(2)
  T.check("all lanes keeps >= 20 fps", f3 >= 20, ("%.1f fps"):format(f3))
  T.click_id(3); T.sleep(0.3)
  T.check("click in all lanes selects the lane", T.ser(tr)[2] == 3 and reaper.gmem_read(19042) == -1, T.ser(tr)[2])
  local low0 = reaper.TrackFX_GetParam(tr, fx, 10 + 3 * 16 + 1)
  local kx, ky = T.pos(30); T.ui_move(kx, ky, 0); reaper.gmem_write(94, 1); T.sleep(0.3)
  T.check("the knobs edit the selected lane in all lanes", reaper.TrackFX_GetParam(tr, fx, 10 + 3 * 16 + 1) > low0, low0 .. " -> " .. reaper.TrackFX_GetParam(tr, fx, 10 + 3 * 16 + 1))
  local rx, ry = T.pos(1); T.ui_dclick(rx, ry); T.sleep(0.4)
  T.check("double-click opens the lane", T.ser(tr)[2] == 1 and reaper.gmem_read(19042) ~= -1)
  -- playing, lane 1 synced whoosh
  T.lane(tr, fx, 0, 0, 10, 80, { 0, 2, 0.5, 60, 40, 30, 30, 30, 50, 25 })
  reaper.TrackFX_SetParam(tr, fx, 138, 1)
  T.click_id(0)
  reaper.SetEditCurPos(0, false, false); reaper.OnPlayButton(); T.sleep(2.5)
  away(); T.sleep(0.2)
  T.shot("ui_7_playing_sync", "LFO Maker")
  local f4 = fps(2)
  T.check("while playing >= 20 fps", f4 >= 20, ("%.1f fps"):format(f4))
  -- no paging: while nothing changes the graph only scrolls (the strip is shifted, never redrawn whole); gmem 86 / 87
  -- count the main graph's full redraws / strip shifts while the test input is on
  local r0, h0 = reaper.gmem_read(86), reaper.gmem_read(87)
  T.sleep(7)
  T.check("playing scrolls on without redrawing the graph (no paging)", reaper.gmem_read(86) == r0 and reaper.gmem_read(87) > h0,
    ("%d full redraws, %d strip shifts in 7 s"):format(reaper.gmem_read(86) - r0, reaper.gmem_read(87) - h0))
  T.click_id(20); T.sleep(0.6); away(); T.sleep(0.3)
  T.shot("ui_8_all_lanes_playing", "LFO Maker")
  T.check("switching views leaves the lane's mode alone", reaper.TrackFX_GetParam(tr, fx, 10) == 0, reaper.TrackFX_GetParam(tr, fx, 10))
  T.click_id(19); T.sleep(0.2)
  -- an icon names itself when the pointer rests on it
  local mx, my = T.pos(18); T.ui_move(mx, my); T.sleep(0.8)
  T.shot("ui_9_tooltip", "LFO Maker")
  reaper.OnStopButton()
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
  reaper.Main_OnCommand(cmd, 0)
end
