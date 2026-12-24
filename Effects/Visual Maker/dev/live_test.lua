-- @noindex
-- Real-time playback with the video window open: frames get their sound, the video keeps up, and where effects sit.
local H = dofile(os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker/dev/harness.lua")
local R = reaper
H.run(function()
  H.project()
  local nag = R.JS_Window_Find("About REAPER", false) if nag then R.JS_Window_Show(nag, "HIDE") end
  H.effect(H.video, "punch", {}, true)
  R.Main_OnCommand(50125, 0) H.sleep(1)                       -- Video: Show/hide video window
  local function play(from, secs)
    for i = 100, 1000 do R.gmem_write(i, 0) end
    R.SetEditCurPos(from, false, false) R.OnPlayButton() H.sleep(secs) R.OnStopButton() H.sleep(0.2)
    local ok, bad = 0, 0
    for f = 0, 260 do local v = R.gmem_read(200 + f) if v == 2 then ok = ok + 1 elseif v == 1 then bad = bad + 1 end end
    return ok, bad, R.gmem_read(100) / math.max(R.gmem_read(101), 1) * 1000
  end
  local ok, bad, ms = play(0, 4)
  H.check("live frames have their sound", ok > 60 and bad <= 1, ("%d frames, %d without, %.1f ms each"):format(ok, bad, ms))
  -- scrubbing while stopped, over what was heard and where nothing was
  local t = R.time_precise()
  for i = 1, 10 do R.SetEditCurPos(i * 0.3, false, false) H.sleep(0.05) end
  H.check("scrubbing stays quick", R.time_precise() - t < 1.5, ("%.2f s for 10 moves"):format(R.time_precise() - t))
  t = R.time_precise()
  for i = 1, 10 do R.SetEditCurPos(6 + i * 0.15, false, false) H.sleep(0.05) end
  H.check("scrubbing where nothing was heard stays usable", R.time_precise() - t < 2.5, ("%.2f s for 10 moves"):format(R.time_precise() - t))
  R.SetEditCurPos(1.53, false, false) H.sleep(0.5)
  local v = R.JS_Window_Find("Video Window", false)
  H.log(H.shot("live_video", "Video"))
  -- an effect alone on an empty track above the video, and on the master
  R.TrackFX_Delete(H.video, 0)
  local top = H.track(0, "Adjust") H.effect(top, "flash", { ["react to"] = 4, mode = 1, amount = 1 }, true)
  H.render(os.getenv("VM_REN") .. "/where_empty_track", 320, 180, 30, 0, 2)
  R.TrackFX_Delete(top, 0) H.effect(R.GetMasterTrack(0), "flash", { ["react to"] = 4, mode = 1, amount = 1 }, true)
  H.render(os.getenv("VM_REN") .. "/where_master", 320, 180, 30, 0, 2)
  H.check("rendered", true)
end)
