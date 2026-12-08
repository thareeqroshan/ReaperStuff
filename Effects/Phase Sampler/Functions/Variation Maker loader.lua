-- @noindex
-- Shared loader helper for Variation Maker: collects selected Timeline items (including trimmed slices)
-- or selected Media Explorer files and sends them to a Variation Maker JSFX instance via gmem.

local M = {}
local SEP = package.config:sub(1, 1)

local AUDIO_EXT = {
  wav = true, wave = true, flac = true, ogg = true, aif = true, aiff = true,
  mp3 = true, wv = true, opus = true, caf = true, m4a = true,
}

local function is_audio_path(path)
  if not path or path == "" then return false end
  local ext = path:match("%.([^%./\\]+)$")
  return ext ~= nil and AUDIO_EXT[ext:lower()] == true
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function vol_to_db(vol)
  if not vol or vol <= 0.0001 then return -24 end
  return clamp(20 * math.log(vol, 10), -24, 12)
end

local function basename_no_ext(path)
  local base = (path or ""):match("([^/\\]+)$") or "Sampler"
  return (base:gsub("%.[^%.]+$", ""))
end

local function file_exists(path)
  if reaper.file_exists then return reaper.file_exists(path) end
  local f = io.open(path, "rb")
  if f then f:close(); return true end
  return false
end

-- Collect selected Timeline media items (preserving exact slice bounds, fades, gain, pan, pitch, reverse)
function M.collect_timeline_items(max_count)
  max_count = max_count or 16
  local n = reaper.CountSelectedMediaItems(0)
  if n <= 0 then return {} end

  local raw = {}
  for i = 0, n - 1 do
    local item = reaper.GetSelectedMediaItem(0, i)
    local pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
    raw[#raw + 1] = { item = item, pos = pos, idx = i }
  end
  table.sort(raw, function(a, b)
    if a.pos ~= b.pos then return a.pos < b.pos end
    return a.idx < b.idx
  end)

  local entries = {}
  for _, rec in ipairs(raw) do
    if #entries >= max_count then break end
    local item = rec.item
    local take = reaper.GetActiveTake(item)
    if take and not reaper.TakeIsMIDI(take) then
      local src = reaper.GetMediaItemTake_Source(take)
      if src then
        local reversed = false
        local sec_off, sec_len = 0, 0
        local is_section = false
        local parent = reaper.GetMediaSourceParent(src)
        if parent then
          local ok_s, offs, slen, rev = reaper.PCM_Source_GetSectionInfo(src)
          if ok_s then
            is_section = true
            sec_off = offs or 0
            sec_len = slen or 0
            reversed = rev == true
          end
          while reaper.GetMediaSourceParent(parent) do
            parent = reaper.GetMediaSourceParent(parent)
          end
          src = parent
        end

        local path = reaper.GetMediaSourceFileName(src, "")
        if path and path ~= "" then
          local src_len, is_qn = reaper.GetMediaSourceLength(src)
          if is_qn then
            src_len = reaper.TimeMap2_QNToTime(0, src_len)
          end
          local item_len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
          local take_off = reaper.GetMediaItemTakeInfo_Value(take, "D_STARTOFFS")
          local take_rate = reaper.GetMediaItemTakeInfo_Value(take, "D_PLAYRATE")
          if take_rate <= 0 then take_rate = 1 end

          local start_sec = sec_off + take_off
          local span_sec = item_len * take_rate
          if is_section and sec_len > 0 and span_sec > sec_len then
            span_sec = sec_len
          end

          local start_norm, end_norm = 0, 1
          if src_len and src_len > 0.0001 then
            start_norm = clamp(start_sec / src_len, 0, 0.99)
            end_norm = clamp((start_sec + span_sec) / src_len, start_norm + 0.002, 1.0)
          end

          local fin = reaper.GetMediaItemInfo_Value(item, "D_FADEINLEN")
          local fout = reaper.GetMediaItemInfo_Value(item, "D_FADEOUTLEN")
          local fin_norm = (item_len > 0.0001) and clamp(fin / item_len, 0, 0.5) or 0.002
          local fout_norm = (item_len > 0.0001) and clamp(fout / item_len, 0, 0.5) or 0.005

          local item_vol = reaper.GetMediaItemInfo_Value(item, "D_VOL")
          local take_vol = reaper.GetMediaItemTakeInfo_Value(take, "D_VOL")
          local gain_db = vol_to_db((item_vol or 1) * (take_vol or 1))
          local pan = clamp(reaper.GetMediaItemTakeInfo_Value(take, "D_PAN") or 0, -1, 1)
          local tune = clamp(reaper.GetMediaItemTakeInfo_Value(take, "D_PITCH") or 0, -24, 24)
          local _, take_name = reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false)

          entries[#entries + 1] = {
            path = path,
            name = (take_name and take_name ~= "") and take_name or basename_no_ext(path),
            start_norm = start_norm,
            end_norm = end_norm,
            fade_in = fin_norm,
            fade_out = fout_norm,
            gain_db = gain_db,
            pan = pan,
            tune = tune,
            reverse = reversed and 1 or 0,
          }
        end
      end
    end
  end
  return entries
