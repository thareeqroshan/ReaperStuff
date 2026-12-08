-- @noindex
-- Shared TrackFX, parameter mapping, trajectory variation generator, and gmem telemetry helpers
-- for Doppler Maker companion ReaScripts.

local M = {}

M.GMEM_NAME = "tRoshanDopplerForge"

-- 0-based TrackFX parameter indices matching slider1..slider23 in doppler_forge.jsfx
M.PARAM = {
  MODE          = 0,  -- 0=Timeline Apex, 1=Loop/Free, 2=One-Shot, 3=Live Mouse Fly
  APEX_TIME     = 1,  -- 0..3600 s
  DURATION      = 2,  -- 0.2..16.0 s
  DOPPLER_SCALE = 3,  -- 0..250 %
  STAGE_RADIUS  = 4,  -- 8..120 m
  ROLLOFF       = 5,  -- 0..200 %
  AIR_ABSORB    = 6,  -- 0..200 %
  STEREO_WIDTH  = 7,  -- 0..150 %
  HEIGHT        = 8,  -- 0.1..20.0 m
  GROUND_BOUNCE = 9,  -- 0..100 %
  EXCITER       = 10, -- 0=Pass Input, 1=Jet/Whoosh, 2=Engine Saw, 3=Sci-Fi Pulse
  PRESET        = 11, -- 0=Flyby, 1=Swoop-In, 2=Orbit, 3=Whip-Pan, 4=Dive-Bomb, 5=Ricochet, 6=Spiral, 7=Hover-Dart
  OUTPUT_GAIN   = 12, -- -24..18 dB
  START_X       = 13, -- -1.2..1.2
  START_Y       = 14, -- -1.0..1.0
  CURVE_X       = 15, -- -1.2..1.2
  CURVE_Y       = 16, -- -1.0..1.0
  END_X         = 17, -- -1.2..1.2
  END_Y         = 18, -- -1.0..1.0
  LISTENER_X    = 19, -- -0.85..0.85
  LISTENER_Y    = 20, -- -0.85..0.85
  SPEED_SKEW    = 21, -- -1.0..1.0
  INSTANCE_ID   = 22, -- read-only instance identifier
}

M.PRESET_NAMES = {
  [0] = "Classic Flyby",
  [1] = "Swoop-In",
  [2] = "Orbit",
  [3] = "Whip-Pan",
  [4] = "Dive-Bomb",
  [5] = "Ricochet",
  [6] = "Spiral",
  [7] = "Hover-Dart",
}

function M.clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function M.is_headless()
  if os.getenv("REAPER_SANDBOX_OUT") then return true end
  if reaper and reaper.GetExtState("tRoshan_DopplerForge", "silent") == "1" then return true end
  return false
end

function M.notify_error(msg)
  if M.is_headless() then
    reaper.SetExtState("tRoshan_DopplerForge", "last_error", tostring(msg), false)
  else
    reaper.ShowMessageBox(tostring(msg), "Doppler Maker", 0)
  end
end

function M.is_doppler_forge_fx(track, fx)
  if not track or not fx or fx < 0 then return false end
  local _, name = reaper.TrackFX_GetFXName(track, fx)
  if name and (name:lower():find("doppler maker", 1, true) or name:lower():find("doppler forge", 1, true)) then
    return true
  end
  local _, ident = reaper.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  if ident and ident:lower():find("doppler_forge.jsfx", 1, true) then
    return true
  end
  return false
end

function M.find_track_fx(track)
  if not track then return -1 end
  local cnt = reaper.TrackFX_GetCount(track)
  for fx = 0, cnt - 1 do
    if M.is_doppler_forge_fx(track, fx) then
      return fx
    end
  end
  return -1
end

function M.add_track_fx(track)
  if not track then return -1 end
  local candidates = {
    "JS:tRoshan Scripts/Effects/Doppler Forge/doppler_forge.jsfx",
    "JS:Doppler Forge/doppler_forge.jsfx",
    "JS:SandboxTarget/doppler_forge.jsfx",
    "JS:Doppler Maker",
  }
  for _, cand in ipairs(candidates) do
    local fx = reaper.TrackFX_AddByName(track, cand, false, -1)
    if fx >= 0 then return fx end
  end
  return -1
end

function M.find_or_insert_fx(track)
  local fx = M.find_track_fx(track)
  if fx >= 0 then return fx, false end
  fx = M.add_track_fx(track)
  return fx, true
end

