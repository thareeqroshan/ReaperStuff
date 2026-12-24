-- @noindex
-- Visual Maker: pick a video effect, add it to the selected track and set how it moves with the sound.
local R = reaper
local DIR = ({ R.get_action_context() })[2]:match("^(.*[/\\])")
local VIDEO = DIR .. "video/"
local W, H = 1000, 676
local LISTENER = "JS:visual_maker.jsfx"

local FX = {
  { "punch", "Punch", "Zoom, shake and twist on every hit" },
  { "glitch", "Glitch", "Tears, colour split and blocks" },
  { "trails", "Trails", "Echoes that fly out and turn" },
  { "flash", "Flash", "Flash, invert, expose or gate" },
  { "mirrors", "Mirrors", "A kaleidoscope that breathes" },
  { "ripples", "Ripples", "Rings run through the picture" },
  { "glow", "Glow", "Bright parts bloom" },
  { "cuts", "Cuts", "Cut between clips in time" },
  { "spectrum", "Spectrum", "Bars, mirror, ring or mountain" },
  { "scope", "Scope", "The waveform as a glowing line" },
  { "sparks", "Sparks", "A burst of sparks on every hit" },
  { "notes", "Notes", "MIDI notes as rising bars" },
}
local REACT = { [0] = "Level", "Low", "Mid", "High", "Low hits (kick)", "Mid hits (snare)", "High hits (hats)", "Notes (MIDI)", "Beat (tempo)" }
local CHOICES = {
  ["react to"] = REACT,
  ["Spectrum/style"] = { [0] = "Bars", "Mirror", "Ring", "Mountain" },
  ["Scope/style"] = { [0] = "Line", "Ring", "Stereo" },
  ["Flash/mode"] = { [0] = "Flash", "Invert", "Expose", "Gate" },
  ["Cuts/order"] = { [0] = "In turn", "Random" },
  ["Cuts/own video"] = { [0] = "Leave out", "Use it" },
  ["Notes/direction"] = { [0] = "Rise", "Left" },
}
local HINT = {
  ["react to"] = "What moves this effect", listener = "Which Visual Maker it listens to",
  release = "How long it takes to settle after a hit", ["at rest"] = "How much shows when nothing plays",
}

-- ---------- REAPER side ----------
local function read(path) local f = io.open(path, "rb") if not f then return end local s = f:read("a") f:close() return (s:gsub("\r", "")) end
local function effect_code(id)
  local code, lib = read(VIDEO .. id .. ".eel"), read(VIDEO .. "_visual_maker_lib.eel")
  if code and lib then return (code:gsub("//@lib\n", function() return lib end)) end
end
local function sel_track() return R.GetSelectedTrack2(0, 0, true) end
local function track_name(tr)
  if tr == R.GetMasterTrack(0) then return "Master" end
  local _, n = R.GetTrackName(tr) return n
end
local function find_listener(tr)
  for i = 0, R.TrackFX_GetCount(tr) - 1 do
    local _, id = R.TrackFX_GetNamedConfigParm(tr, i, "fx_ident")
    if (id or ""):find("visual_maker.jsfx", 1, true) then return i end
  end
end
local function any_listener()
  for t = -1, R.CountTracks(0) - 1 do
    local tr = t < 0 and R.GetMasterTrack(0) or R.GetTrack(0, t)
    if find_listener(tr) then return tr end
  end
