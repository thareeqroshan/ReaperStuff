-- LFO Maker sandbox test runner: run by the sandbox REAPER's __startup.lua. Each test file in LFO_TDIR returns
-- function(T); tests run one after another inside a defer loop (T.sleep yields). Results go to LFO_OUT\result.json.
-- LFO_OUT\progress.jsonl gets one JSON line per event as it happens (each test's start and end, every check and log
-- line), so a run that hangs or crashes still shows how far it got.
local OUT, TDIR = os.getenv("LFO_OUT"), os.getenv("LFO_TDIR")
local checks, logs = {}, {}
local enc -- the JSON encoder, defined further down
local function progress(ev)
  local f = io.open(OUT .. "\\progress.jsonl", "a")
  if f then f:write(enc(ev), "\n"); f:close() end
end
local T = {}
-- where sandbox.ps1 installs the package: where ReaPack puts it (repository "tRoshan Scripts", category "Effects/LFO Maker")
T.JSFX_DIR = "tRoshan Scripts/Effects/LFO Maker"
T.JSFX = "JS:" .. T.JSFX_DIR .. "/lfo_maker.jsfx"
T.SERVICE = reaper.GetResourcePath() .. "\\Scripts\\tRoshan Scripts\\Effects\\LFO Maker\\tRoshan_LFO Maker - Link service.lua"
T.TOGGLE = reaper.GetResourcePath() .. "\\Scripts\\tRoshan Scripts\\Effects\\LFO Maker\\tRoshan_LFO Maker - Start link service with REAPER.lua"
-- the sandbox's own __startup.lua (it runs this runner): t_autostart changes it, the runner puts it back after each test
T.STARTUP = reaper.GetResourcePath() .. "\\Scripts\\__startup.lua"
function T.log(...)
  local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
  logs[#logs + 1] = table.concat(t, " ")
  progress({ ev = "log", line = logs[#logs] })
end
function T.check(name, ok, detail)
  local c = { name = name, ok = not not ok, detail = detail ~= nil and tostring(detail) or "" }
  checks[#checks + 1] = c
  progress({ ev = "check", name = c.name, ok = c.ok, detail = c.detail })
  return ok
end
function T.sleep(s) local t = reaper.time_precise() + s; repeat coroutine.yield() until reaper.time_precise() >= t end
function T.wait(fn, timeout) local t = reaper.time_precise() + (timeout or 5); repeat if fn() then return true end coroutine.yield() until reaper.time_precise() >= t; return false end
local shotn = 0
function T.shot(name, title) -- the harness captures the sandbox window whose title contains `title`
  shotn = shotn + 1
  local req = OUT .. "\\shotreq_" .. shotn .. ".txt"
  local f = assert(io.open(req .. ".tmp", "w")); f:write(name .. "\n" .. title .. "\n"); f:close(); os.rename(req .. ".tmp", req)
  local ack = OUT .. "\\shotack_" .. shotn .. ".txt"
  T.wait(function() return reaper.file_exists(ack) end, 10)
  local a = io.open(ack); local s = a and a:read("l") or "no ack"; if a then a:close() end
  T.log("shot", name, s)
  return s
end
function T.new_track(name)
  local n = reaper.CountTracks(0)
  reaper.InsertTrackAtIndex(n, true)
  local tr = reaper.GetTrack(0, n)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", name or "test", true)
  return tr
end
function T.add_lfo(tr)
  local fx = reaper.TrackFX_AddByName(tr, T.JSFX, false, -1)
  assert(fx >= 0, T.JSFX .. " not found")
  return fx
end
function T.clear() for i = reaper.CountTracks(0) - 1, 0, -1 do reaper.DeleteTrack(reaper.GetTrack(0, i)) end end
-- the FX's <JS ...> block from the track chunk (slider values line + serialized data)
function T.js_state(tr, fx)
  local _, ch = reaper.GetTrackStateChunk(tr, "", false)
  local i, found = 0, nil
  for blk in ch:gmatch("\n(<JS [^\n]*\n.-\n>)") do
    if i == fx then found = blk end
    i = i + 1
  end
  return found or ""
end
function T.params(tr, fx, list) local v = {} for i, p in ipairs(list) do v[i] = reaper.TrackFX_GetParam(tr, fx, p) end return v end
-- sample params for dur seconds; returns per-param {min,max,distinct}
function T.sample(tr, fx, list, dur, step)
  local st = {}
  for i = 1, #list do st[i] = { min = math.huge, max = -math.huge, n = 0, last = nil, changes = 0, vals = {} } end
  local t1 = reaper.time_precise() + dur
  repeat
    for i, p in ipairs(list) do
      local v = reaper.TrackFX_GetParam(tr, fx, p)
      local s = st[i]
      s.min = math.min(s.min, v); s.max = math.max(s.max, v); s.n = s.n + 1
      if s.last and v ~= s.last then s.changes = s.changes + 1 end
      s.last = v; s.vals[#s.vals + 1] = v
    end
    T.sleep(step or 0.02)
  until reaper.time_precise() >= t1
  return st
end
-- floating FX window and its gfx child (js_ReaScriptAPI)
function T.open_ui(tr, fx)
  reaper.TrackFX_Show(tr, fx, 3)
  local hwnd
  T.wait(function() hwnd = reaper.TrackFX_GetFloatingWindow(tr, fx); return hwnd ~= nil end, 5)
  T.sleep(0.6)
  return hwnd
end
function T.children(hwnd)
  local arr = reaper.new_array({}, 64)
  local n = reaper.JS_Window_ArrayAllChild(hwnd, arr)
  local out = {}
  for _, a in ipairs(arr.table()) do
    local h = reaper.JS_Window_HandleFromAddress(a)
    local _, l, t, r, b = reaper.JS_Window_GetClientRect(h)
    out[#out + 1] = { h = h, class = reaper.JS_Window_GetClassName(h), title = reaper.JS_Window_GetTitle(h), w = r - l, hgt = b - t, l = l, t = t }
  end
  return out
end
-- the JSFX's gfx area (class jsfx_gfx)
function T.gfx_child(hwnd)
  for _, c in ipairs(T.children(hwnd)) do
    if c.class == "jsfx_gfx" then return c end
  end
end
-- LFO Maker window input through its test hook (gmem "WhooshLFOLink" 90..95; logical px of the 920x560 layout).
-- JSFX reads the real cursor (GetCursorPos), so posted mouse messages can't aim; the real mouse is never moved.
function T.ui_on() reaper.gmem_attach("WhooshLFOLink"); reaper.gmem_write(93, 0); reaper.gmem_write(90, 1) end
function T.ui_off() reaper.gmem_write(93, 0); reaper.gmem_write(90, 0) end
function T.ui_move(x, y, cap, wait) reaper.gmem_write(91, x); reaper.gmem_write(92, y); reaper.gmem_write(93, cap or 0); T.sleep(wait or 0.08) end
function T.ui_click(x, y, cap) T.ui_move(x, y, 0); T.ui_move(x, y, cap or 1); T.ui_move(x, y, 0, 0.12) end
function T.ui_rclick(x, y) T.ui_click(x, y, 2) end
function T.ui_dclick(x, y) T.ui_move(x, y, 0); T.ui_move(x, y, 1, 0.06); T.ui_move(x, y, 0, 0.06); T.ui_move(x, y, 1, 0.06); T.ui_move(x, y, 0, 0.12) end
-- drag with the left button (cap 1; add 8 for Shift, 4 for Ctrl: those are held from before the press)
function T.ui_drag(x0, y0, x1, y1, steps, cap)
  cap = cap or 1
  T.ui_move(x0, y0, cap & ~3); T.ui_move(x0, y0, cap)
  steps = steps or 10
  for i = 1, steps do T.ui_move(x0 + (x1 - x0) * i / steps, y0 + (y1 - y0) * i / steps, cap, 0.05) end
  T.ui_move(x1, y1, 0, 0.15)
end
function T.ui_menu(id) reaper.gmem_write(95, id) end -- the next menu returns id
-- (-1: the next menu is shown in the window, to be clicked); a key for an open menu (27 = Esc)
function T.key(k) reaper.gmem_write(89, k) end
-- where the window drew a control (published while the test input is on): see tpos() in the JSFX for the ids
-- link service v7: list entry i (gmem), link i's target values (k = 0..40), its base text
function T.le(i) return 200000 + i * 256 end
function T.lax(i, k) return 400000 + i * 700 + (k or 0) * 17 end
function T.pos(id) return reaper.gmem_read(19000 + id * 2), reaper.gmem_read(19001 + id * 2) end
-- a point in the main graph: f across (0..1), v up (0 = bottom, 1 = top)
function T.g(f, v)
  local x0, y0 = T.pos(21); local x1, y1 = T.pos(22)
  return x0 + (x1 - x0) * f, y1 - (y1 - y0) * v
end
function T.click_id(id, cap) local x, y = T.pos(id); T.ui_click(x, y, cap) end
-- show the next LFO (the window's Add LFO button); it gets selected
function T.add_lane() T.click_id(24); T.sleep(0.35) end
function T.menu_text()
  local t = {}
  for i = 0, reaper.gmem_read(97) - 1 do t[#t + 1] = string.char(math.floor(reaper.gmem_read(18000 + i))) end
  return table.concat(t)
end
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function unb64(s)
  local out, bits, nb = {}, 0, 0
  for c in s:gsub("[^%w%+/]", ""):gmatch(".") do
    bits = ((bits << 6) | (B64:find(c, 1, true) - 1)) & 0xFFFFFF; nb = nb + 6
    if nb >= 8 then nb = nb - 8; out[#out + 1] = string.char((bits >> nb) & 0xFF) end
  end
  return table.concat(out)
end
-- @serialize data of the track's (k+1)-th JSFX as floats: [1] ser_v, [2] sel, [3..514] ENV, [515..1026] STASH,
-- [1027..1034] LU, [1035..1290] SEQ, [1291..1418] STASH4
function T.ser(tr, k)
  local _, ch = reaper.GetTrackStateChunk(tr, "", false)
  local i, raw = 0, nil
  for b in ch:gmatch("<JS_SER\n(.-)\n>") do if i == (k or 0) then raw = b end i = i + 1 end
  if not raw then return {}, "" end
  local d, v = unb64(raw), {}
  for p = 1, #d - 3, 4 do v[#v + 1] = string.unpack("<f", d, p) end
  return v, raw
end
function T.env(v, L) local e = {} for i = 0, 63 do e[i] = v[3 + L * 64 + i] end return e end
function T.seq(v, L) local q = {} for i = 0, 31 do q[i] = v[1035 + L * 32 + i] end return q end
function T.answer(title, value) -- the harness answers the next dialog whose title contains `title`
  local f = assert(io.open(OUT .. "\\answers.txt", "a")); f:write(title, "\t", value, "\n"); f:close()
end
-- how many dialogs whose title contains `title` have shown so far (the harness logs each one when it first sees it,
-- within about 0.1 s)
function T.dialogs(title)
  local f, n = io.open(OUT .. "\\dialogs.txt", "rb"), 0
  if not f then return 0 end
  for line in f:lines() do if (line:match("^[^\t]*") or ""):find(title, 1, true) then n = n + 1 end end
  f:close()
  return n
end
function T.near(a, b, tol) return math.abs(a - b) <= (tol or 1e-4) end
-- set lane L's mode, range and all 12 mode settings (setting only the Mode param keeps the old mode's settings)
function T.lane(tr, fx, L, mode, low, high, p)
  local b = 10 + L * 16
  reaper.TrackFX_SetParam(tr, fx, b, mode)
  reaper.TrackFX_SetParam(tr, fx, b + 1, low); reaper.TrackFX_SetParam(tr, fx, b + 2, high)
  for i = 0, 11 do reaper.TrackFX_SetParam(tr, fx, b + 4 + i, (p or {})[i + 1] or 0) end
end

function enc(v, ind) -- assigns the local `enc` declared at the top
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

local co = coroutine.create(function()
  T.sleep(0.5)
  if not reaper.Audio_IsRunning() or reaper.Audio_IsRunning() == 0 then reaper.Audio_Init() end
  T.wait(function() local r = reaper.Audio_IsRunning(); return r == true or r == 1 end, 5)
  T.log("audio running:", reaper.Audio_IsRunning(), "js api:", reaper.JS_Window_Find ~= nil, "reaper", reaper.GetAppVersion())
  local sf = assert(io.open(T.STARTUP, "rb")); local startup = sf:read("a"); sf:close()
  for name in (os.getenv("LFO_TESTS") or ""):gmatch("[^,]+") do
    local t0 = reaper.time_precise()
    progress({ ev = "start", test = name })
    local ok, err = pcall(function()
      local fn = assert(loadfile(TDIR .. "\\" .. name .. ".lua"))()
      fn(T)
    end)
    if not ok then T.check(name .. " ran without error", false, err) end
    T.clear()
    local f = io.open(T.STARTUP, "rb"); local now = f and f:read("a"); if f then f:close() end
    if now ~= startup then f = assert(io.open(T.STARTUP, "wb")); f:write(startup); f:close(); T.log(name, "left __startup.lua changed: restored") end
    progress({ ev = "end", test = name, sec = reaper.time_precise() - t0 })
  end
end)
local function finish()
  local f = assert(io.open(OUT .. "\\result.tmp", "w"))
  f:write(enc({ checks = checks, log = logs }))
  f:close()
  os.rename(OUT .. "\\result.tmp", OUT .. "\\result.json")
end
local function step()
  local ok, err = coroutine.resume(co)
  if not ok then T.check("runner", false, err .. "\n" .. debug.traceback(co)) finish() return end
  if coroutine.status(co) == "dead" then finish() return end
  reaper.defer(step)
end
progress({ ev = "begin", tests = os.getenv("LFO_TESTS") or "" })
reaper.defer(step)
