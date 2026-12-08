-- @noindex
-- Shared modal analysis, gmem transfer, and surface preset helper for Resonance Maker.
-- Extracts up to 28 dominant resonant modes (frequency ratios, amplitudes, per-mode T60 decays)
-- from a selected audio item via CreateTakeAudioAccessor + pure-Lua Radix-2 FFT + two-window decay estimation.

local M = {}

M.GMEM_NAME = "tRoshanModalForge"
M.MAX_MODES = 28
M.MAT_CAPTURED = 12
M.MAT_INSPIRED = 13

-- Parameter indices (0-based TrackFX_SetParam / TrackFX_GetParam) matching modal_forge.jsfx sliders 1..20
M.PARAM = {
  PITCH       = 0,  -- slider1: Pitch (st) [-36..36]
  INHARM      = 1,  -- slider2: Inharmonicity (%) [0..100], 50 = exact material ratios
  DECAY       = 2,  -- slider3: Decay (s) [0.05..15]
  TILT        = 3,  -- slider4: Damping Tilt (%) [-100..100]
  BODY_MIX    = 4,  -- slider5: Body Mix (%) [0..100]
  BRIGHT      = 5,  -- slider6: Exciter Brightness (%) [0..100]
  DRIVE       = 6,  -- slider7: Input Drive (dB) [-12..24]
  PUNCH       = 7,  -- slider8: Transient Punch (%) [-100..100]
  WARMTH      = 8,  -- slider9: Warmth (%) [0..100]
  SPREAD      = 9,  -- slider10: Stereo Spread (%) [0..100]
  STRIKE_POS  = 10, -- slider11: Strike Position (%) [0..100]
  MORPH_X     = 11, -- slider12: Morph X [0..1]
  MORPH_Y     = 12, -- slider13: Morph Y [0..1]
  CORNER_A    = 13, -- slider14: Corner A Material [0..13]
  CORNER_B    = 14, -- slider15: Corner B Material [0..13]
  CORNER_C    = 15, -- slider16: Corner C Material [0..13]
  CORNER_D    = 16, -- slider17: Corner D Material [0..13]
  MALLET      = 17, -- slider18: Mallet [0..3]
  OUTPUT_DB   = 18, -- slider19: Output (dB) [-24..12]
  INSTANCE_ID = 19, -- slider20: Instance ID
}

