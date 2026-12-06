-- Timing (regression for the timing audit): linked parameters follow the timeline with no block of delay (values are
-- computed for the end of each block); in Timeline mode a stopped lane waits at the value playback will start with,
-- the same moment gives the same value from any play position (also far into a lane whose cycles vary), and changing
-- the rate while playing doesn't make the wave jump. Chain: LFO Maker, then the probe (records each block).
return function(T)
  local P = dofile(os.getenv("LFO_TDIR") .. "\\probe_lib.lua")
  reaper.SetCurrentBPM(0, 120, false)
  local tr = T.new_track("timing")
  local L = T.add_lfo(tr)
  local pr = P.add(tr)
  P.link(tr, pr, 0, L, 0); P.link(tr, pr, 1, L, 1)
  reaper.TrackFX_SetParam(tr, L, 8, 1)                    -- Timeline
  T.lane(tr, L, 0, 3, 0, 100, { 2, 1, 0, 50 })            -- lane 1: saw up, 1 Hz: its value is the project time's fraction
  T.lane(tr, L, 1, 3, 0, 100, { 0, 3, 0, 50, 0, 50 })     -- lane 2: sine 3 Hz, rate varies +-25 % per cycle
  local function frac(x) return x - math.floor(x) end
  local function run(from, dur)
    reaper.SetEditCurPos(from, false, false); T.sleep(0.4)
    local held = reaper.TrackFX_GetParam(tr, L, 0)
    P.start(T); reaper.OnPlayButton(); T.sleep(dur); reaper.OnStopButton(); T.sleep(0.1)
    local R, sr = P.stop()
    local Q = {} for _, r in ipairs(R) do if r.play then Q[#Q + 1] = r end end
    return Q, held, sr
  end
  -- A: from 2.37 s
  local A, held, sr = run(2.37, 1.6)
  local blk = (A[1] and A[1].sb or 1024) / sr
  -- a start a whole number of blocks before / after t, so both runs compute the same moments
  local function grid(t, dt) return t + math.floor(dt / blk + 0.5) * blk end
  -- largest difference of field f where two runs have a block ending at the same moment
  local function cmp(X, Y, f)
    local m, k, j = 0, 0, 1
    for _, r in ipairs(X) do
      while Y[j] and Y[j].te < r.te - 1e-6 do j = j + 1 end
      if Y[j] and math.abs(Y[j].te - r.te) < 1e-6 then m = math.max(m, math.abs(Y[j][f] - r[f])); k = k + 1 end
    end
    return m, k
  end
  T.check("stopped, a Timeline lane waits at the value at the edit cursor", math.abs(held - 0.37) < 0.005, ("%.4f (0.37 expected)"):format(held))
  T.check("the first block after play starts from that value (no stale value)", #A > 0 and math.abs(A[1].s1 - 0.37) < 0.005, A[1] and ("%.4f"):format(A[1].s1))
  local e, eo, n = 0, 0, 0
  for i = 2, #A do
    local r = A[i]
    local want = frac(r.te)
    if want > 0.03 and want < 0.97 then e = e + math.abs(r.e1 - want); eo = eo + math.abs(r.e1 - frac(r.pp)); n = n + 1 end
  end
  T.check("linked value = the timeline's value at the end of each block (no block of delay)", n > 20 and e / n < 0.002,
    ("mean error %.5f vs block end, %.5f vs block start (%d blocks)"):format(e / math.max(n, 1), eo / math.max(n, 1), n))
  -- B: from 0.9 s; the overlap with A must match (a lane with varying cycles)
  local B = run(grid(2.37, -1.47), 3.2)
  local m, k = cmp(A, B, "e2")
  T.check("Timeline: the same value at the same moment from another play position", k > 20 and m < 0.0005, ("max difference %.5f over %d blocks"):format(m, k))
  -- C / D: far into the project (> 900 varying cycles): a run from 300 s and a run from 301 s agree
  local C = run(300.0, 2.2)
  local D = run(grid(300.0, 1.0), 1.0)
  m, k = cmp(D, C, "e2")
  T.check("far seek into varying cycles lands exactly where playing through would", k > 20 and m < 0.0005, ("max difference %.5f over %d blocks"):format(m, k))
  -- E: change lane 2's rate back and forth while playing: no jump bigger than the wave's own movement in one block
  T.lane(tr, L, 1, 3, 0, 100, { 0, 2, 0, 50 })
  reaper.SetEditCurPos(5, false, false); T.sleep(0.3)
  P.start(T); reaper.OnPlayButton(); T.sleep(0.3)
  for i = 1, 6 do reaper.TrackFX_SetParam(tr, L, 10 + 16 + 5, (i % 2 == 1) and 5 or 2); T.sleep(0.23) end
  reaper.OnStopButton(); T.sleep(0.1)
  local R, sr = P.stop()
  local mj, sb, nb = 0, 0, 0
  for i = 2, #R do if R[i].play and R[i - 1].play then mj = math.max(mj, math.abs(R[i].e2 - R[i - 1].e2)); sb = R[i].sb; nb = nb + 1 end end
  local lim = math.pi * 5 * sb / sr * 1.15 + 0.01
  T.check("changing the rate while playing doesn't make the wave jump", nb > 20 and mj < lim, ("max step %.3f per block (limit %.3f at 5 Hz)"):format(mj, lim))
  -- F: MIDI trigger: a note at 1.000 s (mid-block) restarts the lanes at its own sample
  reaper.TrackFX_SetParam(tr, L, 8, 2)
  local it = reaper.CreateNewMIDIItemInProj(tr, 0, 3, false)
  local tk = reaper.GetActiveTake(it)
  reaper.MIDI_InsertNote(tk, false, false, reaper.MIDI_GetPPQPosFromProjTime(tk, 1.0), reaper.MIDI_GetPPQPosFromProjTime(tk, 1.2), 0, 60, 100, false)
  reaper.MIDI_Sort(tk)
  local F = run(0, 1.8)
  local me, nf = 0, 0
  for _, r in ipairs(F) do
    if r.pp > 1.0 then local w = frac(r.te - 1.0) if w > 0.03 and w < 0.97 then me = math.max(me, math.abs(r.e1 - w)); nf = nf + 1 end end
  end
  T.check("MIDI trigger restarts at the note's own sample", nf > 20 and me < 0.0005, ("max error %.5f over %d blocks"):format(me, nf))
  reaper.DeleteTrackMediaItem(tr, it)
  reaper.TrackFX_SetParam(tr, L, 8, 1)
end
