-- The rail: clicking through the LFOs leaves the rail alone. Each row keeps its own time window (one-lane view) or the
-- shared one (all lanes), so no rail waveform is redrawn or recomputed, live or stopped; the main graph follows the
-- selection. Counters (test input only): gmem 85 rail strips redrawn in full, 88 rail pictures rendered while stopped.
return function(T)
  local tr = T.new_track("rail")
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0) -- Free: live
  T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.8)
  T.add_lane(); T.add_lane(); T.add_lane()
  -- four LFOs of different speeds: Whoosh 3 s + 0.5 s, Wave 1.5 Hz, Steps 16 x 0.13 s, Random 2 Hz
  T.lane(tr, fx, 1, 3, 15, 85, { 0, 1.5, 0, 50 })
  T.lane(tr, fx, 2, 4, 10, 90, { 16, 0.13 })
  T.lane(tr, fx, 3, 1, 20, 70, { 2, 60, 20, 60 })
  local function sel() return T.ser(tr)[2] end
  local function through(order)
    for _, l in ipairs(order) do T.click_id(l); T.sleep(0.4) end
  end
  T.click_id(0); T.sleep(2.0)
  local r0 = reaper.gmem_read(85)
  through({ 1, 2, 3, 0, 2 })
  T.check("live: clicking through the LFOs redraws no rail waveform", reaper.gmem_read(85) == r0, (reaper.gmem_read(85) - r0) .. " rows redrawn")
  T.check("and the graph shows the LFO clicked last", sel() == 2, sel())
  T.click_id(1); T.sleep(0.05)
  T.shot("rail_live_click", "LFO Maker")
  -- stopped on the timeline: the rail's pictures stay as they are
  reaper.TrackFX_SetParam(tr, fx, 8, 1)
  T.sleep(1.5)
  local p0 = reaper.gmem_read(88)
  through({ 0, 3, 2, 1 })
  T.check("stopped: clicking through the LFOs renders no rail picture again", reaper.gmem_read(88) == p0, (reaper.gmem_read(88) - p0) .. " pictures")
  T.shot("rail_stopped", "LFO Maker")
  -- all lanes, live: one shared time line, also left alone by clicks
  reaper.TrackFX_SetParam(tr, fx, 8, 0)
  T.click_id(20); T.sleep(2.0)
  r0 = reaper.gmem_read(85)
  through({ 0, 3, 1, 2 })
  T.check("all lanes: clicking through the LFOs redraws no lane", reaper.gmem_read(85) == r0, (reaper.gmem_read(85) - r0) .. " rows redrawn")
  T.shot("rail_all_lanes", "LFO Maker")
  T.click_id(19); T.sleep(0.3)
  T.ui_off()
end
