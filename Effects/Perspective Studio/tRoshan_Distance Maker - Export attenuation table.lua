-- @noindex
-- Distance Maker companion script:
-- Reads active Distance Maker distance curve parameters and displays / copies a
-- Wwise & FMOD-ready Distance (m) -> Gain (dB) -> Air LPF (Hz) -> Reverb Wet (%) breakpoint table.

local r = reaper
local sep = package.config:sub(1, 1)
local script_path = select(2, r.get_action_context())
local script_dir = (script_path or ""):match("^(.*[/\\])") or ""
local helper = dofile(script_dir .. "Functions" .. sep .. "Perspective Studio helper.lua")

local function build_export(track, fx, custom_dists)
  local params = helper.read_curve_params(track, fx)
  local rows = helper.compute_attenuation_table(params, custom_dists)
  local tsv = helper.format_table_tsv(rows, params)
  local csv = helper.format_table_csv(rows)
  local md  = helper.format_table_markdown(rows, params)
  return {
    track    = track,
    fx       = fx,
    params   = params,
    rows     = rows,
    tsv      = tsv,
    csv      = csv,
    markdown = md,
  }
end

local function write_text_file(path, content)
  local f, err = io.open(path, "w")
  if not f then return false, err end
  f:write(content)
  f:close()
  return true
end

-- Non-blocking / automated hook (used by test suite or batch export scripts)
local ext_auto = r.GetExtState and r.GetExtState("tRoshan_PerspectiveStudio", "export_auto") == "1"
local opts = type(_G.PERSPECTIVE_STUDIO_EXPORT_OPTS) == "table" and _G.PERSPECTIVE_STUDIO_EXPORT_OPTS or nil
if (opts and opts.auto) or ext_auto then
  local track = opts and opts.track or nil
  local fx = opts and opts.fx or -1
  if not track or fx < 0 then
    track, fx = helper.find_active_fx()
  end
  local result = build_export(track, fx, opts and opts.distances or nil)
  helper.copy_to_clipboard(result.tsv)
  if opts and opts.out_csv then
    result.saved_csv, result.csv_err = write_text_file(opts.out_csv, result.csv)
  end
  if opts and opts.out_tsv then
    result.saved_tsv, result.tsv_err = write_text_file(opts.out_tsv, result.tsv)
  end
  if opts and opts.out_md then
    result.saved_md, result.md_err = write_text_file(opts.out_md, result.markdown)
  end
  _G.PERSPECTIVE_STUDIO_LAST_EXPORT = result
  return result
end

-- Fallback console/clipboard output when ReaImGui is unavailable
if not r.ImGui_CreateContext then
  local track, fx = helper.find_active_fx()
  if not track or fx < 0 then
    r.ShowMessageBox("Insert or select a track with Distance Maker first.", "Distance Maker", 0)
    return
  end
  local result = build_export(track, fx)
  helper.copy_to_clipboard(result.tsv)
  r.ShowConsoleMsg(result.markdown .. "\n\n" .. result.tsv .. "\n")
  return
end

-- Interactive ReaImGui Wwise / FMOD Attenuation Breakpoint Table Viewer & Exporter
local TITLE = "Distance Maker — Wwise / FMOD Attenuation Table"
local ctx = r.ImGui_CreateContext(TITLE)
local track0, fx0 = helper.find_active_fx()
local export_data = build_export(track0, fx0)
helper.copy_to_clipboard(export_data.tsv, ctx)
local status = (track0 and fx0 >= 0)
  and "Copied TSV breakpoint table to clipboard from active Distance Maker."
  or "No Distance Maker instance found yet (showing default curve; select track & click Refresh)."

