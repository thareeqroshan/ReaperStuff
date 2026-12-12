-- @noindex
-- End-to-end integration test & visual verification harness for Distance Maker
-- Run with:
--   reaper-sandbox --script "Effects/Perspective Studio/dev/test_perspective.lua" --shots-dir "Effects/Perspective Studio/dev/shots"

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
  repeat
    if fn() then return true end
    coroutine.yield()
  until reaper.time_precise() >= t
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
  elseif t == "boolean" then
    return tostring(v)
  elseif t == "number" then
    return (v ~= v or v == math.huge or v == -math.huge) and "null" or string.format("%.10g", v)
  end
  return "null"
end

local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write(enc({ checks = checks, log = logs }))
  f:close()
  os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

-- Stereo 16-bit PCM WAV writer for broadband harmonic + sibilant test audio
local function write_wav(path, sr, samples_l, samples_r)
  local n = #samples_l
  local data_sz = n * 4
  local f = assert(io.open(path, "wb"))
  f:write("RIFF", string.pack("<I4", 36 + data_sz), "WAVE")
  f:write("fmt ", string.pack("<I4I2I2I4I4I2I2", 16, 1, 2, sr, sr * 4, 4, 16))
  f:write("data", string.pack("<I4", data_sz))
  local buf = {}
  for i = 1, n do
    local l = math.max(-1, math.min(1, samples_l[i]))
    local r = math.max(-1, math.min(1, samples_r[i]))
    buf[#buf + 1] = string.pack("<i2i2", math.floor(l * 32000), math.floor(r * 32000))
    if #buf >= 1024 then f:write(table.concat(buf)); buf = {} end
  end
  if #buf > 0 then f:write(table.concat(buf)) end
  f:close()
end

local function make_broadband_source_wav(path, dur)
  local sr = 44100
  local n = math.floor(sr * dur)
  local l, r = {}, {}
  local st = 98765
  local function rnd()
    st = (st * 1664525 + 1013904223) % 2147483648
    return (st / 1073741824) - 1
  end
  for i = 1, n do
    local t = (i - 1) / sr
    local body = 0.30 * math.sin(2 * math.pi * 180 * t)
               + 0.22 * math.sin(2 * math.pi * 540 * t)
               + 0.16 * math.sin(2 * math.pi * 1600 * t)
    local air  = 0.18 * math.sin(2 * math.pi * 5800 * t)
               + 0.14 * math.sin(2 * math.pi * 8400 * t)
               + 0.12 * rnd()
    local puls = 0.65 + 0.35 * math.sin(2 * math.pi * 3.0 * t)
    l[i] = (body + air) * puls * 0.75
    r[i] = (body + air * 0.96) * puls * 0.75
  end
  write_wav(path, sr, l, r)
end

local function run_script_with_context(path)
  local orig_ctx = reaper.get_action_context
  reaper.get_action_context = function()
    local a, _, c, d, e, f, g, h = orig_ctx()
    return a, path, c, d, e, f, g, h
  end
  local ok, res = xpcall(function() return dofile(path) end, debug.traceback)
  reaper.get_action_context = orig_ctx
  return ok, res
end

local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  log("reaper", reaper.GetAppVersion(), "audio", reaper.Audio_IsRunning())

  -- 1. Create track, broadband audio item, and load Distance Maker JSFX
  local wav_dir = OUT .. "/wavs"
  reaper.RecursiveCreateDirectory(wav_dir, 0)
  local wav_path = wav_dir .. "/Dialogue_Broadband.wav"
  make_broadband_source_wav(wav_path, 6.0)

  reaper.InsertTrackAtIndex(0, true)
  local tr = reaper.GetTrack(0, 0)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "Dialogue Perspective", true)
  reaper.SetOnlyTrackSelected(tr)

  local item = reaper.AddMediaItemToTrack(tr)
  reaper.SetMediaItemInfo_Value(item, "D_POSITION", 0.0)
  reaper.SetMediaItemInfo_Value(item, "D_LENGTH", 6.0)
  local take = reaper.AddTakeToMediaItem(item)
  reaper.SetMediaItemTake_Source(take, reaper.PCM_Source_CreateFromFile(wav_path))
  reaper.UpdateArrange()

  local jsfx_name = "JS:tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx"
  local fx = reaper.TrackFX_AddByName(tr, jsfx_name, false, -1)
  check("Distance Maker JSFX loaded", fx >= 0, jsfx_name)
  if fx < 0 then return end

  local np = reaper.TrackFX_GetNumParams(tr, fx)
  local _, fx_disp = reaper.TrackFX_GetFXName(tr, fx)
  check("Distance Maker compiled with all 62 parameters", np >= 62, string.format("%s (params=%d)", tostring(fx_disp), np))

  reaper.gmem_attach("tRoshanPerspectiveStudio")
  local hb0 = reaper.gmem_read(0)
  local alive = wait(function() return reaper.gmem_read(0) > hb0 + 2 end, 4)
  check("Audio @block heartbeat running cleanly", alive, "hb=" .. tostring(reaper.gmem_read(0)))

  -- Open floating JSFX window early so Xvfb renders @gfx live throughout
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(0.6)

  -- 2. Test NEAR / CLEAR LINE-OF-SIGHT audio output & brightness
  reaper.TrackFX_SetParam(tr, fx, 0, 1) -- Scene 1: Close whisper (0.8m, Clear LOS)
  sleep(0.25)
  reaper.SetEditCurPos(0.1, false, false)
  reaper.OnPlayButton()
  sleep(0.20)
  reaper.gmem_write(20, 1) -- Reset RMS / HF / NaN accumulators
  sleep(0.45)

  local pk_near   = reaper.gmem_read(10)
  local sq_near   = reaper.gmem_read(11)
  local hf_near   = reaper.gmem_read(12)
  local n_near    = reaper.gmem_read(13)
  local nan_near  = reaper.gmem_read(14)
  local st_near   = math.floor(reaper.gmem_read(7) + 0.5)
  local rms_near  = (n_near > 0) and math.sqrt(sq_near / n_near) or 0
  local brt_near  = (sq_near > 1e-12) and (hf_near / sq_near) or 0

  check("Near/Clear produces finite non-zero audio output", pk_near > 0.05 and rms_near > 0.02 and nan_near == 0,
    string.format("peak=%.3f rms=%.4f nan=%.0f", pk_near, rms_near, nan_near))
  check("Near/Clear state is Emerald Clear LOS (state=0)", st_near == 0, "state=" .. st_near)

  -- Switch to Scene 2 (Across the room: 4.5m clear Emerald ray with visible wood door partition) for clear LOS screenshot
  reaper.TrackFX_SetParam(tr, fx, 0, 2)
  sleep(0.35)
  local ack1 = shot("perspective_clear", "Distance Maker")
  check("Captured Clear Line-of-Sight screenshot (perspective_clear)", ack1:find("^ok ") ~= nil, ack1)

  -- 3. Test FAR / CONCRETE-OCCLUDED audio output & verify Near/Clear is louder AND brighter
  reaper.TrackFX_SetParam(tr, fx, 0, 3)  -- Scene 3: Behind a door
  sleep(0.15)
  reaper.TrackFX_SetParam(tr, fx, 10, 4) -- Wall Material = 4 (Concrete: -42 dB, 380 Hz LPF)
  reaper.TrackFX_SetParam(tr, fx, 1, 18) -- Source Distance = 18.0 m behind Concrete wall
  reaper.TrackFX_SetParam(tr, fx, 30, 36) -- Stage View = 36m so 18m source + wall + listener all frame cleanly
  sleep(0.30)
  reaper.SetEditCurPos(0.5, false, false)
  reaper.gmem_write(20, 1) -- Reset accumulators
  sleep(0.45)

  local pk_occ   = reaper.gmem_read(10)
  local sq_occ   = reaper.gmem_read(11)
  local hf_occ   = reaper.gmem_read(12)
  local n_occ    = reaper.gmem_read(13)
  local nan_occ  = reaper.gmem_read(14)
  local st_occ   = math.floor(reaper.gmem_read(7) + 0.5)
  local pct_occ  = reaper.gmem_read(5)
  local lpf_occ  = reaper.gmem_read(4)
  local rms_occ  = (n_occ > 0) and math.sqrt(sq_occ / n_occ) or 0
  local brt_occ  = (sq_occ > 1e-12) and (hf_occ / sq_occ) or 0

  check("Far/Concrete-Occluded state is Coral Occluded (state=2, occl>85%)",
    st_occ == 2 and pct_occ > 85 and lpf_occ < 600 and nan_occ == 0,
    string.format("state=%d occl=%.1f%% lpf=%.0fHz nan=%.0f", st_occ, pct_occ, lpf_occ, nan_occ))
  check("Near/Clear is measurably louder than Far/Concrete-Occluded",
    rms_near > rms_occ * 5.0 and rms_occ > 0,
    string.format("rms_near=%.4f vs rms_occ=%.5f (ratio=%.1fx)", rms_near, rms_occ, rms_near / math.max(rms_occ, 1e-9)))
  check("Near/Clear is measurably brighter (HF/total ratio) than Far/Concrete-Occluded",
    brt_near > brt_occ * 3.0,
    string.format("hf_ratio_near=%.4f vs hf_ratio_occ=%.5f (ratio=%.1fx)", brt_near, brt_occ, brt_near / math.max(brt_occ, 1e-9)))

  local ack2 = shot("perspective_occluded_wall", "Distance Maker")
  check("Captured Occluded Wall screenshot (perspective_occluded_wall)", ack2:find("^ok ") ~= nil, ack2)

  reaper.OnStopButton()
  sleep(0.25)

  -- 4. Test Built-in Audition Trigger & Helmet / Comms Worldizer Scene (with transport stopped)
  reaper.TrackFX_SetParam(tr, fx, 0, 7) -- Scene 7: Helmet radio
  sleep(0.25)
  local trig_before = math.floor(reaper.gmem_read(15) + 0.5)
  reaper.gmem_write(20, 1) -- Reset meters while transport is stopped
  sleep(0.10)
  reaper.gmem_write(21, 1) -- Fire built-in formant dialogue burst trigger
  local trig_ok = wait(function() return math.floor(reaper.gmem_read(15) + 0.5) > trig_before end, 3)
  sleep(0.35)
  local pk_trig  = reaper.gmem_read(10)
  local nan_trig = reaper.gmem_read(14)

  check("Built-in Test Burst trigger synthesized finite audio on stopped transport",
    trig_ok and pk_trig > 0.02 and nan_trig == 0,
    string.format("trig=%d->%d peak=%.3f nan=%.0f", trig_before, math.floor(reaper.gmem_read(15) + 0.5), pk_trig, nan_trig))

  -- Re-fire burst right before screenshot so "BURST LIVE" & live meter show in Helmet / Comms UI
  reaper.gmem_write(21, 1)
  sleep(0.14)
  local ack3 = shot("perspective_helmet_comms", "Distance Maker")
  check("Captured Helmet / Comms Worldizer screenshot (perspective_helmet_comms)", ack3:find("^ok ") ~= nil, ack3)
  sleep(0.9) -- Let burst tail finish cleanly

  -- 5. Test Companion Script 1: Snap perspective to scene cuts.lua
  local scripts_dir = reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Perspective Studio"
  local snap_script = scripts_dir .. "/tRoshan_Distance Maker - Snap perspective to scene cuts.lua"
  local export_script = scripts_dir .. "/tRoshan_Distance Maker - Export attenuation table.lua"
  local helper = dofile(scripts_dir .. "/Functions/Perspective Studio helper.lua")

  reaper.AddProjectMarker2(0, false, 0.0, 0.0, "SC01 - Intimate Close", 1, 0)
  reaper.AddProjectMarker2(0, false, 1.0, 0.0, "SC02 - Next Room Door", 2, 0)
  reaper.AddProjectMarker2(0, true,  2.0, 2.8, "SC03 - Down Hallway",   3, 0)
  reaper.AddProjectMarker2(0, false, 3.0, 0.0, "SC04 - Underwater",     4, 0)

  reaper.SetOnlyTrackSelected(tr)
  _G.PERSPECTIVE_STUDIO_SNAP_OPTS = { auto = true, include_markers = true, include_regions = true }
  local ok_snap_run, snap_ret = run_script_with_context(snap_script)
  _G.PERSPECTIVE_STUDIO_SNAP_OPTS = nil

  check("Snap perspective to scene cuts script ran without error",
    ok_snap_run and type(snap_ret) == "table" and snap_ret.ok == true,
    ok_snap_run and "" or tostring(snap_ret))

  local env = reaper.GetFXEnvelope(tr, fx, 0, false)
  local pt_cnt = env and reaper.CountEnvelopePoints(env) or 0
  check("Scene-cut automation envelope created with 4 square-step points", pt_cnt == 4, "points=" .. pt_cnt)

  if env and pt_cnt == 4 then
    local env_min, env_max = helper.get_fx_envelope_range(env, tr, fx, 0)
    for i = 1, 8 do
      local name = helper.SCENES[i].name
      check("Preset name maps to " .. i, helper.match_scene_from_text(name, 0) == i, name)
    end
    local expected_scenes = { 1, 3, 4, 8 }
    local mid_times = { 0.5, 1.5, 2.5, 3.5 }
    local all_square_ok = true
    local detail_parts = {}
    for i = 1, 4 do
      local _, _, _, shape = reaper.GetEnvelopePoint(env, i - 1)
      local _, eval_v = reaper.Envelope_Evaluate(env, mid_times[i], 44100, 0)
      local got_sc = helper.env_value_to_scene(eval_v, env_min, env_max)
      detail_parts[#detail_parts + 1] = string.format("t=%.1fs:sc=%d(shape=%d)", mid_times[i], got_sc, shape)
      if shape ~= 1 or got_sc ~= expected_scenes[i] then
        all_square_ok = false
      end
    end
    check("Square-step envelope holds exact mapped scenes (1, 3, 4, 8) between cuts",
      all_square_ok, table.concat(detail_parts, ", "))
  end

  -- 6. Test Companion Script 2: Export attenuation table.lua
  -- Remove Scene envelope temporarily so manual curve parameter tweaks aren't overridden
  if env then reaper.DeleteEnvelopePointRange(env, -1, 100) end
  reaper.TrackFX_SetParam(tr, fx, 12, 2)    -- Rolloff Curve = 2 (S-Curve)
  reaper.TrackFX_SetParam(tr, fx, 13, 1.5)  -- Min Distance = 1.5 m
  reaper.TrackFX_SetParam(tr, fx, 14, 50.0) -- Max Distance = 50.0 m
  reaper.TrackFX_SetParam(tr, fx, 15, 42.0) -- Max Attenuation = 42.0 dB
  reaper.TrackFX_SetParam(tr, fx, 17, 120)  -- Air Absorption = 120%
  reaper.TrackFX_SetParam(tr, fx, 18, 3)    -- Space Type = 3 (Hallway)
  sleep(0.15)

  local csv_out = OUT .. "/attenuation_export.csv"
  local md_out  = OUT .. "/attenuation_export.md"
  _G.PERSPECTIVE_STUDIO_EXPORT_OPTS = {
    auto    = true,
    out_csv = csv_out,
    out_md  = md_out,
  }
  local ok_exp_run, exp_ret = run_script_with_context(export_script)
  _G.PERSPECTIVE_STUDIO_EXPORT_OPTS = nil

  check("Export attenuation table script ran without error",
    ok_exp_run and type(exp_ret) == "table" and #exp_ret.rows >= 10,
    ok_exp_run and ("rows=" .. tostring(exp_ret and #exp_ret.rows)) or tostring(exp_ret))

  if ok_exp_run and type(exp_ret) == "table" and #exp_ret.rows >= 4 then
    local rows = exp_ret.rows
    local first_r = rows[1]
    local min_r   = rows[2]
    local last_r  = rows[#rows]
    local monotonic_ok = true
    for i = 2, #rows do
      if rows[i].gain_db > rows[i - 1].gain_db + 1e-5 then monotonic_ok = false end
      if rows[i].air_lpf_hz > rows[i - 1].air_lpf_hz + 1e-3 then monotonic_ok = false end
    end
    local endpoints_ok = math.abs(min_r.distance_m - 1.5) < 0.02
      and math.abs(min_r.gain_db - 0.0) < 0.02
      and math.abs(last_r.distance_m - 50.0) < 0.05
      and math.abs(last_r.gain_db - (-42.0)) < 0.05
      and last_r.reverb_wet_pct > first_r.reverb_wet_pct
    check("Exported Wwise/FMOD breakpoint table matches S-Curve endpoints & monotonic rolloff",
      monotonic_ok and endpoints_ok and reaper.file_exists(csv_out) and reaper.file_exists(md_out),
      string.format("1.5m->%.2fdB/%.0fHz, 50m->%.2fdB/%.0fHz/wet=%.1f%%",
        min_r.gain_db, min_r.air_lpf_hz, last_r.gain_db, last_r.air_lpf_hz, last_r.reverb_wet_pct))
  end
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then
    check("runner", false, tostring(err) .. "\n" .. debug.traceback(co))
    finish()
    return
  end
  if coroutine.status(co) == "dead" then
    finish()
    return
  end
  reaper.defer(step)
end

reaper.defer(step)
