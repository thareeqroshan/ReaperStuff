-- @noindex
-- Renders the test project once per entry of VM_FX (comma list) into VM_REN and reports speed and missing sound.
-- An entry is effect[@clip][:param=value;param=value], several joined with + make a chain: "cuts+punch:zoom=0.5+glow".
-- clip is city, sea or shapes and goes on the first entry. VM_SIZE = WxH, VM_FPS = frame rate.
local H = dofile(os.getenv("REAPER_REPO_ROOT") .. "/Effects/Visual Maker/dev/harness.lua")
local R = reaper
H.run(function()
  H.project()
  local W, Ht = (os.getenv("VM_SIZE") or "960x540"):match("(%d+)x(%d+)")
  local list = os.getenv("VM_FX") or "punch,glitch,trails,flash,mirrors,ripples,glow,cuts,spectrum,scope,sparks,notes"
  local clips = { city = H.video, sea = H.video2, shapes = H.video3 }
  for spec in list:gmatch("[^,]+") do
    local tr, out = clips[spec:match("@(%w+)") or "city"], {}
    -- the clip's own track goes to the top so that it is the one on show
    R.SetOnlyTrackSelected(tr) R.ReorderSelectedTracks(0, 0)
    for part in spec:gmatch("[^+]+") do
      local name, args = part:match("^([%w_]+)@?%w*:?(.*)$")
      local params = {} for k, v in args:gmatch("([^;=]+)=([^;]+)") do params[k] = tonumber(v) end
      H.effect(tr, name, params, #out == 0) out[#out + 1] = name
    end
    local s, ms, miss = H.render(os.getenv("VM_REN") .. "/" .. table.concat(out, "_"), tonumber(W), tonumber(Ht), tonumber(os.getenv("VM_FPS") or 30))
    H.check(spec .. " rendered", miss == 0, ("%.1f s, first effect %.1f ms per frame, %d frames without sound"):format(s, ms, miss))
    for i = R.TrackFX_GetCount(tr) - 1, 0, -1 do R.TrackFX_Delete(tr, i) end
  end
end)