M.SURFACE_PRESETS = {
  {
    key = "Wood",
    track_name = "Surface - Wood",
    color = { 198, 134, 66 },
    params = {
      [0]  = -2.0,  -- Pitch (st)
      [1]  = 46.0,  -- Inharmonicity (%)
      [2]  = 0.38,  -- Decay (s)
      [3]  = 38.0,  -- Damping Tilt (%)
      [4]  = 68.0,  -- Body Mix (%)
      [5]  = 28.0,  -- Exciter Brightness (%)
      [6]  = 0.0,   -- Input Drive (dB)
      [7]  = 30.0,  -- Transient Punch (%)
      [8]  = 32.0,  -- Warmth (%)
      [9]  = 45.0,  -- Stereo Spread (%)
      [10] = 28.0,  -- Strike Position (%)
      [11] = 0.15,  -- Morph X
      [12] = 0.12,  -- Morph Y
      [13] = 0,     -- Corner A: Hollow Wood
      [14] = 10,    -- Corner B: Plastic Hollow
      [15] = 6,     -- Corner C: Ceramic Pot
      [16] = 0,     -- Corner D: Hollow Wood
      [17] = 3,     -- Mallet: Wood
      [18] = 0.0,   -- Output (dB)
    },
  },
  {
    key = "Metal",
    track_name = "Surface - Metal",
    color = { 111, 141, 170 },
    params = {
      [0]  = 3.0,   -- Pitch (st)
      [1]  = 62.0,  -- Inharmonicity (%)
      [2]  = 1.95,  -- Decay (s)
      [3]  = -10.0, -- Damping Tilt (%)
      [4]  = 80.0,  -- Body Mix (%)
      [5]  = 60.0,  -- Exciter Brightness (%)
      [6]  = 0.0,   -- Input Drive (dB)
      [7]  = 20.0,  -- Transient Punch (%)
      [8]  = 24.0,  -- Warmth (%)
      [9]  = 72.0,  -- Stereo Spread (%)
      [10] = 58.0,  -- Strike Position (%)
      [11] = 0.22,  -- Morph X
      [12] = 0.10,  -- Morph Y
      [13] = 1,     -- Corner A: Steel Plate
      [14] = 7,     -- Corner B: Anvil
      [15] = 9,     -- Corner C: Bronze Bell
      [16] = 3,     -- Corner D: Sci-Fi Hull
      [17] = 2,     -- Mallet: Metal
      [18] = 0.0,   -- Output (dB)
    },
  },
  {
    key = "Stone",
    track_name = "Surface - Stone",
    color = { 154, 146, 132 },
    params = {
      [0]  = -7.0,  -- Pitch (st)
      [1]  = 55.0,  -- Inharmonicity (%)
      [2]  = 0.55,  -- Decay (s)
      [3]  = 52.0,  -- Damping Tilt (%)
      [4]  = 62.0,  -- Body Mix (%)
      [5]  = 22.0,  -- Exciter Brightness (%)
      [6]  = 0.0,   -- Input Drive (dB)
      [7]  = 35.0,  -- Transient Punch (%)
      [8]  = 40.0,  -- Warmth (%)
      [9]  = 55.0,  -- Stereo Spread (%)
      [10] = 22.0,  -- Strike Position (%)
      [11] = 0.18,  -- Morph X
      [12] = 0.10,  -- Morph Y
      [13] = 4,     -- Corner A: Stone Cavern
      [14] = 6,     -- Corner B: Ceramic Pot
      [15] = 7,     -- Corner C: Anvil
      [16] = 4,     -- Corner D: Stone Cavern
      [17] = 0,     -- Mallet: Hard
      [18] = 0.0,   -- Output (dB)
    },
  },
  {
    key = "Glass",
    track_name = "Surface - Glass",
    color = { 69, 195, 207 },
    params = {
      [0]  = 14.0,  -- Pitch (st)
      [1]  = 52.0,  -- Inharmonicity (%)
      [2]  = 1.45,  -- Decay (s)
      [3]  = -22.0, -- Damping Tilt (%)
      [4]  = 78.0,  -- Body Mix (%)
      [5]  = 75.0,  -- Exciter Brightness (%)
      [6]  = 0.0,   -- Input Drive (dB)
      [7]  = 25.0,  -- Transient Punch (%)
      [8]  = 10.0,  -- Warmth (%)
      [9]  = 78.0,  -- Stereo Spread (%)
      [10] = 74.0,  -- Strike Position (%)
      [11] = 0.28,  -- Morph X
      [12] = 0.08,  -- Morph Y
      [13] = 2,     -- Corner A: Crystal Glass
      [14] = 5,     -- Corner B: Shattered Glass
      [15] = 8,     -- Corner C: Tension Wire
      [16] = 2,     -- Corner D: Crystal Glass
      [17] = 0,     -- Mallet: Hard
      [18] = 0.0,   -- Output (dB)
    },
  },
}

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

-- In-place iterative Radix-2 Cooley-Tukey FFT (1-indexed arrays re[1..N], im[1..N], N = power of 2)
function M.fft_inplace(re, im, N)
  local j = 1
  for i = 1, N - 1 do
    if i < j then
      re[i], re[j] = re[j], re[i]
      im[i], im[j] = im[j], im[i]
    end
    local half = N >> 1
    while half >= 1 and j > half do
      j = j - half
      half = half >> 1
    end
    j = j + half
  end

  local step = 2
  local two_pi = 2.0 * math.pi
  while step <= N do
    local half = step >> 1
    local theta = -two_pi / step
    local w_step_r = math.cos(theta)
    local w_step_i = math.sin(theta)
    for k = 1, N, step do
      local wr, wi = 1.0, 0.0
      for m = 0, half - 1 do
        local a = k + m
        local b = a + half
        local tr = wr * re[b] - wi * im[b]
        local ti = wr * im[b] + wi * re[b]
        local ur, ui = re[a], im[a]
        re[a] = ur + tr
        im[a] = ui + ti
        re[b] = ur - tr
        im[b] = ui - ti
        local nwr = wr * w_step_r - wi * w_step_i
        wi = wr * w_step_i + wi * w_step_r
        wr = nwr
      end
    end
    step = step << 1
  end
end

