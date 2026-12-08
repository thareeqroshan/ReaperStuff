-- @noindex
-- Loads selected Timeline items (including trimmed slices) or selected Media Explorer files
-- into the currently focused or selected track's Variation Maker (or adds one to the selected track).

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
  local tr, fx = loader.find_existing_sampler()
  if not tr then
    tr = reaper.GetSelectedTrack(0, 0)
    if not tr then
      local idx = reaper.CountTracks(0)
      reaper.InsertTrackAtIndex(idx, true)
      tr = reaper.GetTrack(0, idx)
      reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "Variation Maker", true)
    end
    fx = loader.add_sampler_fx(tr)
    if fx < 0 then
      error("Could not find 'JS: Variation Maker'. Make sure Variation Maker is installed in Effects/.")
    end
  end

  reaper.TrackFX_Show(tr, fx, 3)
  loader.send_to_sampler(tr, fx, entries, 2) -- Append into next empty slots
end)
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Load selection into Variation Maker", -1)

if not ok then
  reaper.ShowMessageBox("Could not load selection into Variation Maker:\n" .. tostring(err), "Variation Maker", 0)
end
