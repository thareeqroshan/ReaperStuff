-- Exact rate modulation on the timeline (Trigger = Timeline): an LFO whose rate follows another LFO is where the sum of
-- its rate from the project start puts it, so the same position gives the same value wherever playback started: from
-- another play position, far into the project, with LFOs that modulate one another in a loop, a slewed modulator, and
-- synced lanes. The stopped preview starts at the value the audio waits at (also far in), the live history follows the
-- audio, normal playback has no heavy blocks, and a far seek (4000 s) stays within the budget, also right after a change.
-- Chain: LFO Maker, then the probe (slider 1 = LFO 2, slider 2 = LFO 3).
return function(T)
  local P = dofile(os.getenv("LFO_TDIR") .. "\\probe_lib.lua")
  reaper.SetCurrentBPM(0, 120, false)
  local tr = T.new_track("xrate")
  local L = T.add_lfo(tr)
  local pr = P.add(tr)
  P.link(tr, pr, 0, L, 1); P.link(tr, pr, 1, L, 2)
  reaper.TrackFX_SetParam(tr, L, 8, 1)                          -- Timeline
  local function mod(l, s, a) reaper.TrackFX_SetParam(tr, L, 163 + l * 3, s); reaper.TrackFX_SetParam(tr, L, 187 + l * 3, a) end
  local function out(l) return reaper.TrackFX_GetParam(tr, L, l) end
  -- LFOs 2 and 3 on show (Add LFO), so the window can select them
  T.open_ui(tr, L)
  T.ui_on(); T.sleep(0.6); T.add_lane(); T.add_lane(); T.ui_off()
  -- a loop: LFO 1 (Random 3 Hz, varying cycles, 30 ms slew) follows LFO 3 (+40 %), LFO 2 (sine 0.5 Hz) follows LFO 1
  -- (+60 %), LFO 3 (triangle 0.3 Hz) follows LFO 2 (-50 %)
  T.lane(tr, L, 0, 1, 0, 100, { 3, 40, 30, 50 }); reaper.TrackFX_SetParam(tr, L, 146, 30)
  T.lane(tr, L, 1, 3, 0, 100, { 0, 0.5, 0, 50 })
  T.lane(tr, L, 2, 3, 10, 90, { 1, 0.3, 0, 50 })
  mod(0, 3, 40); mod(1, 1, 60); mod(2, 2, -50)
  -- the LFO Maker's gmem (the probe helpers attach to their own)
  local function g(i) reaper.gmem_attach("WhooshLFOLink"); return reaper.gmem_read(i) end
  local function gw(i, v) reaper.gmem_attach("WhooshLFOLink"); reaper.gmem_write(i, v) end
  gw(80, 1)                                                     -- the audio thread publishes 77..82
  local function mask() return math.floor(g(82)) end
  local function exact(m) return T.wait(function() return mask() & m == m end, 30) end
  local blk = 1024 / 44100
  local function run(from, dur, m)
    reaper.SetEditCurPos(from, false, false); T.sleep(0.15)
    local ok = exact(m or 7); T.sleep(0.1)
    gw(81, 0)
    P.start(T); reaper.OnPlayButton(); T.sleep(dur); reaper.OnStopButton(); T.sleep(0.1)
    local worst = g(81)
    local R, sr = P.stop()
    local Q = {} for _, r in ipairs(R) do if r.play then Q[#Q + 1] = r end end
    if Q[1] then blk = Q[1].sb / sr end
    return Q, ok, worst
  end
  local function grid(t, dt) return t + math.floor(dt / blk + 0.5) * blk end
  -- largest difference of field f where two runs have a block ending at the same moment
  local function cmp(X, Y, f)
    local mx, k, j = 0, 0, 1
    for _, r in ipairs(X) do
      while Y[j] and Y[j].te < r.te - 1e-6 do j = j + 1 end
      if Y[j] and math.abs(Y[j].te - r.te) < 1e-6 then mx = math.max(mx, math.abs(Y[j][f] - r[f])); k = k + 1 end
    end
    return mx, k
  end
  local function moves(X, f) local lo, hi = 1, 0 for _, r in ipairs(X) do lo = math.min(lo, r[f]); hi = math.max(hi, r[f]) end return hi - lo end
  -- 1: two play positions, overlapping
  local A, okA, wA = run(2.37, 1.6)
  local B, okB, wB = run(grid(2.37, -1.47), 3.2)
  local m2, k2 = cmp(A, B, "e1"); local m3 = cmp(A, B, "e2")
  T.check("rate-modulated lanes wait exact while stopped (the sim reached the cursor)", okA and okB, mask())
  T.check("the same value at the same moment from another play position (LFOs 2 and 3)", k2 > 20 and m2 < 0.0005 and m3 < 0.0005 and moves(A, "e1") > 0.3,
    ("max difference %.6f / %.6f over %d blocks"):format(m2, m3, k2))
  local worst = math.max(wA, wB)
  T.check("normal playback: no heavy blocks (< 2 ms)", worst > 0 and worst < 2, ("longest block %.3f ms"):format(worst))
  -- 2: far into the project: from 1000 s and from 1001 s
  local C, okC = run(1000.0, 2.2)
  local D, okD = run(grid(1000.0, 1.0), 1.0)
  local mc, kc = cmp(D, C, "e1"); local mc3 = cmp(D, C, "e2")
  T.check("far seek (1000 s): exact once there, and the same values from 1000 s and from 1001 s", okC and okD and kc > 20 and mc < 0.0005 and mc3 < 0.0005,
    ("max difference %.6f / %.6f over %d blocks"):format(mc, mc3, kc))
  -- 3: the window: the stopped preview starts where the audio waits (near the start and far in); the live history
  -- follows the audio after a far seek
  T.ui_on(); T.sleep(0.4)
  T.click_id(1); T.sleep(0.5)                                   -- LFO 2
  for _, at in ipairs({ 1.3, 1000.3 }) do
    reaper.SetEditCurPos(at, false, false); T.sleep(0.2); exact(7); T.sleep(0.6)
    T.check(("stopped at %g s: LFO 2's preview starts at the value the audio waits at"):format(at), math.abs(g(83) - out(1)) < 0.001,
      ("%.5f / %.5f"):format(g(83), out(1)))
  end
  -- right after a change, the cursor far ahead of what the audio thread has filled: the window keeps drawing (its
  -- previews wait for the audio thread instead of computing the way there themselves), then they are exact
  reaper.TrackFX_SetParam(tr, L, 10 + 2 * 16 + 5, 0.29)          -- LFO 3's rate: the checkpoints are filled again
  reaper.SetEditCurPos(1.3, false, false); T.sleep(0.2); exact(7); T.sleep(0.5)
  reaper.SetEditCurPos(3000, false, false)
  local f0 = g(98); T.sleep(1.0); local nf = g(98) - f0
  local okF = exact(7); T.sleep(0.6)
  T.check("a far cursor right after a change: the window keeps drawing, then its preview = the audio", nf >= 12 and okF and math.abs(g(83) - out(1)) < 0.001,
    ("%d frames in 1 s, %.5f / %.5f"):format(nf, g(83), out(1)))
  reaper.SetEditCurPos(1000.0, false, false); T.sleep(0.2); exact(7); T.sleep(0.3)
  P.start(T); reaper.OnPlayButton()
  local pairs_ = {}
  local t1 = reaper.time_precise() + 3.0
  repeat
    local f1, t, v, f2 = g(75), g(76), g(84), g(75)
    if f1 > 0 and f1 == f2 and t >= 0 and v >= 0 then pairs_[#pairs_ + 1] = { t, v } end
    T.sleep(0.01)
  until reaper.time_precise() >= t1
  reaper.OnStopButton(); T.sleep(0.1)
  local R = P.stop()
  local me, nh = 0, 0
  for _, p in ipairs(pairs_) do
    local a = P.at(R, "e1", p[1])
    if a and p[1] > 1000.3 then me = math.max(me, math.abs(a - p[2])); nh = nh + 1 end
  end
  T.check("live history: LFO 2 in the window = the audio at the same project time", nh > 20 and me < 0.015, ("max difference %.4f over %d frames"):format(me, nh))
  g(0); T.ui_off()
  -- 4: a far seek while playing (4000 s): with the checkpoints there, and right after a change (filled within the budget)
  local budget = 0.25 * blk * 1000
  T.wait(function() return g(78) >= 4010 end, 60)
  T.log(("checkpoints reach %.0f s"):format(g(78)))
  reaper.SetEditCurPos(10, false, false); T.sleep(0.2); exact(7)
  reaper.OnPlayButton(); T.sleep(0.4)
  gw(81, 0); reaper.SetEditCurPos(4000, true, true); T.sleep(0.5)
  local w1, x1 = g(81), mask()
  reaper.OnStopButton(); T.sleep(0.2)
  T.check(("far seek to 4000 s while playing: exact at once, longest block within the budget (%.1f ms)"):format(budget), w1 < budget and x1 & 7 == 7,
    ("longest block %.3f ms, exact lanes mask %d"):format(w1, x1))
  reaper.TrackFX_SetParam(tr, L, 10 + 2 * 16 + 5, 0.31)          -- LFO 3's rate: its checkpoints are invalid now
  reaper.SetEditCurPos(10, false, false); T.sleep(0.2); exact(7)
  reaper.OnPlayButton(); T.sleep(0.3)
  gw(81, 0); reaper.SetEditCurPos(4000, true, true)
  local t0 = reaper.time_precise()
  local waited = T.wait(function() return g(79) ~= 0 end, 2)    -- the lanes wait to be aligned while it fills
  local okE = T.wait(function() return mask() & 7 == 7 and g(79) == 0 end, 30)
  local tE = reaper.time_precise() - t0
  T.sleep(0.3)
  local w2 = g(81)
  reaper.OnStopButton(); T.sleep(0.2)
  T.check(("far seek right after a change: filled within the budget (%.1f ms a block), then exact"):format(budget), waited and okE and w2 < budget,
    ("longest block %.3f ms, exact after %.1f s"):format(w2, tE))
  -- past 8192 s (4096 checkpoints) every other checkpoint goes and the rest are twice as far apart: still exact
  local X1, okX = run(8500.0, 1.6)
  local X2 = run(grid(8500.0, 0.8), 0.8)
  local mx, kx = cmp(X2, X1, "e1")
  T.check("beyond the cache's first 8192 s (8500 s): exact, the same values from two play positions", okX and kx > 10 and mx < 0.0005,
    ("max difference %.6f over %d blocks, checkpoints reach %.0f s"):format(mx, kx, g(78)))
  -- 5: synced lanes (beats): LFO 2 (sine 1/2 note) follows LFO 4 (synced Random 1/8), LFO 3 unmodulated
  mod(0, 0, 0); mod(2, 0, 0)
  T.lane(tr, L, 3, 1, 0, 100, { 2, 30, 20, 40 }); reaper.TrackFX_SetParam(tr, L, 141, 1)
  T.lane(tr, L, 1, 3, 0, 100, { 0, 0.5, 0, 50 }); reaper.TrackFX_SetParam(tr, L, 139, 1)
  mod(1, 4, 70)
  local E = run(3.11, 1.6, 2)
  local F = run(grid(3.11, -1.9), 3.6, 2)
  local G = run(1200.0, 1.6, 2)
  local H = run(grid(1200.0, 0.8), 0.8, 2)
  local me2, ke = cmp(E, F, "e1"); local mg, kg = cmp(H, G, "e1")
  T.check("synced (beats): the same value from another play position and far in (1200 s)", ke > 20 and kg > 10 and me2 < 0.0005 and mg < 0.0005,
    ("max difference %.6f over %d blocks, %.6f over %d far"):format(me2, ke, mg, kg))
  gw(80, 0)
end
