-- Stalls (Roshan, Windows: dragging LFO Maker's or another plugin's window disturbed the modulation, at least on
-- screen). On Windows a window drag runs a modal loop that holds up REAPER's main thread work: deferred scripts (the
-- link service) and sometimes the plugin windows. The audio must not care (the lanes run in @block, the links are
-- REAPER's own), and the window's playhead must keep following the audible position through a stall of the service
-- (no drift towards the render-ahead time, no "service stopped" flash). Before the fix the playhead moved 0.2 s ahead
-- of the sound while the service was quiet (the sandbox renders that far ahead); now it stays within a frame or two.
-- Part A blocks the main thread outright; part B plays the link service itself (heartbeat, audible position) and goes
-- quiet for a while, as the real one does during a drag.
return function(T)
  local P = dofile(os.getenv("LFO_TDIR") .. "\\probe_lib.lua")
  reaper.SetCurrentBPM(0, 120, false)
  local tr = T.new_track("stall")
  local L = T.add_lfo(tr)
  local pr = P.add(tr)
  P.link(tr, pr, 0, L, 0); P.link(tr, pr, 1, L, 1)
  reaper.TrackFX_SetParam(tr, L, 8, 1)                    -- Timeline
  T.lane(tr, L, 0, 3, 0, 100, { 2, 1, 0, 50 })            -- lane 1: saw up, 1 Hz: its value is the project time's fraction
  T.lane(tr, L, 1, 3, 0, 100, { 2, 0.5, 0, 50 })          -- lane 2: saw up, 0.5 Hz
  local function frac(x) return x - math.floor(x) end

  -- A: the main thread blocked for 1.2 s while playing
  reaper.SetEditCurPos(1.0, false, false); T.sleep(0.3)
  P.start(T); reaper.OnPlayButton(); T.sleep(0.6)
  local t1 = reaper.time_precise() + 1.2
  while reaper.time_precise() < t1 do end                -- busy: nothing else on the main thread runs
  T.sleep(0.6); reaper.OnStopButton(); T.sleep(0.1)
  local R = P.stop()
  local e, n, gap = 0, 0, 0
  for i = 2, #R do
    local r, q = R[i], R[i - 1]
    if r.play and q.play then
      gap = math.max(gap, r.pp - (q.pp + q.sb / 44100))
      local w = frac(r.te)
      if w > 0.03 and w < 0.97 then e = math.max(e, math.abs(r.e1 - w)); n = n + 1 end
    end
  end
  T.check("a blocked main thread doesn't touch the audio: every block's linked value = the timeline's", n > 60 and e < 0.002 and gap < 0.001,
    ("max error %.5f over %d blocks, largest gap %.4f s"):format(e, n, gap))

  -- B: the window open, a stand-in link service; it goes quiet for 0.8 s, then 2.5 s
  local cmd = reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)
  if reaper.GetToggleCommandState(cmd) == 1 then reaper.Main_OnCommand(cmd, 0); T.sleep(0.3) end
  T.open_ui(tr, L)
  T.ui_on()
  reaper.gmem_attach("WhooshLFOLink")
  local hb = 0
  local quiet_until = 0
  local function svc()
    if reaper.time_precise() < quiet_until then return end
    hb = hb + 1
    reaper.gmem_write(0, hb); reaper.gmem_write(1, 8); reaper.gmem_write(2, 4242)
    reaper.gmem_write(44, reaper.GetPlayPosition()); reaper.gmem_write(45, reaper.time_precise())
  end
  local function run(dur, f) local t = reaper.time_precise() + dur; repeat svc(); if f then f() end; coroutine.yield() until reaper.time_precise() >= t end
  reaper.SetEditCurPos(3.0, false, false)
  run(0.5)
  reaper.OnPlayButton()
  run(1.5)
  -- the display clock against the audible position, both at the same moment (the clock moved on since its frame)
  local function sample(stats)
    local f = reaper.gmem_read(73)
    if f ~= stats.f then
      stats.f = f
      local d = reaper.gmem_read(70) + (reaper.time_precise() - reaper.gmem_read(74)) - reaper.GetPlayPosition()
      stats.max = math.max(stats.max, math.abs(d)); stats.n = stats.n + 1
      if reaper.gmem_read(71) < 0.5 then stats.dead = stats.dead + 1 end
    end
  end
  local S0 = { max = 0, n = 0, dead = 0 }
  run(1.0, function() sample(S0) end)
  local S1 = { max = 0, n = 0, dead = 0 }
  quiet_until = reaper.time_precise() + 0.8
  run(1.6, function() sample(S1) end)
  local S2 = { max = 0, n = 0, dead = 0 }
  quiet_until = reaper.time_precise() + 2.5
  run(3.3, function() sample(S2) end)
  -- past 5 s the reading is no longer extrapolated: the playhead keeps the learnt render-ahead lead instead
  local S3 = { max = 0, n = 0, dead = 0 }
  quiet_until = reaper.time_precise() + 7
  run(7, function() if reaper.time_precise() > quiet_until - 1.5 then sample(S3) end end)
  reaper.OnStopButton()
  T.log(("service running: |display - audible| max %.4f s (%d frames)"):format(S0.max, S0.n))
  T.log(("quiet 0.8 s: max %.4f s (%d frames); quiet 2.5 s: max %.4f s (%d frames, %d frames 'service stopped')"):format(S1.max, S1.n, S2.max, S2.n, S2.dead))
  T.check("the playhead follows the audible position while the service runs", S0.n > 10 and S0.max < 0.05, ("%.4f s"):format(S0.max))
  T.check("a quiet service doesn't move the playhead off the audible position", S1.n > 10 and S2.n > 10 and math.max(S1.max, S2.max) < 0.05,
    ("%.4f s / %.4f s"):format(S1.max, S2.max))
  T.log(("quiet 7 s, its last 1.5 s: max %.4f s (%d frames)"):format(S3.max, S3.n))
  T.check("a long quiet keeps the playhead on the audible position (learnt lead)", S3.n > 10 and S3.max < 0.05, ("%.4f s"):format(S3.max))
  T.check("a stalled service still counts as running (no 'service stopped' flash)", S1.dead == 0 and S2.dead == 0, ("%d / %d frames"):format(S1.dead, S2.dead))
  reaper.gmem_write(2, 0); reaper.gmem_write(1, 0) -- leave no stand-in service behind for the next test
  T.ui_off()
end
