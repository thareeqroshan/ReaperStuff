-- @noindex
-- Inserts or reuses Doppler Maker on the selected item's track (or selected/focused track),
-- matches Pass Duration to the time selection or selected item length, and pins Apex Time
-- frame-accurately to the item's Snap Offset (if > 0) or the Edit Cursor.

local sep = package.config:sub(1, 1)
local script_path = select(2, reaper.get_action_context())
local script_dir = script_path:match("^(.*[/\\])") or ""
local helper = dofile(script_dir .. "Functions" .. sep .. "Doppler Forge helper.lua")

local ctx = helper.resolve_apex_context()
if not ctx or not ctx.track then
  helper.notify_error("Select an audio item or track, place the Edit Cursor (or item Snap Offset) at your desired flyby apex frame, then run this action.")
  return
end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)
local ok, err = pcall(function()
  local fx, inserted = helper.find_or_insert_fx(ctx.track)
  if fx < 0 then
    error("Could not find 'JS: Doppler Maker'. Ensure doppler_forge.jsfx is installed in Effects/Doppler Forge/.")
  end

  local dur = ctx.duration
  if not dur then
    dur = reaper.TrackFX_GetParam(ctx.track, fx, helper.PARAM.DURATION)
  end

  helper.pin_apex(ctx.track, fx, ctx.apex_time, dur)

  if inserted or not helper.is_headless() then
    reaper.TrackFX_Show(ctx.track, fx, 3)
  end

  reaper.SetExtState(
    "tRoshan_DopplerForge",
    "last_pin",
    string.format("apex=%.4f;dur=%.4f;src=%s", ctx.apex_time, dur or 0, ctx.source or ""),
    false
  )
end)
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Doppler Maker: Pin apex to cursor", -1)

if not ok then
  helper.notify_error("Doppler Maker could not pin apex:\n" .. tostring(err))
end
