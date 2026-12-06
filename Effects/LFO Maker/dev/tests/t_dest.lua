-- Destinations: a new LFO Maker shows one LFO and Add LFO shows the next; an LFO turns off (output 0) and on; one
-- LFO drives several parameters, added from the touched knob in one click or by learning the next knob moved; each
-- has depth, base, mute and remove; removing an LFO unlinks what it drove (link service v5).
return function(T)
  local path = T.SERVICE
  local cmd = reaper.AddRemoveReaScript(true, 0, path, true)
  reaper.Main_OnCommand(cmd, 0)
  reaper.gmem_attach("WhooshLFOLink")
  T.wait(function() return reaper.gmem_read(1) >= 5 end, 3)
  T.check("service v5 or later", reaper.gmem_read(1) >= 5, reaper.gmem_read(1))
  local tr = T.new_track("dest")
  local eq = reaper.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- FREE
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.0)
  T.check("a new LFO Maker shows one LFO", T.pos(0) > 0 and T.pos(1) == -1, T.pos(1))
  T.add_lane()
  T.check("Add LFO shows LFO 2 and selects it", T.pos(1) > 0 and T.ser(tr)[2] == 1)
  -- off and on (the row's switch, then the top bar's)
  T.click_id(81); T.sleep(0.3)
  local s = T.sample(tr, fx, { 1 }, 0.6)[1]
  T.check("the switch turns LFO 2 off: its output stays at 0", reaper.TrackFX_GetParam(tr, fx, 155) == 0 and s.changes == 0 and s.max == 0,
    ("on %s, %d changes, max %.3f"):format(reaper.TrackFX_GetParam(tr, fx, 155), s.changes, s.max))
  T.click_id(25); T.sleep(0.3)
  s = T.sample(tr, fx, { 1 }, 0.6)[1]
  T.check("and the top bar's On turns it back on", reaper.TrackFX_GetParam(tr, fx, 155) == 1 and s.changes > 3, s.changes .. " changes")
  -- destinations of LFO 1
  T.click_id(0); T.sleep(0.3)
  local ti = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") - 1
  local function touch(p) -- what the link service publishes when a plugin knob is moved
    local _, pn = reaper.TrackFX_GetParamName(tr, eq, p)
    for i = 1, #pn do reaper.gmem_write(99 + i, pn:byte(i)) end
    reaper.gmem_write(15, #pn); reaper.gmem_write(11, ti); reaper.gmem_write(12, eq); reaper.gmem_write(13, p); reaper.gmem_write(10, 1)
    reaper.gmem_write(14, reaper.gmem_read(14) + 1)
  end
  local function n() return reaper.gmem_read(31) end
  local function lane(i) return reaper.gmem_read(T.le(i) + 250) end
  touch(0); T.sleep(0.3)
  T.click_id(70)
  T.check("one click adds the touched knob to LFO 1", T.wait(function() return n() == 1 end, 3) and lane(0) == 0, n() .. " links")
  T.sleep(0.4)
  T.click_id(70); T.sleep(0.3) -- that knob is already here: the button now learns
  touch(3)
  T.check("Add parameter learns the next knob moved: two parameters on LFO 1", T.wait(function() return n() == 2 end, 3) and lane(0) == 0 and lane(1) == 0,
    n() .. " links, lanes " .. lane(0) .. " " .. lane(1))
  T.sleep(0.6)
  local p0 = math.floor(reaper.gmem_read(T.le(0) + 3) + 0.5)
  local function cfg(k) local _, v = reaper.TrackFX_GetNamedConfigParm(tr, eq, "param." .. p0 .. "." .. k); return v end
  local dx, dy = T.pos(101)
  T.ui_drag(dx, dy, dx + 1000, dy, 8); T.sleep(0.5)
  T.check("dragging Depth to the right end: +100%", math.abs((tonumber(cfg("plink.scale")) or 0) - 1) < 0.001, cfg("plink.scale"))
  T.ui_drag(dx, dy, dx - 1000, dy, 8); T.sleep(0.5)
  T.check("and to the left end: -100% (the other way)", math.abs((tonumber(cfg("plink.scale")) or 0) + 1) < 0.001, cfg("plink.scale"))
  T.ui_drag(dx, dy, dx + 1000, dy, 8); T.sleep(0.3)
  local bx, by = T.pos(102)
  T.ui_drag(bx, by, bx - 1000, by, 8); T.sleep(0.5)
  T.check("dragging Base to the left end: base 0", (tonumber(cfg("mod.baseline")) or 1) < 0.001, cfg("mod.baseline"))
  T.ui_click(bx, by); T.sleep(0.5)
  T.check("clicking the middle of Base: base 50%", math.abs((tonumber(cfg("mod.baseline")) or 0) - 0.5) < 0.02, cfg("mod.baseline"))
  T.click_id(100); T.sleep(0.6)
  s = T.sample(tr, eq, { p0 }, 0.6)[1]
  T.check("mute: the parameter rests at its base (depth 0, its depth kept)", cfg("plink.scale") == "0" and s.changes == 0 and math.abs(s.min - 0.5) < 0.02
    and math.abs(reaper.gmem_read(T.le(0) + 4) - 1) < 0.001, ("scale %s, %d changes, %.3f, shown depth %.2f"):format(cfg("plink.scale"), s.changes, s.min, reaper.gmem_read(T.le(0) + 4)))
  T.click_id(100); T.sleep(0.6)
  s = T.sample(tr, eq, { p0 }, 0.6)[1]
  T.check("unmute: it moves again with its depth back", math.abs((tonumber(cfg("plink.scale")) or 0) - 1) < 0.001 and s.changes > 3, cfg("plink.scale") .. ", " .. s.changes .. " changes")
  T.ui_move(T.pos(23)); T.sleep(0.3)
  T.shot("dest_ui", "LFO Maker")
  T.click_id(107)
  T.check("× removes a destination", T.wait(function() return n() == 1 end, 3), n() .. " links")
  -- removing an LFO unlinks what it drives
  T.click_id(1); T.sleep(0.3)
  T.click_id(70); T.sleep(0.3)
  touch(5)
  T.wait(function() return n() == 2 end, 3)
  T.ui_menu(5); T.ui_rclick(T.pos(1)); T.sleep(0.3)
  T.check("Remove LFO 2 unlinks what it drove and takes it off show",
    T.wait(function() return n() == 1 and T.pos(1) == -1 end, 3) and lane(0) == 0, n() .. " links, row " .. T.pos(1))
  T.ui_off()
  reaper.TrackFX_Show(tr, fx, 2)
  reaper.Main_OnCommand(cmd, 0)
end
