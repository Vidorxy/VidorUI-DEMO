--!nonstrict
-- Lucide icons (ISC, Copyright (c) Lucide Contributors) delivered by latte-soft/lucide-roblox (MIT).
-- That package maps icon names to a Roblox spritesheet (asset id + ImageRectOffset/Size).
-- There are no Unicode stand-ins: when Lucide is not loaded, icons stay blank and one warning is printed.
local Theme = require("core/Theme")
local Tween = require("core/Tween")

local Icons = { _reg = {}, _warned = {}, _cache = {}, Fallback = "circle", Lucide = nil, LastError = nil }

local LUCIDE_URL = "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"
local LUCIDE_CACHE = "VidorUI/cache/lucide-roblox.luau"

-- Lucide renamed icons between releases; the other spelling is tried too.
local ALIASES = {
	["circle-check"] = { "check-circle" }, ["check-circle"] = { "circle-check" },
	["circle-alert"] = { "alert-circle" }, ["alert-circle"] = { "circle-alert" },
	["triangle-alert"] = { "alert-triangle" }, ["alert-triangle"] = { "triangle-alert" },
	["circle-help"] = { "help-circle" }, ["help-circle"] = { "circle-help" },
	house = { "home" }, home = { "house" },
	settings = { "cog" }, cog = { "settings" },
	close = { "x" },
}

local function normalize(name)
	return (string.lower(name):gsub("^lucide[%-:_]", ""):gsub("_", "-"):gsub("%s+", "-"))
end

local function parseDefinition(def)
	if type(def) == "number" then
		return { Image = "rbxassetid://" .. def }
	elseif type(def) == "string" then
		return { Image = def:match("^%d+$") and ("rbxassetid://" .. def) or def }
	elseif type(def) == "table" and def.Image then
		return { Image = def.Image, Offset = def.Offset, RectSize = def.Size or def.RectSize }
	end
	return nil
end

local function httpGet(url)
	local requestFunction = request or http_request or (syn and syn.request)
	if requestFunction then
		local ok, response = pcall(requestFunction, { Url = url, Method = "GET" })
		if ok and type(response) == "table" and response.StatusCode == 200 and type(response.Body) == "string" and #response.Body > 0 then
			return response.Body
		end
	end
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(body) == "string" and #body > 0 then
		return body
	end
	return nil
end

local function compile(source)
	if type(loadstring) ~= "function" then
		return nil, "loadstring is not available"
	end
	local fn, err = loadstring(source, "=lucide-roblox")
	if not fn then
		return nil, tostring(err)
	end
	local ok, module = pcall(fn)
	if not ok then
		return nil, tostring(module)
	end
	return module
end

-- Accepts the lucide-roblox module table (needs GetAsset).
function Icons:UseLucide(module)
	if type(module) ~= "table" or type(module.GetAsset) ~= "function" then
		self.LastError = "module is not lucide-roblox (GetAsset missing)"
		return false, self.LastError
	end
	self.Lucide, self._cache, self._warned = module, {}, {}
	return true
end

-- opts: Module | Source (Lua text) | File (cache path) | Url | Cache (false = no disk cache)
function Icons:LoadLucide(opts)
	if self.Lucide then
		return true
	end
	opts = opts or {}
	if opts.Module then
		return self:UseLucide(opts.Module)
	end
	local canRead = type(readfile) == "function" and type(isfile) == "function"
	local path = opts.File or LUCIDE_CACHE
	local source, fromDisk = opts.Source, false
	if not source and canRead and opts.Cache ~= false then
		pcall(function()
			if isfile(path) then
				source, fromDisk = readfile(path), true
			end
		end)
	end
	local module, reason
	if source then
		module, reason = compile(source)
		if not module and fromDisk then
			source = nil -- stale or corrupt cache: fall back to the network
		end
	end
	if not module then
		source = source or httpGet(opts.Url or LUCIDE_URL)
		if not source then
			self.LastError = "could not download lucide-roblox (" .. tostring(reason or "no HTTP function, or the request failed") .. ")"
			warn("[VidorUI] " .. self.LastError .. ". Icons will be blank.")
			return false, self.LastError
		end
		module, reason = compile(source)
		if module and type(writefile) == "function" and opts.Cache ~= false then
			pcall(function()
				if type(makefolder) == "function" and type(isfolder) == "function" then
					for _, folder in { "VidorUI", "VidorUI/cache" } do
						if not isfolder(folder) then
							makefolder(folder)
						end
					end
				end
				writefile(path, source)
			end)
		end
	end
	local ok, message = self:UseLucide(module)
	if not ok then
		self.LastError = tostring(reason or message)
		warn("[VidorUI] Lucide load failed: " .. self.LastError .. ". Icons will be blank.")
		return false, self.LastError
	end
	return true
end

function Icons:Register(name, def)
	local parsed = parseDefinition(def)
	if not parsed then
		warn("[VidorUI] Icons:Register('" .. tostring(name) .. "') got an invalid definition")
		return
	end
	self._reg[normalize(name)] = parsed