end
local names = {}   -- FX GUID -> effect name, or false when it is something else
local function effects_on(tr)
  local out = {}
  for i = 0, R.TrackFX_GetCount(tr) - 1 do
    local g = R.TrackFX_GetFXGUID(tr, i)
    if g then
      if names[g] == nil then
        local ok, code = R.TrackFX_GetNamedConfigParm(tr, i, "VIDEO_CODE")
        names[g] = ok and code:match("^// Visual Maker: ([^\r\n]+)") or false
      end
      if names[g] then out[#out + 1] = { fx = i, guid = g, name = names[g] } end
    end
  end
  return out
end
local open_guid, message, message_t
local function say(s) message, message_t = s, R.time_precise() end
local function add_effect(e)
  local tr = sel_track()
  if not tr then say("Select a track first, then click an effect") return end
  local code = effect_code(e[1])
  if not code then say("The file video/" .. e[1] .. ".eel is missing. Reinstall Visual Maker from ReaPack") return end
  R.Undo_BeginBlock() R.PreventUIRefresh(1)
  local fx = R.TrackFX_AddByName(tr, "Video processor", false, -1)
  local ok = fx >= 0 and R.TrackFX_SetNamedConfigParm(tr, fx, "VIDEO_CODE", code)
  if ok then
    R.TrackFX_SetNamedConfigParm(tr, fx, "renamed_name", "Visual Maker: " .. e[2])
    open_guid = R.TrackFX_GetFXGUID(tr, fx)
    say(e[2] .. " added to " .. track_name(tr))
  else
    if fx >= 0 then R.TrackFX_Delete(tr, fx) end
    say("REAPER could not add a video processor to this track")
  end
  R.PreventUIRefresh(-1) R.Undo_EndBlock("Visual Maker: add " .. e[2], 2)
end
local function add_listener()
  local tr = sel_track()
  if not tr then say("Select the track with your music first") return end
  R.Undo_BeginBlock()
  local fx = -1
  for _, p in ipairs({ "JS:tRoshan Scripts/Effects/Visual Maker/visual_maker.jsfx", LISTENER, "JS:Visual Maker" }) do
    if fx < 0 then fx = R.TrackFX_AddByName(tr, p, false, -1) end
  end
  R.Undo_EndBlock("Visual Maker: listen to track", 2)
  say(fx >= 0 and ("Visual Maker listens to " .. track_name(tr) .. ". Now select your video track") or "Visual Maker (JSFX) is not installed")
end

-- ---------- drawing ----------
local S, OX, OY, mx, my, click, down, wheel, dbl = 1, 0, 0, 0, 0, false, false, 0, false
local hint, last_cap, last_click, drag = "", 0, 0, nil
local C = { bg = 0x15141d, surf = 0x211f2c, surf2 = 0x322f42, ctrl = 0x2b2839, well = 0x100f16, txt = 0xf3f2fa, sub = 0xc0bcd2, acc = 0xb9a5f8, ink = 0x1c1630, line = 0x3a374a, red = 0xe8789a, amber = 0xf5a742 }
local function col(c, a) gfx.set((c >> 16 & 255) / 255, (c >> 8 & 255) / 255, (c & 255) / 255, a or 1) end
local function X(v) return math.floor(OX + v * S + 0.5) end
local function Y(v) return math.floor(OY + v * S + 0.5) end
local function Z(v) return math.floor(v * S + 0.5) end
local function rect(x, y, w, h, c, a) col(c, a) gfx.rect(X(x), Y(y), X(x + w) - X(x), Y(y + h) - Y(y), 1) end
local function round(x, y, w, h, r, c, a)
  local x0, y0, w0, h0 = X(x), Y(y), X(x + w) - X(x), Y(y + h) - Y(y)
  r = math.min(Z(r), h0 // 2, w0 // 2)
  col(c, a)
  gfx.rect(x0, y0 + r, w0, h0 - 2 * r, 1)
  for j = 0, r - 1 do                      -- corners as anti-aliased scanlines
    local e = r - math.sqrt(math.max(r * r - (r - j - 0.5) ^ 2, 0))
    local i = math.ceil(e)
    gfx.a = a or 1
    gfx.rect(x0 + i, y0 + j, w0 - 2 * i, 1, 1) gfx.rect(x0 + i, y0 + h0 - 1 - j, w0 - 2 * i, 1, 1)
    if i > e then
      gfx.a = (a or 1) * (i - e)
      gfx.rect(x0 + i - 1, y0 + j, 1, 1, 1) gfx.rect(x0 + w0 - i, y0 + j, 1, 1, 1)
      gfx.rect(x0 + i - 1, y0 + h0 - 1 - j, 1, 1, 1) gfx.rect(x0 + w0 - i, y0 + h0 - 1 - j, 1, 1, 1)
    end
  end
end
local FACE = R.GetOS():find("Win") and "Segoe UI" or R.GetOS():find("OSX") and "Helvetica Neue" or R.GetOS():find("macOS") and "Helvetica Neue" or "Inter"
local font_s
local function fonts()
  if font_s == S then return end
  font_s = S
  gfx.setfont(1, FACE, Z(15)) gfx.setfont(2, FACE, Z(16), 98) gfx.setfont(3, FACE, Z(20), 98) gfx.setfont(4, FACE, Z(14))
end
local function text(s, x, y, w, h, f, c, align, a)
  gfx.setfont(f) col(c, a)
  local tw = gfx.measurestr(s)
  while tw > Z(w) and #s > 4 do s = s:sub(1, (utf8.offset(s, -1) or #s) - 1):gsub("%.%.%.$", "") s = s:sub(1, -2) .. "..." tw = gfx.measurestr(s) end
  gfx.x = align == 1 and X(x) + (Z(w) - tw) // 2 or align == 2 and X(x) + Z(w) - tw or X(x)
  gfx.y = Y(y) + (Z(h) - gfx.texth) // 2
  gfx.drawstr(s)
  return tw / S
end
local function over(x, y, w, h) return mx >= x and mx < x + w and my >= y and my < y + h end
local function button(x, y, w, h, s, on, c)
  local hv = over(x, y, w, h)
  round(x, y, w, h, h / 2, on and (c or C.acc) or hv and C.surf2 or C.ctrl)
  if on and hv then round(x, y, w, h, h / 2, 0xffffff, 0.15) end
  text(s, x + 6, y, w - 12, h, 1, on and C.ink or C.txt, 1)
  return hv and click
end

-- Thumbnails: 16 frames in a 4 x 4 sheet. They play while the mouse is over them.
local img = {}
local function thumb(i, x, y, w, h, playing)
  if not img[i] then rect(x, y, w, h, C.well) return end
  local iw, ih = gfx.getimgdim(i)
  local f = playing and math.floor(R.time_precise() * 15) % 16 or 1
  gfx.a = 1 gfx.mode = 0
  gfx.blit(i, 1, 0, f % 4 * iw / 4, f // 4 * ih / 4, iw / 4, ih / 4, X(x), Y(y), X(x + w) - X(x), Y(y + h) - Y(y))
end

local function set_param(tr, fx, p, v, done)
  R.TrackFX_SetParam(tr, fx, p, v)
  if done then R.TrackFX_EndParamEdit(tr, fx, p) end
end
-- Video processors do not report their defaults, so read them from the effect's //@param lines
local defaults = {}
local function default_of(name, param)
  if not defaults[name] then
    local d = {}
    for _, e in ipairs(FX) do if e[2] == name then
      for n, v in (read(VIDEO .. e[1] .. ".eel") or ""):gmatch("//@param %d+:[%w_]+ '([^']+)' (%-?[%d%.]+)") do d[n] = tonumber(v) end
    end end
    defaults[name] = d
  end
  return defaults[name][param]
end

local function control(tr, e, p, x, y, w)
  local _, n = R.TrackFX_GetParamName(tr, e.fx, p)
  local v, lo, hi = R.TrackFX_GetParam(tr, e.fx, p)
  local ch = CHOICES[n] or CHOICES[e.name .. "/" .. n]
  local hv = over(x, y, w, 30)
  if hv then hint = HINT[n] or "Drag to change, double-click to reset, Ctrl-drag for fine steps" end
  local label = n:sub(1, 1):upper() .. n:sub(2)
  text(label, x, y, 104, 30, 1, C.sub)
  local bx, bw = x + 108, w - 108
  if n == "listener" then
    for k = 1, 4 do
      if button(bx + (k - 1) * 40, y + 3, 36, 24, tostring(k), math.floor(v + 0.5) == k) then set_param(tr, e.fx, p, k, true) end
    end
  elseif ch and #ch <= 2 then
    local cw = bw / (#ch + 1)
    for k = 0, #ch do
      if button(bx + k * cw, y + 3, cw - 4, 24, ch[k], math.floor(v + 0.5) == k) then set_param(tr, e.fx, p, k, true) end
    end
  elseif ch then
    round(bx, y + 3, bw, 24, 12, hv and C.surf2 or C.ctrl)
    text(ch[math.floor(v + 0.5)] or "?", bx + 12, y + 3, bw - 36, 24, 1, C.txt)
    col(C.acc) local ax, ay = X(bx + bw - 18), Y(y + 13) gfx.triangle(ax - Z(4), ay, ax + Z(4), ay, ax, ay + Z(5))
    if click and over(bx, y + 3, bw, 24) then
      local m = {} for k = 0, #ch do m[#m + 1] = (math.floor(v + 0.5) == k and "!" or "") .. ch[k] end
      gfx.x, gfx.y = X(bx), Y(y + 29)
      local r = gfx.showmenu(table.concat(m, "|"))
      if r > 0 then set_param(tr, e.fx, p, r - 1, true) end
      last_cap = 0
    end
  else
    local key = e.guid .. p
    local sw = bw - 52
    local nv = (v - lo) / (hi - lo)
    if click and over(bx, y, sw, 30) then
      if dbl and default_of(e.name, n) then set_param(tr, e.fx, p, default_of(e.name, n), true)
      else drag = { key = key, x = mx, n = gfx.mouse_cap & 4 == 4 and nv or math.max(0, math.min(1, (mx - bx) / sw)) } end
    end
    if drag and drag.key == key then
      local step = (hi - lo) > 20 and 1 or 0.001
      nv = math.max(0, math.min(1, drag.n + (mx - drag.x) / sw * (gfx.mouse_cap & 4 == 4 and 0.2 or 1)))
      local new = math.floor((lo + nv * (hi - lo)) / step + 0.5) * step
      if not down then set_param(tr, e.fx, p, new, true) drag = nil elseif new ~= v then set_param(tr, e.fx, p, new) end
      v = new
    end
    round(bx, y + 12, sw, 6, 3, C.well)
    local zero = lo < 0 and (0 - lo) / (hi - lo) or 0
    local a, b = math.min(zero, nv) * sw, math.max(zero, nv) * sw
    if b - a > 1 then round(bx + a, y + 12, b - a, 6, 3, C.acc) end
    round(bx + nv * (sw - 14), y + 8, 14, 14, 7, 0xffffff)
    text(((hi - lo) > 20 and "%.0f" or "%.2f"):format(v), bx + bw - 46, y, 46, 30, 1, C.txt, 2)
  end
end

local scroll = 0
local function panel(tr)
  local x, y, w = 664, 66, 324
  round(x, y, w, H - y - 40, 9, C.surf)
  if not tr then
    text("No track selected", x + 14, y + 12, w - 28, 26, 3, C.txt)
    text("Select your video track in REAPER.", x + 14, y + 44, w - 28, 22, 1, C.sub)
    return
  end
  text("On " .. track_name(tr), x + 14, y + 8, w - 28, 28, 3, C.txt)
  local list = effects_on(tr)
  if #list == 0 then
    text("Click an effect to add it to this track.", x + 14, y + 42, w - 28, 22, 1, C.sub)
    text("A track with no video of its own", x + 14, y + 70, w - 28, 22, 1, C.sub)
    text("applies the effect to every track below it.", x + 14, y + 90, w - 28, 22, 1, C.sub)
    return
  end
  local open = nil
  for _, e in ipairs(list) do if e.guid == open_guid then open = e end end
  if not open then open = list[#list] open_guid = open.guid end
  -- effects of the chain, top to bottom, then the controls of the open one
  local cy, rows = y + 42, math.min(#list, 5)
  scroll = math.max(0, math.min(scroll, #list - rows))
  if over(x, cy, w, rows * 34) and wheel ~= 0 then scroll = math.max(0, math.min(scroll - wheel, #list - rows)) end
  for k = 1, rows do
    local e = list[k + scroll]
    local on, hv = R.TrackFX_GetEnabled(tr, e.fx), over(x + 10, cy, w - 20, 30)
    local is = e.guid == open_guid
    round(x + 10, cy, w - 20, 30, 8, is and C.surf2 or hv and C.ctrl or C.surf)
    round(x + 20, cy + 9, 12, 12, 6, on and C.acc or C.line)
    text(e.name, x + 42, cy, 150, 30, 2, on and C.txt or C.sub)
    local on_dot, on_x = over(x + 12, cy, 28, 30), over(x + w - 44, cy, 32, 30)
    if hv or is then text("×", x + w - 44, cy, 32, 30, 3, on_x and C.red or C.sub, 1) end
    if on_dot then hint = on and "Switch this effect off" or "Switch this effect on" elseif on_x then hint = "Remove this effect" elseif hv then hint = "Show the controls of " .. e.name end
    if hv and click then
      if on_dot then R.TrackFX_SetEnabled(tr, e.fx, not on)
      elseif on_x then
        R.Undo_BeginBlock() R.TrackFX_Delete(tr, e.fx) R.Undo_EndBlock("Visual Maker: remove " .. e.name, 2)
        click = false return
      else open_guid = e.guid end
    end
    cy = cy + 34
  end
  rect(x + 14, cy + 6, w - 28, 1, C.line)
  cy = cy + 14
  local n = R.TrackFX_GetNumParams(tr, open.fx)
  for p = 0, n - 1 do
    local _, nm = R.TrackFX_GetParamName(tr, open.fx, p)
    if default_of(open.name, nm) and cy + 30 <= H - 44 then control(tr, open, p, x + 14, cy, w - 28) cy = cy + 32 end
  end
end

local function draw()
  col(C.bg) gfx.rect(0, 0, gfx.w, gfx.h, 1)
  fonts()
  hint = ""
  local tr = sel_track()
  local lis = any_listener()
  -- header
  round(12, 10, W - 24, 46, 9, C.surf)
  round(20, 18, 152, 30, 15, C.acc) text("VISUAL MAKER", 20, 18, 152, 30, 2, C.ink, 1)
  if lis then
    text("Listening to " .. track_name(lis), 190, 10, 400, 46, 1, C.sub)
    if tr and not find_listener(tr) then
      if button(W - 216, 19, 192, 28, "Listen to selected track", false) then add_listener() end
      if over(W - 216, 19, 192, 28) then hint = "Adds another Visual Maker. Give it its own listener number, 1 to 4, in its window" end
    end
  else
    text("First step: select the track with your music", 190, 10, 500, 46, 1, C.amber)
    if button(W - 216, 19, 192, 28, "Listen to selected track", true) then add_listener() end
  end
  -- effects
  local tw, th = 206, 116
  for i, e in ipairs(FX) do
    local x, y = 12 + (i - 1) % 3 * (tw + 10), 66 + (i - 1) // 3 * (th + 26)
    local hv = over(x, y, tw, th + 22)
    if hv then round(x - 3, y - 3, tw + 6, th + 28, 6, C.surf2) end
    thumb(i, x, y, tw, th, hv)
    text(e[2], x + 3, y + th + 1, tw - 6, 22, 2, C.txt)
    if hv then
      hint = e[3] .. (tr and ". Click to add it to " .. track_name(tr) or ". Select a track to add it")
      if click then add_effect(e) end
    end
  end
  panel(tr)
  if message and R.time_precise() - message_t < 4 then text(message, 16, H - 32, W - 32, 24, 1, C.acc)
  else text(hint ~= "" and hint or "Hover an effect to see it move. Click to add it to the selected track", 16, H - 32, W - 32, 24, 1, C.sub) end
end

local KEY = "tRoshanVisualMaker"
local function loop()
  local c = gfx.getchar()
  if c < 0 or c == 27 then
    local d, x, y, w, h = gfx.dock(-1, 0, 0, 0, 0)
    if x then R.SetExtState(KEY, "window", ("%d %d %d %d %d"):format(d, x, y, w, h), true) end
    gfx.quit() return
  end
  if c == 32 then R.Main_OnCommand(40044, 0) end          -- space plays, as everywhere in REAPER
  if c == 26 then R.Main_OnCommand(gfx.mouse_cap & 8 == 8 and 40030 or 40029, 0) end
  S = math.max(math.min(gfx.w / W, gfx.h / H), 0.4)
  OX, OY = (gfx.w - W * S) // 2, 0
  mx, my = (gfx.mouse_x - OX) / S, gfx.mouse_y / S
  down = gfx.mouse_cap & 1 == 1
  click = down and last_cap & 1 == 0
  dbl = false
  if click then local t = R.time_precise() dbl = t - last_click < 0.35 last_click = t end
  last_cap = gfx.mouse_cap
  wheel = gfx.mouse_wheel > 0 and 1 or gfx.mouse_wheel < 0 and -1 or 0 gfx.mouse_wheel = 0
  draw()
  gfx.update()
  R.defer(loop)
end

gfx.ext_retina = 1
local d, x, y, w, h = R.GetExtState(KEY, "window"):match("(%d+) (%-?%d+) (%-?%d+) (%d+) (%d+)")
gfx.init("Visual Maker - Add video effects", tonumber(w) or W, tonumber(h) or H, tonumber(d) or 0, tonumber(x) or 120, tonumber(y) or 90)
for i, e in ipairs(FX) do img[i] = gfx.loadimg(i, VIDEO .. e[1] .. ".jpg") >= 0 end   -- here, not in the loop: REAPER on Linux can refuse later
loop()
