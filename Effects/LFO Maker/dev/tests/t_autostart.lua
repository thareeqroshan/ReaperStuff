-- Start with REAPER (Functions/LFO Maker autostart.lua): the first time the link service runs, it asks once whether to
-- start it whenever REAPER starts. Yes adds a marked block to Scripts\__startup.lua (here the sandbox's own, which runs
-- the tests) and keeps every other byte of it; No writes nothing and isn't asked again; the block is never added twice;
-- a missing file is created; the "Start link service with REAPER" action turns it off (the file is exactly as it was)
-- and back on, and shows its state; the block starts the service like a normal start, single-instance guard included.
-- The file is put back at the end (the runner checks that too).
return function(T)
  local TITLE, SEC, KEY = "LFO Maker - start with REAPER", "LFO Maker", "autostart"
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
  -- start the service (its action, or `how`); a question it asks has been answered by the time this returns
  local function start(how)
    if how then how() else reaper.Main_OnCommand(cmd, 0) end
    T.wait(function() return running() and reaper.gmem_read(2) > 0 end, 5)
    T.sleep(1.0)
  end
  local function stop()
    if running() then reaper.Main_OnCommand(cmd, 0) end
    T.wait(function() return not running() end, 3); T.sleep(0.3)
  end
  local function first_run() reaper.DeleteExtState(SEC, KEY, true) end
  local function ext() return reaper.GetExtState(SEC, KEY) end
  local function tstate() return reaper.GetToggleCommandState(tog) end

  -- No
  first_run()
  local n0 = T.dialogs(TITLE)
  T.answer(TITLE, "button:No")
  start()
  T.check("first run: the service asks whether to start with REAPER", T.dialogs(TITLE) == n0 + 1 and running(), T.dialogs(TITLE) - n0)
  T.check("No: __startup.lua is unchanged and the answer is kept", rd() == orig and ext() == "no", ext())
  T.check("the start-with-REAPER action shows off", tstate() == 0, tstate())
  stop(); start()
  T.check("after No it doesn't ask again", T.dialogs(TITLE) == n0 + 1 and running() and rd() == orig, T.dialogs(TITLE) - n0)
  stop()

  -- Yes
  first_run()
  T.answer(TITLE, "button:Yes")
  start()
  local on = rd() or ""
  T.check("Yes: the block is added after the file's own lines, which are kept exactly",
    T.dialogs(TITLE) == n0 + 2 and on:sub(1, #orig) == orig and blocks(on) == 1
    and on:find('reaper.NamedCommandLookup("' .. named .. '")', 1, true) ~= nil, on)
  T.check("Yes is kept and the action shows on", ext() == "yes" and tstate() == 1, ext() .. " " .. tstate())
  stop(); first_run(); start()
  T.check("with the block there it doesn't ask (even with the answer forgotten) and doesn't add it again",
    T.dialogs(TITLE) == n0 + 2 and rd() == on and tstate() == 1, T.dialogs(TITLE) - n0)
  local S = dofile(dir .. "Functions\\LFO Maker autostart.lua")
  T.check("adding it again changes nothing", S.add(named) == true and rd() == on)
  stop()

  -- the block starts the service like a normal start
  local code = on:match("\n(do local c = reaper%.NamedCommandLookup[^\r\n]*)")
  T.check("the block runs the service's action", code ~= nil, on)
  code = code or ""
  local all = T.dialogs("")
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
    not running() and reaper.gmem_read(2) == own2 and T.dialogs("LFO Maker link service") == g0 + 1 and T.dialogs(TITLE) == n0 + 2,
    ("toggle %d, owner %s -> %s"):format(reaper.GetToggleCommandState(cmd), own2, reaper.gmem_read(2)))
  reaper.Main_OnCommand(cmd2, 0)
  T.wait(function() return reaper.GetToggleCommandState(cmd2) ~= 1 end, 3); T.sleep(0.3)
  reaper.AddRemoveReaScript(false, 0, dir .. "Link service copy.lua", true); os.remove(dir .. "Link service copy.lua")

  -- the action turns it off and on
  reaper.Main_OnCommand(tog, 0)
  T.check("the action turns it off: the block is removed, the file is exactly as it was", rd() == orig and tstate() == 0 and ext() == "off",
    ext() .. " " .. tstate())
  reaper.Main_OnCommand(tog, 0)
  T.check("and back on: the same block, once", rd() == on and tstate() == 1 and ext() == "yes", ext() .. " " .. tstate())
  reaper.Main_OnCommand(tog, 0)
  T.check("and off again", rd() == orig and tstate() == 0)

  -- a missing __startup.lua is created
  os.remove(T.STARTUP)
  first_run()
  T.answer(TITLE, "button:Yes")
  start()
  local s = rd()
  T.check("Yes without a __startup.lua creates it with just the block",
    s ~= nil and s:sub(1, #BEGIN) == BEGIN and blocks(s) == 1 and s:find(named, 1, true) ~= nil and T.dialogs(TITLE) == n0 + 3, s)
  stop()
  reaper.Main_OnCommand(tog, 0)
  T.check("turned off, nothing of it is left", rd() == "" and tstate() == 0, rd())

  local f = assert(io.open(T.STARTUP, "wb")); f:write(orig); f:close()
  T.check("the sandbox's __startup.lua is back", rd() == orig)
  reaper.DeleteExtState(SEC, KEY, true)
end
