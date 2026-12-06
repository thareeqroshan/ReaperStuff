-- Envelope presets: save / load / delete through the window menu and the link service's library file.
return function(T)
  local path = T.SERVICE
  local cmd = reaper.AddRemoveReaScript(true, 0, path, true)
  T.check("service registered", cmd ~= 0, cmd)
  reaper.Main_OnCommand(cmd, 0)
  reaper.gmem_attach("WhooshLFOLink")
  T.check("service v3+ running", T.wait(function() return reaper.gmem_read(1) >= 3 end, 3), reaper.gmem_read(1))
  local lib = reaper.GetResourcePath() .. "\\Data\\LFO Maker\\envelope presets.txt"
  local function libtext() local f = io.open(lib); if not f then return "" end local s = f:read("a"); f:close(); return s end
  local tr = T.new_track("presets")
  local fx = T.add_lfo(tr)
  T.lane(tr, fx, 0, 2, 10, 80, { 2 })       -- lane 1 Envelope
  local hwnd = T.open_ui(tr, fx)
  T.ui_on(); T.sleep(1.0)                   -- the window sees the service's heartbeat
  T.ui_menu(2); T.ui_rclick(T.g(0.89, 0.95)); T.sleep(0.3) -- Rise
  local e = T.env(T.ser(tr, fx), 0)
  T.check("envelope set to Rise", e[0] == 2 and T.near(e[5], 1))
  T.answer("save envelope preset", "Test rise")
  T.ui_menu(9); T.ui_rclick(T.g(0.89, 0.95))       -- no presets yet: 8 = greyed placeholder, 9 = Save as preset
  T.check("menu offers saving", T.menu_text():find("<#(no presets saved yet)|Save as preset", 1, true) ~= nil, T.menu_text())
  T.check("preset saved", T.wait(function() return reaper.gmem_read(41) == 1 end, 6), reaper.gmem_read(41))
  T.check("library file has it", libtext():find("Test rise\t2\t0 0 0 1 1 0", 1, true) ~= nil, libtext())
  T.ui_menu(3); T.ui_rclick(T.g(0.89, 0.95)); T.sleep(0.3) -- Fall
  e = T.env(T.ser(tr, fx), 0)
  T.check("envelope changed to Fall", T.near(e[2], 1) and T.near(e[5], 0))
  T.ui_menu(8); T.ui_rclick(T.g(0.89, 0.95)); T.sleep(0.3) -- Load preset > Test rise
  T.check("menu lists the preset", T.menu_text():find(">Load preset|<Test rise|Save as preset…|>Delete preset|<Test rise", 1, true) ~= nil, T.menu_text())
  e = T.env(T.ser(tr, fx), 0)
  T.check("loading the preset restores Rise", e[0] == 2 and T.near(e[2], 0) and T.near(e[5], 1))
  reaper.Main_OnCommand(40029, 0); T.sleep(0.4)
  e = T.env(T.ser(tr, fx), 0)
  T.check("Undo after loading a preset", T.near(e[2], 1) and T.near(e[5], 0))
  -- a second instance on another track sees the same library (one window at a time: the test input is shared)
  reaper.TrackFX_Show(tr, fx, 2)
  local tr2 = T.new_track("presets 2")
  local fx2 = T.add_lfo(tr2)
  T.lane(tr2, fx2, 0, 2, 10, 80, { 2 })
  T.open_ui(tr2, fx2); T.sleep(1.0)
  T.ui_menu(8); T.ui_rclick(T.g(0.89, 0.95)); T.sleep(0.3)
  e = T.env(T.ser(tr2, fx2), 0)
  T.check("another LFO Maker loads it too", e[0] == 2 and T.near(e[5], 1))
  T.answer("LFO Maker presets", "button:Yes")
  T.ui_menu(10); T.ui_rclick(T.g(0.89, 0.95))      -- 9 = save, 10 = Delete preset > Test rise
  T.check("preset deleted", T.wait(function() return reaper.gmem_read(41) == 0 end, 6), reaper.gmem_read(41))
  T.check("library file no longer has it", libtext():find("Test rise", 1, true) == nil, libtext())
  T.shot("presets_ui", "presets 2")
  T.ui_off()
  reaper.TrackFX_Show(tr2, fx2, 2); reaper.TrackFX_Show(tr, fx, 2)
  reaper.Main_OnCommand(cmd, 0)             -- stop the service
end
