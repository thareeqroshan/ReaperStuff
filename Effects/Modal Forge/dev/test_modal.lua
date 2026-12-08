-- @noindex
-- End-to-end integration test & visual verification harness for Resonance Maker
-- Run with:
--   reaper-sandbox --script "Effects/Modal Forge/dev/test_modal.lua" --shots-dir "Effects/Modal Forge/dev/shots"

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

-- Dry impact transient (5ms broadband click followed by silence) to test resonant tail
local function make_dry_impulse_wav(path, dur)
  local sr = 44100
  local n = math.floor(sr * dur)
  local l, r = {}, {}
  local st = 13579
  local function rnd()
    st = (st * 1664525 + 1013904223) % 2147483648
    return (st / 1073741824) - 1
  end
  for i = 1, n do
    local t = (i - 1) / sr
    local v = 0.0
    if t >= 0.05 and t < 0.062 then
      local dt = t - 0.05
      v = (0.75 * rnd() + 0.4 * math.sin(2 * math.pi * 600 * dt)) * math.exp(-dt * 420)
    end
    l[i] = v
    r[i] = v
  end
  write_wav(path, sr, l, r)
end

-- Multi-harmonic metal bell WAV with known partial frequencies for FFT material capture test
local BELL_PARTIALS = {
  { freq = 330.0,  amp = 0.40, t60 = 1.6 },
  { freq = 660.0,  amp = 0.34, t60 = 1.2 },
  { freq = 910.0,  amp = 0.28, t60 = 1.0 },
  { freq = 1485.0, amp = 0.22, t60 = 0.85 },
  { freq = 2240.0, amp = 0.16, t60 = 0.70 },
  { freq = 3190.0, amp = 0.12, t60 = 0.55 },
}

local function make_metal_bell_wav(path, dur)
  local sr = 44100
  local n = math.floor(sr * dur)
  local l, r = {}, {}
  for i = 1, n do
    local t = (i - 1) / sr
    local v = 0.0
    if t >= 0.01 then
      local dt = t - 0.01
      local atk = math.min(1.0, dt / 0.002)
      for _, p in ipairs(BELL_PARTIALS) do
        local env = math.exp(-6.907755 * dt / p.t60)
        v = v + p.amp * atk * env * math.sin(2 * math.pi * p.freq * dt)
      end
    end
    v = v * 0.65
    l[i] = v
    r[i] = v
  end
  write_wav(path, sr, l, r)
end

local function run_script_with_context(path)
  -- Run on the main Lua thread (outside the test coroutine) via reaper.defer,
  -- matching real REAPER action execution (GetAudioAccessorSamples requires main lua_State).
  local done, ok, res = false, false, nil
  reaper.defer(function()
    local orig_ctx = reaper.get_action_context
    reaper.get_action_context = function()
      local a, _, c, d, e, f, g, h = orig_ctx()
      return a, path, c, d, e, f, g, h
    end
    ok, res = xpcall(function() return dofile(path) end, debug.traceback)
    reaper.get_action_context = orig_ctx
    done = true
  end)
  wait(function() return done end, 10)
  return ok, res
end

