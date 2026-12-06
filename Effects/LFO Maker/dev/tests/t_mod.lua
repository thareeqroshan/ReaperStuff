-- Modulation between LFOs: LFO 1 changes LFO 2's offset, depth and rate (in the audio and in what the window shows);
-- the Destinations panel's Modulate LFO panel (in the window, the waveforms keep moving), the row's amount / mute / remove, the chip on LFO 2's graph; a source
-- that is off doesn't modulate; removing an LFO drops what followed it; "New LFO" adds a modulated one.
return function(T)
  local tr = T.new_track("mod")
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- Free
  local function ms(L, k) return 163 + L * 3 + k end -- param index: lane L's modulator for k (0 rate, 1 depth, 2 offset)
  local function ma(L, k) return 187 + L * 3 + k end -- its amount (%)
  local function out(L) return reaper.TrackFX_GetParam(tr, fx, L) end
  local function settle(L, v, tol) return T.wait(function() return math.abs(out(L) - v) < (tol or 0.01) end, 2) end
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.8)
  T.add_lane()
  -- LFO 1 steady at 50 %, LFO 2 steady at 30 % (Wave, Low = High)
  T.lane(tr, fx, 0, 3, 50, 50, { 0, 1, 0, 50 })
  T.lane(tr, fx, 1, 3, 30, 30, { 0, 1, 0, 50 })
  T.click_id(0); T.sleep(0.4)
  -- 1: Modulate LFO opens a panel in the window: LFO 2's row, then New LFO (toggles 160 + row*3 + k)
  T.click_id(71); T.sleep(0.4)
  T.check("Modulate LFO opens a panel in the window: LFO 2 and New LFO, each with Rate / Depth / Offset",
    T.pos(159) > 0 and T.pos(160) > 0 and T.pos(165) > 0 and T.pos(166) == -1, T.pos(159) .. " " .. T.pos(165) .. " " .. T.pos(166))
  local f0 = reaper.gmem_read(98); T.sleep(1.0)
  T.check("while it is open the window keeps drawing", reaper.gmem_read(98) - f0 >= 15, (reaper.gmem_read(98) - f0) .. " frames in 1 s")
  T.click_id(162); T.sleep(0.4)                                -- LFO 2 > Offset
  T.check("LFO 2 > Offset: LFO 2's offset follows LFO 1, +50 %", T.near(reaper.TrackFX_GetParam(tr, fx, ms(1, 2)), 1) and T.near(reaper.TrackFX_GetParam(tr, fx, ma(1, 2)), 50),
    reaper.TrackFX_GetParam(tr, fx, ms(1, 2)) .. " / " .. reaper.TrackFX_GetParam(tr, fx, ma(1, 2)))
  T.ui_move(T.pos(161)); T.sleep(0.3)
  T.shot("mod_panel", "LFO Maker")
  T.click_id(161); T.sleep(0.3); T.click_id(161); T.sleep(0.3) -- Depth on, then off again
  T.check("the panel stays open; a toggle clicked again turns off", T.pos(159) > 0 and reaper.TrackFX_GetParam(tr, fx, ms(1, 1)) == 0 and reaper.TrackFX_GetParam(tr, fx, ms(1, 2)) == 1,
    reaper.TrackFX_GetParam(tr, fx, ms(1, 1)))
  local sl0 = reaper.TrackFX_GetParam(tr, fx, 8)
  T.click_id(17); T.sleep(0.3)                                 -- Timeline, outside the panel: the click only closes it
  T.check("a click outside closes it without reaching what is under it", T.pos(159) == -1 and reaper.TrackFX_GetParam(tr, fx, 8) == sl0, T.pos(159))
  T.check("LFO 2 = 30 % + 50 % x LFO 1 (50 %) = 55 %", settle(1, 0.55), out(1))
  -- the row in LFO 1's Destinations (after a note row when the link service isn't running)
  local vi
  for i = 0, 3 do if not vi and T.pos(101 + i * 4) > 0 then vi = i end end
  T.check("LFO 1's Destinations shows the modulation as a row", vi ~= nil, tostring(vi))
  vi = vi or 0
  T.ui_move(T.pos(101 + vi * 4)); T.sleep(0.3)
  T.shot("mod_rows", "LFO Maker")
  local ax, ay = T.pos(101 + vi * 4)
  T.ui_drag(ax, ay, ax - 1000, ay, 8); T.sleep(0.3)
  T.check("dragging Amount to the left end: -100 %, LFO 2 = 30 % - 50 % = 0", T.near(reaper.TrackFX_GetParam(tr, fx, ma(1, 2)), -100) and settle(1, 0),
    reaper.TrackFX_GetParam(tr, fx, ma(1, 2)) .. " / " .. out(1))
  T.ui_dclick(ax, ay); T.sleep(0.3)
  T.check("double-click: back to the default +50 %", T.near(reaper.TrackFX_GetParam(tr, fx, ma(1, 2)), 50) and settle(1, 0.55), out(1))
  T.click_id(100 + vi * 4); T.sleep(0.3)
  T.check("mute: LFO 2 runs as if unmodulated (30 %)", reaper.TrackFX_GetParam(tr, fx, ms(1, 2)) < 0 and settle(1, 0.3), out(1))
  T.click_id(100 + vi * 4); T.sleep(0.3)
  T.check("unmute: modulated again", reaper.TrackFX_GetParam(tr, fx, ms(1, 2)) == 1 and settle(1, 0.55), out(1))
  reaper.TrackFX_SetParam(tr, fx, 154, 0)
  T.check("LFO 1 off: it doesn't modulate (LFO 2 back to 30 %)", settle(1, 0.3), out(1))
  reaper.TrackFX_SetParam(tr, fx, 154, 1)
  settle(1, 0.55)
  -- 2: the chip on LFO 2's graph; the window shows the modulated value
  T.click_id(1); T.sleep(0.6)
  T.check("LFO 2's graph shows what modulates it", T.pos(52) > 0, T.pos(52))
  local w = reaper.gmem_read(84)
  T.check("the window shows LFO 2 modulated (55 %)", math.abs(w - 0.55) < 0.01, w)
  -- LFO 1 a 1 Hz sine 20..80 %: LFO 2 (steady itself) now moves, in the audio and in the window
  T.lane(tr, fx, 0, 3, 20, 80, { 0, 1, 0, 50 }); T.sleep(0.6)
  local s = T.sample(tr, fx, { 1 }, 1.2)[1]
  local wmin, wmax = 1, 0
  local t1 = reaper.time_precise() + 1.2
  repeat local v = reaper.gmem_read(84) if v >= 0 then wmin = math.min(wmin, v); wmax = math.max(wmax, v) end T.sleep(0.02) until reaper.time_precise() >= t1
  T.check("audio: LFO 2 follows LFO 1 (40 % .. 70 %)", s.min > 0.385 and s.min < 0.43 and s.max > 0.67 and s.max < 0.715, ("%.3f .. %.3f"):format(s.min, s.max))
  T.check("window: the same", wmin > 0.385 and wmin < 0.43 and wmax > 0.67 and wmax < 0.715, ("%.3f .. %.3f"):format(wmin, wmax))
  T.ui_move(T.pos(52)); T.sleep(0.4)
  T.shot("mod_chip", "LFO Maker")
  T.click_id(52); T.sleep(0.4)
  T.check("clicking the chip opens LFO 1", T.ser(tr)[2] == 0 and T.pos(52) == -1, T.ser(tr)[2])
  -- 3: depth: LFO 2 a 2 Hz sine 20..80 %, its movement scaled by LFO 1 (steady at 0 % / 100 %)
  reaper.TrackFX_SetParam(tr, fx, ms(1, 2), 0)
  reaper.TrackFX_SetParam(tr, fx, ms(1, 1), 1); reaper.TrackFX_SetParam(tr, fx, ma(1, 1), 100)
  T.lane(tr, fx, 1, 3, 20, 80, { 0, 2, 0, 50 })
  T.lane(tr, fx, 0, 3, 0, 0, { 0, 1, 0, 50 }); T.sleep(0.4)
  s = T.sample(tr, fx, { 1 }, 0.8)[1]
  T.check("depth +100 % with LFO 1 at 0: LFO 2 rests at its Low (20 %)", s.max - s.min < 0.005 and math.abs(s.min - 0.2) < 0.005, ("%.3f .. %.3f"):format(s.min, s.max))
  T.lane(tr, fx, 0, 3, 100, 100, { 0, 1, 0, 50 }); T.sleep(0.4)
  s = T.sample(tr, fx, { 1 }, 0.8)[1]
  T.check("and with LFO 1 at 100 %: all of its movement", s.min < 0.25 and s.max > 0.75, ("%.3f .. %.3f"):format(s.min, s.max))
  -- 4: rate: LFO 2 a 1 Hz saw, LFO 1 steady at 100 %; +33.3 % = 2 x faster, -33.3 % = 2 x slower
  reaper.TrackFX_SetParam(tr, fx, ms(1, 1), 0)
  T.lane(tr, fx, 1, 3, 0, 100, { 2, 1, 0, 50 })
  local function wraps(dur)
    local n, last = 0, nil
    local t2 = reaper.time_precise() + dur
    repeat local v = out(1) if last and last - v > 0.5 then n = n + 1 end last = v T.sleep(0.01) until reaper.time_precise() >= t2
    return n
  end
  T.sleep(0.3)
  local n0 = wraps(4)
  reaper.TrackFX_SetParam(tr, fx, ms(1, 0), 1); reaper.TrackFX_SetParam(tr, fx, ma(1, 0), 100 / 3); T.sleep(0.3)
  local n1 = wraps(4)
  reaper.TrackFX_SetParam(tr, fx, ma(1, 0), -100 / 3); T.sleep(0.3)
  local n2 = wraps(4)
  T.check("rate: 1 Hz alone, 2 Hz at +33 %, 0.5 Hz at -33 % (cycles in 4 s)", n0 >= 3 and n0 <= 5 and n1 >= 7 and n1 <= 9 and n2 >= 1 and n2 <= 3, n0 .. " / " .. n1 .. " / " .. n2)
  -- 5: stopped on the timeline: the preview is computed with the modulation
  reaper.TrackFX_SetParam(tr, fx, ma(1, 0), 50)
  T.lane(tr, fx, 0, 3, 0, 100, { 0, 0.25, 0, 50 })
  reaper.TrackFX_SetParam(tr, fx, ms(1, 2), 1); reaper.TrackFX_SetParam(tr, fx, ma(1, 2), -40)
  reaper.TrackFX_SetParam(tr, fx, 8, 1)
  reaper.SetEditCurPos(1.3, false, false)
  T.click_id(1); T.sleep(0.8)
  T.check("stopped on the timeline: LFO 2's preview starts where the audio waits (modulated)", math.abs(reaper.gmem_read(83) - out(1)) < 0.005,
    ("%.4f / %.4f"):format(reaper.gmem_read(83), out(1)))
  T.shot("mod_preview", "LFO Maker")
  T.click_id(20); T.sleep(0.8)
  T.shot("mod_all", "LFO Maker")
  T.click_id(19); T.sleep(0.3)
  reaper.TrackFX_SetParam(tr, fx, 8, 0)
  -- 6: removing LFO 1 drops what followed it; New LFO adds one modulated by the selected LFO
  T.ui_menu(5); T.ui_rclick(T.pos(0)); T.sleep(0.4)
  local left = {}
  for L = 0, 7 do for k = 0, 2 do local v = reaper.TrackFX_GetParam(tr, fx, ms(L, k)) if v ~= 0 then left[#left + 1] = ("L%d k%d = %s"):format(L + 1, k, v) end end end
  T.check("removing LFO 1 drops every modulation from it", #left == 0 and T.pos(0) == -1, table.concat(left, ", ") .. " pos " .. T.pos(0))
  T.click_id(1); T.sleep(0.3)
  T.click_id(71); T.sleep(0.4)
  T.click_id(161); T.sleep(0.4)                                -- New LFO > Depth (LFO 2 is the only one left)
  T.check("Modulate LFO > New LFO > Depth: LFO 1 comes back, its depth following LFO 2", T.pos(0) > 0 and reaper.TrackFX_GetParam(tr, fx, ms(0, 1)) == 2
    and T.near(reaper.TrackFX_GetParam(tr, fx, ma(0, 1)), 100), reaper.TrackFX_GetParam(tr, fx, ms(0, 1)))
  T.check("it joins the panel as a row, above New LFO", T.pos(161) > 0 and T.pos(164) > 0, T.pos(164))
  T.key(27); T.sleep(0.3)
  T.check("Esc closes the panel", T.pos(159) == -1, T.pos(159))
  T.ui_off()
end
