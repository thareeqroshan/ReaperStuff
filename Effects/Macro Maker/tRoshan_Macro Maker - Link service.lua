-- @noindex

-- Macro Maker - Link service
-- Background helper for the "Macro Maker" JSFX. While it runs, a Macro Maker window can map a parameter by touch
-- (press Map, move any knob of any plugin on the same track), list what each macro drives, change each target's
-- range and unlink targets. Mappings are REAPER parameter links (plink) from the Macro Maker's Out 1..8, so they keep
-- working in renders and when the service is not running. Run this action again to stop it, or right-click
-- "Link service on" in a Macro Maker window. The first time you run it, it asks once whether it should start with
-- REAPER from now on (the action "Macro Maker - Start link service with REAPER" turns that on and off later).
-- It talks to the JSFX over the Maker Bus: the shared memory "tRoshanMakers" (layout in maker_bus.jsfx-inc).

local NS, VER = "tRoshanMakers", 1
local SVC_HB, SVC_VER, SVC_OWNER, LAYOUT, SVC_T, STOP = 0, 1, 2, 3, 4, 5
local LAYOUT_VER = 1
local SLOT0, SLOTSZ, NSLOT = 8192, 8192, 64
local O_ID, O_BEAT, O_KIND, O_FOUND, O_LRN, O_LRNOK, O_LRNMSG, O_LSEQ, O_LCNT, O_CW, O_CR = 0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11
local O_RING, RING_N, RING_W = 16, 16, 6
local O_LRNLBL, O_ENT, ENT_W, MAXL = 128, 192, 96, 64
local E_LBL, E_MIN, E_MAX = 5, 54, 75
local KIND_MACRO = 1
local OUT0, NMAC, IID_PARAM = 8, 8, 25        -- Macro Maker: Out 1 = param 8, instance id = param 25 (slider26)
local CMD_UNLINK, CMD_RANGE, CMD_CLEAR = 1, 2, 3
local MSG_OK, MSG_TRACK, MSG_SELF, MSG_TAKE, MSG_REPLACED = 0, 1, 2, 3, 4
-- test hook (sandbox only): 96 enable, 97 track index (-1 master), 98 fx, 99 param, 100 sequence
local T_EN, T_TR, T_FX, T_P, T_SEQ = 96, 97, 98, 99, 100

local gr, gw = reaper.gmem_read, reaper.gmem_write
reaper.gmem_attach(NS)
if reaper.set_action_options then reaper.set_action_options(1 | 4) end

-- one service at a time
local owner = math.random(1, 2 ^ 24)
if gr(SVC_VER) > 0 and math.abs(reaper.time_precise() - gr(SVC_T)) < 1.0 and gr(SVC_OWNER) ~= owner then
  reaper.ShowMessageBox("The Macro Maker link service is already running.", "Macro Maker", 0)
  return
end
gw(SVC_OWNER, owner); gw(SVC_VER, VER); gw(LAYOUT, LAYOUT_VER); gw(STOP, 0)

-- start with REAPER: asked once, on the first run by hand (never in the test sandbox); the toggle action shows the state
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local function autostart()
  local ok, A = pcall(dofile, HERE .. "Functions/Macro Maker autostart.lua")
  if not ok or type(A) ~= "table" then return end
  local on = A.on()
  if not on and not os.getenv("REAPER_SANDBOX_OUT") and reaper.GetExtState("tRoshanMacroMaker", "asked_autostart") ~= "1" then
    reaper.SetExtState("tRoshanMacroMaker", "asked_autostart", "1", true)
    local r = reaper.ShowMessageBox("The link service is running: Macro Maker can now map parameters by touch.\n\n"
      .. "Start it automatically whenever REAPER starts, so you never have to run it again?\n\n"
      .. "(You can change this later with the action \"" .. A.TOGGLE .. "\".)", "Macro Maker", 4)
    if r == 6 then
      local svc = A.command(A.SERVICE)
      local named = svc ~= 0 and reaper.ReverseNamedCommandLookup(svc)
      if named and named ~= "" and A.add(named) then on = true end
    end
  end
  A.show(on)