function M.find_focused_fx()
  local rv, tr_idx, _, fx_idx = reaper.GetFocusedFX2()
  if rv == 1 and tr_idx > 0 then
    local tr = reaper.GetTrack(0, tr_idx - 1)
    if tr and M.is_doppler_forge_fx(tr, fx_idx) then
      return tr, fx_idx
    end
  end
  return nil, -1
end

-- Resolve target track, apex_time, and pass_duration from current selection/cursor/time-selection
function M.resolve_apex_context()
  local ts_start, ts_end = reaper.GetSet_LoopTimeRange2(0, false, false, 0, 0, false)
  local has_ts = (ts_end - ts_start) > 0.05
  local cursor_pos = reaper.GetCursorPosition()

  local sel_items = reaper.CountSelectedMediaItems(0)
  if sel_items > 0 then
    local first_item = reaper.GetSelectedMediaItem(0, 0)
    local tr = reaper.GetMediaItem_Track(first_item)
    local pos = reaper.GetMediaItemInfo_Value(first_item, "D_POSITION")
    local len = reaper.GetMediaItemInfo_Value(first_item, "D_LENGTH")
    local snap = reaper.GetMediaItemInfo_Value(first_item, "D_SNAPOFFSET")

    -- Span across all selected items on the same track if multiple items are selected
    local min_pos = pos
    local max_end = pos + len
    for i = 1, sel_items - 1 do
      local it = reaper.GetSelectedMediaItem(0, i)
      if reaper.GetMediaItem_Track(it) == tr then
        local p = reaper.GetMediaItemInfo_Value(it, "D_POSITION")
        local l = reaper.GetMediaItemInfo_Value(it, "D_LENGTH")
        if p < min_pos then min_pos = p end
        if p + l > max_end then max_end = p + l end
      end
    end

    local apex_time = (snap and snap > 0.0005) and (pos + snap) or cursor_pos
    local dur = has_ts and (ts_end - ts_start) or (max_end - min_pos)
    return {
      track = tr,
      apex_time = math.max(0, apex_time),
      duration = M.clamp(dur, 0.2, 16.0),
      source = (snap and snap > 0.0005) and "item_snap_offset" or "edit_cursor",
    }
  end

  local f_tr, _ = M.find_focused_fx()
  local tr = f_tr or reaper.GetSelectedTrack(0, 0)
  if not tr then return nil end

  return {
    track = tr,
    apex_time = math.max(0, cursor_pos),
    duration = has_ts and M.clamp(ts_end - ts_start, 0.2, 16.0) or nil,
    source = "edit_cursor",
  }
end

function M.pin_apex(track, fx, apex_time, duration)
  local P = M.PARAM
  reaper.TrackFX_SetParam(track, fx, P.MODE, 0) -- Timeline-Locked Apex
  reaper.TrackFX_SetParam(track, fx, P.APEX_TIME, math.max(0, apex_time))
  if duration and duration > 0 then
    reaper.TrackFX_SetParam(track, fx, P.DURATION, M.clamp(duration, 0.2, 16.0))
  end
end

-- Deterministic LCG PRNG for varied yet reproducible cinematic trajectory recipes
local function make_rng(seed)
  local st = math.floor(math.abs(seed or 135791)) % 2147483647
  if st <= 0 then st = 73856093 end
  return function()
    st = (st * 1103515245 + 12345) % 2147483648
    return st / 2147483648.0
  end
end

