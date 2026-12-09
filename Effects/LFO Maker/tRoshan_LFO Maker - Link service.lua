-- @noindex

-- LFO Maker - Link service
-- Background helper for the "LFO Maker" JSFX (it also serves the older "Whoosh LFO" JSFX). While it runs, the
-- JSFX window can link the last touched plugin knob, change a link's depth (amount) and base, mute it, unlink it, and
-- remove everything an LFO Maker lane drives. It also keeps the LFO Maker's envelope preset library
-- (Data\LFO Maker\envelope presets.txt in the REAPER resource folder). Run this action again to stop it, or click Stop
-- in an LFO Maker window (v8). It runs as a part of the Maker Service (see below), which asks once whether to start
-- with REAPER; the older opt-in action "LFO Maker - Start link service with REAPER" still works too.
-- It talks to the JSFX through the shared memory "WhooshLFOLink" (layout below, same as in the JSFX).

-- One Maker Service runs every Maker's link service (tRoshan_Maker Service.lua, next to this file). Run as an action,
-- this file starts it (when it isn't running already) and ends, so old toolbar buttons and startup entries keep
-- working. The Maker Service runs this same action as its part (ext state "tRoshanMakers/part" = 1). Without the
-- Maker Service action it runs on its own as before.
if reaper.GetExtState("tRoshanMakers", "part") == "1" then
  reaper.DeleteExtState("tRoshanMakers", "part", false)   -- started by the Maker Service: run as its part
else
  local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
  local ok, A = pcall(dofile, here .. "Functions" .. package.config:sub(1, 1) .. "Maker Service autostart.lua")
  if ok and type(A) == "table" and A.start() then return end
end

local NS, VER = "WhooshLFOLink", 8
local G_HB, G_VER = 0, 1                                                     -- heartbeat counter, version
local G_TV, G_TT, G_TF, G_TP, G_TSEQ, G_TLEN, G_TNAME = 10, 11, 12, 13, 14, 15, 100  -- last touched knob
local G_CSEQ, G_CTYP, G_CTR, G_CPOS, G_CFX, G_CPR, G_CAMT, G_ACK = 20, 21, 22, 23, 24, 25, 26, 27 -- command
local G_CLANE = 28                                                              -- command: LFO Maker lane + 1 (0 = none)
-- link list (v7 layout: up to 512 links in the project; before v7 the list was at 1000, the values at 100000 and the
-- base texts at 140000, for 64 links)
local G_LSEQ, G_LCNT, G_LIST, STRIDE, MAXL = 30, 31, 200000, 256, 512
-- list entry: +0 track idx, +1 LFO fx idx, +2 target fx, +3 param, +4 amount, +5 name len, +6.. name bytes,
--             +126 range len, +127.. range bytes, +250 lane (LFO Maker Out index, plink.param),
--             +251 muted (v5), +252 base (0..1 of the parameter's range), +253 the target is before the LFO in
--             the chain, so it follows one block late (v6), +254 link id, +255 the LFO Maker's instance id (v7). A muted link keeps modulating with depth 0, so the
--             parameter rests exactly at its base (switching the link off would freeze it, and setting the value of a
--             parameter with no active modulation makes REAPER drop its modulation); its depth is kept in the
--             project's ext state ("WhooshLFOLink", "<fx GUID>:<param>") and published as its amount.
-- 800000 + i*20: link i's base value as text (v5): length, then up to 16 bytes
-- envelope presets: 40 list seq, 41 count; preset i: 20000 + i*64 = point count n, then t v c per point;
--   25000 + i*48 = name length, name bytes. Commands 5 (save) / 6 (delete) carry 29000 = name length,
--   29001.. name bytes (delete), 29050 = n, 29051.. points (save).
local G_PSEQ, G_PCNT, G_PPTS, G_PNAME, G_STG, MAXP, PNAMELEN = 40, 41, 20000, 25000, 29000, 64, 47
-- 44 audible play position, 45 time_precise() when it was read (the LFO Maker's playhead follows it while playing)
-- 400000 + i*700 + k*17: link i's target value when the LFO output is k/40 (k = 0..40): length, then up to 16 bytes
local G_APOS, G_ATIME, G_AXIS, AXSTRIDE = 44, 45, 400000, 700
local G_BASE, BSTRIDE = 800000, 20
-- v7: 2 the running service's id (one service at a time); 16 / 29 the sending LFO Maker's instance id / the link id of
-- a command (the service finds them by id, so a moved FX or another project tab can't redirect a command); 150000 the
-- active project's LFO Maker instance ids (count, ids); list entry +254 link id, +255 its LFO Maker's instance id
local G_OWNER, G_CIID, G_CLINK, G_INST, MAXI, IID_PARAM = 2, 16, 29, 150000, 256, 162
-- v8: command 12 stops the service (Stop in the LFO Maker window): it acknowledges and ends, as when its action runs again

local gr, gw = reaper.gmem_read, reaper.gmem_write
reaper.gmem_attach(NS)
if reaper.set_action_options then reaper.set_action_options(1 | 4) end
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""

local function cfg(tr, fx, p, k)
  local ok, v = reaper.TrackFX_GetNamedConfigParm(tr, fx, "param." .. p .. "." .. k)
  return ok and v or ""
end
local function set(tr, fx, p, k, v) reaper.TrackFX_SetNamedConfigParm(tr, fx, "param." .. p .. "." .. k, tostring(v)) end
local function is_lfo(tr, fx)
  local ok, id = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
  return ok and (id:find("whoosh_lfo", 1, true) ~= nil or id:find("lfo_maker", 1, true) ~= nil)
end
local function is_maker(tr, fx)
  local ok, id = reaper.TrackFX_GetNamedConfigParm(tr, fx, "fx_ident")
  return ok and id:find("lfo_maker", 1, true) ~= nil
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
local function val(tr, fx, p, v)
  v = math.max(0, math.min(1, v))
  local ok, s = reaper.TrackFX_FormatParamValueNormalized(tr, fx, p, v)
  if ok and s:match("%S") then return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
  return string.format("%d%%", math.floor(v * 100 + 0.5))
end
local function out_param(tr, lfo)
  for q = 0, reaper.TrackFX_GetNumParams(tr, lfo) - 1 do
    local _, n = reaper.TrackFX_GetParamName(tr, lfo, q)
    if n == "Output" then return q end
  end
  return 14
end
local function track_of(ti) if ti == -1 then return reaper.GetMasterTrack(0) end return reaper.GetTrack(0, ti) end
local function tindex(tr)
  local n = reaper.GetMediaTrackInfo_Value(tr, "IP_TRACKNUMBER")
  if n == -1 then return -1 end
  return math.floor(n) - 1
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
local function wstr(base, lenidx, s, max)
  s = cut(s, max)
  for i = 1, #s do gw(base + i - 1, s:byte(i)) end
  gw(lenidx, #s)
end
-- mod.baseline is in the parameter's own units: 0..1 for most plugins, a JSFX slider's (or some CLAP parameters')
-- real range otherwise; the depth (plink.scale) is a fraction of the full range. The window works in 0..1.
local function prange(tr, fx, p)
  local _, mn, mx = reaper.TrackFX_GetParamEx(tr, fx, p)
  if not mn or not mx or mx <= mn then return 0, 1 end
  return mn, mx
end
local function base_get(tr, fx, p) -- 0..1, nil when there is none
  local b = tonumber(cfg(tr, fx, p, "mod.baseline"))
  if not b then return nil end
  local mn, mx = prange(tr, fx, p)
  return math.max(0, math.min(1, (b - mn) / (mx - mn)))
end
local function base_set(tr, fx, p, n) local mn, mx = prange(tr, fx, p); set(tr, fx, p, "mod.baseline", mn + n * (mx - mn)) end
local function linked_to(tr, fx, p, lfo)
  if cfg(tr, fx, p, "mod.active") ~= "1" or cfg(tr, fx, p, "plink.active") ~= "1" then return false end
  return (tonumber(cfg(tr, fx, p, "plink.effect")) or -1) == lfo
end
-- a muted link's depth (nil = not muted: muted means depth 0 with the depth kept here)
local function mkey(tr, fx, p) return reaper.TrackFX_GetFXGUID(tr, fx) .. ":" .. p end
local function muted_depth(tr, fx, p)
  if (tonumber(cfg(tr, fx, p, "plink.scale")) or 1) ~= 0 then return nil end
  local ok, v = reaper.GetProjExtState(0, NS, mkey(tr, fx, p))
  return ok == 1 and tonumber(v) or nil
end
local function forget_mute(tr, fx, p)
  local ok = reaper.GetProjExtState(0, NS, mkey(tr, fx, p))
  if ok == 1 then reaper.SetProjExtState(0, NS, mkey(tr, fx, p), "") end
end

-- ---------- last touched knob (ignores the Whoosh LFO's own knobs, so the target stays put)
local touched, tkey
local tseq = gr(G_TSEQ)
local function publish_touched()
  local t = touched
  wstr(G_TNAME, G_TLEN, label(t.tr, t.fx, t.p), 200)
  gw(G_TT, t.ti); gw(G_TF, t.fx); gw(G_TP, t.p); gw(G_TV, 1)
  tseq = tseq + 1; gw(G_TSEQ, tseq)
end
local function drop_touched() touched, tkey = nil, nil; gw(G_TV, 0) end
local function poll_touched()
  local ok, ti, ii, _, fx, p = reaper.GetTouchedOrFocusedFX(0)
  if ok and ii < 0 and (fx & 0x3000000) == 0 then
    local key = ti .. ":" .. fx .. ":" .. p
    if key ~= tkey then
      local tr = track_of(ti)
      if tr and fx < reaper.TrackFX_GetCount(tr) and p < reaper.TrackFX_GetNumParams(tr, fx) and not is_lfo(tr, fx) then
        tkey = key
        touched = { tr = tr, ti = ti, fx = fx, p = p, guid = reaper.TrackFX_GetFXGUID(tr, fx) }
        publish_touched()
      end
    end
  end
  local t = touched
  if t then
    if not reaper.ValidatePtr2(0, t.tr, "MediaTrack*") then return drop_touched() end
    if reaper.TrackFX_GetFXGUID(t.tr, t.fx) ~= t.guid then
      local found
      for f = 0, reaper.TrackFX_GetCount(t.tr) - 1 do
        if reaper.TrackFX_GetFXGUID(t.tr, f) == t.guid then found = f break end
      end
      if not found then return drop_touched() end
      t.fx = found; publish_touched()
    end
    local ti2 = tindex(t.tr)
    if ti2 ~= t.ti then t.ti = ti2; publish_touched() end
  end
end

-- ---------- links to Whoosh LFOs (only tracks that have one are scanned)
-- a link's id: its plugin's GUID + parameter, hashed (stable while the FX exists, wherever it moves)
local function lid_of(guid, p)
  local h = 5381
  for i = 1, #guid do h = (h * 33 + guid:byte(i)) % 16777213 end
  return (h * 33 + p) % 16777213 + 1
end
local function iid_of(tr, f)
  if reaper.TrackFX_GetNumParams(tr, f) <= IID_PARAM then return 0 end
  return math.floor(reaper.TrackFX_GetParam(tr, f, IID_PARAM) + 0.5)
end
local links, makers = {}, {}
local function scan()
  local L, M, seen, ids = {}, {}, {}, {}
  for t = -1, reaper.CountTracks(0) - 1 do
    local tr = track_of(t)
    local n = reaper.TrackFX_GetCount(tr)
    local lfos, any = {}, false
    for f = 0, n - 1 do
      if is_lfo(tr, f) then
        lfos[f] = true; any = true
        if is_maker(tr, f) then
          local iid = iid_of(tr, f)
          if iid > 0 and seen[iid] then -- a copied LFO Maker: give it an id of its own
            repeat iid = math.random(1, 16777215) until not seen[iid]
            reaper.TrackFX_SetParam(tr, f, IID_PARAM, iid)
          end
          if iid > 0 then seen[iid] = true; ids[f] = iid; M[#M + 1] = { tr = tr, f = f, guid = reaper.TrackFX_GetFXGUID(tr, f), iid = iid } end
        end
      end
    end
    if any then
      for f = 0, n - 1 do
        if not lfos[f] then
          for p = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do
            if cfg(tr, f, p, "plink.active") == "1" then
              local src = tonumber(cfg(tr, f, p, "plink.effect")) or -1
              if lfos[src] and cfg(tr, f, p, "mod.active") == "1" then
                local g = reaper.TrackFX_GetFXGUID(tr, f)
                L[#L + 1] = { tr = tr, lfo = src, fx = f, p = p, guid = g, lfoguid = reaper.TrackFX_GetFXGUID(tr, src),
                  maker = is_maker(tr, src), lid = lid_of(g, p), iid = ids[src] or 0 }
              end
            end
          end
        end
      end
    end
  end
  makers = M
  for i = 1, math.min(#M, MAXI) do gw(G_INST + i, M[i].iid) end
  gw(G_INST, math.min(#M, MAXI))
  return L
end
-- the LFO Maker with instance id iid in the active project: track, FX index
local function find_maker(iid)
  for _, m in ipairs(makers) do
    if m.iid == iid and reaper.ValidatePtr2(0, m.tr, "MediaTrack*") then
      for f = 0, reaper.TrackFX_GetCount(m.tr) - 1 do
        if reaper.TrackFX_GetFXGUID(m.tr, f) == m.guid and iid_of(m.tr, f) == iid then return m.tr, f end
      end
    end
  end
  for t = -1, reaper.CountTracks(0) - 1 do
    local tr = track_of(t)
    for f = 0, reaper.TrackFX_GetCount(tr) - 1 do if is_maker(tr, f) and iid_of(tr, f) == iid then return tr, f end end
  end
end
-- the link with id lid on track tr: the FX index it has now, the parameter
local function find_link(lid, tr)
  for _, e in ipairs(links) do
    if e.lid == lid and e.tr == tr then
      for f = 0, reaper.TrackFX_GetCount(tr) - 1 do if reaper.TrackFX_GetFXGUID(tr, f) == e.guid then return f, e.p end end
    end
  end
end
local last_sig
local function publish() -- false = the cached list is stale (FX moved/removed, link changed elsewhere)
  local rows, parts = {}, {}
  for i, e in ipairs(links) do
    if i > MAXL then break end
    if not reaper.ValidatePtr2(0, e.tr, "MediaTrack*") then return false end
    if reaper.TrackFX_GetFXGUID(e.tr, e.fx) ~= e.guid or reaper.TrackFX_GetFXGUID(e.tr, e.lfo) ~= e.lfoguid then return false end
    if not linked_to(e.tr, e.fx, e.p, e.lfo) then return false end
    local base = base_get(e.tr, e.fx, e.p) or 0
    local sc = tonumber(cfg(e.tr, e.fx, e.p, "plink.scale")) or 1
    local md = muted_depth(e.tr, e.fx, e.p)
    if md then sc = md end
    local lane = math.floor((tonumber(cfg(e.tr, e.fx, e.p, "plink.param")) or 0) + 0.5)
    local lo, hi = 0, 1
    if e.maker then
      if lane >= 0 and lane < 8 then
        lo, hi = reaper.TrackFX_GetParam(e.tr, e.lfo, 11 + lane * 16) / 100, reaper.TrackFX_GetParam(e.tr, e.lfo, 12 + lane * 16) / 100
      else lane = -1 end
    else
      local l1, l2 = reaper.TrackFX_GetParam(e.tr, e.lfo, 1) / 100, reaper.TrackFX_GetParam(e.tr, e.lfo, 2) / 100
      lo, hi = math.min(l1, l2), math.max(l1, l2)
    end
    local mu = md ~= nil
    local r = { ti = tindex(e.tr), lfo = e.lfo, fx = e.fx, p = e.p, sc = sc, lane = lane, name = label(e.tr, e.fx, e.p),
      range = val(e.tr, e.fx, e.p, base + sc * lo) .. "  →  " .. val(e.tr, e.fx, e.p, base + sc * hi), e = e, base = base,
      mu = mu, bstr = val(e.tr, e.fx, e.p, base), before = e.fx < e.lfo }
    rows[#rows + 1] = r
    parts[#parts + 1] = table.concat({ r.ti, r.lfo, r.fx, r.p, r.lane, string.format("%.4f %.5f", sc, base), r.name, r.range,
      mu and "m" or "", r.bstr, r.before and "b" or "", e.lid, e.iid }, "|")
  end
  local sig = table.concat(parts, "\n")
  if sig ~= last_sig then
    last_sig = sig
    for i, r in ipairs(rows) do
      local b = G_LIST + (i - 1) * STRIDE
      gw(b, r.ti); gw(b + 1, r.lfo); gw(b + 2, r.fx); gw(b + 3, r.p); gw(b + 4, r.sc); gw(b + 250, r.lane)
      gw(b + 251, r.mu and 1 or 0); gw(b + 252, r.base); gw(b + 253, r.before and 1 or 0)
      gw(b + 254, r.e.lid); gw(b + 255, r.e.iid)
      wstr(G_BASE + (i - 1) * BSTRIDE + 1, G_BASE + (i - 1) * BSTRIDE, r.bstr, 16)
      wstr(b + 6, b + 5, r.name, 118)
      wstr(b + 127, b + 126, r.range, 120)
      for k = 0, 40 do
        local a = G_AXIS + (i - 1) * AXSTRIDE + k * 17
        wstr(a + 1, a, val(r.e.tr, r.e.fx, r.e.p, r.base + r.sc * k / 40), 16)
      end
    end
    gw(G_LCNT, #rows)
    gw(G_LSEQ, gr(G_LSEQ) + 1)
  end
  return true
end

-- ---------- envelope preset library (one preset per line: name <TAB> n <TAB> t v c t v c ...)
local SEP = package.config:sub(1, 1)
local PDIR = reaper.GetResourcePath() .. SEP .. "Data" .. SEP .. "LFO Maker"
local PFILE = PDIR .. SEP .. "envelope presets.txt"
local presets = {}
local function clean_name(s)
  s = (s or ""):gsub("[%c|]", " "):gsub("^[%s>#!<]+", ""):gsub("%s+$", "")
  return cut(s, PNAMELEN)
end
local function load_presets()
  presets = {}
  local f = io.open(PFILE, "r")
  if not f then return end
  for line in f:lines() do
    local name, n, pts = line:match("^([^\t]+)\t(%d+)\t(.+)$")
    n = tonumber(n)
    if name and n and n >= 2 and n <= 20 and #presets < MAXP then
      local p = {}
      for v in pts:gmatch("%S+") do p[#p + 1] = tonumber(v) or 0 end
      if #p >= 3 * n then presets[#presets + 1] = { name = clean_name(name), n = n, p = p } end
    end
  end
  f:close()
end
local function save_presets()
  reaper.RecursiveCreateDirectory(PDIR, 0)
  local tmp = PFILE .. ".tmp"
  local f = assert(io.open(tmp, "w"))
  for _, e in ipairs(presets) do
    local v = {}
    for i = 1, 3 * e.n do v[i] = string.format("%.6g", e.p[i]) end
    f:write(e.name, "\t", e.n, "\t", table.concat(v, " "), "\n")
  end
  f:close()
  os.remove(PFILE)
  assert(os.rename(tmp, PFILE))
end
local function publish_presets()
  for i, e in ipairs(presets) do
    local b = G_PPTS + (i - 1) * 64
    gw(b, e.n)
    for k = 1, 3 * e.n do gw(b + k, e.p[k]) end
    wstr(G_PNAME + (i - 1) * 48 + 1, G_PNAME + (i - 1) * 48, e.name, PNAMELEN)
  end
  gw(G_PCNT, #presets)
  gw(G_PSEQ, gr(G_PSEQ) + 1)
end
local function find_preset(name)
  for i, e in ipairs(presets) do if e.name:lower() == name:lower() then return i end end
end
local function preset_cmd(typ)
  if typ == 5 then
    local n = math.floor(gr(G_STG + 50) + 0.5)
    if n < 2 or n > 20 then return end
    local p = {}
    for k = 1, 3 * n do p[k] = gr(G_STG + 50 + k) end
    local def = "Envelope " .. (#presets + 1)
    while find_preset(def) do def = def .. "+" end
    local ok, name = reaper.GetUserInputs("LFO Maker: save envelope preset", 1, "Preset name:,extrawidth=160", def)
    name = clean_name(name)
    if not ok or name == "" then return end
    local i = find_preset(name)
    if i then
      if reaper.MB("Replace the envelope preset “" .. presets[i].name .. "”?", "LFO Maker presets", 4) ~= 6 then return end
      presets[i] = { name = name, n = n, p = p }
    elseif #presets >= MAXP then
      reaper.MB("The preset library is full (" .. MAXP .. " presets). Delete one first.", "LFO Maker presets", 0)
      return
    else
      presets[#presets + 1] = { name = name, n = n, p = p }
      table.sort(presets, function(a, b) return a.name:lower() < b.name:lower() end)
    end
    save_presets(); publish_presets()
  elseif typ == 6 then
    local len = math.floor(gr(G_STG) + 0.5)
    local t = {}
    for k = 1, math.min(len, PNAMELEN) do t[k] = string.char(math.floor(gr(G_STG + k) + 0.5) & 255) end
    local i = find_preset(table.concat(t))
    if not i then return end
    if reaper.MB("Delete the envelope preset “" .. presets[i].name .. "”?", "LFO Maker presets", 4) ~= 6 then return end
    table.remove(presets, i)
    save_presets(); publish_presets()
  end
end

-- ---------- commands from the JSFX: 1 link, 2 unlink, 3 amount (while dragging), 4 amount (undo point),
--            5 save envelope preset, 6 delete envelope preset, 7 mute (amount 1) / unmute (0), 8 base (while dragging),
--            9 base (undo point), 10 unlink everything an LFO Maker lane drives (the lane in G_CLANE), 11 move the
--            LFO above every FX it drives (v6)
local function unlink(tr, fx, p)
  local base = base_get(tr, fx, p) or reaper.TrackFX_GetParamNormalized(tr, fx, p)
  forget_mute(tr, fx, p)
  set(tr, fx, p, "plink.active", 0); set(tr, fx, p, "plink.effect", -1)
  if cfg(tr, fx, p, "lfo.active") ~= "1" and cfg(tr, fx, p, "acs.active") ~= "1" then set(tr, fx, p, "mod.active", 0) end
  reaper.TrackFX_SetParamNormalized(tr, fx, p, base)
end
local last_cmd = gr(G_CSEQ)
local function do_cmd()
  local seq = gr(G_CSEQ)
  if seq == last_cmd then return end
  last_cmd = seq
  local typ = math.floor(gr(G_CTYP) + 0.5)
  local siid, slid = math.floor(gr(G_CIID) + 0.5), math.floor(gr(G_CLINK) + 0.5)
  gw(G_CIID, 0); gw(G_CLINK, 0) -- one command's (a window of an older version doesn't write them)
  if typ == 5 or typ == 6 then gw(G_CLANE, 0); gw(G_ACK, seq); preset_cmd(typ); return end
  if typ == 12 then gw(G_CLANE, 0); gw(G_ACK, seq); return "quit" end
  local ti = math.floor(gr(G_CTR) + 0.5)
  local lfo = math.floor(gr(G_CPOS) + 0.5)
  local fx = math.floor(gr(G_CFX) + 0.5)
  local p = math.floor(gr(G_CPR) + 0.5)
  local amt = math.max(-1, math.min(1, gr(G_CAMT)))
  local lane = math.floor(gr(G_CLANE) + 0.5) - 1
  gw(G_CLANE, 0)
  gw(G_ACK, seq)
  local tr = track_of(ti)
  if siid > 0 then
    -- the sending LFO Maker by its id; not in the active project: nothing to do here
    local mt, mf = find_maker(siid)
    if not mt then return end
    tr, lfo = mt, mf
  end
  if not tr then return end
  if slid > 0 then
    local f, q = find_link(slid, tr)
    if not f then return "scan" end
    fx, p = f, q
  elseif typ == 1 and touched and touched.tr == tr then
    fx, p = touched.fx, touched.p -- the touched knob as the service tracks it (by GUID)
  end
  local n = reaper.TrackFX_GetCount(tr)
  if typ == 11 then
    -- move the LFO above the first FX it drives: links from an FX before the source follow one block late
    if lfo < 0 or lfo >= n or not is_lfo(tr, lfo) then return end
    local first, drv = lfo, {}
    for f = 0, n - 1 do
      if f ~= lfo and not is_lfo(tr, f) then
        for q = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do
          if linked_to(tr, f, q, lfo) then first = math.min(first, f); drv[#drv + 1] = { f, q } end
        end
      end
    end
    if first >= lfo then return "scan" end
    reaper.Undo_BeginBlock2(0)
    reaper.TrackFX_CopyToTrack(tr, lfo, tr, first, true)
    -- the FX from first .. lfo - 1 moved down by one; make sure their links point at the LFO's new place
    for _, d in ipairs(drv) do
      local f = d[1] < first and d[1] or (d[1] < lfo and d[1] + 1 or d[1])
      if (tonumber(cfg(tr, f, d[2], "plink.effect")) or -1) ~= first then set(tr, f, d[2], "plink.effect", first) end
    end
    reaper.Undo_EndBlock2(0, (is_maker(tr, first) and "LFO Maker: " or "Whoosh LFO: ") .. "move above the FX it drives", -1)
    return "scan"
  end
  if typ == 10 then
    if lfo < 0 or lfo >= n or not is_maker(tr, lfo) or lane < 0 then return end
    reaper.Undo_BeginBlock2(0)
    for f = 0, n - 1 do
      if f ~= lfo then
        for q = 0, reaper.TrackFX_GetNumParams(tr, f) - 1 do
          if linked_to(tr, f, q, lfo) and math.floor((tonumber(cfg(tr, f, q, "plink.param")) or -1) + 0.5) == lane then unlink(tr, f, q) end
        end
      end
    end
    reaper.Undo_EndBlock2(0, "LFO Maker: remove LFO " .. (lane + 1), -1)
    return "scan"
  end
  if lfo < 0 or lfo >= n or fx < 0 or fx >= n or not is_lfo(tr, lfo) or is_lfo(tr, fx) then return end
  if p < 0 or p >= reaper.TrackFX_GetNumParams(tr, fx) then return end
  local what = label(tr, fx, p)
  local maker = is_maker(tr, lfo)
  local pre = maker and "LFO Maker: " or "Whoosh LFO: "
  if typ == 1 then
    reaper.Undo_BeginBlock2(0)
    local base = cfg(tr, fx, p, "mod.active") == "1" and base_get(tr, fx, p) or nil
    base = base or reaper.TrackFX_GetParamNormalized(tr, fx, p)
    set(tr, fx, p, "mod.active", 1); base_set(tr, fx, p, base)
    set(tr, fx, p, "plink.active", 1); set(tr, fx, p, "plink.effect", lfo)
    set(tr, fx, p, "plink.param", maker and math.max(0, math.min(7, lane)) or out_param(tr, lfo))
    set(tr, fx, p, "plink.scale", amt); set(tr, fx, p, "plink.offset", 0)
    reaper.Undo_EndBlock2(0, pre .. "link " .. what, -1)
    return "scan"
  elseif typ == 2 then
    if not linked_to(tr, fx, p, lfo) then return "scan" end
    reaper.Undo_BeginBlock2(0)
    unlink(tr, fx, p)
    reaper.Undo_EndBlock2(0, pre .. "unlink " .. what, -1)
    return "scan"
  elseif typ == 3 or typ == 4 then
    if not linked_to(tr, fx, p, lfo) then return "scan" end
    if typ == 4 then reaper.Undo_BeginBlock2(0) end
    if muted_depth(tr, fx, p) then reaper.SetProjExtState(0, NS, mkey(tr, fx, p), tostring(amt)) else set(tr, fx, p, "plink.scale", amt) end
    if typ == 4 then
      reaper.Undo_EndBlock2(0, string.format(pre .. "depth %+d%% on %s", math.floor(amt * 100 + 0.5), what), -1)
    end
    return "publish"
  elseif typ == 7 then
    if not linked_to(tr, fx, p, lfo) then return "scan" end
    local md = muted_depth(tr, fx, p)
    reaper.Undo_BeginBlock2(0)
    if amt > 0.5 and not md then
      reaper.SetProjExtState(0, NS, mkey(tr, fx, p), cfg(tr, fx, p, "plink.scale"))
      set(tr, fx, p, "plink.scale", 0)
    elseif amt <= 0.5 and md then
      set(tr, fx, p, "plink.scale", md); forget_mute(tr, fx, p)
    end
    reaper.Undo_EndBlock2(0, pre .. (amt > 0.5 and "mute " or "unmute ") .. what, -1)
    return "publish"
  elseif typ == 8 or typ == 9 then
    if not linked_to(tr, fx, p, lfo) then return "scan" end
    local b = math.max(0, math.min(1, amt))
    if typ == 9 then reaper.Undo_BeginBlock2(0) end
    base_set(tr, fx, p, b)
    if typ == 9 then reaper.Undo_EndBlock2(0, pre .. "base of " .. what, -1) end
    return "publish"
  end
end

-- ---------- main loop
local hb, last_proj, last_state, pending = 0, nil, nil, true
local last_scan, last_pub, err_t = 0, 0, -100
local owner = 0
local function tick()
  if gr(G_OWNER) ~= owner then return "stop" end -- another copy took over
  hb = hb % 1000000 + 1
  gw(G_HB, hb); gw(G_VER, VER)
  gw(G_APOS, reaper.GetPlayPosition()); gw(G_ATIME, reaper.time_precise())
  local now = reaper.time_precise()
  local proj = reaper.EnumProjects(-1)
  if proj ~= last_proj then last_proj = proj; drop_touched(); pending = true; last_scan = 0 end
  local c = do_cmd()
  if c == "quit" then return "stop" end -- Stop in an LFO Maker window: end as when the action runs again (atexit)
  if c == "scan" then pending = true; last_scan = 0 end
  poll_touched()
  local st = reaper.GetProjectStateChangeCount(0)
  if st ~= last_state then last_state = st; pending = true end
  if (pending and now - last_scan > 0.25) or now - last_scan > 2 then
    links = scan(); last_scan = now; pending = false
    publish(); last_pub = now
  elseif c == "publish" or now - last_pub > 0.25 then
    last_pub = now
    if not publish() then links = scan(); last_scan = now; publish() end
  end
end
local function loop()
  local ok, err = pcall(tick)
  if ok and err == "stop" then return end
  if not ok and reaper.time_precise() - err_t > 10 then
    err_t = reaper.time_precise()
    reaper.ShowConsoleMsg("LFO Maker - Link service: " .. tostring(err) .. "\n")
  end
  reaper.defer(loop)
end
reaper.atexit(function()
  if owner ~= 0 and gr(G_OWNER) == owner then gw(G_TV, 0); gw(G_OWNER, 0) end
  if reaper.set_action_options then reaper.set_action_options(8) end
end)
-- start with REAPER is opt-in, with the action "LFO Maker - Start link service with REAPER" (it adds a marked block to
-- Scripts/__startup.lua that runs this action; Functions/LFO Maker autostart.lua). The service never asks; it only shows
-- that action's toggle state (the block there or not), so it reads right from REAPER's start.
local function autostart()
  local ok, S = pcall(dofile, HERE .. "Functions/LFO Maker autostart.lua")
  if ok and type(S) == "table" then S.show(S.on()) end
end
-- one service at a time: if another copy's heartbeat moves (e.g. both a ReaPack and an older local copy), this one stops
math.randomseed(math.floor(reaper.time_precise() * 1000) % 2147483647)
local hb0, t0 = gr(G_HB), reaper.time_precise()
local function wait()
  if gr(G_HB) ~= hb0 then
    reaper.MB("Another LFO Maker link service is already running, so this copy stops.\n\nRun only one: if you also have the "
      .. "older \"Whoosh LFO - Link service\" action, stop it, then run \"LFO Maker - Link service\" again.", "LFO Maker link service", 0)
    return
  end
  if reaper.time_precise() - t0 < 0.4 then reaper.defer(wait) return end
  owner = math.random(1, 16777215)
  gw(G_OWNER, owner)
  load_presets(); publish_presets()
  loop()
  pcall(autostart)
end
wait()