end

-- Collect selected files from REAPER's Media Explorer (requires js_ReaScriptAPI)
function M.collect_media_explorer_items(max_count)
  max_count = max_count or 16
  if not reaper.JS_Window_Find or not reaper.JS_ListView_EnumSelItems then
    return {}, "Install js_ReaScriptAPI via ReaPack to read Media Explorer selections directly."
  end

  local mx = reaper.JS_Window_Find("Media Explorer", true)
  if not mx then return {} end

  -- Find path combobox/edit and file listview inside Media Explorer
  local dir_path = ""
  local lv = reaper.JS_Window_FindChildByID(mx, 1001) -- standard Media Explorer file list ID
  local combo = reaper.JS_Window_FindChildByID(mx, 1002)
  if combo then
    dir_path = reaper.JS_Window_GetTitle(combo) or ""
  end

  if not lv or dir_path == "" then
    local arr = reaper.new_array({}, 64)
    reaper.JS_Window_ArrayAllChild(mx, arr)
    for _, addr in ipairs(arr.table()) do
      local h = reaper.JS_Window_HandleFromAddress(addr)
      local cls = reaper.JS_Window_GetClassName(h) or ""
      if not lv and cls == "SysListView32" then
        lv = h
      elseif dir_path == "" and (cls == "Edit" or cls == "ComboBox") then
        local txt = reaper.JS_Window_GetTitle(h) or ""
        if txt:find("[/\\]") and file_exists(txt) or txt:match("^%a:[/\\]") or txt:sub(1, 1) == "/" then
          dir_path = txt
        end
      end
    end
  end

  if not lv then return {} end

  local entries = {}
  local idx = -1
  while #entries < max_count do
    idx = reaper.JS_ListView_EnumSelItems(lv, idx)
    if idx < 0 then break end
    local col0 = reaper.JS_ListView_GetItemText(lv, idx, 0) or ""
    local full = nil
    if col0 ~= "" then
      if file_exists(col0) then
        full = col0
      elseif dir_path ~= "" then
        local trimmed = dir_path:gsub("[/\\]+$", "")
        local cand = trimmed .. SEP .. col0
        if file_exists(cand) then
          full = cand
        end
      end
    end
    -- Fallback: scan other columns (e.g. databases/shortcuts show Directory or Full Path in another column)
    if not full then
      for col = 1, 12 do
        local ctxt = reaper.JS_ListView_GetItemText(lv, idx, col) or ""
        if ctxt ~= "" then
          if file_exists(ctxt) then
            full = ctxt; break
          elseif col0 ~= "" and ctxt:find("[/\\]") then
            local cand = ctxt:gsub("[/\\]+$", "") .. SEP .. col0
            if file_exists(cand) then
              full = cand; break
            end
          end
        end
      end
    end

    if full and is_audio_path(full) then
      entries[#entries + 1] = {
        path = full,
        name = basename_no_ext(full),
        start_norm = 0,
        end_norm = 1,
        fade_in = 0.002,
        fade_out = 0.005,
        gain_db = 0,
        pan = 0,
        tune = 0,
        reverse = 0,
      }
    end
  end
  return entries
end

-- Collect items from Timeline first, falling back to Media Explorer
function M.collect_selection(max_count)
  local items = M.collect_timeline_items(max_count)
  if #items > 0 then return items, "timeline" end
  local mx_items, hint = M.collect_media_explorer_items(max_count)
  if #mx_items > 0 then return mx_items, "media_explorer" end
  return {}, nil, hint
end

