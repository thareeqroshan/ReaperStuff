-- @noindex
-- Takes selected dry impact / footstep / foley items and creates surface-variant tracks
-- (Wood, Metal, Stone, Glass) with Resonance Maker pre-dialed to each physical surface.

local sep = package.config:sub(1, 1)
local script_path = select(2, reaper.get_action_context())
local script_dir = script_path:match("^(.*[/\\])") or ""
local analyzer = dofile(script_dir .. "Functions" .. sep .. "Modal Forge analyzer.lua")

local sel_count = reaper.CountSelectedMediaItems(0)
local items = {}
local max_tr_idx = -1

for i = 0, sel_count - 1 do
  local it = reaper.GetSelectedMediaItem(0, i)
  local tk = it and reaper.GetActiveTake(it)
  if tk and not reaper.TakeIsMIDI(tk) then
    items[#items + 1] = it
    local tr = reaper.GetMediaItem_Track(it)
    if tr then
      local tr_num = math.floor((reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER") or 1) + 0.5) - 1
      if tr_num > max_tr_idx then max_tr_idx = tr_num end
    end
  end
end

if #items == 0 then
  if not _G.MODAL_FORGE_SILENT then
    reaper.ShowMessageBox(
      "Select one or more dry impact or footstep audio items on the timeline, then run this action again.",
      "Resonance Maker - Create Surface Variations",
      0
    )
  end
  return
end

table.sort(items, function(a, b)
  return reaper.GetMediaItemInfo_Value(a, "D_POSITION") < reaper.GetMediaItemInfo_Value(b, "D_POSITION")
end)

local function copy_item_to_track(src_item, dst_tr, suffix)
  local dst_item = reaper.AddMediaItemToTrack(dst_tr)
  local ok_c, chunk = reaper.GetItemStateChunk(src_item, "", false)
  if ok_c and chunk and chunk ~= "" then
    chunk = chunk:gsub("\nGUID %b{}", ""):gsub("\nIGUID %b{}", ""):gsub("\nPOOLEDEVTS %b{}", "")
    reaper.SetItemStateChunk(dst_item, chunk, false)
  else
    reaper.SetMediaItemInfo_Value(dst_item, "D_POSITION", reaper.GetMediaItemInfo_Value(src_item, "D_POSITION"))
    reaper.SetMediaItemInfo_Value(dst_item, "D_LENGTH", reaper.GetMediaItemInfo_Value(src_item, "D_LENGTH"))
    reaper.SetMediaItemInfo_Value(dst_item, "D_FADEINLEN", reaper.GetMediaItemInfo_Value(src_item, "D_FADEINLEN"))
    reaper.SetMediaItemInfo_Value(dst_item, "D_FADEOUTLEN", reaper.GetMediaItemInfo_Value(src_item, "D_FADEOUTLEN"))
    reaper.SetMediaItemInfo_Value(dst_item, "D_VOL", reaper.GetMediaItemInfo_Value(src_item, "D_VOL"))
    local src_tk = reaper.GetActiveTake(src_item)
    if src_tk then
      local dst_tk = reaper.AddTakeToMediaItem(dst_item)
      local src = reaper.GetMediaItemTake_Source(src_tk)
      local path = src and reaper.GetMediaSourceFileName(src, "") or ""
      if path ~= "" then
        reaper.SetMediaItemTake_Source(dst_tk, reaper.PCM_Source_CreateFromFile(path))
      end
      reaper.SetMediaItemTakeInfo_Value(dst_tk, "D_STARTOFFS", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_STARTOFFS"))
      reaper.SetMediaItemTakeInfo_Value(dst_tk, "D_PLAYRATE", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_PLAYRATE"))
      reaper.SetMediaItemTakeInfo_Value(dst_tk, "D_PITCH", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_PITCH"))
    end
  end

  reaper.SetMediaItemSelected(dst_item, false)
  local dst_tk = reaper.GetActiveTake(dst_item)
  if dst_tk and suffix and suffix ~= "" then
    local _, tname = reaper.GetSetMediaItemTakeInfo_String(dst_tk, "P_NAME", "", false)
    local base = (tname and tname ~= "") and tname or "Impact"
    reaper.GetSetMediaItemTakeInfo_String(dst_tk, "P_NAME", base .. " [" .. suffix .. "]", true)
  end
  return dst_item
end

local surfaces = _G.MODAL_FORGE_SURFACES or analyzer.SURFACE_PRESETS

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
local ok, err = pcall(function()
  local insert_base = (max_tr_idx >= 0) and (max_tr_idx + 1) or reaper.CountTracks(0)
  for s_idx, surf in ipairs(surfaces) do
    local tr_idx = insert_base + (s_idx - 1)
    reaper.InsertTrackAtIndex(tr_idx, true)
    local tr = reaper.GetTrack(0, tr_idx)
    reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", surf.track_name or ("Surface - " .. tostring(surf.key)), true)
    if surf.color and reaper.ColorToNative then
      local c = reaper.ColorToNative(surf.color[1], surf.color[2], surf.color[3]) | 0x1000000
      reaper.SetMediaTrackInfo_Value(tr, "I_CUSTOMCOLOR", c)
    end

    local fx = analyzer.add_modal_forge_fx(tr)
    if fx < 0 then
      error("Could not find 'JS: Resonance Maker'. Make sure Resonance Maker is installed in Effects/.")
    end
    analyzer.apply_preset(tr, fx, surf)

    for _, src_it in ipairs(items) do
      copy_item_to_track(src_it, tr, surf.key)
    end
  end
end)
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Resonance Maker: Create surface variations", -1)
reaper.UpdateArrange()

if not ok and not _G.MODAL_FORGE_SILENT then
  reaper.ShowMessageBox("Could not create Resonance Maker surface variations:\n" .. tostring(err), "Resonance Maker", 0)
end
