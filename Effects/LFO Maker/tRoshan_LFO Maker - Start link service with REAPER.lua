-- @noindex

-- LFO Maker - Start link service with REAPER
-- A toggle. On: the "LFO Maker - Link service" action runs whenever REAPER starts (a marked block at the end of
-- Scripts/__startup.lua in REAPER's resource folder runs it; the rest of that file is kept as it is). Run it again to
-- turn that off (the block is removed). It doesn't start or stop the service now.
local TITLE = "LFO Maker - start with REAPER"
local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local ok, S = pcall(dofile, here .. "Functions/LFO Maker autostart.lua")
if not ok or type(S) ~= "table" then
  reaper.MB("A file of LFO Maker is missing or damaged:\n" .. tostring(S) .. "\n\nReinstall LFO Maker with ReaPack.", TITLE, 0)
  return
end
local _, _, sec, cmd = reaper.get_action_context()
local on, done, err
if S.on() then
  done, err = S.remove()
  if done then on = false; reaper.SetExtState(S.SECTION, S.KEY, "off", true) end
else
  local svc = S.command(S.SERVICE)
  local named = svc ~= 0 and reaper.ReverseNamedCommandLookup(svc)
  if not named or named == "" then
    err = "the action \"" .. S.SERVICE .. "\" isn't in the action list. Reinstall LFO Maker with ReaPack."
  else
    done, err = S.add(named)
    if done then on = true; reaper.SetExtState(S.SECTION, S.KEY, "yes", true) end
  end
end
if on == nil then
  reaper.MB("Couldn't change Scripts/__startup.lua in REAPER's resource folder:\n" .. tostring(err), TITLE, 0)
  on = S.on()
end
if sec and sec >= 0 and cmd and cmd > 0 then reaper.SetToggleCommandState(sec, cmd, on and 1 or 0); reaper.RefreshToolbar2(sec, cmd) end
