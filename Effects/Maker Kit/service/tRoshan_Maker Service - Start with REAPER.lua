-- @noindex

-- Maker Service - Start with REAPER
-- A toggle, off until you turn it on (or say Yes when the Maker Service first asks). On: the "tRoshan_Maker Service"
-- action runs whenever REAPER starts (a marked block at the end of Scripts/__startup.lua in REAPER's resource folder
-- runs it; the rest of that file is kept as it is, and the old per-Maker "start link service" blocks are replaced) and
-- the service starts right away if it isn't running. Run it again to turn starting with REAPER off; the service keeps
-- running until you stop it or quit REAPER. Byte-identical copies ship in each Maker package.
local TITLE = "Maker Service - start with REAPER"
local here = debug.getinfo(1, "S").source:match("^@?(.*[\\/])") or ""
local ok, S = pcall(dofile, here .. "Functions" .. package.config:sub(1, 1) .. "Maker Service autostart.lua")
if not ok or type(S) ~= "table" then
  reaper.MB("A file of the Maker Service is missing or damaged:\n" .. tostring(S) .. "\n\nReinstall Macro Maker or LFO Maker with ReaPack.", TITLE, 0)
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
    err = "the action \"" .. S.SERVICE .. "\" isn't in the action list. Reinstall Macro Maker or LFO Maker with ReaPack."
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
-- turned on: start the service now too
if on then S.start() end
