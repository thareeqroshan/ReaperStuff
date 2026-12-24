-- @noindex
-- Drives the "Add video effects" window with real mouse events (xdotool) and checks what lands on the tracks.
local H = dofile(os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker/dev/harness.lua")
local R = reaper
R.SetExtState("tRoshanVisualMaker", "window", "0 60 60 1000 676", false)
local path = H.pkg .. "/tRoshan_Visual Maker - Add video effects.lua"
local real = R.get_action_context
R.get_action_context = function() return true, path end
dofile(path) R.get_action_context = real
H.run(function()
  H.project()
  R.TrackFX_Delete(H.audio, H.listener)
  -- xdotool needs the window id; take our own screenshots too
  local function sh(c) local p = io.popen(c) local o = p:read("a") p:close() return o end
  local id repeat H.sleep(0.3) id = sh("wmctrl -lp"):match("(0x%x+)[^\n]*Visual Maker %- Add") until id
  H.sleep(0.5)
  local dx, dy = 0, 0                     -- xdotool counts the title bar twice; measured below
  local function win() local g = sh("xdotool getwindowgeometry --shell " .. id) return tonumber(g:match("X=(%-?%d+)")) - dx, tonumber(g:match("Y=(%-?%d+)")) - dy end
  local function snap(name) os.execute(("import -window %s '%s/%s.png'"):format(id, H.OUT, name)) H.sleep(0.6) end
  local function mouse(x, y, what) local l, t = win() os.execute(("xdotool mousemove %d %d sleep 0.3 %s &"):format(l + x, t + y, what or "")) H.sleep(0.9) end
  local nag = R.JS_Window_Find("About REAPER", false) if nag then R.JS_Window_Show(nag, "HIDE") end   -- it would cover the right side
  mouse(100, 100) dx, dy = gfx.mouse_x - 100, gfx.mouse_y - 100
  local CL = "mousedown 1 sleep 0.08 mouseup 1"
  R.SetOnlyTrackSelected(H.audio) H.sleep(0.2)
  snap("window_1_start")
  mouse(880, 33, CL)
  local ok, id = R.TrackFX_GetNamedConfigParm(H.audio, 0, "fx_ident")
  H.check("the button adds the listener", ok and id:find("visual_maker") ~= nil, id)
  R.SetOnlyTrackSelected(H.video) H.sleep(0.2)
  mouse(100, 120, CL)
  local _, name = R.TrackFX_GetFXName(H.video, 0)
  H.check("clicking a picture adds that effect", R.TrackFX_GetCount(H.video) == 1 and name:find("Punch") ~= nil, name)
  H.check("its controls are there", select(2, R.TrackFX_GetParamName(H.video, 0, 1)) == "zoom", select(2, R.TrackFX_GetParamName(H.video, 0, 1)))
  local v0 = R.TrackFX_GetParam(H.video, 0, 1)
  -- one effect in the list: controls start at y 66 + 42 + 34 + 14, 32 apart
  local l, t = win()
  os.execute(("xdotool mousemove %d %d sleep 0.3 mousedown 1 sleep 0.1 mousemove %d %d sleep 0.15 mouseup 1 &"):format(l + 790, t + 203, l + 880, t + 203)) H.sleep(1.1)
  local v1 = R.TrackFX_GetParam(H.video, 0, 1)
  H.check("dragging a slider moves the parameter", v1 > v0 + 0.1, v0 .. " -> " .. v1)
  mouse(800, 203, CL .. " sleep 0.05 " .. CL)
  H.check("double-click resets it", math.abs(R.TrackFX_GetParam(H.video, 0, 1) - v0) < 1e-6, R.TrackFX_GetParam(H.video, 0, 1))
  mouse(100, 540, CL) mouse(320, 260, CL)
  snap("window_2_chain")
  H.check("three effects in the chain", R.TrackFX_GetCount(H.video) == 3)
  mouse(690, 123, CL) H.check("the dot switches an effect off", not R.TrackFX_GetEnabled(H.video, 0))
  mouse(960, 123, CL) H.check("the cross removes it", R.TrackFX_GetCount(H.video) == 2)
  R.Main_OnCommand(40029, 0) H.sleep(0.2)
  H.check("undo brings it back", R.TrackFX_GetCount(H.video) == 3)
end)