end

local function cfg(tr, fx, p, k)
  local ok, v = reaper.TrackFX_GetNamedConfigParm(tr, fx, "param." .. p .. "." .. k)
  return ok and v or ""
end
local function set(tr, fx, p, k, v) reaper.TrackFX_SetNamedConfigParm(tr, fx, "param." .. p .. "." .. k, tostring(v)) end
local function is_macro(tr, fx)
  local ok, id = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
  return ok and id:find("macro_maker", 1, true) ~= nil
end
local function fxname(tr, fx)
  local ok, n = reaper.TrackFX_GetNamedConfigParm(tr, fx, "renamed_name")
  if not ok or n == "" then
    _, n = reaper.TrackFX_GetFXName(tr, fx)
    n = n:gsub("^[%w ]-: ", ""):gsub(" %(.-%)$", "")
  end
  return n
end
local function label(tr, fx, p)
  local _, pn = reaper.TrackFX_GetParamName(tr, fx, p)
  return fxname(tr, fx) .. " › " .. pn
end
local function cut(s, n) -- cut to n bytes without splitting a UTF-8 character
  if #s <= n then return s end
  local k = n
  while k > 1 and (s:byte(k) & 0xC0) == 0x80 do k = k - 1 end
  local b = s:byte(k)
  local len = b >= 0xF0 and 4 or b >= 0xE0 and 3 or b >= 0xC0 and 2 or 1
  if k + len - 1 > n then return s:sub(1, k - 1) end
  return s:sub(1, n)
end
local function wstr(addr, s, max)
  s = cut(s, max)
  for i = 1, #s do gw(addr + i, s:byte(i)) end
  gw(addr, #s)
end
-- A parameter value as text. Plain numbers (JSFX sliders) are rounded to 3 significant digits and get the unit from
-- the parameter's name, "Decay (s)" -> "1.85 s".
local function tidy(x)
  local a = math.abs(x)
  local s = a >= 100 and string.format("%.0f", x) or a >= 10 and string.format("%.1f", x) or string.format("%.2f", x)
  if s:find("%.") then s = s:gsub("0+$", ""):gsub("%.$", "") end
  if s == "-0" then s = "0" end
  return s
end
local function fmt(tr, fx, p, v)
  v = math.max(0, math.min(1, v))
  local ok, s = reaper.TrackFX_FormatParamValueNormalized(tr, fx, p, v)
  if ok and s:match("%S") then
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    local num = tonumber(s)
    if num then
      local _, pn = reaper.TrackFX_GetParamName(tr, fx, p)
      local unit = pn:match("%(([^%)]+)%)%s*$")
      s = tidy(num) .. (unit and (unit == "%" and "%" or " " .. unit) or "")
    end
    return s
  end
  return string.format("%d%%", math.floor(v * 100 + 0.5))
end
local function clamp(v) return math.max(0, math.min(1, v)) end
-- mod.baseline is in the parameter's own units (0..1 for most plugins, a JSFX slider's real range); the window
-- works in 0..1 of the range, like plink.scale.
local function prange(tr, fx, p)
  local _, mn, mx = reaper.TrackFX_GetParamEx(tr, fx, p)
  if not mn or not mx or mx <= mn then return 0, 1 end
  return mn, mx
end
local function base_get(tr, fx, p)
  local b = tonumber(cfg(tr, fx, p, "mod.baseline"))
  if not b then return reaper.TrackFX_GetParamNormalized(tr, fx, p) end
  local mn, mx = prange(tr, fx, p)
  return clamp((b - mn) / (mx - mn))
end
local function base_set(tr, fx, p, n) local mn, mx = prange(tr, fx, p); set(tr, fx, p, "mod.baseline", mn + n * (mx - mn)) end
local function undo_point(what) reaper.Undo_OnStateChangeEx2(0, "Macro Maker: " .. what, 2, -1) end

