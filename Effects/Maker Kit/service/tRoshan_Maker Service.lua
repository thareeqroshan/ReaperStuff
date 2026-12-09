-- @noindex

-- tRoshan Maker Service
-- One background helper for every Maker: run this one action and every installed Maker's link service starts (the
-- files "tRoshan_<Maker> - Link service.lua" in the Maker folders next to this one). While it runs, Macro Maker and
-- LFO Maker windows can map and link parameters by touch.
--   - The first time you run it by hand, it asks once whether to start with REAPER from then on. After that it says
--     nothing: no windows, no console.
--   - Run it again to stop it, or stop it from any Maker window: stopping one part stops the whole service.
--   - The action "Maker Service - Start with REAPER" turns starting with REAPER on and off later.
-- Each part runs as its own background script (a script can attach only one shared memory at a time, and REAPER drops
-- a shared memory nobody holds, so the parts can't share one script). This one only starts them, watches their toggle
-- state twice a second and stops them together (running a part's action again ends it). It tells a part it was started
-- by the service with the ext state "tRoshanMakers/part" = 1, so the part's action doesn't just start the service.
-- Byte-identical copies ship in each Maker package (source: Effects/Maker Kit/service/, synced by
-- .agents/sync-maker-kit.sh). Maker Bus header 6 = time of the last tick, 7 = owner id (one Maker Service at a time).

local BUS, H_TIME, H_OWNER = "tRoshanMakers", 6, 7
local HERE = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local EFFECTS = HERE:match("^(.*[\\/])[^\\/]+[\\/]$") or HERE
local SEP = package.config:sub(1, 1)

if reaper.set_action_options then reaper.set_action_options(1 | 4) end

-- one at a time: another copy (from another Maker's folder) already does the job
reaper.gmem_attach(BUS)
if reaper.gmem_read(H_OWNER) ~= 0 and math.abs(reaper.time_precise() - reaper.gmem_read(H_TIME)) < 1.0 then
  if reaper.set_action_options then reaper.set_action_options(8) end
  return
end
math.randomseed(math.floor(reaper.time_precise() * 1000) % 2147483647)
local owner = math.random(1, 16777215)
reaper.gmem_write(H_OWNER, owner); reaper.gmem_write(H_TIME, reaper.time_precise())

local okA, A = pcall(dofile, HERE .. "Functions" .. SEP .. "Maker Service autostart.lua")
if not okA or type(A) ~= "table" then A = nil end

-- the parts: one link service per Maker folder, by name
local function find()
  local list, i = {}, 0
  while true do
    local d = reaper.EnumerateSubdirectories(EFFECTS, i)
    if not d then break end
    local j = 0
    while true do
      local f = reaper.EnumerateFiles(EFFECTS .. d, j)
      if not f then break end
      if f:match("^tRoshan_.+ %- Link service%.lua$") then
        list[#list + 1] = { name = f:match("^tRoshan_(.+) %- Link service"), file = f, path = EFFECTS .. d .. SEP .. f }
      end
      j = j + 1
    end
    i = i + 1
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

-- a part's action: the one ReaPack registered, else register it (e.g. a manual install)
local function command(p)
  local c = A and A.command(p.file) or 0
  if c == 0 and reaper.AddRemoveReaScript then c = reaper.AddRemoveReaScript(true, 0, p.path, true) end
  return c or 0
end

local parts = {}
MAKER_SERVICE_PARTS = parts   -- read by the tests
local stopping = false
local function stop_all()
  if stopping then return end
  stopping = true
  for _, p in ipairs(parts) do
    -- running a toggle-style script's action again ends it
    if p.cmd ~= 0 and reaper.GetToggleCommandState(p.cmd) == 1 then reaper.Main_OnCommand(p.cmd, 0) end
  end
  reaper.gmem_attach(BUS)
  if reaper.gmem_read(H_OWNER) == owner then reaper.gmem_write(H_OWNER, 0); reaper.gmem_write(H_TIME, 0) end
  if reaper.set_action_options then reaper.set_action_options(8) end
end
reaper.atexit(stop_all)

local function start_parts()
  for _, info in ipairs(find()) do
    if not MAKER_SERVICE_ONLY or MAKER_SERVICE_ONLY == info.name then   -- tests may run one part
      info.cmd = command(info)
      if info.cmd ~= 0 then
        if reaper.GetToggleCommandState(info.cmd) ~= 1 then
          reaper.SetExtState(BUS, "part", "1", false)
          reaper.Main_OnCommand(info.cmd, 0)
          reaper.DeleteExtState(BUS, "part", false)
        end
        parts[#parts + 1] = info
      end
    end
  end
end

-- start with REAPER: asked once, on the first run by hand (never in the test sandbox); the toggle action shows the state
local function autostart()
  if not A then return end
  local on = A.on()
  if not on and not os.getenv("REAPER_SANDBOX_OUT") and reaper.GetExtState(BUS, "asked_autostart") ~= "1" then
    reaper.SetExtState(BUS, "asked_autostart", "1", true)
    local r = reaper.ShowMessageBox("The Maker Service is running: Macro Maker and LFO Maker can now link parameters by touch.\n\n"
      .. "Start it automatically whenever REAPER starts, so you never have to run it again? It works quietly in the "
      .. "background.\n\n(You can change this later with the action \"" .. A.TOGGLE .. "\".)", "Maker Service", 4)
    if r == 6 then
      local svc = A.command(A.SERVICE)
      local named = svc ~= 0 and reaper.ReverseNamedCommandLookup(svc)
      if named and named ~= "" and A.add(named) then on = true end
    end
  end
  A.show(on)
end

local t_start, t_poll, asked = nil, 0, false
local function step()
  local now = reaper.time_precise()
  reaper.gmem_attach(BUS)
  if reaper.gmem_read(H_OWNER) ~= owner then stop_all(); return end -- another Maker Service took over
  reaper.gmem_write(H_TIME, now)
  if not t_start then
    -- first tick: the action that started this one (e.g. an old "Link service" action) has returned by now
    t_start = now
    start_parts()
    if #parts == 0 then
      stop_all()
      reaper.ShowMessageBox("The Maker Service found no Maker link services next to it.\n\nReinstall Macro Maker or LFO Maker with ReaPack.", "Maker Service", 0)
      return
    end
  elseif now - t_start > 1.0 and now - t_poll > 0.5 then
    t_poll = now
    -- a part ended (Stop in a Maker window, or it couldn't start): the whole service stops, as one
    for _, p in ipairs(parts) do
      if reaper.GetToggleCommandState(p.cmd) ~= 1 then p.ended = true; stop_all(); return end
    end
    if not asked then asked = true; pcall(autostart) end
  end
  reaper.defer(step)
end
reaper.defer(step)
