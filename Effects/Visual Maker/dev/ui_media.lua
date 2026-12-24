-- @noindex
-- Films the listener's window and the "Add video effects" window for the docs (x11grab into VM_REN).
local H = dofile(os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker/dev/harness.lua")
local R = reaper
R.SetExtState("tRoshanVisualMaker", "window", "0 1300 40 1000 676", false)
local path, real = H.pkg .. "/tRoshan_Visual Maker - Add video effects.lua", R.get_action_context
R.get_action_context = function() return true, path end
dofile(path) R.get_action_context = real
H.run(function()
  local function sh(c) local p = io.popen(c) local o = p:read("a") p:close() return o end
  H.project()
  local function rect(title)
    local id repeat H.sleep(0.2) id = sh("wmctrl -lp"):match("(0x%x+)[^\n]*" .. title) until id
    local g = sh("xdotool windowraise " .. id .. " getwindowgeometry --shell " .. id)
    local function n(k) return tonumber(g:match(k .. "=(%-?%d+)")) end
    return n("X"), n("Y"), n("WIDTH"), n("HEIGHT")
  end
  local function film(name, x, y, w, h, secs)
    os.execute(("ffmpeg -v error -y -f x11grab -framerate 15 -video_size %dx%d -i $DISPLAY+%d,%d -t %.2f -c:v libx264 -qp 0 -preset ultrafast '%s/%s.mkv' &"):format(w & -2, h & -2, x, y, secs, os.getenv("VM_REN"), name))
  end
  H.render(os.getenv("VM_REN") .. "/tmp_learn", 160, 90, 5)       -- hear the song once
  R.TrackFX_Show(H.audio, H.listener, 3)
  local x, y, w, h = rect("JS: Visual Maker")
  R.SetEditCurPos(1.5, false, false) R.OnPlayButton() H.sleep(0.8)
  film("ui_listener", x, y - 20, w, h, 5) H.sleep(6) R.OnStopButton()
  R.TrackFX_Show(H.audio, H.listener, 2)
  R.SetOnlyTrackSelected(H.video)
  x, y, w, h = rect("Visual Maker %- Add")
  y = y - 20
  local s, cur = {}, { x + 520, y + 600 }
  local function go(px, py, secs, after)                          -- glide the pointer
    local n = math.max(1, math.floor(secs * 25))
    for i = 1, n do local t = i / n t = t * t * (3 - 2 * t) s[#s + 1] = ("xdotool mousemove %.0f %.0f; sleep 0.03"):format(cur[1] + (x + px - cur[1]) * t, cur[2] + (y + py - cur[2]) * t) end
    cur = { x + px, y + py } s[#s + 1] = after or "sleep 0.1"
  end
  local click = "sleep 0.25; xdotool mousedown 1; sleep 0.1; xdotool mouseup 1; sleep 0.7"
  go(110, 125, 0.6, "sleep 0.9; " .. click)
  go(330, 265, 0.5, "sleep 0.9; " .. click)
  go(545, 410, 0.5, "sleep 0.9; " .. click)
  go(830, 270, 0.6, "sleep 0.2; xdotool mousedown 1; sleep 0.15") go(872, 270, 0.7, "xdotool mouseup 1; sleep 0.6")
  go(740, 123, 0.5, click) go(822, 203, 0.4, "xdotool mousedown 1; sleep 0.15") go(885, 203, 0.7, "xdotool mouseup 1; sleep 0.8")
  local f = io.open(H.OUT .. "/m.sh", "w") f:write(table.concat(s, "\n")) f:close()
  os.execute(("xdotool mousemove %d %d"):format(cur[1], cur[2])) 
  film("ui_window", x, y, w, h, 16) os.execute("bash '" .. H.OUT .. "/m.sh' &")
  H.sleep(17)
  H.check("filmed", R.TrackFX_GetCount(H.video) == 3, R.TrackFX_GetCount(H.video))
end)
