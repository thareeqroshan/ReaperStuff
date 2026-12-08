-- @noindex
-- End-to-end integration test & visual verification for Doppler Forge
-- Run with: reaper-sandbox --script "Effects/Doppler Forge/dev/test_doppler.lua" --shots-dir "Effects/Doppler Forge/dev/shots"

local OUT = os.getenv("REAPER_SANDBOX_OUT")
local checks, logs = {}, {}

local function log(...)
  local t = {}
  for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
  logs[#logs + 1] = table.concat(t, " ")
end

local function check(name, ok, detail)
  checks[#checks + 1] = { name = name, ok = not not ok, detail = detail ~= nil and tostring(detail) or "" }
  return ok
end

local function sleep(s)
  local t = reaper.time_precise() + s
  repeat coroutine.yield() until reaper.time_precise() >= t
end

local function wait(fn, timeout)
  local t = reaper.time_precise() + (timeout or 5)
  repeat if fn() then return true end coroutine.yield() until reaper.time_precise() >= t
  return false
end

local shotn = 0
local function shot(name, title)
  shotn = shotn + 1
  local req = OUT .. "/shotreq_" .. shotn .. ".txt"
  local f = assert(io.open(req .. ".tmp", "w"))
  f:write(name .. "\n" .. (title or "*") .. "\n")
  f:close()
  os.rename(req .. ".tmp", req)
  local ack = OUT .. "/shotack_" .. shotn .. ".txt"
  wait(function() return reaper.file_exists(ack) end, 10)
  local a = io.open(ack)
  local s = a and a:read("l") or "no ack"
  if a then a:close() end
  log("shot", name, s)
  return s
end

local function enc(v)
  local t = type(v)
  if t == "table" then
    if #v > 0 or next(v) == nil then
      local p = {}
      for i, x in ipairs(v) do p[i] = enc(x) end
      return "[" .. table.concat(p, ",") .. "]"
    end
    local p = {}
    for k, x in pairs(v) do p[#p + 1] = enc(tostring(k)) .. ":" .. enc(x) end
    return "{" .. table.concat(p, ",") .. "}"
  elseif t == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
  elseif t == "boolean" then return tostring(v)
  elseif t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or string.format("%.10g", v)
  end
  return "null"
end

local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write(enc({ checks = checks, log = logs }))
  f:close()
  os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

-- Minimal stereo 16-bit PCM WAV writer for deterministic Doppler test tone
local function write_tone_wav(path, sr, dur, freq_hz)
  local n = math.floor(sr * dur)
  local data_sz = n * 4
  local f = assert(io.open(path, "wb"))
  f:write("RIFF", string.pack("<I4", 36 + data_sz), "WAVE")
  f:write("fmt ", string.pack("<I4I2I2I4I4I2I2", 16, 1, 2, sr, sr * 4, 4, 16))
  f:write("data", string.pack("<I4", data_sz))
  local buf = {}
  for i = 1, n do
    local t = (i - 1) / sr
    local env = math.min(1.0, t / 0.015) * math.min(1.0, (dur - t) / 0.015)
    local s = math.sin(2.0 * math.pi * freq_hz * t) * 0.72 * env
    local pcm = math.floor(math.max(-1, math.min(1, s)) * 32000)
    buf[#buf + 1] = string.pack("<i2i2", pcm, pcm)
    if #buf >= 1024 then f:write(table.concat(buf)); buf = {} end
  end
  if #buf > 0 then f:write(table.concat(buf)) end
  f:close()
end

local function run_companion_script(rel_script)
  local full_path = reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Doppler Forge/" .. rel_script
  local orig_ctx = reaper.get_action_context
  reaper.get_action_context = function()
    local a, _, c, d, e, f, g, h = orig_ctx()
    return a, full_path, c, d, e, f, g, h
  end
  local ok, err = xpcall(function() dofile(full_path) end, debug.traceback)
  reaper.get_action_context = orig_ctx
  return ok, err
end

local function is_finite_nonzero(v)
  return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge and math.abs(v) > 0
end

local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  log("reaper", reaper.GetAppVersion(), "audio", reaper.Audio_IsRunning())

  reaper.gmem_attach("tRoshanDopplerForge")

  -- 1. Generate a clean 440 Hz reference tone WAV (2.6s) and place on Track 1 at pos = 0.30s..2.90s
  local wav_dir = OUT .. "/wavs"
  reaper.RecursiveCreateDirectory(wav_dir, 0)
  local tone_wav = wav_dir .. "/RefTone_440Hz.wav"
  write_tone_wav(tone_wav, 44100, 2.6, 440.0)

  reaper.InsertTrackAtIndex(0, true)
  local tr = reaper.GetTrack(0, 0)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "Doppler Test Source", true)

  local item = reaper.AddMediaItemToTrack(tr)
  reaper.SetMediaItemInfo_Value(item, "D_POSITION", 0.30)
  reaper.SetMediaItemInfo_Value(item, "D_LENGTH", 2.60)
  local take = reaper.AddTakeToMediaItem(item)
  local src = reaper.PCM_Source_CreateFromFile(tone_wav)
  reaper.SetMediaItemTake_Source(take, src)
  reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", "RefTone_440Hz", true)
  reaper.SetMediaItemSelected(item, true)
  reaper.SetOnlyTrackSelected(tr)
  reaper.UpdateArrange()

  -- 2. Load JS:tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx directly & verify compilation
  local fx = reaper.TrackFX_AddByName(tr, "JS:tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx", false, -1)
  check("Doppler Forge JSFX loaded", fx >= 0, "fx=" .. tostring(fx))
  if fx < 0 then return end

  local num_params = reaper.TrackFX_GetNumParams(tr, fx)
  check("Doppler Forge compiled with all 23+ parameters", num_params >= 23, "num_params=" .. tostring(num_params))

  -- Open floating @gfx UI and capture default screenshot
  reaper.SetEditCurPos(1.60, false, false)
  reaper.TrackFX_SetParam(tr, fx, 1, 1.60) -- Apex Time = 1.60s (matches cursor for clean default view)
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(0.45)

  local inst_id = reaper.gmem_read(0)
  check("JSFX audio block active & publishing gmem telemetry", inst_id >= 10000, "inst_id=" .. tostring(inst_id))

  local ack1 = shot("doppler_default", "Doppler Forge")
  check("Captured doppler_default screenshot", ack1:find("^ok ") ~= nil, ack1)

  -- 3. Test companion script 1: "tRoshan_Doppler Forge - Pin apex to cursor.lua" (both Snap Offset & Edit Cursor)
  reaper.SetMediaItemInfo_Value(item, "D_SNAPOFFSET", 1.45) -- 0.30 + 1.45 = 1.75s
  local ok_pin1, err_pin1 = run_companion_script("tRoshan_Doppler Forge - Pin apex to cursor.lua")
  check("Pin apex to cursor script ran cleanly (Snap Offset)", ok_pin1, ok_pin1 and "" or tostring(err_pin1))
  local pinned_snap = reaper.TrackFX_GetParam(tr, fx, 1)
  local pinned_dur = reaper.TrackFX_GetParam(tr, fx, 2)
  check("Apex pinned accurately to item Snap Offset (1.75s) & item duration (2.60s)",
    math.abs(pinned_snap - 1.75) < 0.005 and math.abs(pinned_dur - 2.60) < 0.01,
    string.format("apex=%.3f dur=%.3f", pinned_snap, pinned_dur))

  -- Now clear Snap Offset and pin to Edit Cursor at 1.60s
  reaper.SetMediaItemInfo_Value(item, "D_SNAPOFFSET", 0.0)
  reaper.SetEditCurPos(1.60, false, false)
  local ok_pin2, err_pin2 = run_companion_script("tRoshan_Doppler Forge - Pin apex to cursor.lua")
  check("Pin apex to cursor script ran cleanly (Edit Cursor)", ok_pin2, ok_pin2 and "" or tostring(err_pin2))
  local pinned_cur = reaper.TrackFX_GetParam(tr, fx, 1)
  check("Apex pinned accurately to Edit Cursor (1.60s)", math.abs(pinned_cur - 1.60) < 0.005, string.format("apex=%.3f", pinned_cur))

  -- 4. Verify real timeline-locked DSP Doppler frequency shift, inverse-square level peak at apex, and L->R pan!
  reaper.TrackFX_SetParam(tr, fx, 3, 135) -- Doppler Scale = 135%
  reaper.TrackFX_SetParam(tr, fx, 4, 55)  -- Stage Radius = 55m (~42 m/s flyby speed)
  reaper.TrackFX_SetParam(tr, fx, 9, 0)   -- Ground Bounce = 0% for pure zero-crossing frequency measurement
  reaper.TrackFX_SetParam(tr, fx, 10, 0)  -- Exciter = Pass Input (pure 440 Hz WAV processing)
  reaper.gmem_write(92, 1)                -- Reset peak latch

  reaper.SetEditCurPos(0.35, false, false)
  sleep(0.10)
  reaper.OnPlayButton()
  wait(function() return (reaper.GetPlayState() & 1) == 1 end, 3)

  local pre_freqs, pre_pitches, pre_levels, pre_pans = {}, {}, {}, {}
  local apx_levels, apx_dists = {}, {}
  local post_freqs, post_pitches, post_levels, post_pans = {}, {}, {}, {}
  local native_peak_max = 0

  local t_deadline = reaper.time_precise() + 4.0
  while reaper.time_precise() < t_deadline do
    local ppos = reaper.GetPlayPosition()
    if ppos >= 2.75 then break end

    local u_cur  = reaper.gmem_read(1)
    local cpa_u  = reaper.gmem_read(13)
    local zc_hz  = reaper.gmem_read(17)
    local st     = reaper.gmem_read(5)
    local dist_m = reaper.gmem_read(2)
    local pkL    = reaper.gmem_read(10)
    local pkR    = reaper.gmem_read(11)
    local pk     = math.max(pkL, pkR)
    local tr_pk  = math.max(reaper.Track_GetPeakInfo(tr, 0), reaper.Track_GetPeakInfo(tr, 1))
    if tr_pk > native_peak_max then native_peak_max = tr_pk end

    if u_cur >= 0.26 and u_cur <= (cpa_u - 0.12) then
      if zc_hz > 200 then pre_freqs[#pre_freqs + 1] = zc_hz end
      pre_pitches[#pre_pitches + 1] = st
      pre_levels[#pre_levels + 1] = pk
      pre_pans[#pre_pans + 1] = pkL - pkR
    elseif math.abs(u_cur - cpa_u) <= 0.06 then
      apx_levels[#apx_levels + 1] = pk
      apx_dists[#apx_dists + 1] = dist_m
    elseif u_cur >= (cpa_u + 0.14) and u_cur <= 0.86 then
      if zc_hz > 200 then post_freqs[#post_freqs + 1] = zc_hz end
      post_pitches[#post_pitches + 1] = st
      post_levels[#post_levels + 1] = pk
      post_pans[#post_pans + 1] = pkR - pkL
    end
    sleep(0.035)
  end
  reaper.OnStopButton()
  sleep(0.12)

  local function mean(tbl)
    if #tbl == 0 then return 0 end
    local s = 0
    for i = 1, #tbl do s = s + tbl[i] end
    return s / #tbl
  end
  local function max_of(tbl)
    local m = 0
    for i = 1, #tbl do if tbl[i] > m then m = tbl[i] end end
    return m
  end
  local function min_of(tbl)
    if #tbl == 0 then return 999 end
    local m = tbl[1]
    for i = 2, #tbl do if tbl[i] < m then m = tbl[i] end end
    return m
  end

  local pre_hz  = mean(pre_freqs)
  local post_hz = mean(post_freqs)
  local pre_st  = mean(pre_pitches)
  local post_st = mean(post_pitches)
  local pre_lv  = mean(pre_levels)
  local apx_lv  = max_of(apx_levels)
  local post_lv = mean(post_levels)
  local min_d   = min_of(apx_dists)
  local max_pk  = reaper.gmem_read(12)

  log(string.format("flyby metrics: pre_hz=%.1f post_hz=%.1f pre_st=%+.2f post_st=%+.2f pre_lv=%.3f apx_lv=%.3f post_lv=%.3f min_d=%.2fm",
    pre_hz, post_hz, pre_st, post_st, pre_lv, apx_lv, post_lv, min_d))

  check("Finite non-zero audio output confirmed (JSFX & REAPER track meter)",
    is_finite_nonzero(max_pk) and max_pk > 0.10 and native_peak_max > 0.05,
    string.format("jsfx_peak=%.3f reaper_meter=%.3f", max_pk, native_peak_max))

  check("Measurable positive->negative Doppler frequency shift on rendered 440Hz audio",
    pre_hz > 465.0 and post_hz > 250.0 and post_hz < 418.0 and (pre_hz - post_hz) > 60.0 and pre_st > 1.0 and post_st < -1.0,
    string.format("pre=%.1fHz (%+.2fst) -> post=%.1fHz (%+.2fst)", pre_hz, pre_st, post_hz, post_st))

  check("Inverse-square distance attenuation peaks cleanly at Apex",
    apx_lv > pre_lv * 1.8 and apx_lv > post_lv * 1.8 and min_d < 5.5,
    string.format("pre=%.3f apex=%.3f post=%.3f cpa=%.2fm", pre_lv, apx_lv, post_lv, min_d))

  check("Stereo azimuth pans Left on approach and Right on recession",
    mean(pre_pans) > 0.005 and mean(post_pans) > 0.005,
    string.format("pre(L-R)=%+.4f post(R-L)=%+.4f", mean(pre_pans), mean(post_pans)))

  -- Restore Ground Bounce = 35%
  reaper.TrackFX_SetParam(tr, fx, 9, 35)

  -- 5. Test Built-in Audition Exciter & One-Shot Launch with muted media item + capture doppler_active_flyby
  reaper.SetMediaItemInfo_Value(item, "B_MUTE", 1)
  reaper.UpdateArrange()
  reaper.TrackFX_SetParam(tr, fx, 0, 2)   -- Mode = One-Shot Trigger
  reaper.TrackFX_SetParam(tr, fx, 2, 2.2) -- Duration = 2.2s
  reaper.TrackFX_SetParam(tr, fx, 10, 1)  -- Exciter = Jet / Whoosh
  reaper.TrackFX_SetParam(tr, fx, 11, 1)  -- Preset = Swoop-In (dramatic curved approach for active screenshot!)
  sleep(0.18)

  reaper.gmem_write(92, 1) -- reset latched peak
  sleep(0.06)
  reaper.gmem_write(91, 1) -- trigger One-Shot Launch!
  sleep(0.72)              -- ~33% along Swoop-In: approaching fast with compressed blue-shifted wavefronts!

  local aud_pk = reaper.gmem_read(12)
  local aud_u  = reaper.gmem_read(1)
  local aud_on = reaper.gmem_read(16)
  check("Built-in Jet/Whoosh Audition Exciter synthesized active flyby on silent track",
    is_finite_nonzero(aud_pk) and aud_pk > 0.05 and aud_u > 0.15 and aud_on >= 0.5,
    string.format("peak=%.3f u=%.2f active=%.0f", aud_pk, aud_u, aud_on))

  local ack2 = shot("doppler_active_flyby", "Doppler Forge")
  check("Captured doppler_active_flyby screenshot mid-pass", ack2:find("^ok ") ~= nil, ack2)

  -- 6. Switch to Orbit preset + Sci-Fi Pulse exciter, trigger Launch, and capture doppler_orbit_preset
  reaper.TrackFX_SetParam(tr, fx, 11, 2)  -- Preset = Orbit
  reaper.TrackFX_SetParam(tr, fx, 10, 3)  -- Exciter = Sci-Fi Pulse
  reaper.TrackFX_SetParam(tr, fx, 3, 125) -- Doppler Scale = 125%
  sleep(0.15)
  reaper.gmem_write(91, 1) -- Launch orbital pass
  sleep(0.85)

  local ack3 = shot("doppler_orbit_preset", "Doppler Forge")
  check("Captured doppler_orbit_preset screenshot", ack3:find("^ok ") ~= nil, ack3)

  -- 7. Test companion script 2: "tRoshan_Doppler Forge - Create flyby variations.lua"
  reaper.SetMediaItemInfo_Value(item, "B_MUTE", 0)
  reaper.SelectAllMediaItems(0, false)
  reaper.SetMediaItemSelected(item, true)
  reaper.SetExtState("tRoshan_DopplerForge", "variation_count", "4", false)
  reaper.SetExtState("tRoshan_DopplerForge", "variation_seed", "202612", false)

  local ok_var, err_var = run_companion_script("tRoshan_Doppler Forge - Create flyby variations.lua")
  check("Create flyby variations script ran cleanly", ok_var, ok_var and "" or tostring(err_var))

  local total_tracks = reaper.CountTracks(0)
  check("4 flyby variation tracks spawned (5 tracks total)", total_tracks == 5, "tracks=" .. tostring(total_tracks))

  if total_tracks >= 5 then
    local lr_count, rl_count, valid_fx_count = 0, 0, 0
    local seen_heights = {}
    for ti = 1, 4 do
      local vtr = reaper.GetTrack(0, ti)
      local vfx = 0
      local _, vname = reaper.TrackFX_GetFXName(vtr, vfx)
      if vname and vname:find("Doppler Forge", 1, true) then
        valid_fx_count = valid_fx_count + 1
      end
      local sx = reaper.TrackFX_GetParam(vtr, vfx, 13)
      local ex = reaper.TrackFX_GetParam(vtr, vfx, 17)
      local h  = reaper.TrackFX_GetParam(vtr, vfx, 8)
      local ap = reaper.TrackFX_GetParam(vtr, vfx, 1)
      local vit = reaper.GetTrackMediaItem(vtr, 0)
      local expected_ap = vit and (reaper.GetMediaItemInfo_Value(vit, "D_POSITION") + reaper.GetMediaItemInfo_Value(vit, "D_LENGTH") * 0.5) or -1
      if sx < 0 and ex > 0 then lr_count = lr_count + 1 end
      if sx > 0 and ex < 0 then rl_count = rl_count + 1 end
      seen_heights[string.format("%.1f", h)] = true
      log(string.format("var %d: sx=%.2f ex=%.2f h=%.1fm apex=%.2fs (expected %.2fs)", ti, sx, ex, h, ap, expected_ap))
    end
    local distinct_h = 0
    for _ in pairs(seen_heights) do distinct_h = distinct_h + 1 end
    check("All variation tracks configured with Doppler Forge, alternating L<->R directions & varied heights",
      valid_fx_count == 4 and lr_count >= 1 and rl_count >= 1 and distinct_h >= 2,
      string.format("fx=%d L>R=%d R>L=%d heights=%d", valid_fx_count, lr_count, rl_count, distinct_h))
  end
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then check("runner", false, err .. "\n" .. debug.traceback(co)); finish(); return end
  if coroutine.status(co) == "dead" then finish(); return end
  reaper.defer(step)
end
reaper.defer(step)
