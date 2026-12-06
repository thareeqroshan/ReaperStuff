-- helpers for the test probe (probe\probe.jsfx, gmem "LfoProbe"): records two linked sliders per audio block
local P = {}
function P.add(tr, pos)
  local fx = reaper.TrackFX_AddByName(tr, "JS:Probe/probe.jsfx", false, pos and (-1000 - pos) or -1)
  assert(fx >= 0, "probe.jsfx not found")
  return fx
end
-- link probe slider p (0 or 1) to LFO lane L: value = base + scale * lane
function P.link(tr, tfx, p, lfx, L, scale, base)
  local function s(k, v) reaper.TrackFX_SetNamedConfigParm(tr, tfx, "param." .. p .. "." .. k, tostring(v)) end
  s("mod.active", 1); s("mod.baseline", base or 0); s("plink.active", 1); s("plink.effect", lfx)
  s("plink.param", L); s("plink.scale", scale or 1); s("plink.offset", 0)
end
function P.start(T) reaper.gmem_attach("LfoProbe"); reaper.gmem_write(1, 0); reaper.gmem_write(0, reaper.gmem_read(0) + 1); T.sleep(0.1); reaper.gmem_write(1, 1) end
-- stop recording; records: pp (block start, s), ps, sb, s1 / e1 (slider 1 at the block start / its last sample), s2 / e2, bp,
-- te (the time at the block's end, s), play (1 while playing)
function P.stop()
  reaper.gmem_attach("LfoProbe"); reaper.gmem_write(1, 0)
  local n, sr = math.floor(reaper.gmem_read(100)), reaper.gmem_read(101)
  local R = {}
  for i = 0, n - 1 do
    local b = 1000 + i * 8
    local r = { pp = reaper.gmem_read(b), ps = reaper.gmem_read(b + 1), sb = reaper.gmem_read(b + 2), s1 = reaper.gmem_read(b + 3),
      e1 = reaper.gmem_read(b + 4), s2 = reaper.gmem_read(b + 5), e2 = reaper.gmem_read(b + 6), bp = reaper.gmem_read(b + 7) }
    r.te = r.pp + r.sb / sr; r.play = (r.ps % 2) >= 1
    R[#R + 1] = r
  end
  return R, sr
end
-- the value of field f at time t (linear between block ends), nil outside the recording
function P.at(R, f, t)
  for i = 2, #R do
    local a, b = R[i - 1], R[i]
    if a.play and b.play and a.te <= t and t <= b.te and b.te > a.te then return a[f] + (b[f] - a[f]) * (t - a.te) / (b.te - a.te) end
  end
end
return P
