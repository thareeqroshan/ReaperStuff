-- @noindex
-- Checks what the listener writes against the test song: hits, notes, sync, looping, scrubbing and number clashes.
local H = dofile(os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker/dev/harness.lua")
local R = reaper
local SL = 1048576
local function slot(f, b) return (b or 0) + SL + (f % 16384) * 64 end
local function hits(lane, last)
  local t, prev = {}, -1
  for f = 0, last or 795 do
    local p = slot(f)
    if R.gmem_read(p) % 16777216 == f + 1 and R.gmem_read(p + (lane == 3 and 12 or 8 + lane)) > 0 then
      local h = R.gmem_read(p + (lane == 3 and 11 or 5 + lane))
      if math.abs(h - prev) > 1e-6 then t[#t + 1] = h prev = h end
    end
  end
  return t
end
local function score(got, want)
  local ok, worst, sum = 0, 0, 0
  for _, w in ipairs(want) do
    local best = 9 for _, g in ipairs(got) do if math.abs(g - w) < math.abs(best) then best = g - w end end
    if math.abs(best) < 0.04 then ok = ok + 1 worst = math.max(worst, math.abs(best)) sum = sum + best end
  end
  return ok, #got - ok, worst
end
local function list(t) local s = {} for i, v in ipairs(t) do s[i] = ("%.2f"):format(v) end return table.concat(s, " ") end
H.run(function()
  H.project()
  local fx = H.effect(H.video, "flash", { ["react to"] = 4 }, true)
  local s, ms, miss = H.render(os.getenv("VM_REN") .. "/signal", 320, 180, 30)
  H.check("every frame of the first render had its sound", miss == 0 and R.gmem_read(101) >= 240, miss .. " missing")
  for i, n in ipairs({ "kicks", "snares", "hats" }) do
    local g = hits(i - 1) local ok, extra, worst = score(g, H.truth[n])
    H.check(n .. " found", ok >= #H.truth[n] - 1, ("%d of %d, %d other hits, %.0f ms off at most"):format(ok, #H.truth[n], extra, worst * 1000))
    H.log(n, list(g))
  end
  local want = {} for i, n in ipairs(H.truth.notes) do want[i] = n[1] end
  local g = hits(3) local ok, extra, worst = score(g, want)
  H.check("notes found", ok == #want and extra == 0 and worst < 0.003, ("%d of %d, %d extra, %.1f ms off at most"):format(ok, #want, extra, worst * 1000))
  local good = 0
  for i, t in ipairs(H.truth.notes) do   -- REAPER cuts a note short when the same pitch starts again
    for j = i + 1, #H.truth.notes do local u = H.truth.notes[j] if u[3] == t[3] and u[1] < t[1] + t[2] then t[2] = u[1] - t[1] break end end
    for i = 0, 1023 do local p = 1024 + i * 8
    if R.gmem_read(p + 3) > 0 and math.abs(R.gmem_read(p) - t[1]) < .003 and R.gmem_read(p + 2) == t[3] and (t[1] + t[2] > 7.95 or math.abs(R.gmem_read(p + 1) - t[1] - t[2]) < .005) then good = good + 1 break end end end
  H.check("note list has starts, ends and pitches", good == #want, good .. " of " .. #want)
  -- the same render again gives the same signal
  H.render(os.getenv("VM_REN") .. "/signal1", 320, 180, 30)
  local a = {} for f = 0, 790 do a[f] = R.gmem_read(slot(f) + 2) end
  H.render(os.getenv("VM_REN") .. "/signal2", 320, 180, 30)
  local d = 0 for f = 0, 790 do d = math.max(d, math.abs(a[f] - R.gmem_read(slot(f) + 2))) end
  H.check("once it has heard the song, every render hears the same thing", d < 1e-6, "largest difference " .. d)
  -- live: loop one bar
  R.GetSet_LoopTimeRange(true, true, 2, 4, false) R.GetSetRepeat(1) R.SetEditCurPos(2, false, false)
  local ep = R.gmem_read(3)
  R.OnPlayButton() H.sleep(5) 
  H.check("loops start new passes", R.gmem_read(3) >= ep + 3, "passes " .. (R.gmem_read(3) - ep))
  H.check("live signal keeps up with the play position", R.gmem_read(1) - R.GetPlayPosition() > -0.05 or R.gmem_read(1) < 2.5, R.gmem_read(1) .. " vs " .. R.GetPlayPosition())
  R.OnStopButton() H.sleep(0.3)
  H.check("the signal stays for scrubbing", R.gmem_read(slot(300)) % 16777216 == 301 and R.gmem_read(2) % 2 == 0)
  -- a second listener on number 4 writes to its own place
  local t2 = R.TrackFX_AddByName(H.video3, "JS:tRoshan Scripts/Effects/Visual Maker/visual_maker.jsfx", false, -1)
  R.TrackFX_SetParam(H.video3, t2, 0, 3) R.SetEditCurPos(0, false, false) R.GetSetRepeat(0)
  R.OnPlayButton() H.sleep(1.2) R.OnStopButton()
  H.check("listener 4 has its own signal", R.gmem_read(slot(50, 3 * 2097152)) % 16777216 == 51)
end)