end

-- RegisterAtlas({ Image, Cell = Vector2, Columns, Names = {...} }) or Map = { name = Vector2(col, row) }.
-- Registered icons take priority over Lucide.
function Icons:RegisterAtlas(atlas)
	assert(type(atlas) == "table" and atlas.Image and atlas.Cell, "[VidorUI] RegisterAtlas needs Image and Cell")
	local cell = atlas.Cell
	if atlas.Names then
		local columns = assert(atlas.Columns, "[VidorUI] RegisterAtlas with Names needs Columns")
		for index, name in atlas.Names do
			local col, row = (index - 1) % columns, math.floor((index - 1) / columns)
			self._reg[normalize(name)] = { Image = atlas.Image, Offset = Vector2.new(col * cell.X, row * cell.Y), RectSize = cell }
		end
	end
	for name, pos in atlas.Map or {} do
		self._reg[normalize(name)] = { Image = atlas.Image, Offset = Vector2.new(pos.X * cell.X, pos.Y * cell.Y), RectSize = cell }
	end
end

-- 48px sprites stay crisp up to ~32px on screen; larger icons use the 256px sheet.
local function lucideDef(self, key, size)
	local lucide = self.Lucide
	if not lucide then
		return nil
	end
	local bucket = size <= 32 and 48 or 256
	local cacheKey = key .. ":" .. bucket
	local cached = self._cache[cacheKey]
	if cached ~= nil then
		return cached or nil
	end
	local candidates = { key }
	for _, alias in ALIASES[key] or {} do
		table.insert(candidates, alias)
	end
	for _, candidate in candidates do
		local ok, asset = pcall(lucide.GetAsset, candidate, bucket)
		if ok and type(asset) == "table" and asset.Url then
			local def = { Image = asset.Url, Offset = asset.ImageRectOffset, RectSize = asset.ImageRectSize }
			self._cache[cacheKey] = def
			return def
		end
	end
	self._cache[cacheKey] = false
	return nil
end

function Icons:Has(name)
	if type(name) ~= "string" then
		return false
	end
	local key = normalize(name)
	return self._reg[key] ~= nil or lucideDef(self, key, 16) ~= nil
end

function Icons:List()
	local names = {}
	if self.Lucide and type(self.Lucide.IconNames) == "table" then
		names = table.clone(self.Lucide.IconNames)
	end
	for name in self._reg do
		if not table.find(names, name) then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

-- Returns a definition or nil (nil = nothing to draw; never a fake stand-in).
function Icons:Resolve(name, size)
	size = size or 16
	if type(name) == "number" then
		return parseDefinition(name)
	end
	if type(name) ~= "string" or name == "" then
		return nil
	end
	if name:match("^%d+$") or name:match("^rbxasset") then
		return parseDefinition(name)
	end
	local key = normalize(name)
	local def = self._reg[key] or lucideDef(self, key, size)
	if def then
		return def
	end
	if not self._warned[key] then
		self._warned[key] = true
		if self.Lucide then
			warn("[VidorUI] Unknown icon '" .. name .. "', using '" .. self.Fallback .. "'")
		else
			warn("[VidorUI] Icon '" .. name .. "' not drawn: Lucide is not loaded (Icons:LoadLucide)")
		end
	end
	if self.Lucide and key ~= self.Fallback then
		return self._reg[self.Fallback] or lucideDef(self, self.Fallback, size)
	end
	return nil
end

function Icons:Color(inst, color)
	if color == false then
		return
	end
	if typeof(color) == "Color3" then
		inst.ImageColor3 = color
	else
		Theme:Bind(inst, "ImageColor3", color or "TextMuted")
	end
end

function Icons:SetTransparency(inst, value, animate)
	if animate then
		Tween(inst, { ImageTransparency = value }, 0.12)
	else
		inst.ImageTransparency = value
	end
end

-- opts: Size, Color (token | Color3 | function | false keeps artwork colors), Position, AnchorPoint, LayoutOrder, ZIndex
function Icons:Create(parent, name, opts)
	opts = opts or {}
	local size = opts.Size or 16
	local def = self:Resolve(name, size)
	local inst = Instance.new("ImageLabel") -- blank when nothing resolves, so layouts stay stable
	inst.Name = "Icon"
	inst.BackgroundTransparency = 1
	inst.BorderSizePixel = 0
	inst.Size = UDim2.fromOffset(size, size)
	inst.ScaleType = Enum.ScaleType.Fit
	if def then
		inst.Image = def.Image
		inst.ImageRectOffset = def.Offset or Vector2.zero
		inst.ImageRectSize = def.RectSize or Vector2.zero
	end
	self:Color(inst, opts.Color)
	for _, key in { "Position", "AnchorPoint", "LayoutOrder", "ZIndex" } do
		if opts[key] ~= nil then
			inst[key] = opts[key]
		end
	end
	inst.Parent = parent
	return inst
end

return Icons