local function loop()
  r.ImGui_SetNextWindowSize(ctx, 920, 450, r.ImGui_Cond_FirstUseEver())
  r.ImGui_SetNextWindowSizeConstraints(ctx, 520, 330, 16384, 16384)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_WindowPadding(), 14, 12)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FramePadding(), 8, 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_CellPadding(), 8, 5)
  r.ImGui_PushStyleVar(ctx, r.ImGui_StyleVar_FrameRounding(), 4)

  local visible, open = r.ImGui_Begin(ctx, TITLE, true)
  if visible then
    local p = export_data.params
    local src_lbl = "Default Curve"
    if export_data.track and export_data.fx and export_data.fx >= 0 and r.ValidatePtr(export_data.track, "MediaTrack*") then
      local _, nm = r.GetSetMediaTrackInfo_String(export_data.track, "P_NAME", "", false)
      local num = math.floor(r.GetMediaTrackInfo_Value(export_data.track, "IP_TRACKNUMBER") + 0.5)
      src_lbl = string.format("Track %d (%s)", num, (nm and nm ~= "") and nm or "Unnamed")
    end

    if p.lanes and next(p.lanes) then
      r.ImGui_Text(ctx, src_lbl .. "  |  Edited curves  |  0.5 to 80 m  |  " .. (helper.SPACE_NAMES[p.space_type] or "Room"))
    else
      r.ImGui_Text(ctx, string.format(
        "%s  |  Curve: %s  |  Range: %.1fm .. %.1fm (-%.1fdB)  |  Air: %.0f%%  |  Space: %s",
        src_lbl,
        p.lanes and p.lanes[0] and "Drawn" or helper.ROLLOFF_NAMES[p.rolloff_curve] or "Log",
        p.min_dist, p.max_dist, p.max_atten,
        p.air_absorb,
        helper.SPACE_NAMES[p.space_type] or "Room"
      ))
    end

    if r.ImGui_Button(ctx, "Refresh from FX", 128, 0) then
      local tr, fx = helper.find_active_fx()
      export_data = build_export(tr, fx)
      status = (tr and fx >= 0) and "Refreshed curve from active Distance Maker." or "No Distance Maker FX found."
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Copy TSV (Wwise/Excel)", 168, 0) then
      helper.copy_to_clipboard(export_data.tsv, ctx)
      status = "Copied TSV table to clipboard."
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Copy CSV", 92, 0) then
      helper.copy_to_clipboard(export_data.csv, ctx)
      status = "Copied CSV table to clipboard."
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Copy Markdown", 118, 0) then
      helper.copy_to_clipboard(export_data.markdown, ctx)
      status = "Copied Markdown table to clipboard."
    end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, "Save CSV", 92, 0) then
      local proj_path = r.GetProjectPath("")
      local out_file = proj_path .. sep .. "Perspective_Studio_Attenuation.csv"
      local ok_w, err_w = write_text_file(out_file, export_data.csv)
      status = ok_w and ("Saved " .. out_file) or ("Save failed: " .. tostring(err_w))
    end

    r.ImGui_Separator(ctx)

    local _, avail_h = r.ImGui_GetContentRegionAvail(ctx)
    local footer_h = r.ImGui_GetFrameHeightWithSpacing(ctx) * 2 + 8
    local tflags = r.ImGui_TableFlags_BordersInnerH()
      | r.ImGui_TableFlags_RowBg()
      | r.ImGui_TableFlags_Resizable()
      | r.ImGui_TableFlags_ScrollY()

    if r.ImGui_BeginTable(ctx, "atten_tbl", 9, tflags, 0, math.max(100, avail_h - footer_h)) then
      r.ImGui_TableSetupColumn(ctx, "Distance (m)")
      r.ImGui_TableSetupColumn(ctx, "Gain (dB)")
      r.ImGui_TableSetupColumn(ctx, "Air LPF (Hz)")
      r.ImGui_TableSetupColumn(ctx, "Wwise LPF (%)")
      r.ImGui_TableSetupColumn(ctx, "Reverb Wet (%)")
      r.ImGui_TableSetupColumn(ctx, "FMOD Lin Gain")
      r.ImGui_TableSetupColumn(ctx, "HPF (Hz)")
      r.ImGui_TableSetupColumn(ctx, "Spread (%)")
      r.ImGui_TableSetupColumn(ctx, "Send (%)")
      r.ImGui_TableSetupScrollFreeze(ctx, 0, 1)
      r.ImGui_TableHeadersRow(ctx)

      for _, row in ipairs(export_data.rows) do
        r.ImGui_TableNextRow(ctx)
        r.ImGui_TableSetColumnIndex(ctx, 0)
        r.ImGui_Text(ctx, string.format("%.2f m", row.distance_m))
        r.ImGui_TableSetColumnIndex(ctx, 1)
        r.ImGui_Text(ctx, string.format("%+.2f dB", row.gain_db))
        r.ImGui_TableSetColumnIndex(ctx, 2)
        r.ImGui_Text(ctx, string.format("%.0f Hz", row.air_lpf_hz))
        r.ImGui_TableSetColumnIndex(ctx, 3)
        r.ImGui_Text(ctx, string.format("%.1f%%", row.wwise_lpf_pct))
        r.ImGui_TableSetColumnIndex(ctx, 4)
        r.ImGui_Text(ctx, string.format("%.1f%%", row.reverb_wet_pct))
        r.ImGui_TableSetColumnIndex(ctx, 5)
        r.ImGui_Text(ctx, string.format("%.4f", row.linear_gain))
        r.ImGui_TableSetColumnIndex(ctx, 6)
        r.ImGui_Text(ctx, string.format("%.1f Hz", row.highpass_hz))
        r.ImGui_TableSetColumnIndex(ctx, 7)
        r.ImGui_Text(ctx, string.format("%.1f%%", row.spread_pct))
        r.ImGui_TableSetColumnIndex(ctx, 8)
        r.ImGui_Text(ctx, string.format("%.1f%%", row.send_pct))
      end
      r.ImGui_EndTable(ctx)
    end

    if r.ImGui_Button(ctx, "Close", 80, 0) then
      open = false
    end
    r.ImGui_SameLine(ctx)
    r.ImGui_TextDisabled(ctx, status)

    r.ImGui_End(ctx)
  end

  r.ImGui_PopStyleVar(ctx, 4)
  if open then r.defer(loop) end
end

r.defer(loop)
