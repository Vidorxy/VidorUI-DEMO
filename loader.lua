--!nonstrict
-- Runs the modular source straight from the executor workspace (folder VidorUI_build/src).
-- Usage: local VidorUI = loadstring(readfile("VidorUI_build/loader.lua"), "=VidorUILoader")()
local ROOT = "VidorUI_build/src/"
local cache, loading = {}, {}

local function load(name)
	if cache[name] ~= nil then
		return cache[name]
	end
	if loading[name] then
		error("[VidorUI loader] circular dependency on " .. name)
	end
	loading[name] = true
	local fn, err = loadstring("local require = ... " .. readfile(ROOT .. name .. ".lua"), "=" .. name)
	if not fn then
		error("[VidorUI loader] " .. tostring(err))
	end
	local value = fn(load)
	loading[name] = nil
	cache[name] = value == nil and true or value
	return cache[name]
end

return load("api/PublicAPI")
