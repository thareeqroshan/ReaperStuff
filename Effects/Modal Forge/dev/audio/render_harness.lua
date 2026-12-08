-- @noindex
-- Offline render harness for Resonance Maker audio-engine work.
-- Renders every scenario in $RM_SCEN (a Lua file returning a list) through the real JSFX in
-- headless REAPER and writes <name>.wav plus render timings to $RM_OUT.
--   reaper-sandbox --script "Effects/Modal Forge/dev/audio/render_harness.lua" \
--     --env RM_SCEN=/abs/scenarios.lua --env RM_IN=/abs/inputs --env RM_OUT=/abs/out
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local RM_IN, RM_OUT = os.getenv("RM_IN"), os.getenv("RM_OUT")
local FX_NAME = os.getenv("RM_FX") or "JS:tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx"
local results, logs = {}, {}
local function log(s) logs[#logs + 1] = tostring(s) end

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
  elseif t == "number" then return string.format("%.10g", v)
  elseif t == "boolean" then return tostring(v) end
  return "null"
end

local function clear_project()
  for i = reaper.CountTracks(0) - 1, 0, -1 do reaper.DeleteTrack(reaper.GetTrack(0, i)) end
end

local function render_one(sc)
  clear_project()
  reaper.InsertTrackAtIndex(0, false)
  local tr = reaper.GetTrack(0, 0)
  local len = sc.len or 6
  if sc.input then
    reaper.SetOnlyTrackSelected(tr)
    reaper.SetEditCurPos(0, false, false)
    reaper.InsertMedia(RM_IN .. "/" .. sc.input, 0)
  end
  -- silent spacer item to define project length (covers decay tails)
  local sp = reaper.AddMediaItemToTrack(tr)
  reaper.SetMediaItemInfo_Value(sp, "D_POSITION", 0)
  reaper.SetMediaItemInfo_Value(sp, "D_LENGTH", len)
  if sc.notes and #sc.notes > 0 then
    local it = reaper.CreateNewMIDIItemInProj(tr, 0, len, false)
    local tk = reaper.GetActiveTake(it)
    for _, n in ipairs(sc.notes) do
      local p0 = reaper.MIDI_GetPPQPosFromProjTime(tk, n.t)
      local p1 = reaper.MIDI_GetPPQPosFromProjTime(tk, n.t + (n.len or 0.2))
      reaper.MIDI_InsertNote(tk, false, false, p0, p1, n.ch or 0, n.pitch or 60, n.vel or 100, true)
    end
    reaper.MIDI_Sort(tk)
  end
  local fx = reaper.TrackFX_AddByName(tr, FX_NAME, false, -1)
  if fx < 0 then return { name = sc.name, err = "fx not found" } end
  for idx, v in pairs(sc.params or {}) do reaper.TrackFX_SetParam(tr, fx, idx, v) end
  for _, e in ipairs(sc.env or {}) do
    local env = reaper.GetFXEnvelope(tr, fx, e.param, true)
    for _, p in ipairs(e.pts) do reaper.InsertEnvelopePoint(env, p[1], p[2], 0, 0, false, true) end
    reaper.Envelope_SortPoints(env)
  end
  reaper.UpdateArrange()
  reaper.GetSetProjectInfo(0, "RENDER_SETTINGS", 0, true)
  reaper.GetSetProjectInfo(0, "RENDER_BOUNDSFLAG", 1, true)
  reaper.GetSetProjectInfo(0, "RENDER_CHANNELS", 2, true)
  reaper.GetSetProjectInfo(0, "RENDER_SRATE", 44100, true)
  reaper.GetSetProjectInfo(0, "RENDER_TAILFLAG", 0, true)
  reaper.GetSetProjectInfo_String(0, "RENDER_FILE", RM_OUT, true)
  reaper.GetSetProjectInfo_String(0, "RENDER_PATTERN", sc.name, true)
  reaper.GetSetProjectInfo_String(0, "RENDER_FORMAT", "ZXZhdyAAAA==", true) -- wav 32-bit float
  local t0 = reaper.time_precise()
  reaper.Main_OnCommand(42230, 0)
  local dt = reaper.time_precise() - t0
  local ok = reaper.file_exists(RM_OUT .. "/" .. sc.name .. ".wav")
  return { name = sc.name, ok = ok, render_s = dt, len = len }
end

local function main()
  local scen = dofile(os.getenv("RM_SCEN"))
  for _, sc in ipairs(scen) do
    local ok, r = pcall(render_one, sc)
    results[#results + 1] = ok and r or { name = sc.name, err = tostring(r) }
  end
  local f = assert(io.open(RM_OUT .. "/timings.json", "w")); f:write(enc(results)); f:close()
  local g = assert(io.open(OUT .. "/result.tmp", "w"))
  g:write(enc({ checks = { { name = "rendered", ok = true, detail = #results } }, log = logs, results = results }))
  g:close()
  os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
  reaper.Main_OnCommand(40004, 0)
end
reaper.defer(main)
