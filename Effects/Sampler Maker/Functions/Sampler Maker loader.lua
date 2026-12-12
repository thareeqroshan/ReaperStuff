-- @noindex
-- One-shot actions. No resident script or extension is required.
local M = {}
local r = reaper
local directory = debug.getinfo(1, "S").source:match("^@(.+[/\\])")
local bank = dofile(directory .. "Sampler Maker bank.lua")
local function require_ok(ok, reason)
  if not ok then error(reason, 0) end
end
local function clamp(n, low, high) return math.max(low, math.min(high, n)) end
local function basename(path) return path:match("[^/\\]+$") or path end

-- Numeric keys align with the sampler's slot offsets. All positions are
-- absolute source frames. A zero end asks JSFX to use the whole decoded file.
local function source_entry(src, timeline)
  local path = r.GetMediaSourceFileName(src, "")
  require_ok(path and path ~= "" and #path <= 959, "Use a local file with a shorter path.")
  local duration, beats = r.GetMediaSourceLength(src)
  local channels = r.GetMediaSourceNumChannels(src)
  local rate = r.GetMediaSourceSampleRate(src)
  require_ok(not beats and rate > 0 and (channels == 1 or channels == 2),
    "Choose a mono or stereo audio file.")
  require_ok(duration >= .005 and (timeline or duration <= 60), "Use mono or stereo clips from 5 ms to 60 seconds.")
  return {
    path = path, name = basename(path), duration = duration, rate = rate,
    [0] = 60, [4] = 0, [5] = 127, [6] = 1, [7] = 127, [8] = 1,
    [12] = 20000, [23] = 1, [24] = 5, [25] = 1, [26] = 1,
  }
end

local function timeline_entry(item, take)
  local src = r.GetMediaItemTake_Source(take)
  local function attr(key) return r.GetMediaItemInfo_Value(item, key) end
  local function param(key) return r.GetMediaItemTakeInfo_Value(take, key) end
  local rate = param("D_PLAYRATE")
  local first, span = param("D_STARTOFFS"), attr("D_LENGTH") * rate
  local reverse = false
  while r.GetMediaSourceParent(src) do
    local ok, offset, length, rev = r.PCM_Source_GetSectionInfo(src)
    require_ok(ok, "Glue this item before loading its audio.")
    span = math.min(span, length - first)
    if rev then first, reverse = length - first - span, not reverse end
    first = first + offset
    src = r.GetMediaSourceParent(src)
  end
  local e = source_entry(src, true)
  local function frame(sec)
    return math.floor(clamp(sec, 0, e.duration) * e.rate + .5)
  end
  local a, b = frame(first), frame(first + span)
  require_ok(b - a >= math.ceil(.005 * e.rate) and b - a <= 60 * e.rate,
    "Each selected audio region must be from 5 ms to 60 seconds.")
  e[10], e[11], e[20], e[21], e[22] = a, b, a, b, reverse and 1 or 0
  local pitch = param("D_PITCH")
  if param("B_PPITCH") == 0 then pitch = pitch + 12 * math.log(rate, 2) end
  e[1] = clamp(pitch, -24, 24)
  e[2] = clamp(20 * math.log(math.max(.0001, math.abs(attr("D_VOL") * param("D_VOL"))), 10), -48, 12)
  e[3] = 100 * clamp(param("D_PAN"), -1, 1)
  e[23] = clamp(1000 * attr("D_FADEINLEN") * rate, 0, 2000)
  e[24] = clamp(1000 * attr("D_FADEOUTLEN") * rate, 0, 2000)
  return e
end

function M.timeline()
  local entries = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    local item = r.GetSelectedMediaItem(0, i)
    local take = r.GetActiveTake(item)
    if take and not r.TakeIsMIDI(take) then
      local e = timeline_entry(item, take)
      e.position, e.order = r.GetMediaItemInfo_Value(item, "D_POSITION"), i
      entries[#entries + 1] = e
    end
  end
  table.sort(entries, function(a, b)
    if a.position == b.position then return a.order < b.order end
    return a.position < b.position
  end)
  -- Preserve editable source handles whenever they fit. A short selection
  -- from a longer source can still load by skipping to its first PCM frame.
  local total = 0
  for _, e in ipairs(entries) do total = total + e.duration end
  for _, e in ipairs(entries) do
    if e.duration > 60 or total > 160 then
      e[45], e[46] = e[20], e[21] - e[20]
      e[10], e[11], e[20], e[21] = 0, e[46], 0, e[46]
      e.duration = e[46] / e.rate
    end
  end
  return entries
end

-- Media Explorer access and multi-file dialogs are optional js_ReaScriptAPI features.
local function explorer()
  if not r.JS_Window_Find or not r.JS_ListView_EnumSelItems then return {} end
  local window = r.JS_Window_Find("Media Explorer", true)
  if not window then return {} end
  local list = r.JS_Window_FindChildByID(window, 1001)
  local combo = r.JS_Window_FindChildByID(window, 1002)
  if not list then return {} end
  local dir = combo and r.JS_Window_GetTitle(combo)
  local paths, index = {}, -1
  while true do
    index = r.JS_ListView_EnumSelItems(list, index)
    if index < 0 then break end
    local name = r.JS_ListView_GetItemText(list, index, 0)
    local path = name
    if not r.file_exists(path) and dir then path = dir .. "/" .. name end
    if not r.file_exists(path) then
      for column = 1, 12 do
        local text = r.JS_ListView_GetItemText(list, index, column)
        if text:find("[/\\]") then
          if r.file_exists(text) then path = text; break end
          if r.file_exists(text .. "/" .. name) then path = text .. "/" .. name; break end
        end
      end
    end
    require_ok(r.file_exists(path), "Use Load files or instrument to choose this file directly.")
    paths[#paths + 1] = path
  end
  return paths
end

local function pick()
  local title = "Sampler Maker — select audio files or one .smkit"
  if not r.JS_Dialog_BrowseForOpenFiles then
    local ok, path = r.GetUserFileNameForRead("", title, "")
    return ok and {path} or {}
  end
  local ok, result = r.JS_Dialog_BrowseForOpenFiles(title, "", "", "All files\0*.*\0\0", true)
  if not ok or ok == 0 or not result then return {} end
  local paths = {}
  for part in result:gmatch("[^%z]+") do paths[#paths + 1] = part end
  -- Windows-style multi-select returns directory NUL filename NUL filename.
  if #paths > 1 and not paths[2]:match("^[/\\]") and not paths[2]:match("^%a:[/\\]") then
    local dir = table.remove(paths, 1)
    for i, name in ipairs(paths) do paths[i] = dir .. "/" .. name end
  end
  return paths
end

function M.files(paths, progress)
  local entries = {}
  for i, path in ipairs(paths) do
    if path:lower():match("%.smkit$") then
      require_ok(#paths == 1, "Open one instrument at a time, without other files.")
      return bank.open(path, progress)
    end
    local src = r.PCM_Source_CreateFromFile(path)
    require_ok(src, "Could not read " .. basename(path))
    local ok, entry = pcall(source_entry, src)
    r.PCM_Source_Destroy(src)
    require_ok(ok, entry)
    entries[i] = entry
  end
  return entries
end

local function add_fx(track)
  for _, name in ipairs({
    "JS:tRoshan Scripts/Effects/Sampler Maker/sampler_maker.jsfx",
    "JS:Sampler Maker/sampler_maker.jsfx", "JS:SandboxTarget/sampler_maker.jsfx",
    "JS:sampler_maker.jsfx",
  }) do
    local fx = r.TrackFX_AddByName(track, name, false, -1)
    if fx >= 0 then return fx end
  end
  error("Install Sampler Maker in Effects first.", 0)
end

local function matches(track, fx)
  if not track or fx < 0 then return false end
  local _, ident = r.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  return ident and ident:lower():match("sampler_maker%.jsfx$") and r.TrackFX_GetNumParams(track, fx) > 22
end

local function find_sampler()
  local kind, number, _, fx = r.GetFocusedFX2()
  if kind == 1 and number > 0 then
    local track = r.GetTrack(0, number - 1)
    if matches(track, fx) then return track, fx end
  end
  for i = 0, r.CountSelectedTracks(0) - 1 do
    local tr = r.GetSelectedTrack(0, i)
    for id = 0, r.TrackFX_GetCount(tr) - 1 do
      if matches(tr, id) then return tr, id end
    end
  end
  return r.GetSelectedTrack(0, 0)
end

-- Request words 0..7 = sequence, target, command, count, ack, result,
-- selected slot, matrix count. Payload first, sequence last. Never broadcast.
function M.send(track, fx, entries, command, done)
  r.gmem_attach("tRoshanSamplerMaker")
  local read, write = r.gmem_read, r.gmem_write
  local deadline, seq = r.time_precise() + 6
  local guid = r.TrackFX_GetFXGUID(track, fx)
  local function publish(instance)
    write(1, instance); write(2, command); write(3, #entries)
    write(6, entries.selected or 0); write(7, entries.matrix and #entries.matrix or 0)
    for i, v in ipairs(entries.scalars or {}) do write(15 + i, v) end
    for i, row in ipairs(entries.matrix or {}) do
      for j, v in ipairs(row) do write(64 + (i - 1) * 4 + j - 1, v) end
    end
    for i, entry in ipairs(entries) do
      local base = 1024 * i
      for j = 0, 46 do write(base + j, entry[j] or 0) end
      write(base + 64, #entry.path)
      for j = 1, #entry.path do write(base + 64 + j, entry.path:byte(j)) end
    end
    seq = math.max(read(0), read(4)) + 1
    write(0, seq)
  end
  local function poll()
    if seq and read(4) == seq then
      if read(5) == 1 then return done(false, "Up to 16 samples. Remove a slot before adding more.") end
      if read(5) ~= 0 then return done(false, "Could not load the audio. Check the files and the 160-second bank limit.") end
      r.MarkProjectDirty(0)
      return done(true)
    end
    if not r.ValidatePtr2(0, track, "MediaTrack*") or r.TrackFX_GetFXGUID(track, fx) ~= guid
      or r.time_precise() >= deadline then
      if seq and read(0) == seq then write(0, 0) end
      return done(false, "Sampler Maker did not respond. Enable the FX and audio device and try again.")
    end
    if not seq and (read(0) == read(4) or read(0) == 0) then
      local id = math.floor(r.TrackFX_GetParam(track, fx, 22) + .5)
      if id > 0 then publish(id) end
    end
    r.defer(poll)
  end
  r.defer(poll)
end

local function load(entries, create, track, fx)
  require_ok(#entries <= 16, "Select at most 16 samples.")
  local seconds = 0
  for _, entry in ipairs(entries) do seconds = seconds + (entry.duration or 0) end
  require_ok(seconds <= 160, "Select up to 160 seconds of audio in total.")
  local new
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local ok, err = pcall(function()
    if not track then
      local i = r.CountTracks(0)
      r.InsertTrackAtIndex(i, true)
      track, new = r.GetTrack(0, i), true
      r.GetSetMediaTrackInfo_String(track, "P_NAME", "Sampler Maker - " .. entries[1].name, true)
      r.SetMediaTrackInfo_Value(track, "I_RECARM", 1)
      r.SetMediaTrackInfo_Value(track, "I_RECINPUT", 4096 | (63 << 5))
      r.SetMediaTrackInfo_Value(track, "I_RECMON", 1)
    end
    local command = entries.scalars and 3 or (fx and 2 or 1)
    fx = fx or add_fx(track)
    if new then r.SetOnlyTrackSelected(track) end
    r.TrackFX_Show(track, fx, 3)
    M.send(track, fx, entries, command, function(success, message)
      if not success then r.ShowMessageBox(message, "Sampler Maker", 0) end
    end)
  end)
  if not ok and new and track then r.DeleteTrack(track) end
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock(create and "Create Sampler Maker from selection" or "Load Sampler Maker bank", -1)
  require_ok(ok, err)
end

-- Large web banks contain up to 61 MB of PCM. Yield during checksum and
-- conversion, retaining the original target even if the user switches tracks.
function M.run(action)
  local create = action == "create"
  local project = r.EnumProjects(-1, "")
  local track, fx, guid, deadline, tooltip
  local function progress(fraction)
    if r.time_precise() < deadline then return end
    local x, y = r.GetMousePosition()
    r.TrackCtl_SetToolTip(("Opening instrument %d%%"):format(math.floor(100 * fraction)), x + 12, y + 12, true)
    tooltip = true
    coroutine.yield()
    require_ok(r.EnumProjects(-1, "") == project and (not track or
      (r.ValidatePtr2(0, track, "MediaTrack*") and (not fx or r.TrackFX_GetFXGUID(track, fx) == guid))),
      "The destination changed. Select the target track and open the instrument again.")
  end
  local task = coroutine.create(function()
    if not create then
      track, fx = find_sampler()
      if fx then guid = r.TrackFX_GetFXGUID(track, fx) end
    end
    local entries
    if action == "files" then
      local paths = pick()
      if #paths == 0 then return end
      deadline = r.time_precise() + .04
      entries = M.files(paths, progress)
    else
      entries = M.timeline()
      if #entries == 0 then entries = M.files(explorer(), progress) end
      require_ok(#entries > 0, "Select audio items on the timeline or in Media Explorer, or run Load files or instrument.")
    end
    load(entries, create, track, fx)
  end)
  local function step()
    deadline = r.time_precise() + .04
    local ok, err = coroutine.resume(task)
    if coroutine.status(task) ~= "dead" then return r.defer(step) end
    if tooltip then r.TrackCtl_SetToolTip("", 0, 0, true) end
    if not ok then r.ShowMessageBox(tostring(err), "Sampler Maker", 0) end
  end
  step()
end

return M
