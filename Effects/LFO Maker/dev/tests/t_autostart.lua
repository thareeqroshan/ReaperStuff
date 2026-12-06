-- Start with REAPER is opt-in (Functions/LFO Maker autostart.lua): the link service never asks and never writes
-- Scripts\__startup.lua (here the sandbox's own, which runs the tests). The "Start link service with REAPER" action adds
-- a marked block after the file's own lines (kept byte for byte), removes it again (the file exactly as it was), never
-- adds it twice, creates a missing file, and shows its state; the service shows that state too. The block starts the
-- service like a normal start, single-instance guard included. The file is put back at the end (the runner checks too).
return function(T)
  local BEGIN = "-- LFO Maker: start the link service with REAPER"
  local function rd() local f = io.open(T.STARTUP, "rb"); if not f then return nil end local s = f:read("a"); f:close(); return s end
  local function blocks(s)
    local n, i = 0, 1
    while true do local a = (s or ""):find(BEGIN, i, true); if not a then return n end n = n + 1; i = a + 1 end
  end
  local orig = assert(rd(), "the sandbox's __startup.lua")
  local dir = T.SERVICE:match("^(.*\\)")
  local cmd = reaper.AddRemoveReaScript(true, 0, T.SERVICE, true)
  local tog = reaper.AddRemoveReaScript(true, 0, T.TOGGLE, true)
  T.check("the service and the start-with-REAPER action are registered", cmd ~= 0 and tog ~= 0, cmd .. " " .. tog)
  local named = "_" .. reaper.ReverseNamedCommandLookup(cmd)
  reaper.gmem_attach("WhooshLFOLink")
  local function running() return reaper.GetToggleCommandState(cmd) == 1 end
  local function start(how) -- start the service (its action, or `how`)
    if how then how() else reaper.Main_OnCommand(cmd, 0) end
    T.wait(function() return running() and reaper.gmem_read(2) > 0 end, 5)
    T.sleep(1.0)
  end
  local function stop()
    if running() then reaper.Main_OnCommand(cmd, 0) end
    T.wait(function() return not running() end, 3); T.sleep(0.3)
  end
  local function tstate() return reaper.GetToggleCommandState(tog) end

  -- the service never asks and never writes the startup file
  local all = T.dialogs("")
  start()
  T.check("the service starts without a question and leaves __startup.lua alone", running() and T.dialogs("") == all and rd() == orig,
    ("running %s, dialogs %d"):format(running(), T.dialogs("") - all))
  T.check("it shows the start-with-REAPER action as off", tstate() == 0, tstate())
  stop()

  -- the opt-in action
  reaper.Main_OnCommand(tog, 0)
  local on = rd() or ""
  T.check("the action adds the block after the file's own lines, which are kept exactly",
    on:sub(1, #orig) == orig and blocks(on) == 1 and on:find('reaper.NamedCommandLookup("' .. named .. '")', 1, true) ~= nil, on)
  T.check("and shows on", tstate() == 1, tstate())
  local S = dofile(dir .. "Functions\\LFO Maker autostart.lua")
  T.check("adding it again changes nothing", S.add(named) == true and rd() == on)
  start()
  T.check("with it on, the service starts without a question and doesn't change the file", T.dialogs("") == all and rd() == on and tstate() == 1)
  stop()

  -- the block starts the service like a normal start
  local code = on:match("\n(do local c = reaper%.NamedCommandLookup[^\r\n]*)")
  T.check("the block runs the service's action", code ~= nil, on)
  code = code or ""
  start(function() assert(load(code))() end)
  local own, hb = reaper.gmem_read(2), reaper.gmem_read(0)
  T.sleep(0.3)
  T.check("the block starts the service", running() and own > 0 and reaper.gmem_read(0) ~= hb and T.dialogs("") == all,
    ("owner %s, dialogs %d"):format(own, T.dialogs("") - all))
  assert(load(code))(); T.sleep(1.0)
  T.check("running the block again leaves the running service alone", running() and reaper.gmem_read(2) == own)
  stop()
  -- another copy of the service runs (as a hand-installed one would): started by the block, this one refuses
  local src = assert(io.open(T.SERVICE, "rb")); local body = src:read("a"); src:close()
  local cp = assert(io.open(dir .. "Link service copy.lua", "wb")); cp:write(body); cp:close()
  local cmd2 = reaper.AddRemoveReaScript(true, 0, dir .. "Link service copy.lua", true)
  reaper.Main_OnCommand(cmd2, 0)
  T.wait(function() return reaper.GetToggleCommandState(cmd2) == 1 and reaper.gmem_read(2) > 0 end, 5); T.sleep(0.5)
  local own2, g0 = reaper.gmem_read(2), T.dialogs("LFO Maker link service")
  T.answer("LFO Maker link service", "button:OK")
  assert(load(code))()
  T.sleep(2.0)
  T.check("started by the block while another copy runs, it stops with the single-instance message",
    not running() and reaper.gmem_read(2) == own2 and T.dialogs("LFO Maker link service") == g0 + 1,
    ("toggle %d, owner %s -> %s"):format(reaper.GetToggleCommandState(cmd), own2, reaper.gmem_read(2)))
  reaper.Main_OnCommand(cmd2, 0)
  T.wait(function() return reaper.GetToggleCommandState(cmd2) ~= 1 end, 3); T.sleep(0.3)
  reaper.AddRemoveReaScript(false, 0, dir .. "Link service copy.lua", true); os.remove(dir .. "Link service copy.lua")

  -- off and on again
  reaper.Main_OnCommand(tog, 0)
  T.check("the action turns it off: the block is removed, the file is exactly as it was", rd() == orig and tstate() == 0, tstate())
  start()
  T.check("with it off the service shows the action as off", tstate() == 0 and rd() == orig, tstate())
  stop()
  reaper.Main_OnCommand(tog, 0)
  T.check("and back on: the same block, once", rd() == on and tstate() == 1, tstate())
  reaper.Main_OnCommand(tog, 0)
  T.check("and off again", rd() == orig and tstate() == 0)

  -- a missing __startup.lua is created
  os.remove(T.STARTUP)
  reaper.Main_OnCommand(tog, 0)
  local s = rd()
  T.check("without a __startup.lua the action creates it with just the block",
    s ~= nil and s:sub(1, #BEGIN) == BEGIN and blocks(s) == 1 and s:find(named, 1, true) ~= nil and tstate() == 1, s)
  reaper.Main_OnCommand(tog, 0)
  T.check("turned off, nothing of it is left", rd() == "" and tstate() == 0, rd())

  local f = assert(io.open(T.STARTUP, "wb")); f:write(orig); f:close()
  T.check("the sandbox's __startup.lua is back", rd() == orig)
end
