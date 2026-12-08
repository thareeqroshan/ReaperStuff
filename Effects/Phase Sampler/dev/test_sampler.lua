-- End-to-end integration test & visual verification for Variation Maker
-- Run with: reaper-sandbox --script "Effects/Phase Sampler/dev/test_sampler.lua" --shots-dir "Effects/Phase Sampler/dev/shots"

local OUT = os.getenv("REAPER_SANDBOX_OUT")
local REPO = os.getenv("REAPER_REPO_ROOT")
local SEP = package.config:sub(1, 1)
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
      local p = {} for i, x in ipairs(v) do p[i] = enc(x) end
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

-- Minimal stereo 16-bit PCM WAV writer for deterministic SFX test fixtures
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

local function make_sfx_wav(path, dur, freq, decay, seed)
  local sr = 44100
  local n = math.floor(sr * dur)
  local l, r = {}, {}
  local st = seed or 12345
  local function rnd()
    st = (st * 1664525 + 1013904223) % 2147483648
    return (st / 1073741824) - 1
  end
  for i = 1, n do
    local t = (i - 1) / sr
    local env = math.min(1, t / 0.004) * math.exp(-t * decay)
    local hit = math.sin(2 * math.pi * (freq * (1 + 1.8 * math.exp(-t * 35))) * t)
    local grit = rnd() * 0.45 * math.exp(-t * (decay * 1.4))
    local sL = (hit * 0.65 + grit) * env
    local sR = (math.sin(2 * math.pi * (freq * 1.006 * (1 + 1.8 * math.exp(-t * 35))) * t) * 0.65 + rnd() * 0.45 * math.exp(-t * (decay * 1.4))) * env
    l[i] = sL * 0.85
    r[i] = sR * 0.85
  end
  write_wav(path, sr, l, r)
end