-- Add Variation Maker JSFX to a track, checking standard ReaPack and local dev paths
function M.add_sampler_fx(track)
  local candidates = {
    "JS:tRoshan Scripts/Effects/Phase Sampler/phase_sampler.jsfx",
    "JS:Phase Sampler/phase_sampler.jsfx",
    "JS:SandboxTarget/phase_sampler.jsfx",
    "JS:Variation Maker",
    "JS:MultiSampler",
    "JS:Phase Sampler", -- name before 1.4
  }
  for _, name in ipairs(candidates) do
    local fx = reaper.TrackFX_AddByName(track, name, false, -1)
    if fx >= 0 then return fx end
  end
  return -1
end

function M.is_phase_sampler_fx(track, fx)
  if not track or fx < 0 then return false end
  local _, name = reaper.TrackFX_GetFXName(track, fx)
  local lname = name and name:lower() or ""
  -- "phase sampler" = instances saved before the 1.4 rename
  if lname:find("variation maker", 1, true) or lname:find("multisampler", 1, true) or lname:find("phase sampler", 1, true) then
    return true
  end
  local _, ident = reaper.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  if ident and ident:lower():find("phase_sampler.jsfx", 1, true) then
    return true
  end
  return false
end

-- Find an existing Variation Maker (last focused FX -> selected track -> any track)
function M.find_existing_sampler()
  local rv, tr_idx, item_idx, fx_idx = reaper.GetFocusedFX2()
  if rv == 1 and tr_idx > 0 then
    local tr = reaper.GetTrack(0, tr_idx - 1)
    if tr and M.is_phase_sampler_fx(tr, fx_idx) then
      return tr, fx_idx
    end
  end
  local sel_n = reaper.CountSelectedTracks(0)
  for i = 0, sel_n - 1 do
    local tr = reaper.GetSelectedTrack(0, i)
    for fx = 0, reaper.TrackFX_GetCount(tr) - 1 do
      if M.is_phase_sampler_fx(tr, fx) then return tr, fx end
    end
  end
  return nil, -1
end

-- Send batch of entries to a specific Variation Maker instance via gmem("tRoshanPhaseSampler")
-- cmd: 1 = replace all slots, 2 = append to empty slots
function M.send_to_sampler(track, fx, entries, cmd, on_done)
  if not entries or #entries == 0 then
    if on_done then on_done(false, "No entries") end
    return
  end
  cmd = cmd or 1
  reaper.gmem_attach("tRoshanPhaseSampler")
  local deadline = reaper.time_precise() + 3.0
  local sent_seq = nil

  local function write_batch(inst_id)
    local count = math.min(16, #entries)
    for i = 0, count - 1 do
      local e = entries[i + 1]
      local base = 1000 + i * 600
      local path = e.path or ""
      if #path > 500 then path = path:sub(1, 500) end
      reaper.gmem_write(base + 0, e.start_norm or 0)
      reaper.gmem_write(base + 1, e.end_norm or 1)
      reaper.gmem_write(base + 2, e.fade_in or 0.002)
      reaper.gmem_write(base + 3, e.fade_out or 0.005)
      reaper.gmem_write(base + 4, e.gain_db or 0)
      reaper.gmem_write(base + 5, e.pan or 0)
      reaper.gmem_write(base + 6, e.tune or 0)
      reaper.gmem_write(base + 7, e.reverse or 0)
      reaper.gmem_write(base + 8, #path)
      for j = 1, #path do
        reaper.gmem_write(base + 10 + (j - 1), path:byte(j))
      end
    end
    local seq = math.floor(reaper.gmem_read(0)) + 1
    reaper.gmem_write(1, inst_id)
    reaper.gmem_write(2, cmd)
    reaper.gmem_write(3, 0)
    reaper.gmem_write(4, count)
    reaper.gmem_write(0, seq)
    return seq
  end

  local function poll()
    local inst_id = math.floor(reaper.TrackFX_GetParam(track, fx, 32) + 0.5) -- slider33 = param 32
    if not sent_seq then
      if inst_id > 0 then
        sent_seq = write_batch(inst_id)
      elseif reaper.time_precise() >= deadline then
        -- Fallback to broadcast target 0 if audio device is stopped
        sent_seq = write_batch(0)
        if on_done then on_done(true, "sent") end
        return
      end
      reaper.defer(poll)
      return
    end

    if math.floor(reaper.gmem_read(5) + 0.5) >= sent_seq then
      if on_done then on_done(true, "acked") end
      return
    end
    if reaper.time_precise() >= deadline then
      if on_done then on_done(false, "timeout waiting for Variation Maker ack") end
      return
    end
    reaper.defer(poll)
  end

  reaper.defer(poll)
end

return M
