-- @noindex
-- Shared helper module for Distance Maker companion ReaScripts:
--   - Locates or inserts Distance Maker JSFX on tracks
--   - Maps project markers / regions to the 8 Perspective Scenes and writes square-step automation
--   - Evaluates Distance Maker's exact distance rolloff, air-absorption LPF, and reverb send math
--     to generate Wwise / FMOD-ready attenuation breakpoint tables.

local M = {}

M.GMEM_NAME = "tRoshanPerspectiveStudio"

-- 0-based TrackFX parameter indices matching slider1..slider31 in perspective_studio.jsfx
M.PARAM = {
  SCENE           = 0,  -- slider1:  0..8
  DISTANCE        = 1,  -- slider2:  0.5..80 (m)
  AZIMUTH         = 2,  -- slider3:  -180..180 (deg)
  LISTENER_X      = 3,  -- slider4:  -40..40 (m)
  LISTENER_Y      = 4,  -- slider5:  -25..25 (m)
  LISTENER_FACING = 5,  -- slider6:  -180..180 (deg)
  WALL_X          = 6,  -- slider7:  -60..60 (m)
  WALL_Y          = 7,  -- slider8:  -40..40 (m)
  WALL_LEN        = 8,  -- slider9:  0.5..60 (m)
  WALL_ANGLE      = 9,  -- slider10: -180..180 (deg)
  WALL_MATERIAL   = 10, -- slider11: 0..6
  OCCLUSION_AMT   = 11, -- slider12: 0..100 (%)
  ROLLOFF_CURVE   = 12, -- slider13: 0..3
  MIN_DIST        = 13, -- slider14: 0.5..20 (m)
  MAX_DIST        = 14, -- slider15: 2..80 (m)
  MAX_ATTEN       = 15, -- slider16: 6..80 (dB)
  CUSTOM_EXP      = 16, -- slider17: 0.2..5
  AIR_ABSORB      = 17, -- slider18: 0..200 (%)
  SPACE_TYPE      = 18, -- slider19: 0..7
  SPACE_AMT       = 19, -- slider20: 0..200 (%)
  WORLDIZER       = 20, -- slider21: 0..7
  WORLDIZER_MIX   = 21, -- slider22: 0..100 (%)
  HEAD_SHADOW     = 22, -- slider23: 0..100 (%)
  FAR_NARROW      = 23, -- slider24: 0..100 (%)
  EFFECT_MIX      = 24, -- slider25: 0..100 (%)
  OUTPUT_GAIN     = 25, -- slider26: -24..12 (dB)
  TEST_SIGNAL     = 26, -- slider27: 0..3
  VOICE_SPAM      = 27, -- slider28: 0..1
  -- Indices 28 and 29 are reserved for projects saved through 1.5.
  STAGE_VIEW      = 30, -- slider31: 6..160 (m)
}

M.SCENES = {
  [0] = { idx = 0, name = "Custom", short = "Custom" },
  [1] = { idx = 1, name = "Close whisper", short = "Close whisper" },
  [2] = { idx = 2, name = "Across the room", short = "Across the room" },
  [3] = { idx = 3, name = "Behind a door", short = "Behind a door" },
  [4] = { idx = 4, name = "Down the hall", short = "Down the hall" },
  [5] = { idx = 5, name = "Across a field", short = "Across a field" },
  [6] = { idx = 6, name = "Through car glass", short = "Through car glass" },
  [7] = { idx = 7, name = "Helmet radio", short = "Helmet radio" },
  [8] = { idx = 8, name = "Underwater", short = "Underwater" },
}

M.ROLLOFF_NAMES = {
  [0] = "Logarithmic / Inverse",
  [1] = "Linear",
  [2] = "S-Curve",
  [3] = "Custom Exponential",
}

M.SPACE_NAMES = {
  [0] = "Dry / Anechoic",
  [1] = "Small Room",
  [2] = "Living Room",
  [3] = "Hallway",
  [4] = "Large Hall",
  [5] = "Exterior",
  [6] = "Car Cabin",
  [7] = "Tiled Bathroom",
}

