-- @noindex

-- Macro Maker - Start link service with REAPER
-- A toggle, off until you turn it on. On: the "Macro Maker - Link service" action runs whenever REAPER starts (a
-- marked block at the end of Scripts/__startup.lua in REAPER's resource folder runs it; the rest of that file is kept
-- as it is) and the service starts right away if it isn't running. Run it again to turn starting with REAPER off (the
-- block is removed); the service keeps running until you stop it or quit REAPER.
local TITLE = "Macro Maker - start with REAPER"
local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local ok, S = pcall(dofile, here .. "Functions/Macro Maker autostart.lua")
if not ok or type(S) ~= "table" then
  reaper.MB("A file of Macro Maker is missing or damaged:\n" .. tostring(S) .. "\n\nReinstall Macro Maker with ReaPack.", TITLE, 0)
  return
end
local _, _, sec, cmd = reaper.get_action_context()
local svc = S.command(S.SERVICE)
local on, done, err
if S.on() then
  done, err = S.remove()
  if done then on = false end
else
  local named = svc ~= 0 and reaper.ReverseNamedCommandLookup(svc)
  if not named or named == "" then
    err = "the action \"" .. S.SERVICE .. "\" isn't in the action list. Reinstall Macro Maker with ReaPack."
  else
    done, err = S.add(named)
    if done then on = true end
  end
end
if on == nil then
  reaper.MB("Couldn't change Scripts/__startup.lua in REAPER's resource folder:\n" .. tostring(err), TITLE, 0)
  on = S.on()
end
if sec and sec >= 0 and cmd and cmd > 0 then reaper.SetToggleCommandState(sec, cmd, on and 1 or 0); reaper.RefreshToolbar2(sec, cmd) end
-- turned on: start the service now too, so map by touch works without a restart
if on and svc ~= 0 and reaper.GetToggleCommandState(svc) ~= 1 then reaper.Main_OnCommand(svc, 0) end
