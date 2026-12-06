-- @noindex

-- LFO Maker: start the link service with REAPER. Shared by the link service (it asks once) and the toggle action
-- "LFO Maker - Start link service with REAPER". A marked block at the end of Scripts/__startup.lua in REAPER's resource
-- folder runs the service's action by its command ID when REAPER starts (nothing when that action no longer exists).
-- Everything else in that file is kept exactly as it is.
local M = {}
M.SERVICE = "tRoshan_LFO Maker - Link service.lua"
M.TOGGLE = "tRoshan_LFO Maker - Start link service with REAPER.lua"
-- ext state: "" = never asked, "yes", "no" (declined when asked), "off" (turned off with the toggle action)
M.SECTION, M.KEY = "LFO Maker", "autostart"
local BEGIN = "-- LFO Maker: start the link service with REAPER"
local CODE = "do local c = reaper.NamedCommandLookup(\""
local END = "-- LFO Maker: end"

function M.path() return reaper.GetResourcePath() .. "/Scripts/__startup.lua" end

local function read() -- the file's bytes ("" when it doesn't exist), or nil and an error
  local p = M.path()
  local f = io.open(p, "rb")
  if not f then
    if reaper.file_exists(p) then return nil, "can't read " .. p end
    return ""
  end
  local s = f:read("a"); f:close()
  if not s then return nil, "can't read " .. p end
  return s
end
local function write(s)
  local p = M.path()
  local f, err = io.open(p, "wb")
  if not f then return false, err or ("can't write " .. p) end
  local ok, err2 = f:write(s)
  local closed, err3 = f:close()
  if not ok or not closed then return false, err2 or err3 or ("can't write " .. p) end
  return true
end
local function lines(s) -- each line with its line break
  local t = {}
  for l in s:gmatch("[^\n]*\n?") do if l ~= "" then t[#t + 1] = l end end
  return t
end
local function starts(l, p) return l:sub(1, #p) == p end

function M.has(s)
  for _, l in ipairs(lines(s)) do if starts(l, BEGIN) then return true end end
  return false
end
-- is the block there? (false when the file can't be read)
function M.on() local s = read() return s ~= nil and M.has(s) end

-- add the block that runs the action with this named command ID ("RS…" or "_RS…"); never twice
function M.add(named)
  local s, err = read()
  if not s then return false, err end
  if M.has(s) then return true end
  local eol = (s:find("\r\n", 1, true) and "\r\n") or (s:find("\n", 1, true) and "\n")
    or (package.config:sub(1, 1) == "\\" and "\r\n" or "\n")
  if s ~= "" and s:sub(-1) ~= "\n" then s = s .. eol end
  return write(s .. BEGIN .. " (added by LFO Maker; to turn this off, run the action \"" .. M.TOGGLE .. "\")" .. eol
    .. CODE .. "_" .. named:gsub("^_", "") .. "\") if c ~= 0 and reaper.GetToggleCommandState(c) ~= 1 then "
    .. "reaper.Main_OnCommand(c, 0) end end" .. eol
    .. END .. eol)
end

-- remove the block (its marked lines only)
function M.remove()
  local s, err = read()
  if not s then return false, err end
  local out, inb, found = {}, false, false
  for _, l in ipairs(lines(s)) do
    if starts(l, BEGIN) then inb, found = true, true
    elseif inb and starts(l, CODE) then -- ours
    elseif inb and starts(l, END) then inb = false
    else inb = false; out[#out + 1] = l end
  end
  if not found then return true end
  return write(table.concat(out))
end

-- the command ID of a script action by its file name (0 when it isn't in the action list)
function M.command(file)
  if not reaper.kbd_enumerateActions then return 0 end
  local sec, tail, i = reaper.SectionFromUniqueID(0), ": " .. file, 0
  while true do
    local c, n = reaper.kbd_enumerateActions(sec, i)
    if not c or c == 0 then return 0 end
    if n and n:sub(-#tail) == tail then return c end
    i = i + 1
  end
end

-- show the toggle action as on or off (in the action list, menus and toolbars)
function M.show(on)
  local c = M.command(M.TOGGLE)
  if c ~= 0 then reaper.SetToggleCommandState(0, c, on and 1 or 0); reaper.RefreshToolbar2(0, c) end
end

return M
