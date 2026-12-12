-- @noindex
-- Run in a disposable REAPER instance only:
-- reaper-sandbox --script "Effects/Sampler Maker/dev/test_loader.lua"
local out = assert(os.getenv("REAPER_SANDBOX_OUT"))
local r = reaper
local package_path = "/tRoshan Scripts/Effects/Sampler Maker/"
local scripts = r.GetResourcePath() .. "/Scripts" .. package_path
local media = r.GetResourcePath() .. "/Effects" .. package_path
local checks, errors = {}, {}
local function check(name, ok, detail)
  checks[#checks + 1] = {name = name, ok = not not ok, detail = tostring(detail or "")}
  return ok
end
local function wait(test, seconds)
  local deadline = r.time_precise() + (seconds or 4)
  repeat
    if test() then return true end
    coroutine.yield()
  until r.time_precise() > deadline
end
local function sleep(seconds)
  local until_time = r.time_precise() + seconds
  wait(function() return r.time_precise() >= until_time end)
end
local function write(path, data)
  local file = assert(io.open(path, "wb"))
  assert(file:write(data))
  assert(file:close())
end

-- SMKT v1 fixture with distinct left and right channel values, independently
-- checksummed with zlib.crc32(snapshot_utf8 + planar_float32_pcm).
local json = [=[{"bank":[{"name":"Å glass.wav","audio":{"sampleRate":48000,"numberOfChannels":2,"length":2400},"root":60,"start":24,"end":2300,"reverse":true,"loopStart":480,"loopEnd":1920,"markers":[650,1100],"tune":0,"gain":0,"pan":0,"cutoff":7300,"reso":0,"drive":0,"attack":1,"release":5,"filter":"lowpass","normalized":true,"fadeInCurve":1,"fadeOutCurve":1,"crossfade":0,"lo":0,"hi":127,"vLo":1,"vHi":127,"group":1,"choke":0}],"index":0,"mode":"ping","mapping":{"mode":"stack","noRepeat":true},"amp":{"attack":0,"decay":311,"sustain":100,"release":45,"poly":16,"glide":0},"modulation":{"shape":"sine","sync":false,"division":"1/4","attack":10,"decay":220,"sustain":45,"release":240,"amount":0,"rate":1.5,"bpm":120,"macro1":50,"macro2":0,"routes":[{"src":"lfo","dest":"pan","depth":0},{"src":"macro1","dest":"cutoff","depth":-70},{"src":"macro2","dest":"drive","depth":50}]},"velocity":127,"octave":0}]=]
local checksum = 0xb7532fd7
local kit = string.pack("<c4I4I4I4", "SMKT", 1, #json, checksum) .. json ..
  string.rep(string.pack("<f", .125), 2400) .. string.rep(string.pack("<f", -.5), 2400)

local function main()
  sleep(.35)
  local loader = dofile(scripts .. "Functions/Sampler Maker loader.lua")
  local parser = dofile(scripts .. "Functions/Sampler Maker bank.lua")
  local entries = parser.decode(kit)
  check("Web routing, ping pong and modulation", entries.scalars[1] == 4 and entries.scalars[2] == 3
    and entries.matrix[2][3] == -70 and entries.scalars[12] == 50)
  check("Reject truncated file", not pcall(parser.decode, kit:sub(1, -3)))
  check("Reject corrupt checksum", not pcall(parser.decode, kit:sub(1, -2) .. "!"))
  write(out .. "/test.smkit", kit)
  entries = parser.open(out .. "/test.smkit")
  local e = entries[1]
  local file = assert(io.open(e.path, "rb"))
  local raw = file:read("a")
  file:close()
  local left, right = string.unpack("<ff", raw, 45)
  check("Interleave stereo without baking trim, reverse or gain", #raw == 44 + 2400 * 8 and left == .125 and right == -.5)
  check("Recompute normalized gain", math.abs(e[28] - .94406 / .5) < 1e-6)

  local sample = media .. "glass-d4.wav"
  r.InsertMedia(sample, 1)
  local item = assert(r.GetSelectedMediaItem(0, 0), "Cannot insert audio")
  local take = r.GetActiveTake(item)
  r.SetMediaItemInfo_Value(item, "D_LENGTH", .25)
  r.SetMediaItemTakeInfo_Value(take, "D_STARTOFFS", .1)
  r.SetMediaItemTakeInfo_Value(take, "D_PITCH", -3)
  r.SetMediaItemTakeInfo_Value(take, "D_PAN", .5)
  r.SetMediaItemInfo_Value(item, "D_VOL", .5)
  local clip = loader.timeline()[1]
  check("Timeline trim in source frames", clip[20] == 4800 and clip[21] == 16800)
  check("Timeline pan, gain and tuning", clip[3] == 50 and math.abs(clip[2] + 6.0206) < .001 and clip[1] == -3)

  r.gmem_attach("tRoshanSamplerMaker")
  local read = r.gmem_read
  r.ShowMessageBox = function(text) errors[#errors + 1] = text; return 0 end
  local function action(label, command, count)
    local previous = read(4)
    dofile(scripts .. "tRoshan_Sampler Maker - " .. label .. ".lua")
    wait(function() return #errors > 0 or read(4) ~= previous end, 7)
    sleep(.15)
    assert(#errors == 0, table.concat(errors, "\n"))
    assert(read(4) ~= previous and read(4) == read(0) and read(5) == 0, "No positive acknowledgement")
    check(label, read(2) == command and read(3) == count, read(2))
  end
  action("Create from selection", 1, 1)
  local tr = r.GetTrack(0, 1)
  check("Created a monitored MIDI instrument", r.GetMediaTrackInfo_Value(tr, "I_RECARM") == 1
    and r.GetMediaTrackInfo_Value(tr, "I_RECMON") == 1)
  check("Targeted instance ID", read(1) > 0 and read(1) == r.TrackFX_GetParam(tr, 0, 22), read(1))
  check("Selection transfer", read(1024 + 20) == 4800 and read(1024 + 21) == 16800)
  action("Load selection into sampler", 2, 1)
  check("Appended on same FX", r.TrackFX_GetCount(tr) == 1 and r.CountTracks(0) == 2)
  -- A short region from a long source should import only the requested
  -- frames (including their true source rate), not an entire minute of PCM.
  local long = out .. "/long.wav"
  local size = 62 * 8000 * 2
  write(long, string.pack("<c4I4c8I4I2I2I4I4I2I2c4I4", "RIFF", 36 + size,
    "WAVEfmt ", 16, 1, 1, 8000, 16000, 2, 16, "data", size) .. string.rep("\0", size))
  local region = r.AddMediaItemToTrack(r.GetTrack(0, 0))
  r.SetMediaItemInfo_Value(region, "D_LENGTH", .25)
  local source = r.AddTakeToMediaItem(region)
  r.SetMediaItemTake_Source(source, assert(r.PCM_Source_CreateFromFile(long)))
  r.SetMediaItemTakeInfo_Value(source, "D_STARTOFFS", 61)
  r.SelectAllMediaItems(0, false)
  r.SetMediaItemSelected(region, true)
  action("Load selection into sampler", 2, 1)
  check("Import only selected range", read(1024 + 45) == 61 * 8000 and read(1024 + 46) == 2000)

  -- Exercise the actual picker action, replacing only the native file chooser.
  r.JS_Dialog_BrowseForOpenFiles = function() return 1, media .. "\0glass-d4.wav\0glass-accent.wav\0" end
  action("Load files or instrument", 2, 2)
  r.JS_Dialog_BrowseForOpenFiles = nil
  r.GetUserFileNameForRead = function() return true, out .. "/test.smkit" end
  action("Load files or instrument", 3, 1)
  check("Restored reversed bank with trim, markers and filter", read(1024 + 22) == 1 and read(1024 + 20) == 24
    and read(1024 + 30) == 650 and read(1024 + 31) == 1100 and read(1024 + 12) == 7300)
  check("JSFX applied the snapshot", r.TrackFX_GetParam(tr, 0, 0) == 4 and r.TrackFX_GetParam(tr, 0, 1) == 3
    and r.TrackFX_GetParam(tr, 0, 4) == 311 and r.TrackFX_GetParam(tr, 0, 11) == 50)
  local seq = read(0)
  write(out .. "/test.smkit", "bad")
  dofile(scripts .. "tRoshan_Sampler Maker - Load files or instrument.lua")
  sleep(.2)
  check("Reject broken bank before sending", #errors == 1 and read(0) == seq)
  -- Check audio after the JSFX, including a save / reopen cycle. The test
  -- material is constant within the sustained loop, so neither the initial
  -- filter transient nor the envelope tails should reach this measurement.
  write(r.GetResourcePath() .. "/Effects/SamplerLoaderProbe.jsfx", [[
desc:SamplerLoaderProbe
options:gmem=SamplerLoaderProbe
@block
gmem[0] = l; gmem[1] = r;
@sample
l = spl0; r = spl1;
]])
  assert(r.TrackFX_AddByName(tr, "JS:SamplerLoaderProbe.jsfx", false, -1) == 1)
  r.gmem_attach("SamplerLoaderProbe")
  local function listen(label)
    r.StuffMIDIMessage(0, 144, 60, 127)
    sleep(.6)
    local l, right = read(0), read(1)
    check(label, math.abs(l - .236015) < .001 and math.abs(right + .94406) < .001, l .. " / " .. right)
    r.StuffMIDIMessage(0, 128, 60, 0)
    sleep(.22)
    check("Note-off releases preview", math.abs(read(0)) + math.abs(read(1)) < .0001)
  end
  listen("JSFX plays normalized stereo")
  local path = out .. "/recall.rpp"
  r.Main_SaveProjectEx(0, path, 0)
  r.Main_OnCommand(40859, 0)
  sleep(.3)
  r.Main_openProject("noprompt:" .. path)
  sleep(.6)
  tr = assert(r.GetTrack(0, 1))
  check("Project restored routing", r.TrackFX_GetParam(tr, 0, 0) == 4 and r.TrackFX_GetParam(tr, 0, 1) == 3)
  listen("Project restored normalized stereo")
end

local function quote(s)
  return '"' .. s:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
end
local co = coroutine.create(main)
local function tick()
  local ok, err = coroutine.resume(co)
  if not ok then check("Loader", false, err) end
  if coroutine.status(co) ~= "dead" then return r.defer(tick) end
  local rows = {}
  for i, t in ipairs(checks) do
    rows[i] = '{"name":' .. quote(t.name) .. ',"ok":' .. tostring(t.ok) .. ',"detail":' .. quote(t.detail) .. '}'
  end
  write(out .. "/result.tmp", '{"checks":[' .. table.concat(rows, ",") .. '],"log":[]}')
  os.rename(out .. "/result.tmp", out .. "/result.json")
end
tick()
