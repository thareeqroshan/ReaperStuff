-- @noindex
-- reaper-sandbox --script "Effects/Sampler Maker/dev/test_instrument.lua" --shots-dir /tmp/shots
-- Use only inside the disposable sandbox. Mouse coordinates use @gfx logical pixels.
local OUT = assert(os.getenv("REAPER_SANDBOX_OUT"))
local checks, logs = {}, {}

local function log(...)
  local t = {}
  for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end
  logs[#logs + 1] = table.concat(t, " ")
end
local function check(name, ok, detail)
  checks[#checks + 1] = { name = name, ok = not not ok, detail = detail ~= nil and tostring(detail) or "" }
  return ok
end
local function sleep(s)
  local t = reaper.time_precise() + s
  repeat coroutine.yield() until reaper.time_precise() >= t
end
local function wait(fn, timeout)
  local t = reaper.time_precise() + (timeout or 5)
  repeat if fn() then return true end coroutine.yield() until reaper.time_precise() >= t
  return false
end

local shotn = 0
local function shot(name, title)
  shotn = shotn + 1
  local req = OUT .. "/shotreq_" .. shotn .. ".txt"
  local f = assert(io.open(req .. ".tmp", "w"))
  f:write(name .. "\n" .. (title or "*") .. "\n")
  f:close()
  os.rename(req .. ".tmp", req)
  local ack = OUT .. "/shotack_" .. shotn .. ".txt"
  wait(function() return reaper.file_exists(ack) end, 10)
  local a = io.open(ack)
  local s = a and a:read("l") or "no ack"
  if a then a:close() end
  log("shot", name, s)
  return s
end

local function enc(v)
  local t = type(v)
  if t == "table" then
    if #v > 0 or next(v) == nil then
      local p = {} for i, x in ipairs(v) do p[i] = enc(x) end
      return "[" .. table.concat(p, ",") .. "]"
    end
    local p = {}
    for k, x in pairs(v) do p[#p + 1] = enc(tostring(k)) .. ":" .. enc(x) end
    return "{" .. table.concat(p, ",") .. "}"
  elseif t == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end) .. '"'
  elseif t == "boolean" then return tostring(v)
  elseif t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or string.format("%.10g", v)
  end
  return "null"
end

local function finish()
  local f = assert(io.open(OUT .. "/result.tmp", "w"))
  f:write(enc({ checks = checks, log = logs }))
  f:close()
  os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
end

local function main()
    local r = reaper
    sleep(.3)
    r.InsertTrackAtIndex(0,true)
    local t=r.GetTrack(0,0)
    r.SetMediaTrackInfo_Value(t,"I_RECINPUT",6112)
    r.SetMediaTrackInfo_Value(t,"I_RECARM",1)
    r.SetMediaTrackInfo_Value(t,"I_RECMON",1)
    local fx=r.TrackFX_AddByName(t,"JS: tRoshan Scripts/Effects/Sampler Maker/sampler_maker.jsfx",false,-1)
    assert(fx==0, "missing Sampler Maker")
    local file=assert(io.open(reaper.GetResourcePath().."/Effects/PeakProbe.jsfx","w"))
    file:write([[
desc:PeakProbe
options:gmem=SMPeakTest
@init
ext_noinit=1;
@block
gmem[0]=p; gmem[1]+=1; p=0;
@sample
p=max(p,abs(spl0));
]])
    file:close()
    reaper.gmem_attach("SMPeakTest")
    check("Meter",reaper.TrackFX_AddByName(t,"JS: PeakProbe.jsfx",false,-1)>0)
    sleep(.15)
    r.TrackFX_Show(t,0,3)
    sleep(.4)
    local function param(i) return r.TrackFX_GetParam(t,0,i) end
    local function attach() r.gmem_attach("tRoshanSamplerMaker") end
    attach()
    local read,write=r.gmem_read,r.gmem_write
    local function peak()
      r.gmem_attach("SMPeakTest")
      local p=read(0)
      attach()
      return p
    end
    local function mouse(x,y,down)
      write(201,x) write(202,y) write(203,down)
      sleep(.105)
    end
    local function click(x,y) mouse(x,y,1) mouse(x,y,0) end
    local function key(k) write(204,k) sleep(.1) end
    local function midi(vel)
      r.StuffMIDIMessage(0,vel>0 and 144 or 128,62,vel)
      sleep(.11)
    end
    local function expect(name,value,want)
      check(name,value==want,tostring(value).." expected "..tostring(want))
    end
    write(200,param(22))
    sleep(.1)
    expect("One sample",read(210),1)
    expect("Demo root D4",read(219),62)
    shot("sampler-single")
    click(604,710)
    check("Play the keyboard",peak()>.001,peak())
    click(90,88)
    check("Stop kills audio",peak()<1e-10,peak())
    click(630,88)
    expect("Round robin",param(0),1)
    expect("Two recordings",read(210),2)
    shot("sampler-takes")
    midi(127)
    expect("MIDI take 1",read(212),0)
    shot("sampler-first")
    check("MIDI produces audio",peak()>.001,peak())
    midi(0)
    click(720,132)
    expect("Select and audition take 2",read(211),1)
    expect("Preview preserves the turn",read(212),0)
    midi(127)
    expect("MIDI take 2",read(212),1)
    shot("sampler-bank")
    midi(0)
    click(41,88)
    expect("Play wraps to take 1",read(212),0)
    shot("sampler-return")
    key(115)
    expect("Computer S plays take 2",read(212),1)
    click(90,88)
    click(862,88)
    expect("Reverse",read(217),1)
    click(834,30)
    expect("Undo",read(217),0)
    click(890,30)
    expect("Redo",read(217),1)
    click(862,88)
    mouse(38,205,1) mouse(138,205,1) mouse(138,205,0)
    check("Drag trim start",read(214)>1000,read(214))
    shot("sampler-trim")
    click(106,493)
    key(45) key(55) key(13)
    expect("Enter -7 st",read(215),-7)
    r.TrackFX_SetParam(t,0,1,3)
    midi(127)
    shot("sampler-loop")
    midi(0)
    sleep(.2)
    check("Ping pong releases",peak()<1e-10,peak())
    click(407,30)
    expect("Mapping",read(213),1)
    click(209,366)
    expect("Spread velocities",param(0),5)
    midi(32)
    expect("Soft layer",read(212),0)
    midi(0)
    midi(127)
    expect("Loud layer",read(212),1)
    shot("sampler-mapping")
    midi(0)
    click(500,30)
    expect("Modulation",read(213),2)
    shot("sampler-routes")
    mouse(740,214,1) mouse(106,449,1) mouse(106,449,0)
    expect("Drag a source to Tune",read(216),4)
    shot("sampler-mod")
    click(330,30)
    click(525,88)
    expect("Return to Single",param(0),0)
    expect("Bank preserved",read(210),2)
    write(200,0)
end

local c=coroutine.create(main)
local function tick()
 local ok,e=coroutine.resume(c)
 if not ok then check("Script",false,e) end
 if coroutine.status(c)=="dead" then finish() else reaper.defer(tick) end
end
tick()