-- Generate distinct flyby trajectory variation recipe (index = 1..total)
function M.generate_variation_spec(index, total, seed)
  local rnd = make_rng((seed or 202612) + index * 7919 + (total or 4) * 101)
  local archetypes = {
    { preset = 0, tag = "Close Flyby",  rad = { 34, 52 }, h = { 1.4, 2.2 }, cy = { 0.03, 0.08 },  sy = { 0.06, 0.22 }, ey = { 0.06, 0.22 }, skew = { -0.10, 0.15 }, dop = { 95, 125 } },
    { preset = 1, tag = "High Swoop",   rad = { 42, 68 }, h = { 2.2, 4.5 }, cy = { -0.12, -0.04 }, sy = { 0.55, 0.82 }, ey = { 0.42, 0.74 }, skew = { 0.10, 0.30 },  dop = { 105, 135 } },
    { preset = 3, tag = "Whip-Pan",     rad = { 48, 78 }, h = { 1.2, 1.8 }, cy = { 0.02, 0.05 },  sy = { 0.02, 0.10 }, ey = { 0.02, 0.10 }, skew = { -0.15, 0.15 }, dop = { 115, 150 } },
    { preset = 4, tag = "Dive-Bomb",    rad = { 45, 72 }, h = { 4.5, 8.5 }, cy = { 0.04, 0.10 },  sy = { 0.72, 0.92 }, ey = { 0.24, 0.48 }, skew = { -0.38, -0.15 }, dop = { 110, 145 } },
    { preset = 5, tag = "Ricochet",     rad = { 36, 58 }, h = { 1.3, 2.4 }, cy = { 0.04, 0.11 },  sy = { 0.42, 0.68 }, ey = { 0.48, 0.76 }, skew = { 0.05, 0.22 },  dop = { 100, 130 } },
    { preset = 2, tag = "Orbital Pass", rad = { 28, 44 }, h = { 1.5, 2.8 }, cy = { -0.22, -0.12 }, sy = { 0.28, 0.48 }, ey = { 0.36, 0.62 }, skew = { -0.10, 0.10 }, dop = { 95, 120 } },
  }

  local arch = archetypes[((index - 1) % #archetypes) + 1]
  local function span(pair)
    return pair[1] + (pair[2] - pair[1]) * rnd()
  end

  -- Alternate L->R (+1) and R->L (-1) so consecutive variations sweep opposite directions!
  local dir = (index % 2 == 1) and 1.0 or -1.0
  local dir_label = (dir > 0) and "L>R" or "R>L"
  local x_span = 0.82 + 0.18 * rnd()

  local sx = -dir * x_span
  local ex =  dir * (0.80 + 0.20 * rnd())
  if arch.preset == 2 then
    -- Orbit wraps around listener back toward entry hemisphere
    sx = -dir * (0.55 + 0.18 * rnd())
    ex = -dir * (0.42 + 0.20 * rnd())
  end

  return {
    name          = string.format("Var %d (%s %s)", index, dir_label, arch.tag),
    direction     = dir_label,
    preset        = arch.preset,
    start_x       = M.clamp(sx, -1.15, 1.15),
    start_y       = M.clamp(span(arch.sy), -0.95, 0.95),
    curve_x       = M.clamp((rnd() - 0.5) * 0.22, -0.5, 0.5),
    curve_y       = M.clamp(span(arch.cy), -0.85, 0.85),
    end_x         = M.clamp(ex, -1.15, 1.15),
    end_y         = M.clamp(span(arch.ey), -0.95, 0.95),
    stage_radius  = math.floor(span(arch.rad) * 2 + 0.5) * 0.5,
    doppler_scale = math.floor(span(arch.dop) + 0.5),
    height        = math.floor(span(arch.h) * 10 + 0.5) * 0.1,
    ground_bounce = math.floor(20 + 45 * rnd() + 0.5),
    speed_skew    = math.floor(span(arch.skew) * 100 + 0.5) * 0.01,
    stereo_width  = math.floor(95 + 30 * rnd() + 0.5),
  }
end

function M.apply_variation(track, fx, spec, apex_time, duration)
  local P = M.PARAM
  -- Set preset first so @slider loads defaults, then override with custom variation coordinates
  reaper.TrackFX_SetParam(track, fx, P.PRESET, spec.preset)
  reaper.TrackFX_SetParam(track, fx, P.MODE, 0) -- Timeline-Locked Apex
  reaper.TrackFX_SetParam(track, fx, P.APEX_TIME, math.max(0, apex_time))
  reaper.TrackFX_SetParam(track, fx, P.DURATION, M.clamp(duration, 0.2, 16.0))
  reaper.TrackFX_SetParam(track, fx, P.START_X, spec.start_x)
  reaper.TrackFX_SetParam(track, fx, P.START_Y, spec.start_y)
  reaper.TrackFX_SetParam(track, fx, P.CURVE_X, spec.curve_x)
  reaper.TrackFX_SetParam(track, fx, P.CURVE_Y, spec.curve_y)
  reaper.TrackFX_SetParam(track, fx, P.END_X, spec.end_x)
  reaper.TrackFX_SetParam(track, fx, P.END_Y, spec.end_y)
  reaper.TrackFX_SetParam(track, fx, P.LISTENER_X, 0.0)
  reaper.TrackFX_SetParam(track, fx, P.LISTENER_Y, 0.0)
  reaper.TrackFX_SetParam(track, fx, P.STAGE_RADIUS, spec.stage_radius)
  reaper.TrackFX_SetParam(track, fx, P.DOPPLER_SCALE, spec.doppler_scale)
  reaper.TrackFX_SetParam(track, fx, P.HEIGHT, spec.height)
  reaper.TrackFX_SetParam(track, fx, P.GROUND_BOUNCE, spec.ground_bounce)
  reaper.TrackFX_SetParam(track, fx, P.SPEED_SKEW, spec.speed_skew)
  reaper.TrackFX_SetParam(track, fx, P.STEREO_WIDTH, spec.stereo_width)
end

-- Clone a media item cleanly onto a destination track at dest_pos
function M.clone_item_to_track(src_item, dest_track, dest_pos, name_suffix)
  local new_it = reaper.AddMediaItemToTrack(dest_track)
  local len = reaper.GetMediaItemInfo_Value(src_item, "D_LENGTH")
  local snap = reaper.GetMediaItemInfo_Value(src_item, "D_SNAPOFFSET")
  reaper.SetMediaItemInfo_Value(new_it, "D_POSITION", dest_pos)
  reaper.SetMediaItemInfo_Value(new_it, "D_LENGTH", len)
  reaper.SetMediaItemInfo_Value(new_it, "D_SNAPOFFSET", snap)
  reaper.SetMediaItemInfo_Value(new_it, "D_FADEINLEN", reaper.GetMediaItemInfo_Value(src_item, "D_FADEINLEN"))
  reaper.SetMediaItemInfo_Value(new_it, "D_FADEOUTLEN", reaper.GetMediaItemInfo_Value(src_item, "D_FADEOUTLEN"))
  reaper.SetMediaItemInfo_Value(new_it, "D_VOL", reaper.GetMediaItemInfo_Value(src_item, "D_VOL"))
  reaper.SetMediaItemInfo_Value(new_it, "B_LOOPSRC", reaper.GetMediaItemInfo_Value(src_item, "B_LOOPSRC"))

  local src_tk = reaper.GetActiveTake(src_item)
  if src_tk then
    local new_tk = reaper.AddTakeToMediaItem(new_it)
    local pcm = reaper.GetMediaItemTake_Source(src_tk)
    if pcm then
      local file_name = reaper.GetMediaSourceFileName(pcm)
      if file_name and file_name ~= "" then
        local cloned_src = reaper.PCM_Source_CreateFromFile(file_name)
        if cloned_src then reaper.SetMediaItemTake_Source(new_tk, cloned_src) end
      end
    end
    reaper.SetMediaItemTakeInfo_Value(new_tk, "D_STARTOFFS", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_STARTOFFS"))
    reaper.SetMediaItemTakeInfo_Value(new_tk, "D_VOL", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_VOL"))
    reaper.SetMediaItemTakeInfo_Value(new_tk, "D_PAN", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_PAN"))
    reaper.SetMediaItemTakeInfo_Value(new_tk, "D_PLAYRATE", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_PLAYRATE"))
    reaper.SetMediaItemTakeInfo_Value(new_tk, "D_PITCH", reaper.GetMediaItemTakeInfo_Value(src_tk, "D_PITCH"))
    local _, tk_name = reaper.GetSetMediaItemTakeInfo_String(src_tk, "P_NAME", "", false)
    local base = (tk_name and tk_name ~= "") and tk_name or "Flyby"
    if name_suffix and name_suffix ~= "" then
      base = base .. " - " .. name_suffix
    end
    reaper.GetSetMediaItemTakeInfo_String(new_tk, "P_NAME", base, true)
  end
  return new_it
end

function M.trigger_launch()
  reaper.gmem_attach(M.GMEM_NAME)
  reaper.gmem_write(91, 1)
end

function M.read_telemetry()
  reaper.gmem_attach(M.GMEM_NAME)
  return {
    instance_id   = reaper.gmem_read(0),
    u             = reaper.gmem_read(1),
    distance_m    = reaper.gmem_read(2),
    speed_ms      = reaper.gmem_read(3),
    vrad_ms       = reaper.gmem_read(4),
    pitch_st      = reaper.gmem_read(5),
    doppler_ratio = reaper.gmem_read(6),
    gain_db       = reaper.gmem_read(7),
    air_hz        = reaper.gmem_read(8),
    pan           = reaper.gmem_read(9),
    peak_l        = reaper.gmem_read(10),
    peak_r        = reaper.gmem_read(11),
    max_peak      = reaper.gmem_read(12),
    u_cpa         = reaper.gmem_read(13),
    d_cpa_m       = reaper.gmem_read(14),
    apex_frames   = reaper.gmem_read(15),
    oneshot       = reaper.gmem_read(16),
    zc_freq_hz    = reaper.gmem_read(17),
  }
end

return M