-- ---------- instances: instance id -> track and FX index ----------
local inst, inst_cc, inst_t = {}, -1, 0
local function scan_instances()
  inst = {}
  local seen = {}
  local nt = reaper.CountTracks(0)
  for ti = -1, nt - 1 do
    local tr = ti == -1 and reaper.GetMasterTrack(0) or reaper.GetTrack(0, ti)
    for fx = 0, reaper.TrackFX_GetCount(tr) - 1 do
      if is_macro(tr, fx) then
        local id = math.floor(reaper.TrackFX_GetParam(tr, fx, IID_PARAM) + 0.5)
        if id > 0 and seen[id] then
          -- a copied Macro Maker carries the same id: give the copy a new one (it claims a new bus slot)
          id = math.random(1, 16777215)
          reaper.TrackFX_SetParam(tr, fx, IID_PARAM, id)
        end
        if id > 0 then seen[id] = true; inst[id] = { tr = tr, fx = fx } end
      end
    end
  end
end

-- ---------- link keys: stable numbers for (FX GUID, param) while the service runs ----------
local keys, key_of, next_key = {}, {}, 1
local function key_for(tr, fx, p)
  local k = reaper.TrackFX_GetFXGUID(tr, fx) .. ":" .. p
  if not key_of[k] then key_of[k] = next_key; keys[next_key] = k; next_key = next_key + 1 end
  return key_of[k]
end
local function resolve(tr, key)
  local k = keys[key]
  if not k then return nil end
  local guid, p = k:match("^(.-):(%d+)$")
  for fx = 0, reaper.TrackFX_GetCount(tr) - 1 do
    if reaper.TrackFX_GetFXGUID(tr, fx) == guid then return fx, tonumber(p) end
  end
  return nil
end

-- ---------- the links of one Macro Maker ----------
local function linked_macro(tr, fx, p, mfx)
  if cfg(tr, fx, p, "plink.active") ~= "1" or cfg(tr, fx, p, "mod.active") ~= "1" then return nil end
  if (tonumber(cfg(tr, fx, p, "plink.effect")) or -1) ~= mfx then return nil end
  local q = math.floor((tonumber(cfg(tr, fx, p, "plink.param")) or -1) + 0.5)
  if q < OUT0 or q >= OUT0 + NMAC then return nil end
  return q - OUT0
end
local function range_of(tr, fx, p)
  local b = base_get(tr, fx, p)
  local sc = tonumber(cfg(tr, fx, p, "plink.scale")) or 1
  local off = tonumber(cfg(tr, fx, p, "plink.offset")) or 0
  return clamp(b + sc * off), clamp(b + sc * (1 + off))
end
local function list_links(tr, mfx)
  local out = {}
  for fx = 0, reaper.TrackFX_GetCount(tr) - 1 do
    if fx ~= mfx then
      for p = 0, reaper.TrackFX_GetNumParams(tr, fx) - 1 do
        local m = linked_macro(tr, fx, p, mfx)
        if m then
          local lo, hi = range_of(tr, fx, p)
          out[#out + 1] = { m = m, fx = fx, p = p, lo = lo, hi = hi, key = key_for(tr, fx, p), before = fx < mfx }
          if #out >= MAXL then return out end
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.m ~= b.m then return a.m < b.m end if a.fx ~= b.fx then return a.fx < b.fx end return a.p < b.p end)
  return out
