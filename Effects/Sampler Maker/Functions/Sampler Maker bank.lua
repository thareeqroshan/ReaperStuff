-- @noindex
-- Sampler Maker's web instrument, version 1. The JSFX recalls samples by
-- path, so the original, unprocessed audio goes in the project's media folder.
local M = {}
local function check(ok, text)
  if not ok then error(text or "Invalid or damaged Sampler Maker instrument.", 0) end
end

-- Parse the small UTF-8 snapshot without evaluating any code from the file.
-- The web writer uses finite numbers, booleans, strings, arrays and objects.
local array = {}
local function json(text)
  local pos = 1
  local function ws()
    pos = text:find("[^ \t\r\n]", pos) or #text + 1
    return text:sub(pos, pos)
  end
  local function take(c)
    check(ws() == c)
    pos = pos + 1
  end
  local function hex()
    local h = text:sub(pos, pos + 3)
    check(h:match("^%x%x%x%x$"))
    pos = pos + 4
    return tonumber(h, 16)
  end
  local escapes = {['"']='"', ['\\']='\\', ['/']='/', b='\b', f='\f', n='\n', r='\r', t='\t'}
  local function quoted()
    take('"')
    local out = {}
    while true do
      local at = text:find('["\\%z\1-\31]', pos)
      check(at)
      out[#out + 1] = text:sub(pos, at - 1)
      pos = at + 1
      local c = text:sub(at, at)
      if c == '"' then return table.concat(out) end
      check(c == '\\')
      local e = text:sub(pos, pos)
      pos = pos + 1
      if e == 'u' then
        local n = hex()
        if n >= 0xd800 and n <= 0xdbff then
          check(text:sub(pos, pos + 1) == "\\u")
          pos = pos + 2
          local low = hex()
          check(low >= 0xdc00 and low <= 0xdfff)
          n = 0x10000 + (n - 0xd800) * 1024 + low - 0xdc00
        end
        check(n < 0xd800 or n > 0xdfff)
        out[#out + 1] = utf8.char(n)
      else
        check(escapes[e])
        out[#out + 1] = escapes[e]
      end
    end
  end
  local function value(depth)
    check(depth < 16)
    local c = ws()
    if c == '"' then return quoted() end
    if c == '{' or c == '[' then
      local object = c == '{'
      local close = object and '}' or ']'
      local t = object and {} or setmetatable({}, array)
      pos = pos + 1
      if ws() ~= close then
        while true do
          local key = #t + 1
          if object then key = quoted(); take(':'); check(t[key] == nil) end
          t[key] = value(depth + 1)
          if ws() == close then break end
          take(',')
        end
      end
      take(close)
      return t
    end
    if text:sub(pos, pos + 3) == 'true' then pos = pos + 4; return true end
    if text:sub(pos, pos + 4) == 'false' then pos = pos + 5; return false end
    local token = text:match("^%-?%d+%.?%d*[eE]?[+-]?%d*", pos)
    local number = token and tonumber(token)
    check(number and not token:match("^%-?0%d") and not token:match("%.[^%d]") and not token:match("%.$"))
    pos = pos + #token
    return number
  end
  check(utf8.len(text))
  local result = value(0)
  check(ws() == '')
  return result
end

local function crc32(bytes, progress)
  local tab = {}
  for i = 0, 255 do
    local x = i
    for _ = 1, 8 do x = (x >> 1) ~ ((x & 1) == 1 and 0xedb88320 or 0) end
    tab[i] = x
  end
  local n = 0xffffffff
  for start = 17, #bytes, 131072 do
    for i = start, math.min(#bytes, start + 131071) do
      n = (n >> 8) ~ tab[(n ~ bytes:byte(i)) & 255]
    end
    if progress then progress(.5 * start / #bytes) end
  end
  return n ~ 0xffffffff
end

local function num(n, lo, hi)
  check(type(n) == "number" and n >= lo and n <= hi)
  return n
end
local function int(n, lo, hi)
  check(num(n, lo, hi) % 1 == 0)
  return n
end
local function flag(value)
  check(type(value) == "boolean")
  return value and 1 or 0
end
local function enum(value, choices)
  for i, v in ipairs(choices) do if v == value then return i - 1 end end
  check(false, "Unsupported instrument setting.")
end

local function settings(state)
  local a, m, map = state.amp, state.modulation, state.mapping
  check(a and m and map and getmetatable(m.routes) == array and #m.routes <= 12)
  local scalars = {
    enum(map.mode, {"single","rr","shuffle","random","stack","velocity","keys"}),
    enum(state.mode, {"one","gate","loop","ping"}), flag(map.noRepeat),
    int(a.attack, 0, 3000), int(a.decay, 0, 4000), int(a.sustain, 0, 100),
    int(a.release, 0, 5000), 2 ^ enum(a.poly, {1,2,4,8,16}), int(a.glide, 0, 2000),
    int(state.velocity, 1, 127), int(state.octave, -4, 4), num(m.macro1, 0, 100), num(m.macro2, 0, 100),
    num(m.attack, 0, 2000), num(m.decay, 0, 4000), num(m.sustain, 0, 100), num(m.release, 0, 4000),
    num(m.amount, -100, 100), enum(m.shape, {"sine","triangle","square","sawtooth"}),
    flag(m.sync), num(m.rate, .05, 20), enum(m.division, {"1/1","1/2","1/4","1/8","1/8T","1/16","1/32"}),
  }
  local matrix, seen = {}, {}
  for i, route in ipairs(m.routes) do
    local src = enum(route.src, {"lfo","env","velocity","key","random","macro1","macro2"})
    local dest = enum(route.dest, {"tune","gain","pan","cutoff","reso","drive"})
    local key = src * 8 + dest
    check(not seen[key])
    seen[key] = true
    matrix[i] = {src, dest, num(route.depth, -100, 100), 0}
  end
  return {scalars = scalars, matrix = matrix, selected = int(state.index, 0, #state.bank - 1)}
end

local function slot(s)
  check(type(s.name) == "string" and #s.name <= 4096 and s.audio.sampleRate == 48000)
  local n = int(s.audio.length, 240, 60 * 48000)
  local channels = int(s.audio.numberOfChannels, 1, 2)
  check(getmetatable(s.markers) == array and #s.markers <= 15)
  local out = {
    name = s.name, frames = n, channels = channels, normalized = flag(s.normalized) == 1,
    [0] = int(s.root, 0, 127), num(s.tune, -24, 24), num(s.gain, -48, 12), num(s.pan, -100, 100),
    int(s.lo, 0, 127), int(s.hi, s.lo, 127), int(s.vLo, 1, 127), int(s.vHi, s.vLo, 127),
    int(s.group, 1, 16), int(s.choke, 0, 16), int(s.loopStart, s.start, s["end"] - 2),
    int(s.loopEnd, s.loopStart + 2, s["end"]), num(s.cutoff, 30, 20000), num(s.reso, 0, 100),
    num(s.drive, 0, 100), enum(s.filter, {"lowpass","highpass","bandpass","notch"}),
    [20] = int(s.start, 0, n - 2), [21] = int(s["end"], s.start + 2, n), [22] = flag(s.reverse),
    [23] = num(s.attack, 0, 2000), [24] = num(s.release, 0, 2000),
    [25] = num(s.fadeInCurve, .1, 5), [26] = num(s.fadeOutCurve, .1, 5),
    [27] = num(s.crossfade, 0, 500), [29] = #s.markers,
  }
  local last = -1
  for i, frame in ipairs(s.markers) do
    last = int(frame, last + 1, n)
    out[29 + i] = last
  end
  return out
end

function M.decode(bytes, progress)
  check(#bytes > 16)
  local tag, version, length, crc = string.unpack("<c4I4I4I4", bytes)
  check(tag == "SMKT" and version == 1, "Choose a version 1 Sampler Maker instrument (.smkit).")
  check(length <= 524288 and length + 16 < #bytes and crc32(bytes, progress) == crc)
  local state = json(bytes:sub(17, 16 + length))
  check(getmetatable(state.bank) == array and #state.bank >= 1 and #state.bank <= 16)
  local entries = settings(state)
  local pos, total = 17 + length, 0
  for i, s in ipairs(state.bank) do
    local e = slot(s)
    e.offset = pos
    pos = pos + 4 * e.channels * e.frames
    total = total + e.frames
    entries[i] = e
  end
  check(total <= 160 * 48000 and pos == #bytes + 1)
  return entries
end

-- Convert planar floats to interleaved WAVE_FORMAT_IEEE_FLOAT. Keep trims,
-- fades, gain and reversal editable. Measure normalization on the trim only.
local function write_audio(file, bytes, e, progress)
  local n, ch, start = e.frames, e.channels, e.offset
  local size = n * ch * 4
  assert(file:write(string.pack("<c4I4c8I4I2I2I4I4I2I2c4I4",
    "RIFF", 36 + size, "WAVEfmt ", 16, 3, ch, 48000, 48000 * ch * 4, ch * 4, 32, "data", size)))
  local block, peak = {}, 0
  for i = 0, n - 1 do
    if progress and i % 16384 == 0 then progress(.5 + .5 * (start + i * ch * 4) / #bytes) end
    local pos = start + i * 4
    local l = string.unpack("<f", bytes, pos)
    local r = ch == 2 and string.unpack("<f", bytes, pos + 4 * n) or 0
    check(math.abs(l) < math.huge and math.abs(r) < math.huge)
    if e.normalized and i >= e[20] and i < e[21] then peak = math.max(peak, math.abs(l), math.abs(r)) end
    if ch == 2 then
      block[#block + 1] = string.pack("<ff", l, r)
      if #block == 4096 or i == n - 1 then
        assert(file:write(table.concat(block)))
        block = {}
      end
    end
  end
  if ch == 1 then assert(file:write(bytes:sub(start, start + size - 1))) end
  e[28] = e.normalized and (peak > 0 and math.min(1000, .94406 / peak) or 1) or 0
end

function M.open(path, progress)
  local file = assert(io.open(path, "rb"))
  local length = file:seek("end")
  local bytes
  if length and length > 16 and length <= 16 + 524288 + 160 * 48000 * 8 and file:seek("set") then
    bytes = file:read(length)
  end
  file:close()
  check(bytes and #bytes == length)
  local entries = M.decode(bytes, progress)
  local media = reaper.GetProjectPathEx(0)
  check(media and media ~= "", "Set a writable media directory for this project.")
  local dir = media .. "/Sampler Maker/" .. reaper.genGuid():gsub("[^%x]", "")
  reaper.RecursiveCreateDirectory(dir, 0)
  local created, used = {}, {}
  local ok, err = pcall(function()
    for i, entry in ipairs(entries) do
      local name = entry.name:gsub("%.[^%.]+$", ""):gsub('[%c/\\:*?"<>|]', '_')
      name = name:sub(1, (utf8.offset(name, 37) or (#name + 1)) - 1)
      name = name:gsub("[%. ]+$", "")
      local stem = name:lower():match("^[^.]+") or ""
      if stem == "" or stem == "con" or stem == "prn" or stem == "aux" or stem == "nul"
        or stem:match("^com%d$") or stem:match("^lpt%d$") then name = "Sample " .. i end
      local candidate = name
      for n = 2, 17 do
        if not used[candidate:lower()] then break end
        candidate = name .. " " .. n
      end
      used[candidate:lower()] = true
      entry.path = dir .. "/" .. candidate .. ".wav"
      check(#entry.path <= 959, "The project media path is too long.")
      check(not reaper.file_exists(entry.path), "Sample already exists.")
      local wav = assert(io.open(entry.path, "wb"))
      created[#created + 1] = entry.path
      local wrote, why = pcall(write_audio, wav, bytes, entry, progress)
      local closed = wav:close()
      check(wrote and closed, why or "Could not write imported audio.")
    end
  end)
  if not ok then
    for _, filename in ipairs(created) do os.remove(filename) end
    error(err, 0)
  end
  return entries
end

return M