local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  log("reaper", reaper.GetAppVersion(), "audio", reaper.Audio_IsRunning())

  local wav_dir = OUT .. "/wavs"
  reaper.RecursiveCreateDirectory(wav_dir, 0)
  local imp_wav = wav_dir .. "/Dry_Impact.wav"
  local bell_wav = wav_dir .. "/Metal_Bell.wav"
  make_dry_impulse_wav(imp_wav, 2.0)
  make_metal_bell_wav(bell_wav, 1.8)

  -- 1. Create track with dry impact item + load Resonance Maker JSFX
  reaper.InsertTrackAtIndex(0, true)
  local tr = reaper.GetTrack(0, 0)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "Modal Foley", true)
  reaper.SetOnlyTrackSelected(tr)

  local imp_item = reaper.AddMediaItemToTrack(tr)
  reaper.SetMediaItemInfo_Value(imp_item, "D_POSITION", 0.0)
  reaper.SetMediaItemInfo_Value(imp_item, "D_LENGTH", 2.0)
  local imp_take = reaper.AddTakeToMediaItem(imp_item)
  reaper.SetMediaItemTake_Source(imp_take, reaper.PCM_Source_CreateFromFile(imp_wav))
  reaper.UpdateArrange()

  local jsfx_name = "JS:tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx"
  local fx = reaper.TrackFX_AddByName(tr, jsfx_name, false, -1)
  check("Resonance Maker JSFX loaded", fx >= 0, jsfx_name)
  if fx < 0 then return end

  local np = reaper.TrackFX_GetNumParams(tr, fx)
  local _, fx_disp = reaper.TrackFX_GetFXName(tr, fx)
  check("Resonance Maker compiled with all 20 parameters", np >= 20, string.format("%s (params=%d)", tostring(fx_disp), np))

  reaper.gmem_attach("tRoshanModalForge")
  local inst_id = math.floor((reaper.TrackFX_GetParam(tr, fx, 19) or 0) + 0.5)
  reaper.gmem_write(9, inst_id)  -- target telemetry to this instance
  reaper.gmem_write(23, inst_id) -- target test hooks to this instance

  local hb0 = reaper.gmem_read(10)
  local alive = wait(function() return reaper.gmem_read(10) > hb0 + 2 end, 4)
  check("Audio @block heartbeat running cleanly", alive, "hb=" .. tostring(reaper.gmem_read(10)))

  -- Open floating JSFX window for live @gfx verification
  reaper.TrackFX_Show(tr, fx, 3)
  sleep(0.5)

  -- Capture default idle UI screenshot
  local ack1 = shot("modal_default", "Resonance Maker")
  check("Captured Default UI screenshot (modal_default)", ack1:find("^ok ") ~= nil, ack1)

  -- 2. Test dry impulse excitation -> rich resonant tail (Hollow Wood vs Crystal Glass)
  -- First: Corner A = Hollow Wood (X=0, Y=0)
  reaper.TrackFX_SetParam(tr, fx, 11, 0.0) -- Morph X = 0
  reaper.TrackFX_SetParam(tr, fx, 12, 0.0) -- Morph Y = 0 (Hollow Wood)
  reaper.TrackFX_SetParam(tr, fx, 2, 1.4)  -- Decay = 1.4s
  reaper.gmem_write(11, 0)
  sleep(0.15)
  reaper.SetEditCurPos(0.0, false, false)
  reaper.OnPlayButton()
  sleep(0.16) -- Past the 50..62ms dry impulse, right in Hollow Wood's resonant body tail
  local pk_wood = reaper.gmem_read(11)
  local e_wood = reaper.gmem_read(12)
  local cen_wood = reaper.gmem_read(16)
  local nan_wood = reaper.gmem_read(14)
  reaper.OnStopButton()
  sleep(0.25)

  check("Dry impulse excites finite resonant tail on Hollow Wood",
    pk_wood > 0.02 and e_wood > 0.0002 and nan_wood == 0, -- energy is in output-amplitude units since v2
    string.format("peak=%.3f energy=%.3f centroid=%.0fHz nan=%.0f", pk_wood, e_wood, cen_wood, nan_wood))

  -- Second: Corner C = Crystal Glass (X=0, Y=1) -> higher spectral centroid
  reaper.TrackFX_SetParam(tr, fx, 11, 0.0) -- Morph X = 0
  reaper.TrackFX_SetParam(tr, fx, 12, 1.0) -- Morph Y = 1 (Crystal Glass)
  reaper.TrackFX_SetParam(tr, fx, 10, 75)  -- Strike pos 75% (edge -> upper partials)
  reaper.gmem_write(11, 0)
  sleep(0.25)
  reaper.SetEditCurPos(0.0, false, false)
  reaper.OnPlayButton()
  sleep(0.32)
  local pk_glass = reaper.gmem_read(11)
  local e_glass = reaper.gmem_read(12)
  local cen_glass = reaper.gmem_read(16)
  local nan_glass = reaper.gmem_read(14)
  reaper.OnStopButton()
  sleep(0.25)

  check("Crystal Glass produces distinct brighter modal spectrum than Hollow Wood",
    pk_glass > 0.02 and e_glass > 0.01 and nan_glass == 0 and cen_glass > cen_wood * 1.25,
    string.format("wood=%.0fHz vs glass=%.0fHz (ratio=%.2fx) nan=%.0f",
      cen_wood, cen_glass, cen_glass / math.max(1, cen_wood), nan_glass))

  -- 3. Test Built-in Strike Pad Trigger (with transport stopped) & capture active strike shot
  reaper.TrackFX_SetParam(tr, fx, 11, 0.5)
  reaper.TrackFX_SetParam(tr, fx, 12, 0.5)
  reaper.TrackFX_SetParam(tr, fx, 17, 2) -- Mallet: Metal
  sleep(0.20)
  local sc_before = math.floor(reaper.gmem_read(13) + 0.5)
  reaper.gmem_write(11, 0)
  reaper.gmem_write(21, 0.62) -- strike pos X = 0.62
  reaper.gmem_write(20, 0.92) -- velocity = 0.92 (fires strike)
  local strike_ok = wait(function() return math.floor(reaper.gmem_read(13) + 0.5) > sc_before end, 3)
  sleep(0.16)
  local pk_strike = reaper.gmem_read(11)
  local e_strike = reaper.gmem_read(12)
  local nan_strike = reaper.gmem_read(14)

  check("Built-in Strike Pad trigger synthesizes finite audio on stopped transport",
    strike_ok and pk_strike > 0.05 and e_strike > 0.02 and nan_strike == 0,
    string.format("strikes=%d->%d peak=%.3f energy=%.3f nan=%.0f",
      sc_before, math.floor(reaper.gmem_read(13) + 0.5), pk_strike, e_strike, nan_strike))

  local ack2 = shot("modal_active_strike", "Resonance Maker")
  check("Captured Active Strike screenshot (modal_active_strike)", ack2:find("^ok ") ~= nil, ack2)

  -- 4. Test Companion Script 1: Capture material from selected item.lua on Metal Bell WAV
  local scripts_dir = reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Modal Forge"
  local cap_script = scripts_dir .. "/tRoshan_Resonance Maker - Capture material from selected item.lua"
  local var_script = scripts_dir .. "/tRoshan_Resonance Maker - Create surface variations.lua"

  -- Put the bell WAV on track 2 and select it
  reaper.InsertTrackAtIndex(1, true)
  local bell_tr = reaper.GetTrack(0, 1)
  reaper.GetSetMediaTrackInfo_String(bell_tr, "P_NAME", "Bell Source", true)
  local bell_item = reaper.AddMediaItemToTrack(bell_tr)
  reaper.SetMediaItemInfo_Value(bell_item, "D_POSITION", 0.0)
  reaper.SetMediaItemInfo_Value(bell_item, "D_LENGTH", 1.8)
  local bell_take = reaper.AddTakeToMediaItem(bell_item)
  reaper.SetMediaItemTake_Source(bell_take, reaper.PCM_Source_CreateFromFile(bell_wav))
  reaper.SelectAllMediaItems(0, false)
  reaper.SetMediaItemSelected(bell_item, true)
  reaper.SetOnlyTrackSelected(tr) -- Target existing Resonance Maker on Track 1
  reaper.UpdateArrange()

  local cap_seq_before = math.floor(reaper.gmem_read(34) + 0.5)
  _G.MODAL_FORGE_SILENT = true
  local ok_cap, res_cap = run_script_with_context(cap_script)
  _G.MODAL_FORGE_SILENT = nil
  local cap_err_detail = (not ok_cap) and tostring(res_cap) or (type(res_cap) == "table" and not res_cap.ok and tostring(res_cap.err) or "")

  check("Capture material from selected item script ran without error",
    ok_cap and (type(res_cap) ~= "table" or res_cap.ok == true), cap_err_detail)

  local cap_loaded = wait(function() return math.floor(reaper.gmem_read(34) + 0.5) > cap_seq_before end, 4)
  sleep(0.25)

  local cap_valid = math.floor(reaper.gmem_read(30) + 0.5)
  local cap_f0 = reaper.gmem_read(31)
  local cap_cnt = math.floor(reaper.gmem_read(32) + 0.5)
  local corner_a = math.floor(reaper.gmem_read(35) + 0.5)
  local freqs = {}
  for k = 0, 27 do freqs[#freqs + 1] = reaper.gmem_read(440 + k) end

  -- Verify at least 4 of our 6 synthesized bell partial frequencies appear within 3% in Resonance Maker's loaded modes
  local matched = 0
  for _, bp in ipairs(BELL_PARTIALS) do
    for _, f in ipairs(freqs) do
      if f > 0 and math.abs(f - bp.freq) / bp.freq < 0.03 then
        matched = matched + 1
        break
      end
    end
  end

  check("Captured bell partials transferred via gmem and match synthesized frequencies",
    cap_loaded and cap_valid == 1 and corner_a == 12 and matched >= 4,
    string.format("valid=%d cnt=%d f0=%.1fHz cornerA=%d matched=%d/6", cap_valid, cap_cnt, cap_f0, corner_a, matched))

  -- Fire a strike on the newly captured material so Modal Harp & Chladni field animate for screenshot
  reaper.gmem_write(21, 0.42)
  reaper.gmem_write(20, 0.85)
  sleep(0.18)
  local ack3 = shot("modal_captured_material", "Resonance Maker")
  check("Captured Material screenshot (modal_captured_material)", ack3:find("^ok ") ~= nil, ack3)

  -- 5. Test Companion Script 2: Create surface variations.lua
  reaper.SelectAllMediaItems(0, false)
  reaper.SetMediaItemSelected(imp_item, true)
  local tracks_before = reaper.CountTracks(0)
  _G.MODAL_FORGE_SILENT = true
  local ok_var, err_var = run_script_with_context(var_script)
  _G.MODAL_FORGE_SILENT = nil
  local tracks_after = reaper.CountTracks(0)

  local var_fx_ok = 0
  local var_items_ok = 0
  for ti = 0, tracks_after - 1 do
    local t_tr = reaper.GetTrack(0, ti)
    local _, t_nm = reaper.GetSetMediaTrackInfo_String(t_tr, "P_NAME", "", false)
    if t_nm:find("^Surface %- ") then
      if reaper.TrackFX_GetCount(t_tr) >= 1 then var_fx_ok = var_fx_ok + 1 end
      if reaper.CountTrackMediaItems(t_tr) >= 1 then var_items_ok = var_items_ok + 1 end
    end
  end

  check("Create surface variations script created 4 surface tracks (Wood/Metal/Stone/Glass) with Resonance Maker & items",
    ok_var and (tracks_after - tracks_before) == 4 and var_fx_ok == 4 and var_items_ok == 4,
    string.format("tracks=%d->%d fx=%d/4 items=%d/4 err=%s", tracks_before, tracks_after, var_fx_ok, var_items_ok, tostring(err_var or "")))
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
