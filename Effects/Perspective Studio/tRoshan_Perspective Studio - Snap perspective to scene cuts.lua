-- @noindex
-- Perspective Studio companion script:
-- Reads project markers and regions and writes clean square-step Perspective Scene automation
-- envelopes on the selected track's Perspective Studio FX.
-- Provides a compact ReaImGui scene-cut mapper when interactive, plus a non-blocking API / fallback mode.

local r = reaper
local sep = package.config:sub(1, 1)
local script_path = select(2, r.get_action_context())
local script_dir = (script_path or ""):match("^(.*[/\\])") or ""
local helper = dofile(script_dir .. "Functions" .. sep .. "Perspective Studio helper.lua")

local function resolve_target_track()
  local tr = r.GetSelectedTrack(0, 0)
  if tr then return tr end
  local active_tr = helper.find_active_fx()
  return active_tr
end

local function apply_cuts_with_undo(track, cuts, opts)
  if not track then
    return false, "Select a track (or focus a Perspective Studio FX) first."
  end
  if not cuts or #cuts == 0 then
    return false, "No project markers or regions found on the timeline."
  end

  local ok_apply, res_or_err = false, nil
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)
  local ok_call, call_err = pcall(function()
    local fx = helper.ensure_fx(track)
    if fx < 0 then
      error("Could not find or insert 'JS: Perspective Studio'.")
    end
    ok_apply, res_or_err = helper.write_scene_cut_envelope(track, fx, cuts, opts)
    if ok_apply and type(res_or_err) == "table" then
      res_or_err.track = track
      res_or_err.fx = fx
      res_or_err.cuts = cuts
    end
  end)
  r.PreventUIRefresh(-1)
  r.Undo_EndBlock("Perspective Studio: Snap perspective to scene cuts", -1)

  if not ok_call then
    return false, tostring(call_err)
  end
  return ok_apply, res_or_err
end

-- Non-blocking / automated hook (used by test suite or batch pipelines)
local ext_auto = r.GetExtState and r.GetExtState("tRoshan_PerspectiveStudio", "snap_auto") == "1"
local opts = type(_G.PERSPECTIVE_STUDIO_SNAP_OPTS) == "table" and _G.PERSPECTIVE_STUDIO_SNAP_OPTS or nil
if (opts and opts.auto) or ext_auto then
  local track = (opts and opts.track) or resolve_target_track()
  local cuts = (opts and opts.cuts) or helper.collect_scene_cuts(0, opts)
  local ok, info = apply_cuts_with_undo(track, cuts, opts)
  _G.PERSPECTIVE_STUDIO_LAST_SNAP = {
    ok = ok,
    info = info,
    cuts = cuts,
  }
  return _G.PERSPECTIVE_STUDIO_LAST_SNAP
end

-- Fallback direct execution when ReaImGui is not installed
if not r.ImGui_CreateContext then
  local track = resolve_target_track()
  if not track then
    r.ShowMessageBox("Select a track first, then run 'Snap perspective to scene cuts'.", "Perspective Studio", 0)
    return
  end
  local cuts = helper.collect_scene_cuts(0, { include_markers = true, include_regions = true })
  if #cuts == 0 then
    r.ShowMessageBox("Add project markers or regions to mark scene cuts, then run this action again.", "Perspective Studio", 0)
    return
  end
  local ok, err = apply_cuts_with_undo(track, cuts, { clear_existing = true })
  if not ok then
    r.ShowMessageBox("Could not write scene-cut automation:\n" .. tostring(err), "Perspective Studio", 0)
  end
  return
end

-- Interactive compact ReaImGui Scene-Cut Picker
local TITLE = "Perspective Studio — Snap Perspective to Scene Cuts"
local ctx = r.ImGui_CreateContext(TITLE)
local state = {
  include_markers = true,
  include_regions = true,
  clear_existing  = true,
  cuts            = {},
  status          = "",
}

local function refresh_cuts()
  local old_by_key = {}
  for _, c in ipairs(state.cuts) do
    local key = string.format("%.3f|%s", c.time, c.name)
    old_by_key[key] = c.scene_idx
  end
  local fresh = helper.collect_scene_cuts(0, {
    include_markers = state.include_markers,
    include_regions = state.include_regions,
  })
  for _, c in ipairs(fresh) do
    local key = string.format("%.3f|%s", c.time, c.name)
    if old_by_key[key] ~= nil then
      c.scene_idx = old_by_key[key]
    end
  end
  state.cuts = fresh
end

refresh_cuts()

local function format_time(sec)
  if r.format_timestr_pos then
    return r.format_timestr_pos(sec, "", 0)
  end
  return string.format("%.2fs", sec)
end