local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  log("reaper", reaper.GetAppVersion(), "audio", reaper.Audio_IsRunning())

  -- 1. Generate 4 footstep WAVs + 1 multi-hit sheet WAV (2s with 2 hits inside)
  local wav_dir = OUT .. "/wavs"
  reaper.RecursiveCreateDirectory(wav_dir, 0)
  local paths = {}
  local freqs = { 160, 195, 230, 145 }
  for i = 1, 4 do
    local p = wav_dir .. "/Footstep_Gravel_0" .. i .. ".wav"
    make_sfx_wav(p, 0.45, freqs[i], 7.5 + i * 0.7, 1000 + i * 77)
    paths[i] = p
  end
  -- Multi-hit sheet: 1.6s total with two hits (0.0..0.7s and 0.8..1.5s)
  local sheet_p = wav_dir .. "/Impact_Sheet.wav"
  do
    local sr = 44100
    local n = math.floor(sr * 1.6)
    local l, r = {}, {}
    for i = 1, n do
      local t = (i - 1) / sr
      local v = 0
      if t < 0.7 then
        v = math.sin(2 * math.pi * 120 * t) * math.exp(-t * 9) * 0.8
      elseif t >= 0.8 then
        local t2 = t - 0.8
        v = math.sin(2 * math.pi * 260 * t2) * math.exp(-t2 * 10) * 0.8
      end
      l[i] = v; r[i] = v
    end
    write_wav(sheet_p, sr, l, r)
  end

  -- 2. Place all 4 WAVs + 2 trimmed slices of Impact_Sheet.wav onto a source track and select them
  reaper.InsertTrackAtIndex(0, true)
  local src_tr = reaper.GetTrack(0, 0)
  reaper.GetSetMediaTrackInfo_String(src_tr, "P_NAME", "Source SFX", true)
  local function add_item(path, pos, offs, len, name)
    local it = reaper.AddMediaItemToTrack(src_tr)
    reaper.SetMediaItemInfo_Value(it, "D_POSITION", pos)
    reaper.SetMediaItemInfo_Value(it, "D_LENGTH", len)
    reaper.SetMediaItemInfo_Value(it, "D_FADEINLEN", 0.008)
    reaper.SetMediaItemInfo_Value(it, "D_FADEOUTLEN", 0.025)
    local tk = reaper.AddTakeToMediaItem(it)
    local src = reaper.PCM_Source_CreateFromFile(path)
    reaper.SetMediaItemTake_Source(tk, src)
    reaper.SetMediaItemTakeInfo_Value(tk, "D_STARTOFFS", offs)
    reaper.GetSetMediaItemTakeInfo_String(tk, "P_NAME", name, true)
    reaper.SetMediaItemSelected(it, true)
  end
  for i = 1, 4 do add_item(paths[i], (i - 1) * 0.6, 0, 0.45, "Footstep_Gravel_0" .. i) end
  add_item(sheet_p, 3.0, 0.0, 0.65, "Impact_Heavy_SliceA")
  add_item(sheet_p, 4.0, 0.8, 0.65, "Impact_Sharp_SliceB")
  reaper.UpdateArrange()

  -- 3. Run the companion ReaScript "Create from selection"!
  local create_path = reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Phase Sampler/tRoshan_Variation Maker - Create from selection.lua"
  local _orig_ctx = reaper.get_action_context
  reaper.get_action_context = function()
    local a, _, c, d, e, f, g, h = _orig_ctx()
    return a, create_path, c, d, e, f, g, h
  end
  local ok_run, err_run = xpcall(function() dofile(create_path) end, debug.traceback)
  check("Create from selection script ran cleanly", ok_run, ok_run and "" or tostring(err_run))

  -- Wait for gmem load & ack
  reaper.gmem_attach("tRoshanPhaseSampler")
  local loaded_ok = wait(function() return math.floor(reaper.gmem_read(13) + 0.5) == 6 end, 5)
  local loaded_cnt = math.floor(reaper.gmem_read(13) + 0.5)
  check("All 6 timeline items (4 WAVs + 2 trimmed slices) loaded into Variation Maker", loaded_ok, "loaded=" .. loaded_cnt)
  check("New sampler track created", reaper.CountTracks(0) == 2, "tracks=" .. reaper.CountTracks(0))

  local sampler_tr = reaper.GetTrack(0, 1)
  local fx = 0
  local _, fx_name = reaper.TrackFX_GetFXName(sampler_tr, fx)
  check("Variation Maker FX inserted on new track", fx_name:find("Variation Maker", 1, true) ~= nil, fx_name)

  -- 4. Trigger 8 audition notes in Shuffle mode -> verify multiple distinct slots fire & audio output > 0
  reaper.gmem_write(12, 0) -- reset peak meter telemetry
  local seen_slots = {}
  local distinct = 0
  for i = 1, 8 do
    reaper.gmem_write(94, 1)
    sleep(0.18)
    local sl = math.floor(reaper.gmem_read(10) + 0.5)
    if not seen_slots[sl] then
      seen_slots[sl] = true
      distinct = distinct + 1
    end
  end
  local peak = reaper.gmem_read(12)
  check("Shuffle round-robin cycled across distinct slots", distinct >= 4, "distinct=" .. distinct .. "/6")
  check("Sampler produced real audio output", peak > 0.05, string.format("peak=%.3f", peak))

  -- 5. Enable Humanize + tweak Filter Cutoff to 4200 Hz so colored modulation arcs show clearly, trigger audition, and capture screenshot!
  reaper.gmem_write(96, 1) -- toggle Humanize ON
  reaper.TrackFX_SetParam(sampler_tr, fx, 6, 4200) -- Filter Cutoff = 4.2kHz
  reaper.TrackFX_SetParam(sampler_tr, fx, 7, 32)   -- Resonance = 32%
  reaper.TrackFX_SetParam(sampler_tr, fx, 8, 18)   -- Drive = 18%
  sleep(0.2)
  reaper.gmem_write(94, 1) -- trigger voice so playhead & slot flash are live!
  sleep(0.12)
  local ack1 = shot("sampler_loaded", "Variation Maker")
  check("Captured loaded multi-sample + Humanize screenshot", ack1:find("^ok ") ~= nil, ack1)

  -- 6. Enter Route Mode for Random (source 2) and capture screenshot of Phase Plant glowing knob targets & depth badges!
  reaper.gmem_write(90, 1)
  reaper.gmem_write(95, 2) -- Route Mode: RANDOM
  sleep(0.3)
  local ack2 = shot("sampler_route_mode", "Variation Maker")
  check("Captured Phase Plant Route Mode screenshot", ack2:find("^ok ") ~= nil, ack2)

  -- Also select trimmed slice slot 5 (index 4) and capture screenshot showing trimmed Start/End handles!
  reaper.gmem_write(95, -1) -- exit Route Mode
  reaper.TrackFX_SetParam(sampler_tr, fx, 30, 5) -- slider31 = slot index 5 (Slice B: 0.8..1.45s of 1.6s sheet)
  sleep(0.3)
  local ack3 = shot("sampler_trimmed_slice", "Variation Maker")
  check("Captured trimmed Timeline slice screenshot", ack3:find("^ok ") ~= nil, ack3)
  reaper.gmem_write(90, 0)
end)

local function step()
  local ok, err = coroutine.resume(co)
  if not ok then check("runner", false, err .. "\n" .. debug.traceback(co)); finish(); return end
  if coroutine.status(co) == "dead" then finish(); return end
  reaper.defer(step)
end
reaper.defer(step)