-- Matches SPC_TAB[st * 8 + 3] base wet levels in perspective_studio.jsfx
M.SPACE_BASE_WET = {
  [0] = 0.00,
  [1] = 0.35,
  [2] = 0.45,
  [3] = 0.60,
  [4] = 0.75,
  [5] = 0.45,
  [6] = 0.30,
  [7] = 0.70,
}

local FX_CANDIDATES = {
  "JS:tRoshan Scripts/Effects/Perspective Studio/perspective_studio.jsfx",
  "JS:Perspective Studio/perspective_studio.jsfx",
  "JS:SandboxTarget/perspective_studio.jsfx",
  "JS:Distance Maker",
}

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function round_int(v)
  return math.floor(v + 0.5)
end

-- ---------------------------------------------------------------------------
-- FX Lookup & Insertion
-- ---------------------------------------------------------------------------

function M.is_perspective_fx(track, fx)
  if not track or not fx or fx < 0 then return false end
  local _, name = reaper.TrackFX_GetFXName(track, fx)
  if name and (name:lower():find("distance maker", 1, true) or name:lower():find("perspective studio", 1, true)) then
    return true
  end
  if reaper.TrackFX_GetNamedConfigParm then
    local _, ident = reaper.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
    if ident and ident:lower():find("perspective_studio.jsfx", 1, true) then
      return true
    end
  end
  return false
end

function M.find_fx_on_track(track)
  if not track then return -1 end
  local n = reaper.TrackFX_GetCount(track)
  for fx = 0, n - 1 do
    if M.is_perspective_fx(track, fx) then
      return fx
    end
  end
  return -1
end

-- Locate active Distance Maker: focused FX -> selected track -> any project track
function M.find_active_fx()
  if reaper.GetFocusedFX2 then
    local rv, tr_idx, _, fx_idx = reaper.GetFocusedFX2()
    if (rv & 1) == 1 and tr_idx > 0 then
      local tr = reaper.GetTrack(0, tr_idx - 1)
      if tr and M.is_perspective_fx(tr, fx_idx) then
        return tr, fx_idx
      end
    end
  end

  local sel_n = reaper.CountSelectedTracks(0)
  for i = 0, sel_n - 1 do
    local tr = reaper.GetSelectedTrack(0, i)
    local fx = M.find_fx_on_track(tr)
    if fx >= 0 then return tr, fx end
  end

  local tr_n = reaper.CountTracks(0)
  for i = 0, tr_n - 1 do
    local tr = reaper.GetTrack(0, i)
    local fx = M.find_fx_on_track(tr)
    if fx >= 0 then return tr, fx end
  end

  return nil, -1
end

function M.add_fx(track)
  if not track then return -1 end
  for _, cand in ipairs(FX_CANDIDATES) do
    local fx = reaper.TrackFX_AddByName(track, cand, false, -1)
    if fx >= 0 then return fx end
  end
  return -1
end

function M.ensure_fx(track)
  if not track then return -1, false end
  local fx = M.find_fx_on_track(track)
  if fx >= 0 then return fx, false end
  fx = M.add_fx(track)
  return fx, (fx >= 0)
end

-- ---------------------------------------------------------------------------
-- Scene Preset Keyword Mapping & Timeline Scene-Cut Automation
-- ---------------------------------------------------------------------------

local SCENE_KEYWORDS = {
  { idx = 8, patterns = { "underwater", "submerg", "aqua", "dive", "drown" } },
  { idx = 7, patterns = { "helmet", "comm", "radio", "visor", "walkie", "intercom", "suit" } },
  { idx = 6, patterns = { "%f[%w]car%f[%W]", "cabin", "vehicle", "truck", "cockpit", "sedan" } },
  { idx = 5, patterns = { "exterior", "%f[%w]ext%f[%W]", "distant", "%f[%w]far%f[%W]", "outside", "outdoor", "wide", "field" } },
  { idx = 4, patterns = { "hallway", "%f[%w]hall%f[%W]", "corridor", "passage", "tunnel" } },
  { idx = 3, patterns = { "next room", "next_room", "door", "closed", "occl", "adjacent", "behind wall", "muffled" } },
  { idx = 1, patterns = { "intimate", "close", "%f[%w]cu%f[%W]", "%f[%w]ecu%f[%W]", "whisper", "%f[%w]pov%f[%W]", "near" } },
  { idx = 2, patterns = { "mid room", "%f[%w]mid%f[%W]", "room", "living", "interior", "%f[%w]int%f[%W]", "medium" } },
}