local function loop()
  r.ImGui_SetNextWindowSize(ctx, 640, 440, r.ImGui_Cond_FirstUseEver())
  r.ImGui_SetNextWindowSizeConstraints(ctx, 500, 320, 16384, 16384)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 14, 12)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 8, 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_CellPadding(), 8, 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)

  local visible, open = r.ImGui_Begin(ctx, TITLE, true)
  if visible then
    local track = resolve_target_track()
    local tr_label = "(No track selected)"
    if track then
      local _, nm = r.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
      local num = math.floor(r.GetMediaTrackInfo_Value(track, "IP_TRACKNUMBER") + 0.5)
      tr_label = string.format("Track %d: %s", num, (nm and nm ~= "") and nm or "(Unnamed)")
    end
    r.ImGui_Text(ctx, "Target: " .. tr_label)

    local ch_m, ch_r
    ch_m, state.include_markers = r.ImGui_Checkbox(ctx, "Markers", state.include_markers)
    r.ImGui_SameLine(ctx)
    ch_r, state.include_regions = r.ImGui_Checkbox(ctx, "Regions", state.include_regions)
    r.ImGui_SameLine(ctx)
    _, state.clear_existing = r.ImGui_Checkbox(ctx, "Replace existing envelope points", state.clear_existing)
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Refresh Timeline", 124, 0) or ch_m or ch_r then
      refresh_cuts()
    end

    r.ImGui_Separator(ctx)

    local _, avail_h = r.ImGui_GetContentRegionAvail(ctx)
    local footer_h = r.ImGui_GetFrameHeightWithSpacing(ctx) * 2 + 10
    local tflags = r.ImGui_TableFlags_BordersInnerH()
      | r.ImGui_TableFlags_RowBg()
      | r.ImGui_TableFlags_Resizable()
      | r.ImGui_TableFlags_ScrollY()

    if r.ImGui_BeginTable(ctx, "scene_cuts_tbl", 4, tflags, 0, math.max(100, avail_h - footer_h)) then
      r.ImGui_TableSetupColumn(ctx, "Time", r.ImGui_TableColumnFlags_WidthFixed(), 86)
      r.ImGui_TableSetupColumn(ctx, "Type", r.ImGui_TableColumnFlags_WidthFixed(), 66)
      r.ImGui_TableSetupColumn(ctx, "Marker / Region")
      r.ImGui_TableSetupColumn(ctx, "Perspective Scene", r.ImGui_TableColumnFlags_WidthFixed(), 205)
      r.ImGui_TableSetupScrollFreeze(ctx, 0, 1)
      r.ImGui_TableHeadersRow(ctx)

      for i, cut in ipairs(state.cuts) do
        r.ImGui_TableNextRow(ctx)
        r.ImGui_TableSetColumnIndex(ctx, 0)
        r.ImGui_Text(ctx, format_time(cut.time))
        r.ImGui_TableSetColumnIndex(ctx, 1)
        r.ImGui_TextDisabled(ctx, cut.is_region and "Region" or "Marker")
        r.ImGui_TableSetColumnIndex(ctx, 2)
        r.ImGui_Text(ctx, cut.name)
        r.ImGui_TableSetColumnIndex(ctx, 3)
        r.ImGui_SetNextItemWidth(ctx, -1)
        local cur_sc = helper.SCENES[cut.scene_idx] or helper.SCENES[2]
        if r.ImGui_BeginCombo(ctx, "##sc_" .. i, string.format("%d: %s", cur_sc.idx, cur_sc.name)) then
          for s = 0, 8 do
            local sc = helper.SCENES[s]
            local sel = (cut.scene_idx == s)
            if r.ImGui_Selectable(ctx, string.format("%d: %s", s, sc.name), sel) then
              cut.scene_idx = s
            end
          end
          r.ImGui_EndCombo(ctx)
        end
      end
      r.ImGui_EndTable(ctx)
    end

    local can_apply = (track ~= nil) and (#state.cuts > 0)
    r.ImGui_BeginDisabled(ctx, not can_apply)
    if r.ImGui_Button(ctx, "Write Square-Step Automation", 220, 0) then
      local ok, info = apply_cuts_with_undo(track, state.cuts, { clear_existing = state.clear_existing })
      if ok then
        state.status = string.format("Wrote %d square-step perspective cuts to %s.", info.points_written, tr_label)
      else
        state.status = "Error: " .. tostring(info)
      end
    end
    r.ImGui_EndDisabled(ctx)
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Close", 80, 0) then
      open = false
    end

    if #state.cuts == 0 then
      r.ImGui_TextDisabled(ctx, "No markers/regions detected. Add timeline markers (e.g. 'Intimate', 'Next Room', 'Hallway') and click Refresh.")
    elseif state.status ~= "" then
      r.ImGui_TextDisabled(ctx, state.status)
    else
      r.ImGui_TextDisabled(ctx, string.format("%d scene cuts ready (auto-mapped from marker/region names).", #state.cuts))
    end

    r.ImGui_End(ctx)
  end

  r.ImGui_PopStyleVar(ctx, 4)
  if open then r.defer(loop) end
end

r.defer(loop)
