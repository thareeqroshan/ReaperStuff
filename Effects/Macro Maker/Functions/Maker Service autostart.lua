-- @noindex

-- Maker Service: start with REAPER (opt-in). Used by the Maker Service (it asks once, then shows the toggle state), by
-- the action "Maker Service - Start with REAPER" (a toggle) and by each Maker's old "Link service" action (it finds the
-- Maker Service's command with M.command). A marked block at the end of Scripts/__startup.lua in REAPER's resource
-- folder runs the Maker Service's action by its command ID when REAPER starts (nothing when that action no longer
-- exists). Everything else in that file is kept exactly as it is. Byte-identical copies ship in each Maker's
-- Functions/ folder (source: Effects/Maker Kit/service/, synced by .agents/sync-maker-kit.sh).
local M = {}
M.SERVICE = "tRoshan_Maker Service.lua"
M.TOGGLE = "tRoshan_Maker Service - Start with REAPER.lua"
local BEGIN = "-- tRoshan Maker Service: start with REAPER"
local CODE = "do local c = reaper.NamedCommandLookup(\""
local END = "-- tRoshan Maker Service: end"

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
  local ok, e2 = M.remove() -- drop the old per-Maker blocks: this one starts everything
  if not ok then return false, e2 end
  s, err = read()
  if not s then return false, err end
  local eol = (s:find("\r\n", 1, true) and "\r\n") or (s:find("\n", 1, true) and "\n")
    or (package.config:sub(1, 1) == "\\" and "\r\n" or "\n")
  if s ~= "" and s:sub(-1) ~= "\n" then s = s .. eol end
  return write(s .. BEGIN .. " (added by the tRoshan Maker Service; to turn this off, run the action \"" .. M.TOGGLE .. "\")" .. eol
    .. CODE .. "_" .. named:gsub("^_", "") .. "\") if c ~= 0 and reaper.GetToggleCommandState(c) ~= 1 then "
    .. "reaper.Main_OnCommand(c, 0) end end" .. eol
    .. END .. eol)
end

-- the blocks each Maker's own "Start link service with REAPER" action used to add (they now start this service too)
local LEGACY = { "-- LFO Maker: start the link service with REAPER", "-- Macro Maker: start the link service with REAPER" }
local function begins(l)
  if starts(l, BEGIN) then return true end
  for _, b in ipairs(LEGACY) do if starts(l, b) then return true end end
  return false
end
local function ends(l) return starts(l, END) or starts(l, "-- LFO Maker: end") or starts(l, "-- Macro Maker: end") end

-- remove the block, and the old per-Maker blocks (their marked lines only)
function M.remove()
  local s, err = read()
  if not s then return false, err end
  local out, inb, found = {}, false, false
  for _, l in ipairs(lines(s)) do
    if begins(l) then inb, found = true, true
    elseif inb and starts(l, CODE) then -- ours
    elseif inb and ends(l) then inb = false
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

-- is a Maker Service running? (its heartbeat: Maker Bus header 6 = time of its last tick, 7 = its owner id)
function M.running()
  reaper.gmem_attach("tRoshanMakers")
  return reaper.gmem_read(7) ~= 0 and math.abs(reaper.time_precise() - reaper.gmem_read(6)) < 1.0
end

-- start the Maker Service unless it runs; false when its action isn't in the action list
function M.start()
  local c = M.command(M.SERVICE)
  if c == 0 then return false end
  if not M.running() and reaper.GetToggleCommandState(c) ~= 1 then reaper.Main_OnCommand(c, 0) end
  return true
end

return M
