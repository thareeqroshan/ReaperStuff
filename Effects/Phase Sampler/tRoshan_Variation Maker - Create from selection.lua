-- @noindex
-- Creates a new track with Variation Maker and loads all selected Timeline items (including trimmed slices)
-- or selected Media Explorer files into Round-Robin / Shuffle multi-sample slots.

local sep = package.config:sub(1, 1)
local script_path = select(2, reaper.get_action_context())
local script_dir = script_path:match("^(.*[/\\])") or ""
local loader = dofile(script_dir .. "Functions" .. sep .. "Variation Maker loader.lua")

local entries, source, hint = loader.collect_selection(16)
if #entries == 0 then
  local msg = "Select one or more audio items on the Timeline, or select audio files in the Media Explorer, then run this action again."
  if hint then msg = msg .. "\n\n" .. hint end
  reaper.ShowMessageBox(msg, "Variation Maker", 0)
  return
end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
local ok, err = pcall(function()
  local idx = reaper.CountTracks(0)
  reaper.InsertTrackAtIndex(idx, true)
  local tr = reaper.GetTrack(0, idx)
  local base_name = entries[1].name or "Variation Maker"
  local track_name = (#entries > 1) and ("Sampler: " .. base_name .. " (" .. #entries .. ")") or ("Sampler: " .. base_name)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", track_name, true)

  -- Arm track for MIDI input so you can play immediately
  reaper.SetMediaTrackInfo_Value(tr, "I_RECARM", 1)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECINPUT", 4096 | (63 << 5)) -- All MIDI Inputs, All Channels
  reaper.SetMediaTrackInfo_Value(tr, "I_RECMON", 1)

  local fx = loader.add_sampler_fx(tr)
  if fx < 0 then
    error("Could not find 'JS: Variation Maker'. Make sure Variation Maker is installed in Effects/.")
  end

  reaper.SetOnlyTrackSelected(tr)
  reaper.TrackFX_Show(tr, fx, 3) -- Open floating Variation Maker UI
  loader.send_to_sampler(tr, fx, entries, 1)
end)
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Create Variation Maker from selection", -1)

if not ok then
  reaper.ShowMessageBox("Variation Maker could not be created:\n" .. tostring(err), "Variation Maker", 0)
end
