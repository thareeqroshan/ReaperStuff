-- @noindex
-- Effects with no video in the project, then with no listener either; and one effect in every mode.
local H = dofile(os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker/dev/harness.lua")
local R = reaper
local function clear(tr) for i = R.TrackFX_GetCount(tr) - 1, 0, -1 do R.TrackFX_Delete(tr, i) end end
H.run(function()
  H.project()
  local ren = os.getenv("VM_REN")
  for m = 0, 3 do
    H.effect(H.video, "flash", { mode = m, amount = 1 }, m == 0) 
    H.render(ren .. "/mode_flash_" .. m, 320, 180, 30, 1.4, 1.8) clear(H.video)
  end
  for _, t in ipairs({ H.video, H.video2, H.video3 }) do R.DeleteTrack(t) end
  local t = H.track(0, "Empty")
  H.effect(t, "spectrum", { style = 2 }, true) H.effect(t, "sparks", {}) H.effect(t, "trails", { fly = 0.6 })
  local _, _, miss = H.render(ren .. "/empty_spectrum", 640, 360, 30)
  H.check("draws on black with no video", miss == 0, miss)
  clear(t) R.TrackFX_Delete(H.audio, 0)
  for i = 0, 200 do R.gmem_write(i, 0) end
  R.SetOnlyTrackSelected(t) H.media(t, H.A .. "/city.mp4")
  H.effect(t, "punch", { ["react to"] = 8, zoom = 0.6 }, true)
  local s = H.render(ren .. "/beat_alone", 320, 180, 30)
  H.check("Beat works without a listener and does not stall", s < 12, ("%.1f s"):format(s))
end)