local function compute_windowed_mag(samples, start_idx, win_len, fft_n)
  local re, im = {}, {}
  local two_pi = 2.0 * math.pi
  local denom = math.max(1, win_len - 1)
  local n_samp = #samples
  for i = 1, win_len do
    local idx = start_idx + i - 1
    local s = (idx >= 1 and idx <= n_samp) and samples[idx] or 0.0
    local w = 0.5 - 0.5 * math.cos(two_pi * (i - 1) / denom)
    re[i] = s * w
    im[i] = 0.0
  end
  for i = win_len + 1, fft_n do
    re[i] = 0.0
    im[i] = 0.0
  end
  M.fft_inplace(re, im, fft_n)

  local mag = {}
  local half = fft_n >> 1
  local scale = 2.0 / math.max(1, win_len)
  for b = 0, half do
    local mr = re[b + 1]
    local mi = im[b + 1]
    mag[b] = math.sqrt(mr * mr + mi * mi) * scale
  end
  return mag
end

-- Extract up to max_modes resonant partials from mono PCM samples at sample rate sr.
-- Returns profile = { f0, pitch_st, ref_t60, modes = { { freq, ratio, amp, t60, decay_mult }, ... } }
function M.analyze_samples(samples, sr, max_modes)
  max_modes = math.max(1, math.min(M.MAX_MODES, max_modes or M.MAX_MODES))
  sr = (sr and sr > 1000) and sr or 44100
  local n = samples and #samples or 0
  if n < 64 then
    return nil, "Selected audio item is too short to analyze."
  end

  local peak = 0.0
  for i = 1, n do
    local a = math.abs(samples[i])
    if a > peak then peak = a end
  end
  if peak < 1e-6 then
    return nil, "Selected audio item contains silence."
  end

  -- Normalize copy & locate attack onset
  local norm = {}
  local inv_peak = 1.0 / peak
  local onset = 1
  local found_onset = false
  for i = 1, n do
    local v = samples[i] * inv_peak
    norm[i] = v
    if not found_onset and math.abs(v) >= 0.12 then
      onset = i
      found_onset = true
    end
  end

  local avail = n - onset + 1
  local skip = (avail > math.floor(0.06 * sr)) and math.floor(0.003 * sr) or 0
  local i1 = onset + skip
  local rem = n - i1 + 1

  local fft_n = 8192
  local win_len
  local dt_samples
  if rem >= 10240 then
    win_len = math.min(8192, math.floor(rem * 0.62))
    dt_samples = math.min(math.floor(0.35 * sr), rem - win_len)
  elseif rem >= 1024 then
    win_len = math.floor(rem * 0.55)
    dt_samples = rem - win_len
  else
    win_len = math.max(64, rem)
    dt_samples = 0
  end

  local mag1 = compute_windowed_mag(norm, i1, win_len, fft_n)
  local mag2 = (dt_samples >= 128) and compute_windowed_mag(norm, i1 + dt_samples, win_len, fft_n) or nil
  local dt_sec = dt_samples / sr

  local bin_hz = sr / fft_n
  local min_bin = math.max(2, math.ceil(35.0 / bin_hz))
  local max_bin = math.min((fft_n >> 1) - 2, math.floor(math.min(18000.0, sr * 0.45) / bin_hz))

  local max_mag = 0.0
  for b = min_bin, max_bin do
    if mag1[b] > max_mag then max_mag = mag1[b] end
  end
  if max_mag <= 1e-8 then
    return nil, "Could not detect resonant peaks in selected audio item."
  end

  -- Parabolic log-magnitude spectral peak picking + two-window T60 estimation
  local candidates = {}
  local floor_mag = max_mag * 0.008 -- -42 dB relative threshold
  for b = min_bin, max_bin do
    local m0 = mag1[b]
    if m0 >= floor_mag and m0 > mag1[b - 1] and m0 >= mag1[b + 1] then
      local l_prev = math.log(math.max(1e-12, mag1[b - 1]))
      local l_mid  = math.log(math.max(1e-12, m0))
      local l_next = math.log(math.max(1e-12, mag1[b + 1]))
      local denom = l_prev - 2.0 * l_mid + l_next
      local delta = 0.0
      if math.abs(denom) > 1e-9 then
        delta = clamp(0.5 * (l_prev - l_next) / denom, -0.5, 0.5)
      end
      local freq = (b + delta) * bin_hz
      local amp1 = math.exp(l_mid - 0.25 * (l_prev - l_next) * delta)

      local t60 = 0.8
      if mag2 and dt_sec > 0.004 then
        -- Evaluate late window peak around bin b using same parabolic log estimator when convex
        local m2_prev = mag2[b - 1]
        local m2_mid  = mag2[b]
        local m2_next = mag2[b + 1]
        local amp2 = math.max(m2_prev, m2_mid, m2_next)
        if m2_mid >= m2_prev and m2_mid >= m2_next and m2_mid > 1e-10 then
          local q_prev = math.log(math.max(1e-12, m2_prev))
          local q_mid  = math.log(math.max(1e-12, m2_mid))
          local q_next = math.log(math.max(1e-12, m2_next))
          local q_den = q_prev - 2.0 * q_mid + q_next
          if math.abs(q_den) > 1e-9 then
            local q_del = clamp(0.5 * (q_prev - q_next) / q_den, -0.5, 0.5)
            amp2 = math.exp(q_mid - 0.25 * (q_prev - q_next) * q_del)
          end
        end

        if amp2 <= 1e-7 then
          t60 = clamp(dt_sec * 1.1, 0.05, 15.0)
        elseif amp2 >= amp1 * 0.985 then
          t60 = 5.0
        else
          local ln_ratio = math.log(amp1 / amp2)
          t60 = clamp(6.90775527898 * dt_sec / math.max(1e-4, ln_ratio), 0.05, 15.0)
        end
      end

      candidates[#candidates + 1] = {
        freq = freq,
        amp = amp1,
        t60 = t60,
      }
    end
  end

  -- Fallback if signal was pure DC/noise with no strict local peak
  if #candidates == 0 then
    local best_b = min_bin
    for b = min_bin + 1, max_bin do
      if mag1[b] > mag1[best_b] then best_b = b end
    end
    candidates[1] = { freq = best_b * bin_hz, amp = mag1[best_b], t60 = 0.8 }
  end

  table.sort(candidates, function(a, b) return a.amp > b.amp end)

  -- Greedily pick up to max_modes well-separated partials
  local picked = {}
  for _, cand in ipairs(candidates) do
    if #picked >= max_modes then break end
    local too_close = false
    for _, ex in ipairs(picked) do
      local min_sep = math.max(14.0, math.min(cand.freq, ex.freq) * 0.022)
      if math.abs(cand.freq - ex.freq) < min_sep then
        too_close = true
        break
      end
    end
    if not too_close then
      picked[#picked + 1] = {
        freq = cand.freq,
        amp = cand.amp,
        t60 = cand.t60,
      }
    end
  end

  -- Sort ascending by frequency
  table.sort(picked, function(a, b) return a.freq < b.freq end)

  local top_amp = 0.0
  for _, m in ipairs(picked) do
    if m.amp > top_amp then top_amp = m.amp end
  end
  top_amp = math.max(1e-9, top_amp)

  -- Anchor fundamental f0: lowest-frequency prominent mode (>= 20% of strongest partial),
  -- clamped to [30, 1700] Hz so Pitch slider [-36..+36] st around 220 Hz reproduces exact Hz!
  local raw_f0 = picked[1].freq
  for _, m in ipairs(picked) do
    if m.amp >= top_amp * 0.20 then
      raw_f0 = m.freq
      break
    end
  end
  local f0 = clamp(raw_f0, 30.0, 1700.0)
  local pitch_st = clamp(12.0 * math.log(f0 / 220.0, 2), -36.0, 36.0)
  -- Recompute exact f0 after slider quantization (0.01 st)
  pitch_st = math.floor(pitch_st * 100.0 + 0.5) / 100.0
  f0 = 220.0 * (2.0 ^ (pitch_st / 12.0))

  -- Amplitude-weighted reference T60 for slider3 (Decay)
  local w_sum, wt_sum = 0.0, 0.0
  for _, m in ipairs(picked) do
    local w = m.amp / top_amp
    w_sum = w_sum + w
    wt_sum = wt_sum + w * m.t60
  end
  local ref_t60 = clamp((w_sum > 0) and (wt_sum / w_sum) or 1.0, 0.08, 12.0)

  local modes = {}
  for i, m in ipairs(picked) do
    modes[i] = {
      freq = m.freq,
      ratio = clamp(m.freq / f0, 0.02, 80.0),
      amp = clamp(m.amp / top_amp, 0.0, 1.0),
      t60 = m.t60,
      decay_mult = clamp(m.t60 / ref_t60, 0.02, 8.0),
    }
  end

  return {
    f0 = f0,
    pitch_st = pitch_st,
    ref_t60 = ref_t60,
    modes = modes,
  }