function M.match_scene_from_text(text, fallback_idx)
  local s = tostring(text or ""):lower()
  if s ~= "" then
    -- Explicit scene index pattern like "[3]", "#4", "scene 5", "sc7"
    local explicit = s:match("scene%s*[:=#%-]?%s*([0-8])")
      or s:match("%[([0-8])%]")
      or s:match("^%s*([0-8])%s*[:%-]")
    if explicit then
      return clamp(tonumber(explicit), 0, 8)
    end
    for _, rule in ipairs(SCENE_KEYWORDS) do
      for _, pat in ipairs(rule.patterns) do
        if s:find(pat) then
          return rule.idx
        end
      end
    end
  end
  return clamp(tonumber(fallback_idx) or 2, 0, 8)
end

-- Collects sorted scene-cut points from project markers and/or regions
function M.collect_scene_cuts(proj, opts)
  proj = proj or 0
  opts = opts or {}
  local use_markers = (opts.include_markers ~= false)
  local use_regions = (opts.include_regions ~= false)
  local time_start = opts.time_start
  local time_end = opts.time_end

  local _, num_markers, num_regions = reaper.CountProjectMarkers(proj)
  local total = (num_markers or 0) + (num_regions or 0)
  local raw = {}

  for i = 0, total - 1 do
    local rv, isrgn, pos, rgnend, name, markrgnindexnumber = reaper.EnumProjectMarkers3(proj, i)
    if rv and rv > 0 then
      if (not isrgn and use_markers) or (isrgn and use_regions) then
        local in_range = true
        if time_start and pos < time_start - 1e-6 then in_range = false end
        if time_end and pos > time_end + 1e-6 then in_range = false end
        if in_range then
          raw[#raw + 1] = {
            time = pos,
            end_time = isrgn and rgnend or nil,
            is_region = isrgn,
            name = name or "",
            number = markrgnindexnumber or (i + 1),
            order = i,
          }
        end
      end
    end
  end

  table.sort(raw, function(a, b)
    if math.abs(a.time - b.time) > 1e-4 then return a.time < b.time end
    if a.name ~= "" and b.name == "" then return true end
    if a.name == "" and b.name ~= "" then return false end
    return a.order < b.order
  end)

  -- Deduplicate cuts within 1 ms and infer default scene presets
  local cuts = {}
  local cycle_order = { 1, 2, 3, 4, 5, 6, 7, 8 }
  for _, item in ipairs(raw) do
    local prev = cuts[#cuts]
    if not prev or math.abs(item.time - prev.time) > 0.001 then
      local fallback = opts.default_scene or cycle_order[((#cuts) % #cycle_order) + 1]
      local scene_idx = M.match_scene_from_text(item.name, fallback)
      cuts[#cuts + 1] = {
        time = item.time,
        end_time = item.end_time,
        is_region = item.is_region,
        name = item.name ~= "" and item.name or ((item.is_region and "Region " or "Marker ") .. tostring(item.number)),
        number = item.number,
        scene_idx = scene_idx,
      }
    end
  end

  return cuts
end

-- Inspect envelope chunk PARMENV header so point values match REAPER's exact envelope scaling (0..8 vs 0..1)
function M.get_fx_envelope_range(env, track, fx, param_idx)
  if reaper.GetEnvelopeStateChunk and env then
    local ok, chunk = reaper.GetEnvelopeStateChunk(env, "", false)
    if ok and chunk then
      local lo_s, hi_s = chunk:match("PARMENV%s+%S+%s+([%+%-%.%deE]+)%s+([%+%-%.%deE]+)")
      local lo, hi = tonumber(lo_s), tonumber(hi_s)
      if lo and hi and hi > lo then
        return lo, hi
      end
    end
  end
  if track and fx and reaper.TrackFX_GetParam then
    local _, mn, mx = reaper.TrackFX_GetParam(track, fx, param_idx)
    if mn and mx and mx > mn then
      return mn, mx
    end
  end
  return 0, 8
end

function M.scene_to_env_value(scene_idx, env_min, env_max)
  scene_idx = clamp(round_int(scene_idx), 0, 8)
  if math.abs((env_max - env_min) - 8.0) < 1e-4 then
    return env_min + scene_idx
  end
  return env_min + (scene_idx / 8.0) * (env_max - env_min)
end

function M.env_value_to_scene(val, env_min, env_max)
  if env_max <= env_min then return 0 end
  local norm = (val - env_min) / (env_max - env_min)
  return clamp(round_int(norm * 8.0), 0, 8)
end

-- Writes clean square-step Perspective Scene automation points onto track's Distance Maker FX
function M.write_scene_cut_envelope(track, fx, cuts, opts)
  opts = opts or {}
  if not track or not fx or fx < 0 then
    return false, "Invalid track or Distance Maker FX index"
  end
  if not cuts or #cuts == 0 then
    return false, "No scene-cut markers or regions provided"
  end

  local env = reaper.GetFXEnvelope(track, fx, M.PARAM.SCENE, true)
  if not env then
    return false, "Could not create Perspective Scene automation envelope"
  end

  -- Ensure envelope is active and visible in lane
  if reaper.GetEnvelopeStateChunk and reaper.SetEnvelopeStateChunk then
    local ok_c, chunk = reaper.GetEnvelopeStateChunk(env, "", false)
    if ok_c and chunk then
      local updated = chunk:gsub("ACT%s+%d+", "ACT 1", 1):gsub("VIS%s+%d+", "VIS 1", 1)
      if updated ~= chunk then
        reaper.SetEnvelopeStateChunk(env, updated, false)
      end
    end
  end

  local env_min, env_max = M.get_fx_envelope_range(env, track, fx, M.PARAM.SCENE)

  if opts.clear_existing ~= false then
    reaper.DeleteEnvelopePointRange(env, -1.0, 1.0e9)
  else
    local t0 = cuts[1].time - 0.0005
    local t1 = cuts[#cuts].time + 0.0005
    reaper.DeleteEnvelopePointRange(env, math.max(0, t0), t1)
  end

  local written = 0
  for _, cut in ipairs(cuts) do
    local val = M.scene_to_env_value(cut.scene_idx, env_min, env_max)
    -- shape = 1 is Square-step envelope segment in REAPER
    reaper.InsertEnvelopePoint(env, math.max(0, cut.time), val, 1, 0, false, true)
    written = written + 1
  end

  reaper.Envelope_SortPoints(env)
  reaper.TrackList_AdjustWindows(false)
  reaper.UpdateArrange()

  return true, {
    envelope = env,
    points_written = written,
    env_min = env_min,
    env_max = env_max,
  }
end

-- ---------------------------------------------------------------------------
-- Wwise / FMOD Distance Attenuation, Air-LPF & Reverb Wet Table Computation
-- (Exact mathematical match to perspective_studio.jsfx @init shared functions)
-- ---------------------------------------------------------------------------

function M.default_curve_params()
  return {
    scene_idx     = 2,
    current_dist  = 4.5,
    rolloff_curve = 0,    -- 0=Log, 1=Linear, 2=S-Curve, 3=Custom Exp
    min_dist      = 1.0,
    max_dist      = 40.0,
    max_atten     = 48.0,
    custom_exp    = 2.0,
    air_absorb    = 100.0,
    space_type    = 2,    -- Living Room
    space_amt     = 100.0,
  }
end

function M.read_curve_params(track, fx)
  local p = M.default_curve_params()
  if not track or not fx or fx < 0 then return p end
  local function gp(idx) local v = reaper.TrackFX_GetParam(track, fx, idx); return v end
  p.scene_idx     = clamp(round_int(gp(M.PARAM.SCENE)), 0, 8)
  p.current_dist  = clamp(gp(M.PARAM.DISTANCE), 0.5, 80.0)
  p.rolloff_curve = clamp(round_int(gp(M.PARAM.ROLLOFF_CURVE)), 0, 3)
  p.min_dist      = math.max(0.5, gp(M.PARAM.MIN_DIST))
  p.max_dist      = math.max(p.min_dist + 0.5, gp(M.PARAM.MAX_DIST))
  p.max_atten     = clamp(gp(M.PARAM.MAX_ATTEN), 6.0, 80.0)
  p.custom_exp    = math.max(0.05, gp(M.PARAM.CUSTOM_EXP))
  p.air_absorb    = clamp(gp(M.PARAM.AIR_ABSORB), 0.0, 200.0)
  p.space_type    = clamp(round_int(gp(M.PARAM.SPACE_TYPE)), 0, 7)
  p.space_amt     = clamp(gp(M.PARAM.SPACE_AMT), 0.0, 200.0)
  -- The first 31 JSFX sliders keep their original indices. Older installs
  -- end there (plus REAPER's own Bypass, Wet and Delta parameters).
  if reaper.TrackFX_GetNumParams(track, fx) >= 62 then
    p.lanes = {}
    local mask = round_int(gp(61))
    for k = 0, 4 do
      local lane = { smooth = (mask & (1 << k)) ~= 0 }
      for i = 0, 5 do
        local packed = round_int(gp(31 + 6 * k + i)) - 1
        if packed < 0 then break end
        lane[#lane + 1] = {
          d = clamp(math.floor(packed / 10001) / 10, 0.5, 80),
          v = (packed % 10001) / 10000,
        }
      end
      if #lane >= 2 then p.lanes[k] = lane end
    end
  end
  return p
end

local function axis(d)
  return math.sqrt(clamp((d - 0.5) / 79.5, 0, 1))
end

-- Interpolate in the same display coordinates as the JSFX. Cutoff lanes
-- convert the result to Hz after interpolation, preserving log frequency.
local function reference(p, k, d)
  if k == 0 then return 1 + M.eval_curve_db(d, p, true) / 80 end
  if k == 1 then return math.log(M.eval_air_lpf_hz(d, p, true) / 100) / math.log(200) end
  return 0.35 + 0.65 * M.eval_dist_norm(d, p)
end

-- Preserve the analytical falloff between untouched neighbour handles, as in a_intact.
local function intact(p, k, a, b)
  if k ~= 0 and k ~= 1 and k ~= 4 then return false end
  local mid = round_int((p.max_dist or 40) * 10) / 10
  if k == 1 or mid <= 4.5 or mid >= 80 then mid = 20 end
  return ((a.d == 0.5 and b.d == 4.5) or (a.d == 4.5 and b.d == mid) or (a.d == mid and b.d == 80))
    and round_int(reference(p, k, a.d) * 10000) == round_int(a.v * 10000)
    and round_int(reference(p, k, b.d) * 10000) == round_int(b.v * 10000)
end

local function lane_at(p, k, d)
  local lane = p.lanes and p.lanes[k]
  if not lane then return nil end
  for i = 2, #lane do
    local a, b = lane[i - 1], lane[i]
    if d <= b.d then
      if not lane.smooth and intact(p, k, a, b) then return reference(p, k, d) end
      local t = clamp((axis(d) - axis(a.d)) / math.max(1e-6, axis(b.d) - axis(a.d)), 0, 1)
      if lane.smooth then t = t * t * (3 - 2 * t) end
      return a.v + (b.v - a.v) * t
    end
  end
  return lane[#lane].v
end

function M.eval_curve_db(dist, params, stock)
  local p = params or M.default_curve_params()
  local value = not stock and lane_at(p, 0, dist)
  if value then return 80 * (value - 1) end
  local mn = math.max(0.5, p.min_dist)
  local mx = math.max(mn + 0.5, p.max_dist)
  local dn = clamp((dist - mn) / (mx - mn), 0.0, 1.0)
  local curve = round_int(p.rolloff_curve or 0)

  if curve == 0 then
    local f = (dist <= mn) and 0.0 or math.min(1.0, math.log(dist / mn) / math.log(mx / mn))
    return -p.max_atten * f
  elseif curve == 1 then
    local fl = 10.0 ^ (-p.max_atten / 20.0)
    return 20.0 * math.log(math.max(1.0 - dn * (1.0 - fl), 0.000001), 10)
  elseif curve == 2 then
    return -p.max_atten * dn * dn * (3.0 - 2.0 * dn)
  else
    return -p.max_atten * (dn ^ math.max(0.05, p.custom_exp or 2.0))
  end
end

function M.eval_air_lpf_hz(dist, params, stock)
  local p = params or M.default_curve_params()
  local value = not stock and lane_at(p, 1, dist)
  if value then return 100 * 200 ^ value end
  local dd = math.max(0.0, dist)
  local fc = 20000.0 * (10.0 ^ (-(dd * (p.air_absorb or 100.0) / 100.0) / 80.0))
  return clamp(fc, 700.0, 20000.0)
end

function M.eval_dist_norm(dist, params)
  local p = params or M.default_curve_params()
  local mn = math.max(0.5, p.min_dist)
  local mx = math.max(mn + 0.5, p.max_dist)
  if dist <= mn then return 0.0 end
  return math.min(1.0, math.log(dist / mn) / math.log(mx / mn))
end

function M.eval_reverb_wet_pct(dist, gain_db, params)
  local p = params or M.default_curve_params()
  local st = clamp(round_int(p.space_type or 2), 0, 7)
  local base_wet = M.SPACE_BASE_WET[st] or 0.0
  local dn = M.eval_dist_norm(dist, p)
  local wet_lin = base_wet * ((p.space_amt or 100.0) / 100.0) * (lane_at(p, 4, dist) or (0.35 + 0.65 * dn)) * (10.0 ^ (0.3 * gain_db / 20.0))
  local gdir = 10.0 ^ (gain_db / 20.0)
  return 100.0 * wet_lin / math.max(wet_lin + gdir, 1.0e-9)
end

-- Approximate Wwise LPF parameter (0 = 20 kHz open, 100 = 200 Hz dark, log-mapped)
function M.hz_to_wwise_lpf(hz)
  local clamped = clamp(hz, 200.0, 20000.0)
  local pct = 100.0 * (math.log(20000.0 / clamped) / math.log(20000.0 / 200.0))
  return clamp(pct, 0.0, 100.0)
end

function M.default_breakpoints(min_dist, max_dist)
  local mn = math.max(0.5, min_dist or 1.0)
  local mx = math.max(mn + 0.5, max_dist or 40.0)
  local pts = { 0.0 }
  if mn > 0.05 then pts[#pts + 1] = mn end

  -- 9 logarithmically-spaced game-audio curve points between min_dist and max_dist
  local steps = 10
  for i = 1, steps do
    local t = i / steps
    local d = mn * ((mx / mn) ^ t)
    -- Round nicely for clean middleware entry
    if d < 10 then
      d = math.floor(d * 100 + 0.5) / 100
    else
      d = math.floor(d * 10 + 0.5) / 10
    end
    if d > pts[#pts] + 0.02 and d <= mx + 1e-6 then
      pts[#pts + 1] = d
    end
  end
  if math.abs(pts[#pts] - mx) > 0.02 then
    pts[#pts + 1] = mx
  else
    pts[#pts] = mx
  end
  return pts
end

function M.compute_attenuation_table(params, distances)
  local p = params or M.default_curve_params()
  local dists = distances or M.default_breakpoints(p.min_dist, p.max_dist)
  if p.lanes and next(p.lanes) and not distances then
    -- Preserve exact breakpoints in addition to the usual sampled rows.
    local unique = {}
    for _, d in ipairs(dists) do unique[d] = true end
    for _, lane in pairs(p.lanes) do
      for i, point in ipairs(lane) do
        unique[point.d] = true
        if i > 1 then
          local a, b = lane[i - 1].d, point.d
          for j = 1, 3 do
            local sample = round_int((a + (b - a) * j / 4) * 100) / 100
            unique[sample] = true
          end
        end
      end
    end
    dists = {}
    for d in pairs(unique) do dists[#dists + 1] = d end
    table.sort(dists)
  end
  local rows = {}
  for i, d in ipairs(dists) do
    local eval_d = math.max(0.5, d)
    local gain_db = M.eval_curve_db(eval_d, p)
    local air_hz = M.eval_air_lpf_hz(d, p)
    local hp = lane_at(p, 2, d) or 0
    local wet_pct = M.eval_reverb_wet_pct(eval_d, gain_db, p)
    rows[i] = {
      highpass_hz    = hp > 0 and 20 * 500 ^ hp or 0,
      spread_pct     = 100 * (lane_at(p, 3, d) or 0),
      send_pct       = 100 * (lane_at(p, 4, d) or (0.35 + 0.65 * M.eval_dist_norm(eval_d, p))),
      distance_m     = d,
      gain_db        = gain_db,
      linear_gain    = 10.0 ^ (gain_db / 20.0),
      air_lpf_hz     = air_hz,
      wwise_lpf_pct  = M.hz_to_wwise_lpf(air_hz),
      reverb_wet_pct = wet_pct,
    }
  end
  return rows
end

function M.format_table_tsv(rows, params)
  local p = params or M.default_curve_params()
  local lines = {
    string.format("# Distance Maker Attenuation Table | Curve: %s | Min: %.2fm | Max: %.2fm | MaxAtten: %.1fdB | Air: %.0f%% | Space: %s (%.0f%%)",
      p.lanes and p.lanes[0] and "Drawn" or M.ROLLOFF_NAMES[p.rolloff_curve] or "Log", p.lanes and p.lanes[0] and 0.5 or p.min_dist, p.lanes and p.lanes[0] and 80 or p.max_dist, p.max_atten, p.air_absorb,
      M.SPACE_NAMES[p.space_type] or "Room", p.space_amt),
    "Distance_m\tGain_dB\tAir_LPF_Hz\tWwise_LPF_Pct\tReverb_Wet_Pct\tFMOD_Linear_Gain\tHighpass_Hz\tSpread_Pct\tSend_Pct",
  }
  for _, r in ipairs(rows) do
    lines[#lines + 1] = string.format("%.2f\t%.2f\t%.0f\t%.1f\t%.1f\t%.4f\t%.1f\t%.1f\t%.1f",
      r.distance_m, r.gain_db, r.air_lpf_hz, r.wwise_lpf_pct, r.reverb_wet_pct, r.linear_gain, r.highpass_hz, r.spread_pct, r.send_pct)
  end
  return table.concat(lines, "\n")
end

function M.format_table_csv(rows)
  local lines = {
    "Distance_m,Gain_dB,Air_LPF_Hz,Wwise_LPF_Pct,Reverb_Wet_Pct,FMOD_Linear_Gain,Highpass_Hz,Spread_Pct,Send_Pct",
  }
  for _, r in ipairs(rows) do
    lines[#lines + 1] = string.format("%.2f,%.2f,%.0f,%.1f,%.1f,%.4f,%.1f,%.1f,%.1f",
      r.distance_m, r.gain_db, r.air_lpf_hz, r.wwise_lpf_pct, r.reverb_wet_pct, r.linear_gain, r.highpass_hz, r.spread_pct, r.send_pct)
  end
  return table.concat(lines, "\n")
end

function M.format_table_markdown(rows, params)
  local p = params or M.default_curve_params()
  local lines = {
    string.format("## Distance Maker — Wwise / FMOD Attenuation ShareSet (%s, %.1fm..%.1fm)",
      p.lanes and p.lanes[0] and "Drawn" or M.ROLLOFF_NAMES[p.rolloff_curve] or "Log", p.lanes and p.lanes[0] and 0.5 or p.min_dist, p.lanes and p.lanes[0] and 80 or p.max_dist),
    "",
    "| Distance (m) | Output Gain (dB) | Air LPF (Hz) | Wwise LPF (%) | Reverb Wet (%) | HPF (Hz) | Spread (%) | Send (%) |",
    "|---:|---:|---:|---:|---:|---:|---:|---:|",
  }
  for _, r in ipairs(rows) do
    lines[#lines + 1] = string.format("| %.2f | %+.2f | %.0f | %.1f | %.1f | %.1f | %.1f | %.1f |",
      r.distance_m, r.gain_db, r.air_lpf_hz, r.wwise_lpf_pct, r.reverb_wet_pct, r.highpass_hz, r.spread_pct, r.send_pct)
  end
  return table.concat(lines, "\n")
end

function M.copy_to_clipboard(text, imgui_ctx)
  local copied = false
  if reaper.CF_SetClipboard then
    reaper.CF_SetClipboard(text)
    copied = true
  elseif imgui_ctx and reaper.ImGui_SetClipboardText then
    reaper.ImGui_SetClipboardText(imgui_ctx, text)
    copied = true
  end
  if reaper.SetExtState then
    reaper.SetExtState("tRoshan_PerspectiveStudio", "last_clipboard", text, false)
  end
  return copied
end

return M
