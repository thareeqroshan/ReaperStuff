-- @noindex
-- Shared by the Visual Maker dev scripts: a project with the test song and clips, effects from video/, renders.
-- Run through reaper-sandbox --script (needs VM_ASSETS, made by make_assets.py).
local H = { R = reaper, OUT = os.getenv("REAPER_SANDBOX_OUT"), A = os.getenv("VM_ASSETS"), checks = {}, logs = {} }
local R = reaper
H.pkg = os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker"
function H.log(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end H.logs[#H.logs + 1] = table.concat(t, " ") end
function H.check(n, ok, d) H.checks[#H.checks + 1] = { n, ok and true or false, tostring(d or "") } end
local function q(s) return '"' .. s:gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"' end
function H.finish()
  local c, l = {}, {}
  for i, v in ipairs(H.checks) do c[i] = ('{"name":%s,"ok":%s,"detail":%s}'):format(q(v[1]), tostring(v[2]), q(v[3])) end
  for i, v in ipairs(H.logs) do l[i] = q(v) end
  local f = io.open(H.OUT .. "/result.tmp", "w") f:write('{"checks":[' .. table.concat(c, ",") .. '],"log":[' .. table.concat(l, ",") .. "]}") f:close()
  os.rename(H.OUT .. "/result.tmp", H.OUT .. "/result.json")
end
function H.sleep(s) local t = R.time_precise() + s repeat coroutine.yield() until R.time_precise() >= t end
local shots = 0
function H.shot(name, title)
  shots = shots + 1
  local p = H.OUT .. "/shotreq_" .. shots .. ".txt"
  local f = io.open(p .. ".tmp", "w") f:write(name .. "\n" .. (title or "*") .. "\n") f:close() os.rename(p .. ".tmp", p)
  local a, t = H.OUT .. "/shotack_" .. shots .. ".txt", R.time_precise() + 10
  repeat coroutine.yield() until R.file_exists(a) or R.time_precise() > t
  local g = io.open(a) local s = g and g:read("l") or "no ack" if g then g:close() end
  return s
end
function H.run(fn)
  local co = coroutine.create(function() H.sleep(0.4) fn() end)
  local function step()
    local ok, e = coroutine.resume(co)
    if not ok then H.check("script", false, e .. debug.traceback(co)) H.finish() return end
    if coroutine.status(co) == "dead" then H.finish() return end
    R.defer(step)
  end
  R.defer(step)
end
function H.track(i, name) R.InsertTrackAtIndex(i, false) local t = R.GetTrack(0, i) R.GetSetMediaTrackInfo_String(t, "P_NAME", name, true) return t end
function H.media(tr, file, pos) R.SetOnlyTrackSelected(tr) R.SetEditCurPos(pos or 0, false, false) R.InsertMedia(file, 0) return R.GetTrackMediaItem(tr, R.CountTrackMediaItems(tr) - 1) end
function H.read(f) local h = assert(io.open(f)) local s = h:read("a") h:close() return s end
function H.b64(s)
  local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  return (s:gsub("..?.?", function(c)
    local a, b, d = c:byte(1, 3) local n = a * 65536 + (b or 0) * 256 + (d or 0) local r = ""
    for i = 3, 0, -1 do local k = (n >> (i * 6)) & 63 r = r .. ((i == 1 and not b or i == 0 and not d) and "=" or A:sub(k + 1, k + 1)) end
    return r end))
end
-- The code the "Add video effects" window inserts, with a timer around the effect itself (gmem 100..102; 200.. = 1 for a frame that had no sound data, 2 for one that did)
function H.code(name, timed)
  local c = H.read(H.pkg .. "/video/" .. name .. ".eel"):gsub("//@lib\n", function() return H.read(H.pkg .. "/video/_visual_maker_lib.eel") end)
  if timed then
    c = c:gsub("\nvm_wait%(%);\n", "\nvm_wait(); time_precise(vm_t0);\n") .. "\ntime_precise(vm_t1); gmem[100] += vm_t1 - vm_t0; gmem[101] += 1; gmem[102] = max(gmem[102], vm_t1 - vm_t0); gmem[200 + floor(project_time * framerate + 0.5)] = VM_S < 0 ? 1 : 2;\n"
  end
  return c
end
function H.effect(tr, name, params, timed)
  local fx = R.TrackFX_AddByName(tr, "Video processor", false, -1)
  R.TrackFX_SetNamedConfigParm(tr, fx, "VIDEO_CODE", H.code(name, timed))
  for k, v in pairs(params or {}) do
    local hit
    for p = 0, R.TrackFX_GetNumParams(tr, fx) - 1 do
      local _, n = R.TrackFX_GetParamName(tr, fx, p)
      if n == k then R.TrackFX_SetParam(tr, fx, p, v) hit = true end
    end
    if not hit then H.check(name .. " has a parameter called " .. k, false) end
  end
  return fx
end
function H.project()
  H.truth = dofile(H.A .. "/truth.lua")
  R.gmem_attach("tRoshanVisualMaker")
  R.SetCurrentBPM(0, 120, false)
  H.video = H.track(0, "Video") H.media(H.video, H.A .. "/city.mp4")
  H.video2 = H.track(1, "Video 2") H.media(H.video2, H.A .. "/sea.mp4")
  H.video3 = H.track(2, "Video 3") H.media(H.video3, H.A .. "/shapes.mp4")
  H.audio = H.track(3, "Song") H.media(H.audio, H.A .. "/song.wav")
  local mi = R.CreateNewMIDIItemInProj(H.audio, 0, 8, false) local tk = R.GetActiveTake(mi)
  for _, n in ipairs(H.truth.notes) do
    R.MIDI_InsertNote(tk, false, false, R.MIDI_GetPPQPosFromProjTime(tk, n[1]), R.MIDI_GetPPQPosFromProjTime(tk, n[1] + n[2]), 0, n[3], math.floor(n[4] * 127), true)
  end
  R.MIDI_Sort(tk)
  H.listener = R.TrackFX_AddByName(H.audio, "JS:tRoshan Scripts/Effects/Visual Maker/visual_maker.jsfx", false, -1)
  H.check("listener loaded", H.listener >= 0)
  R.SetEditCurPos(0, false, false)
end
function H.render(file, w, h, fps, s, e)
  os.remove(file .. ".mp4")
  R.GetSetProjectInfo_String(0, "RENDER_FILE", file:match("^(.*)/"), true) R.GetSetProjectInfo_String(0, "RENDER_PATTERN", file:match("([^/]*)$"), true)
  R.GetSetProjectInfo_String(0, "RENDER_FORMAT", H.b64("PMFF" .. string.pack("<i4i4i4i4i4i4i4fi4i4i4", 7, 0, 8000, 0, 128, w, h, fps, 1, 95, 0)), true)
  if s then R.GetSetProjectInfo(0, "RENDER_BOUNDSFLAG", 0, true) R.GetSetProjectInfo(0, "RENDER_STARTPOS", s, true) R.GetSetProjectInfo(0, "RENDER_ENDPOS", e, true)
  else R.GetSetProjectInfo(0, "RENDER_BOUNDSFLAG", 1, true) end
  R.GetSetProjectInfo(0, "RENDER_TAILFLAG", 0, true)
  for i = 100, 1000 do R.gmem_write(i, 0) end
  local t = R.time_precise() R.Main_OnCommand(42230, 0)
  t = R.time_precise() - t
  local miss = 0
  for f = 0, math.floor(((e or 8) - (s or 0)) * fps) - 1 do if R.gmem_read(200 + math.floor((s or 0) * fps) + f) ~= 2 then miss = miss + 1 end end
  return t, R.gmem_read(100) / math.max(R.gmem_read(101), 1) * 1000, miss
end
return H