end

-- Read mono PCM samples from a REAPER MediaItem via CreateTakeAudioAccessor + GetAudioAccessorSamples
function M.read_item_samples(item, max_seconds)
  if not item then return nil, nil, nil, "No media item selected." end
  local take = reaper.GetActiveTake(item)
  if not take or reaper.TakeIsMIDI(take) then
    return nil, nil, nil, "Selected item does not have an active audio take."
  end

  local src = reaper.GetMediaItemTake_Source(take)
  local sr = (src and reaper.GetMediaSourceSampleRate(src)) or 0
  if sr <= 1000 then
    sr = reaper.GetSetProjectInfo(0, "PROJECT_SRATE", 0, false)
    if not sr or sr <= 1000 then sr = 44100 end
  end
  local nch = (src and reaper.GetMediaSourceNumChannels(src)) or 1
  nch = math.max(1, math.min(2, nch))

  local item_len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH") or 0
  local _, take_name = reaper.GetSetMediaItemTakeInfo_String(take, "P_NAME", "", false)
  if not take_name or take_name == "" then
    local path = src and reaper.GetMediaSourceFileName(src, "") or ""
    take_name = (path:match("([^/\\]+)$") or "Captured"):gsub("%.[^%.]+$", "")
  end

  local acc = reaper.CreateTakeAudioAccessor(take)
  if not acc then
    return nil, nil, nil, "Could not create audio accessor for selected take."
  end

  local samples = {}
  local ok, read_err = pcall(function()
    local t_start = reaper.GetAudioAccessorStartTime(acc) or 0.0
    local t_end = reaper.GetAudioAccessorEndTime(acc) or item_len
    local dur = math.min(max_seconds or 2.5, math.max(0.0, t_end - t_start))
    if dur <= 0.001 then dur = math.min(max_seconds or 2.5, math.max(0.05, item_len)) end
    local total_frames = math.max(64, math.floor(dur * sr + 0.5))
    local chunk_frames = 4096
    local buf = reaper.new_array(chunk_frames * nch)
    local pos_frames = 0

    while pos_frames < total_frames do
      local want = math.min(chunk_frames, total_frames - pos_frames)
      buf.clear()
      local t_cur = t_start + (pos_frames / sr)
      local rv = reaper.GetAudioAccessorSamples(acc, sr, nch, t_cur, want, buf)
      if not rv or rv < 0 then break end
      local tbl = buf.table(1, want * nch)
      if nch == 1 then
        for i = 1, want do
          samples[#samples + 1] = tbl[i] or 0.0
        end
      else
        for i = 1, want do
          local base = (i - 1) * 2
          samples[#samples + 1] = 0.5 * ((tbl[base + 1] or 0.0) + (tbl[base + 2] or 0.0))
        end
      end
      pos_frames = pos_frames + want
    end
  end)
  reaper.DestroyAudioAccessor(acc)

  if not ok then
    return nil, nil, nil, "Error reading audio samples: " .. tostring(read_err)
  end
  return samples, sr, take_name
end

function M.find_selected_audio_item()
  local cnt = reaper.CountSelectedMediaItems(0)
  for i = 0, cnt - 1 do
    local it = reaper.GetSelectedMediaItem(0, i)
    local tk = it and reaper.GetActiveTake(it)
    if tk and not reaper.TakeIsMIDI(tk) then
      return it
    end
  end
  return nil
end

function M.capture_item(item, max_modes)
  local samples, sr, name, err = M.read_item_samples(item, 2.5)
  if not samples then return nil, err end
  local profile, aerr = M.analyze_samples(samples, sr, max_modes or M.MAX_MODES)
  if not profile then return nil, aerr end
  profile.name = name or "Captured"
  profile.srate = sr
  return profile
end

function M.add_modal_forge_fx(track)
  local candidates = {
    "JS:tRoshan Scripts/Effects/Modal Forge/modal_forge.jsfx",
    "JS:Modal Forge/modal_forge.jsfx",
    "JS:SandboxTarget/modal_forge.jsfx",
    "JS:Resonance Maker",
  }
  for _, name in ipairs(candidates) do
    local fx = reaper.TrackFX_AddByName(track, name, false, -1)
    if fx >= 0 then return fx end
  end
  return -1
end

function M.is_modal_forge_fx(track, fx)
  if not track or fx < 0 then return false end
  local _, name = reaper.TrackFX_GetFXName(track, fx)
  if name and (name:lower():find("resonance maker", 1, true) or name:lower():find("modal forge", 1, true)) then
    return true
  end
  local _, ident = reaper.TrackFX_GetNamedConfigParm(track, fx, "fx_ident")
  if ident and ident:lower():find("modal_forge.jsfx", 1, true) then
    return true
  end
  return false
end

function M.find_existing_modal_forge(fallback_track)
  local rv, tr_idx, _, fx_idx = reaper.GetFocusedFX2()
  if rv == 1 and tr_idx > 0 then
    local tr = reaper.GetTrack(0, tr_idx - 1)
    if tr and M.is_modal_forge_fx(tr, fx_idx) then
      return tr, fx_idx
    end
  end
  local sel_n = reaper.CountSelectedTracks(0)
  for i = 0, sel_n - 1 do
    local tr = reaper.GetSelectedTrack(0, i)
    for fx = 0, reaper.TrackFX_GetCount(tr) - 1 do
      if M.is_modal_forge_fx(tr, fx) then return tr, fx end
    end
  end
  if fallback_track then
    for fx = 0, reaper.TrackFX_GetCount(fallback_track) - 1 do
      if M.is_modal_forge_fx(fallback_track, fx) then return fallback_track, fx end
    end
  end
  return nil, -1
end

function M.apply_preset(track, fx, preset)
  if not track or fx < 0 or not preset or not preset.params then return end
  for p_idx, val in pairs(preset.params) do
    reaper.TrackFX_SetParam(track, fx, p_idx, val)
  end
end

-- Transfer captured modal profile to Resonance Maker over gmem("tRoshanModalForge") and select Captured Custom
function M.apply_captured_to_fx(track, fx, profile)
  if not track or fx < 0 or not profile or not profile.modes or #profile.modes == 0 then
    return nil, "Invalid captured modal profile."
  end

  -- Dial Resonance Maker so Corner A = Captured Custom (100% Morph weight) with exact captured pitch & decay
  reaper.TrackFX_SetParam(track, fx, M.PARAM.PITCH, profile.pitch_st or 0.0)
  reaper.TrackFX_SetParam(track, fx, M.PARAM.INHARM, 50.0) -- 50% TRUE = exact captured ratios
  reaper.TrackFX_SetParam(track, fx, M.PARAM.DECAY, profile.ref_t60 or 1.2)
  reaper.TrackFX_SetParam(track, fx, M.PARAM.TILT, 0.0)    -- 0% tilt so per-mode decay_mults are exact
  reaper.TrackFX_SetParam(track, fx, M.PARAM.CORNER_A, M.MAT_CAPTURED)
  reaper.TrackFX_SetParam(track, fx, M.PARAM.MORPH_X, 0.0)
  reaper.TrackFX_SetParam(track, fx, M.PARAM.MORPH_Y, 0.0)

  reaper.gmem_attach(M.GMEM_NAME)
  local inst_id = math.floor((reaper.TrackFX_GetParam(track, fx, M.PARAM.INSTANCE_ID) or 0) + 0.5)
  local cnt = math.min(M.MAX_MODES, #profile.modes)

  for k = 0, cnt - 1 do
    local m = profile.modes[k + 1]
    reaper.gmem_write(100 + k, m.ratio)
    reaper.gmem_write(200 + k, m.amp)
    reaper.gmem_write(300 + k, m.decay_mult)
  end
  reaper.gmem_write(1, inst_id > 0 and inst_id or 0)
  reaper.gmem_write(2, 1) -- cmd 1 = load MAT_CAP
  reaper.gmem_write(3, cnt)
  reaper.gmem_write(6, profile.f0)

  local seq = math.floor(reaper.gmem_read(0) or 0) + 1
  if seq < 1 then seq = 1 end
  reaper.gmem_write(0, seq)
  return seq
end

return M