end
local function publish(a, tr, list)
  for i, e in ipairs(list) do
    local b = a + O_ENT + (i - 1) * ENT_W
    gw(b, e.m); gw(b + 1, e.lo); gw(b + 2, e.hi); gw(b + 3, e.key); gw(b + 4, e.before and 1 or 0)
    wstr(b + E_LBL, label(tr, e.fx, e.p), 48)
    wstr(b + E_MIN, fmt(tr, e.fx, e.p, e.lo), 20)
    wstr(b + E_MAX, fmt(tr, e.fx, e.p, e.hi), 20)
  end
  gw(a + O_LCNT, #list)
  gw(a + O_LSEQ, gr(a + O_LSEQ) + 1)
end

local function unlink(tr, fx, p)
  local cur = reaper.TrackFX_GetParamNormalized(tr, fx, p)
  set(tr, fx, p, "plink.active", 0); set(tr, fx, p, "plink.effect", -1)
  if cfg(tr, fx, p, "lfo.active") ~= "1" and cfg(tr, fx, p, "acs.active") ~= "1" then set(tr, fx, p, "mod.active", 0) end
  reaper.TrackFX_SetParamNormalized(tr, fx, p, cur)
end
local function set_range(tr, fx, p, lo, hi)
  base_set(tr, fx, p, clamp(lo))
  set(tr, fx, p, "plink.scale", clamp(hi) - clamp(lo))
  set(tr, fx, p, "plink.offset", 0)
end
-- Link a parameter to macro m so it does not jump: the macro's current value lands on the parameter's current
-- value, and the macro sweeps up to half of the parameter's range.
local function link(tr, mfx, fx, p, m)
  local cur = reaper.TrackFX_GetParamNormalized(tr, fx, p)
  local v = clamp(reaper.TrackFX_GetParam(tr, mfx, OUT0 + m))
  local w = 0.5
  if v > 0 then w = math.min(w, cur / v) end
  if v < 1 then w = math.min(w, (1 - cur) / (1 - v)) end
  local lo
  if w < 0.1 then w = 0.5; lo = math.max(0, math.min(1 - w, cur - v * w)) else lo = cur - v * w end
  local replaced = cfg(tr, fx, p, "plink.active") == "1" and (tonumber(cfg(tr, fx, p, "plink.effect")) or -1) ~= mfx
  set(tr, fx, p, "mod.active", 1)
  base_set(tr, fx, p, lo)
  set(tr, fx, p, "plink.active", 1)
  set(tr, fx, p, "plink.effect", mfx)
  set(tr, fx, p, "plink.param", OUT0 + m)
  set(tr, fx, p, "plink.scale", w)
  set(tr, fx, p, "plink.offset", 0)
  return replaced
end

-- ---------- last touched parameter ----------
local function touched()
  if gr(T_EN) >= 0.5 then
    return math.floor(gr(T_SEQ)), math.floor(gr(T_TR)), math.floor(gr(T_FX)), math.floor(gr(T_P))
  end
  local ok, tn, fx, p = reaper.GetLastTouchedFX()
  if not ok then return nil end
  return nil, tn, fx, p
end

-- per slot state kept by the service
local st = {}
local function slot_state(s, id)
  local x = st[s]
  if not x or x.id ~= id then x = { id = id, dirty = true, lrn = 0, t = 0 }; st[s] = x end
  return x
end

local function learn(a, x, tr, mfx, m)
  local seq, tn, fx, p = touched()
  local sig
  if tn then
    local v = 0
    if gr(T_EN) < 0.5 then
      local ttr = (tn & 0xFFFF) == 0 and reaper.GetMasterTrack(0) or reaper.GetTrack(0, (tn & 0xFFFF) - 1)
      if ttr and fx and fx < reaper.TrackFX_GetCount(ttr) then v = reaper.TrackFX_GetParamNormalized(ttr, fx, p) end
    end
    sig = table.concat({ seq or 0, tn, fx, p, string.format("%.5f", v) }, ":")
  end
  if x.lrn ~= m + 1 then x.lrn = m + 1; x.sig = sig; return end   -- just armed: only a new touch counts
  if not sig or sig == x.sig then return end
  x.sig = sig
  local msg, ttr
  if gr(T_EN) >= 0.5 then
    ttr = tn == -1 and reaper.GetMasterTrack(0) or reaper.GetTrack(0, tn)
  else
    if (tn >> 16) ~= 0 then msg = MSG_TAKE end
    ttr = (tn & 0xFFFF) == 0 and reaper.GetMasterTrack(0) or reaper.GetTrack(0, (tn & 0xFFFF) - 1)
  end
  if not msg then
    if ttr ~= tr then msg = MSG_TRACK
    elseif fx == mfx then msg = MSG_SELF end
  end
  if msg then
    gw(a + O_LRNMSG, msg); gw(a + O_LRNOK, gr(a + O_LRNOK) + 1)
    return
  end
  if linked_macro(tr, fx, p, mfx) == m then return end
  local replaced = link(tr, mfx, fx, p, m)
  undo_point("map parameter")
  x.dirty = true
  wstr(a + O_LRNLBL, label(tr, fx, p), 60)
  gw(a + O_LRNMSG, replaced and MSG_REPLACED or MSG_OK)
  x.bump = true   -- the learn count is bumped after the list is published
end

local function commands(a, x, tr, mfx)
  local w, r = math.floor(gr(a + O_CW)), math.floor(gr(a + O_CR))
  if w - r > RING_N then r = w - RING_N end
  local changed
  while r < w do
    local e = a + O_RING + (r % RING_N) * RING_W
    local typ, a1, a2, a3, a4 = gr(e), gr(e + 1), gr(e + 2), gr(e + 3), gr(e + 4)
    if typ == CMD_UNLINK then
      local fx, p = resolve(tr, math.floor(a1 + 0.5))
      if fx and linked_macro(tr, fx, p, mfx) then unlink(tr, fx, p); undo_point("unlink parameter"); changed = true end
    elseif typ == CMD_RANGE then
      local fx, p = resolve(tr, math.floor(a1 + 0.5))
      if fx and linked_macro(tr, fx, p, mfx) then
        set_range(tr, fx, p, a2, a3)
        if a4 >= 0.5 then undo_point("target range") end
        changed = true
      end
    elseif typ == CMD_CLEAR then
      local m = math.floor(a1 + 0.5)
      for _, e2 in ipairs(list_links(tr, mfx)) do if e2.m == m then unlink(tr, e2.fx, e2.p) end end
      undo_point("unlink all targets"); changed = true
    end
    r = r + 1
  end
  gw(a + O_CR, w)
  if changed then x.dirty = true end
end

local function tick()
  local now = reaper.time_precise()
  gw(SVC_T, now); gw(SVC_HB, gr(SVC_HB) + 1); gw(SVC_VER, VER)
  if gr(STOP) >= 0.5 then gw(STOP, 0); gw(SVC_VER, 0); return false end
  if gr(SVC_OWNER) ~= owner then return false end   -- another service took over
  local cc = reaper.GetProjectStateChangeCount(0)
  local rescan = cc ~= inst_cc or now - inst_t > 2
  if rescan then scan_instances(); inst_cc = cc; inst_t = now end
  for s = 0, NSLOT - 1 do
    local a = SLOT0 + s * SLOTSZ
    local id = math.floor(gr(a + O_ID) + 0.5)
    if id > 0 and gr(a + O_KIND) == KIND_MACRO and now - gr(a + O_BEAT) < 3 then
      local x = slot_state(s, id)
      local it = inst[id]
      if it and (not reaper.ValidatePtr(it.tr, "MediaTrack*") or not is_macro(it.tr, it.fx)) then scan_instances(); it = inst[id] end
      gw(a + O_FOUND, it and 1 or 0)
      if it then
        commands(a, x, it.tr, it.fx)
        local m = math.floor(gr(a + O_LRN) + 0.5) - 1
        if m >= 0 and m < NMAC then
          learn(a, x, it.tr, it.fx, m)
        else
          x.lrn = 0
        end
        if x.dirty or rescan then
          publish(a, it.tr, list_links(it.tr, it.fx))
          x.dirty = false
        end
        -- the learn count is bumped after the list, so the window sees both together
        if x.bump then gw(a + O_LRNOK, gr(a + O_LRNOK) + 1); x.bump = false end
      end
    end
  end
  return true
end

local function loop()
  if tick() then reaper.defer(loop) end
end

reaper.atexit(function()
  if gr(SVC_OWNER) == owner then gw(SVC_VER, 0) end
  if reaper.set_action_options then reaper.set_action_options(8) end
end)
loop()
-- after the first heartbeat, so the window already shows the service on behind the question
reaper.defer(function() reaper.defer(function() pcall(autostart) end) end)
