-- @noindex
-- Spawns and configures randomized flyby trajectory variations (alternating L->R / R->L direction,
-- varied flight preset curve, closest-approach angle, speed/stage radius, and elevation height)
-- for the selected media item(s), with each variation's Apex Time locked to its item.

local sep = package.config:sub(1, 1)
local script_path = select(2, reaper.get_action_context())
local script_dir = script_path:match("^(.*[/\\])") or ""
local helper = dofile(script_dir .. "Functions" .. sep .. "Doppler Forge helper.lua")

local sel_count = reaper.CountSelectedMediaItems(0)
if sel_count == 0 then
  helper.notify_error("Select one or more source audio items on the Timeline, then run 'Create flyby variations'.")
  return
end

local items = {}
for i = 0, sel_count - 1 do
  local it = reaper.GetSelectedMediaItem(0, i)
  items[#items + 1] = {
    item  = it,
    track = reaper.GetMediaItem_Track(it),
    pos   = reaper.GetMediaItemInfo_Value(it, "D_POSITION"),
    len   = reaper.GetMediaItemInfo_Value(it, "D_LENGTH"),
    snap  = reaper.GetMediaItemInfo_Value(it, "D_SNAPOFFSET"),
  }
end
table.sort(items, function(a, b) return a.pos < b.pos end)

local ext_cnt = tonumber(reaper.GetExtState("tRoshan_DopplerForge", "variation_count"))
local ext_seed = tonumber(reaper.GetExtState("tRoshan_DopplerForge", "variation_seed"))
local seed = ext_seed or math.floor((reaper.time_precise() * 1000) % 1000000)

-- If 1 item is selected, spawn 4 staggered variation tracks; if multiple items are selected, spawn 1 variation per item
local single_source = (#items == 1)
local var_total = single_source and math.max(2, math.min(12, ext_cnt or 4)) or #items

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
local ok, err = pcall(function()
  local anchor_tr = items[#items].track
  local insert_base = math.floor(reaper.GetMediaTrackInfo_Value(anchor_tr, "IP_TRACKNUMBER") + 0.5)

  -- Clear current item selection so newly spawned variation items are cleanly selected for batch rendering
  reaper.SelectAllMediaItems(0, false)

  for v = 1, var_total do
    local src_rec = single_source and items[1] or items[v]
    local tr_idx = insert_base + (v - 1)
    reaper.InsertTrackAtIndex(tr_idx, true)
    local var_tr = reaper.GetTrack(0, tr_idx)

    local spec = helper.generate_variation_spec(v, var_total, seed)
    reaper.GetSetMediaTrackInfo_String(var_tr, "P_NAME", "Doppler " .. spec.name, true)

    local gap = 0.40
    local dest_pos = single_source and (src_rec.pos + (v - 1) * (src_rec.len + gap)) or src_rec.pos
    local new_it = helper.clone_item_to_track(src_rec.item, var_tr, dest_pos, spec.name)
    reaper.SetMediaItemSelected(new_it, true)

    local apex_rel = (src_rec.snap and src_rec.snap > 0.0005) and src_rec.snap or (src_rec.len * 0.5)
    local apex_time = dest_pos + apex_rel

    local fx = helper.add_track_fx(var_tr)
    if fx < 0 then
      error("Could not find 'JS: Doppler Forge'. Ensure doppler_forge.jsfx is installed in Effects/Doppler Forge/.")
    end

    helper.apply_variation(var_tr, fx, spec, apex_time, src_rec.len)
  end

  reaper.UpdateArrange()
  reaper.SetExtState("tRoshan_DopplerForge", "last_variations", tostring(var_total), false)
end)
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Doppler Forge: Create flyby variations", -1)

if not ok then
  helper.notify_error("Doppler Forge could not create variations:\n" .. tostring(err))
end
