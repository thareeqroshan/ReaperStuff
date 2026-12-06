-- Tempo sync: a synced sine at "1/4" follows the beat grid while playing, also after a seek and a tempo change.
return function(T)
  reaper.SetCurrentBPM(0, 120, false)
  local tr = T.new_track("sync")
  local fx = T.add_lfo(tr)
  reaper.TrackFX_SetParam(tr, fx, 8, 0)     -- FREE
  local L = 2; local b = 10 + L * 16
  T.lane(tr, fx, L, 3, 0, 100, { 0, 1.1, 0, 50 }) -- Wave, sine; rate snaps to 1 cycle per beat (1/4) when synced
  reaper.TrackFX_SetParam(tr, fx, 138 + L, 1) -- Sync on (slider SY + L = 139 + L -> param 138 + L)
  -- samples of (time, out); the fit finds the lag (block latency) that best matches 0.5 - 0.5 cos(2 pi qn * mult)
  local function fit(dur, mult)
    mult = mult or 1
    local pts = {}
    local t1 = reaper.time_precise() + dur
    repeat
      pts[#pts + 1] = { reaper.GetPlayPosition2(), reaper.TrackFX_GetParam(tr, fx, L) }
      T.sleep(0.01)
    until reaper.time_precise() >= t1
    local best, blag = 1e9, 0
    -- REAPER's anticipative FX processing renders ahead of the play position: the lag can be negative
    for lag = -0.6, 0.1, 0.002 do
      local e = 0
      for _, p in ipairs(pts) do
        local qn = reaper.TimeMap2_timeToQN(0, p[1] - lag) * mult
        e = e + math.abs(p[2] - (0.5 - 0.5 * math.cos(2 * math.pi * (qn % 1))))
      end
      e = e / #pts
      if e < best then best, blag = e, lag end
    end
    return best, blag, #pts
  end
  reaper.SetEditCurPos(0.13, false, false)  -- start off the beat
  reaper.OnPlayButton()
  T.sleep(0.3)
  local e1, l1, n1 = fit(1.5)
  T.check("synced 1/4 sine locked to the beat after play", e1 < 0.04, ("mean error %.3f at lag %.0f ms (%d samples)"):format(e1, l1 * 1000, n1))
  reaper.SetEditCurPos(10.3, true, true)    -- seek while playing
  T.sleep(0.3)
  local e2, l2 = fit(1.2)
  T.check("still locked after a seek", e2 < 0.04, ("mean error %.3f at lag %.0f ms"):format(e2, l2 * 1000))
  reaper.SetCurrentBPM(0, 90, false)
  T.sleep(0.4)
  local e3, l3 = fit(1.5)
  T.check("follows a tempo change (90 BPM)", e3 < 0.05, ("mean error %.3f at lag %.0f ms"):format(e3, l3 * 1000))
  -- an unsynced lane at the same rate in Hz is not locked (sanity check of the fit)
  reaper.TrackFX_SetParam(tr, fx, 138 + L, 0)
  reaper.TrackFX_SetParam(tr, fx, b + 5, 0.8)
  T.sleep(0.3)
  local e4 = fit(1.5)
  T.check("unsynced lane does not fit the grid", e4 > 0.05, ("mean error %.3f"):format(e4))
  reaper.TrackFX_SetParam(tr, fx, b + 5, 1.1)
  reaper.TrackFX_SetParam(tr, fx, 138 + L, 1)                  -- SYNC on while playing
  T.sleep(0.3)
  local e5, l5 = fit(1.2)
  T.check("turning SYNC on while playing locks at once", e5 < 0.04, ("mean error %.3f at lag %.0f ms"):format(e5, l5 * 1000))
  reaper.TrackFX_SetParam(tr, fx, b + 5, 2)                    -- 1/4 -> 1/8 while playing
  T.sleep(0.3)
  local e6, l6 = fit(1.2, 2)
  T.check("changing the note value while playing stays on the grid (1/8)", e6 < 0.04, ("mean error %.3f at lag %.0f ms"):format(e6, l6 * 1000))
  -- (at 1/8: polling a 1/16 sine at 90 BPM against 23 ms blocks is too coarse for this fit; t_timing checks far seeks
  -- sample-exactly)
  local t0 = reaper.time_precise()
  reaper.SetEditCurPos(1800, true, true)                       -- seek to beat ~2700 while playing
  T.sleep(0.3)
  local e7, l7 = fit(1.2, 2)
  T.check("far seek (beat ~2700, 1/8) lands on the grid", e7 < 0.04, ("mean error %.3f at lag %.0f ms"):format(e7, l7 * 1000))
  reaper.TrackFX_SetParam(tr, fx, b + 9, 40)                   -- rate variation on: approximate jump, still runs
  reaper.SetEditCurPos(1200, true, true)
  T.sleep(0.3)
  local s = T.sample(tr, fx, { L }, 0.6)[1]
  T.check("far seek with rate variation keeps running", s.changes > 5 and s.min >= 0 and s.max <= 1, s.changes .. " changes")
  reaper.TrackFX_SetParam(tr, fx, b + 9, 0)
  reaper.TrackFX_SetParam(tr, fx, b + 5, 1)
  local hwnd = T.open_ui(tr, fx)
  T.ui_on(); T.sleep(0.3)
  T.add_lane(); T.add_lane() -- LFOs 2 and 3 on show
  T.click_id(2) -- lane 3 row
  T.sleep(0.5)
  T.shot("sync_ui", "LFO Maker")
  -- SYNC button toggles the lane's sync
  T.click_id(15)
  T.check("SYNC button turns sync off", reaper.TrackFX_GetParam(tr, fx, 138 + L) == 0)
  T.click_id(15)
  T.check("SYNC button turns sync on", reaper.TrackFX_GetParam(tr, fx, 138 + L) == 1)
  -- knob: wheel on RATE moves one note value (1/4 -> 1/8 = 2 cycles per beat)
  T.ui_off()
  reaper.OnStopButton()
  reaper.TrackFX_Show(tr, fx, 2)
end
