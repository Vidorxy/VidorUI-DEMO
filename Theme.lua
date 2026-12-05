--!nonstrict
-- Theme tokens + live bindings. Bind(inst, prop, token | resolver(colors) | constant).
local Tween = require("core/Tween")

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local Theme = {
	Current = "Vidor",
	Colors = {},
	Overrides = {},
	Presets = {},
	_bindings = setmetatable({}, { __mode = "k" }),
	_listeners = {},
}

local function dark(bg, accent, accent2, accentText)
	return {
		Background = bg,
		Panel = bg:Lerp(WHITE, 0.04),
		Sidebar = bg,
		Surface = bg:Lerp(WHITE, 0.075),
		SurfaceHover = bg:Lerp(WHITE, 0.115),
		SurfaceActive = bg:Lerp(WHITE, 0.16),
		Border = bg:Lerp(WHITE, 0.13),
		BorderStrong = bg:Lerp(WHITE, 0.25),
		Text = Color3.fromRGB(238, 240, 246),
		TextMuted = Color3.fromRGB(150, 156, 172),
		TextFaint = Color3.fromRGB(96, 102, 118),
		Accent = accent,
		Accent2 = accent2,
		AccentText = accentText or WHITE,
		Success = Color3.fromRGB(52, 199, 120),
		Warning = Color3.fromRGB(245, 184, 64),
		Danger = Color3.fromRGB(235, 87, 100),
		Info = Color3.fromRGB(88, 156, 255),
		Scrim = BLACK,
	}
end

local P = Theme.Presets
P.Vidor = dark(Color3.fromRGB(12, 15, 28), Color3.fromRGB(62, 122, 255), Color3.fromRGB(120, 92, 255))
P.Slate = dark(Color3.fromRGB(22, 22, 25), Color3.fromRGB(46, 204, 113), Color3.fromRGB(34, 170, 140))
P.Midnight = dark(Color3.fromRGB(9, 9, 15), Color3.fromRGB(150, 118, 255), Color3.fromRGB(210, 110, 255))
P.AMOLED = dark(Color3.fromRGB(0, 0, 0), Color3.fromRGB(235, 235, 240), Color3.fromRGB(160, 165, 180), Color3.fromRGB(10, 10, 12))
P.Ocean = dark(Color3.fromRGB(7, 20, 30), Color3.fromRGB(40, 200, 220), Color3.fromRGB(56, 140, 245), Color3.fromRGB(4, 20, 28))
P.Crimson = dark(Color3.fromRGB(20, 11, 14), Color3.fromRGB(240, 72, 98), Color3.fromRGB(250, 130, 70))
P.Emerald = dark(Color3.fromRGB(8, 19, 15), Color3.fromRGB(46, 204, 148), Color3.fromRGB(96, 214, 90), Color3.fromRGB(4, 26, 16))
P.Sunset = dark(Color3.fromRGB(22, 14, 18), Color3.fromRGB(255, 138, 76), Color3.fromRGB(240, 82, 130))
P.Light = {
	Background = Color3.fromRGB(240, 241, 245),
	Panel = Color3.fromRGB(250, 250, 252),
	Sidebar = Color3.fromRGB(240, 241, 245),
	Surface = Color3.fromRGB(255, 255, 255),
	SurfaceHover = Color3.fromRGB(243, 244, 248),
	SurfaceActive = Color3.fromRGB(230, 232, 238),
	Border = Color3.fromRGB(224, 226, 232),
	BorderStrong = Color3.fromRGB(192, 196, 206),
	Text = Color3.fromRGB(24, 26, 32),
	TextMuted = Color3.fromRGB(96, 102, 116),
	TextFaint = Color3.fromRGB(150, 154, 166),
	Accent = Color3.fromRGB(52, 110, 240),
	Accent2 = Color3.fromRGB(112, 84, 240),
	AccentText = WHITE,
	Success = Color3.fromRGB(28, 156, 92),
	Warning = Color3.fromRGB(198, 132, 8),
	Danger = Color3.fromRGB(205, 52, 66),
	Info = Color3.fromRGB(38, 110, 214),
	Scrim = BLACK,
}

function Theme:Resolve(resolver)
	local kind = type(resolver)
	if kind == "string" then
		return self.Colors[resolver] or Color3.new(1, 0, 1)
	elseif kind == "function" then
		return resolver(self.Colors)
	end
	return resolver
end

function Theme:Bind(inst, prop, resolver)
	local map = self._bindings[inst]
	if not map then
		map = {}
		self._bindings[inst] = map
	end
	map[prop] = resolver
	inst[prop] = self:Resolve(resolver)
end

local function tweenable(value)
	local kind = typeof(value)
	return kind ~= "ColorSequence" and kind ~= "NumberSequence"
end

function Theme:Refresh(inst, animate)
	local map = self._bindings[inst]
	if not map then
		return
	end
	local goal = {}
	for prop, resolver in map do
		local value = self:Resolve(resolver)
		if animate and not tweenable(value) then
			inst[prop] = value
		else
			goal[prop] = value
		end
	end
	if animate then
		Tween(inst, goal, type(animate) == "number" and animate or 0.14)
	else
		for prop, value in goal do
			inst[prop] = value
		end
	end
end

function Theme:_applyAll(duration)
	for inst in self._bindings do
		self:Refresh(inst, duration)
	end
	for _, listener in self._listeners do
		task.spawn(listener, self.Current, self.Colors)
	end
end

function Theme:Get(token)
	return self.Colors[token]
end

function Theme:Register(name, tokens)
	local full = table.clone(self.Presets.Vidor)
	for key, value in tokens do
		full[key] = value
	end
	self.Presets[name] = full
end

function Theme:Set(name)
	local preset = self.Presets[name]
	if not preset then
		warn("[VidorUI] Unknown theme '" .. tostring(name) .. "'")
		return false
	end
	self.Current = name
	self.Overrides = {}
	self.Colors = table.clone(preset)
	self:_applyAll(0.25)
	return true
end

function Theme:SetColor(token, color)
	self.Overrides[token] = color
	self.Colors[token] = color
	self:_applyAll(0.2)
end

function Theme:SetAccent(color, color2, textColor)
	self.Overrides.Accent = color
	self.Colors.Accent = color
	if color2 then
		self.Overrides.Accent2 = color2
		self.Colors.Accent2 = color2
	end
	if textColor then
		self.Overrides.AccentText = textColor
		self.Colors.AccentText = textColor
	end
	self:_applyAll(0.2)
end

function Theme:OnChange(fn)
	table.insert(self._listeners, fn)
	return {
		Disconnect = function()
			local index = table.find(self._listeners, fn)
			if index then
				table.remove(self._listeners, index)
			end
		end,
	}
end

function Theme:List()
	local names = {}
	for name in self.Presets do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

Theme.Colors = table.clone(P.Vidor)

return Theme
