-- @noindex
local directory = debug.getinfo(1, "S").source:match("^@(.+[/\\])")
local loader = dofile(directory .. "Functions/Sampler Maker loader.lua")
loader.run("create")
