-- Scripted UI screenshots for Variation Maker: loads up to 17 generated SFX through the real
-- loader scripts, then runs a scenario file that sets params, drives the mouse test hook and
-- takes shots. Run with:
--   reaper-sandbox --script "Effects/Phase Sampler/dev/ui_shots.lua" --shots-dir /tmp/shots
-- Pick another scenario file with --env PS_SCEN=/abs/path/scen.lua (default: dev/ui_scenarios.lua).
-- Mouse coordinates are @gfx pixels (screenshot y minus the 29 px REAPER FX header).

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


local SC = os.getenv("PS_SCEN") or (REPO .. "/Effects/Phase Sampler/dev/ui_scenarios.lua")
local co = coroutine.create(function()
  sleep(0.4)
  if reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  wait(function() return reaper.Audio_IsRunning() == 1 end, 5)
  local wav_dir = OUT .. "/wavs"
  reaper.RecursiveCreateDirectory(wav_dir, 0)
  local names = {"Kick_Thump","Snare_Crack","Hat_Tick","Footstep_Gravel_01","Footstep_Gravel_02","Impact_Metal","Whoosh_Short","Door_Slam","Glass_Clink","Body_Fall","Cloth_Rustle","Zap_Laser","Coin_Pickup","Thud_Wood","Splash_Small","Rock_Hit","Bell_Ding"}
  local paths = {}
  for i = 1, #names do
    local p = wav_dir .. "/" .. names[i] .. ".wav"
    make_sfx_wav(p, 0.3 + (i % 4) * 0.15, 110 + i * 23, 5 + (i % 5) * 2, 1000 + i * 77)
    paths[i] = p
  end
  reaper.InsertTrackAtIndex(0, true)
  local src_tr = reaper.GetTrack(0, 0)
  local items = {}
  for i = 1, #names do
    local it = reaper.AddMediaItemToTrack(src_tr)
    reaper.SetMediaItemInfo_Value(it, "D_POSITION", (i - 1) * 1.0)
    reaper.SetMediaItemInfo_Value(it, "D_LENGTH", 0.3 + (i % 4) * 0.15)
    local tk = reaper.AddTakeToMediaItem(it)
    reaper.SetMediaItemTake_Source(tk, reaper.PCM_Source_CreateFromFile(paths[i]))
    reaper.GetSetMediaItemTakeInfo_String(tk, "P_NAME", names[i], true)
    items[i] = it
  end
  local sdir = reaper.GetResourcePath() .. "/Scripts/tRoshan Scripts/Effects/Phase Sampler/"
  local function run_script(fname)
    local p = sdir .. fname
    local _o = reaper.get_action_context
    reaper.get_action_context = function() local a, _, c, d, e, f, g, h = _o(); return a, p, c, d, e, f, g, h end
    local ok, err = xpcall(function() dofile(p) end, debug.traceback)
    reaper.get_action_context = _o
    check("ran " .. fname, ok, ok and "" or tostring(err))
  end
  reaper.gmem_attach("tRoshanPhaseSampler")
  local E = {}
  E.log, E.check, E.sleep, E.wait = log, check, sleep, wait
  -- Every shot doubles as a compile check: a JSFX compile error leaves a small error window
  E.shot = function(name, title)
    local a = shot(name, title)
    local w = tonumber(a:match("^ok (%d+)x")) or 0
    if w < 978 then check("shot " .. name .. " shows the full 980 px UI", false, a .. " (compile error? open the shot)") end
    return a
  end
  E.loaded = function() return math.floor(reaper.gmem_read(13) + 0.5) end
  E.select = function(a, b)
    reaper.SelectAllMediaItems(0, false)
    for i = a, b do reaper.SetMediaItemSelected(items[i], true) end
    reaper.UpdateArrange()
  end
  E.create = function(a, b) E.select(a, b); run_script("tRoshan_Variation Maker - Create from selection.lua")
    E.wait(function() return E.loaded() == b - a + 1 end, 5); E.tr = reaper.GetTrack(0, 1); sleep(0.3) end
  E.add = function(a, b) local n0 = E.loaded(); E.select(a, b); reaper.SetOnlyTrackSelected(E.tr)
    run_script("tRoshan_Variation Maker - Load selection into sampler.lua")
    E.wait(function() return E.loaded() == n0 + b - a + 1 end, 5); sleep(0.3) end
  E.param = function(i, v) reaper.TrackFX_SetParam(E.tr, 0, i, v) end
  E.mouse = function(x, y, cap) reaper.gmem_write(95, -2); reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); reaper.gmem_write(90, 1) end
  E.click = function(x, y, cap) E.mouse(x, y, 0); sleep(0.1); E.mouse(x, y, cap or 1); sleep(0.12); E.mouse(x, y, 0); sleep(0.15) end
  E.release = function() reaper.gmem_write(90, 0); sleep(0.1) end
  E.route = function(src) reaper.gmem_write(95, src); reaper.gmem_write(90, 1); sleep(0.3) end
  E.audition = function() reaper.gmem_write(94, 1) end
  local fn = assert(loadfile(SC))
  fn()(E)
end)
local function step()
  local ok, err = coroutine.resume(co)
  if not ok then check("runner", false, err .. "\n" .. debug.traceback(co)); finish(); return end
  if coroutine.status(co) == "dead" then finish(); return end
  reaper.defer(step)
end
reaper.defer(step)
