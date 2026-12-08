-- @noindex
-- Analyzes the selected audio item via FFT + two-window modal decay estimation
-- and loads its dominant resonant partials (up to 28 modes) into Resonance Maker's "Captured Custom" slot.

local sep = package.config:sub(1, 1)
local script_path = select(2, reaper.get_action_context())
local script_dir = script_path:match("^(.*[/\\])") or ""
local analyzer = dofile(script_dir .. "Functions" .. sep .. "Modal Forge analyzer.lua")

local item = analyzer.find_selected_audio_item()
if not item then
  if not _G.MODAL_FORGE_SILENT then
    reaper.ShowMessageBox(
      "Select an audio item on the timeline to capture its modal resonance profile, then run this action again.",
      "Resonance Maker - Capture Material",
      0
    )
  end
  return
end

local profile, analyze_err = analyzer.capture_item(item, analyzer.MAX_MODES)
if not profile then
  _G.MODAL_FORGE_LAST_CAPTURE = { ok = false, err = analyze_err }
  if not _G.MODAL_FORGE_SILENT then
    reaper.ShowMessageBox(
      "Could not extract modal profile:\n" .. tostring(analyze_err),
      "Resonance Maker - Capture Material",
      0
    )
  end
  return _G.MODAL_FORGE_LAST_CAPTURE
end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
local ok, err = pcall(function()
  local item_track = reaper.GetMediaItem_Track(item)
  local tr, fx = analyzer.find_existing_modal_forge(item_track)
  if not tr then
    tr = reaper.GetSelectedTrack(0, 0) or item_track
    if not tr then
      local idx = reaper.CountTracks(0)
      reaper.InsertTrackAtIndex(idx, true)
      tr = reaper.GetTrack(0, idx)
      reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "Resonance Maker: " .. tostring(profile.name), true)
    end
    fx = analyzer.add_modal_forge_fx(tr)
    if fx < 0 then
      error("Could not find 'JS: Resonance Maker'. Make sure Resonance Maker is installed in Effects/.")
    end
  end

  local _, err_send = analyzer.apply_captured_to_fx(tr, fx, profile)
  if err_send then
    error(err_send)
  end
  reaper.TrackFX_Show(tr, fx, 3)
end)
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Resonance Maker: Capture material from selected item", -1)
reaper.UpdateArrange()

_G.MODAL_FORGE_LAST_CAPTURE = { ok = ok, err = ok and nil or err, profile = profile }
if not ok and not _G.MODAL_FORGE_SILENT then
  reaper.ShowMessageBox("Resonance Maker material capture failed:\n" .. tostring(err), "Resonance Maker", 0)
end
return _G.MODAL_FORGE_LAST_CAPTURE
