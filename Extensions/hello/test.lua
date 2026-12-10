-- Sandbox test for the hello extension. Run: Extensions/ext test hello
local OUT = os.getenv("REAPER_SANDBOX_OUT")
local checks = {}
local function check(name, ok, detail)
  checks[#checks + 1] = string.format('{"name":%q,"ok":%s,"detail":%q}', name, ok and "true" or "false", tostring(detail or ""))
end

check("API exported to Lua", reaper.tRoshan_HelloExt ~= nil)
if reaper.tRoshan_HelloExt then
  local v = reaper.tRoshan_HelloExt()
  check("API returns name", type(v) == "string" and v:find("^tRoshan Hello ") ~= nil, v)
end

local cmd = reaper.NamedCommandLookup("_TROSHAN_HELLO")
check("action registered", cmd ~= 0, cmd)
if cmd ~= 0 then
  reaper.Main_OnCommand(cmd, 0)
  check("action runs", reaper.GetExtState("tRoshan_Hello", "ran") == "1")
end

local f = io.open(OUT .. "/result.tmp", "w")
f:write('{"checks":[' .. table.concat(checks, ",") .. '],"log":[]}')
f:close()
os.rename(OUT .. "/result.tmp", OUT .. "/result.json")
