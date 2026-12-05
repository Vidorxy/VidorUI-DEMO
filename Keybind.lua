--!nonstrict
local Util = require("core/Util")
local Theme = require("core/Theme")
local Base = require("components/Base")

local function toKeyCode(key)
	if typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode then
		return key
	elseif type(key) == "string" and key ~= "" and key ~= "None" then
		local ok, found = pcall(function()
			return Enum.KeyCode[key]
		end)
		return ok and found or nil
	end
	return nil
end

local function Keybind(container, opts)
	opts = Util.options("Keybind", opts)
	local row = Base.makeRow(opts, { control = { 92, 28 } })
	local self = Base.Component.new(container, "Keybind", opts, row.Root, row)
	local ctx = container.Ctx
	local state = { listening = false }

	local button = Util.label({
		Class = "TextButton", Name = "Key", Weight = "Mono", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 0, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), Parent = row.Control,
		Color = function(c)
			return state.listening and c.AccentText or c.Text
		end,
	})
	Theme:Bind(button, "BackgroundColor3", function(c)
		return state.listening and c.Accent or c.Background
	end)
	Util.corner(button, 7)
	local stroke = Util.stroke(button, nil, 1)
	Theme:Bind(stroke, "Color", function(c)
		return state.listening and c.Accent or c.Border
	end)

	local function render()
		button.Text = state.listening and "press a key…" or (self.Value and self.Value.Name or "None")
		Theme:Refresh(button, true)
		Theme:Refresh(stroke, true)
	end

	function self:Set(key, silent)
		if self.Destroyed then
			return
		end
		self.Value = toKeyCode(key)
		render()
		if not silent then
			Util.safe(opts.OnChanged, self.Value)
			ctx:_changed()
		end
	end
	function self:Get()
		return self.Value
	end
	function self:Serialize()
		return self.Value and self.Value.Name or "None"
	end
	function self:Deserialize(value)
		if type(value) ~= "string" then
			return false
		end
		self:Set(value)
		return true
	end
	function self:_finishListening(keyCode)
		state.listening = false
		ctx._listening = nil
		if keyCode == Enum.KeyCode.Escape then
			render()
		elseif keyCode == Enum.KeyCode.Backspace or keyCode == Enum.KeyCode.Delete then
			self:Set(nil)
		else
			self:Set(keyCode)
		end
	end

	self.DefaultValue = toKeyCode(opts.Default)
	self.Value = self.DefaultValue
	render()
	ctx._keybinds[self] = true
	self._maid:Add(function()
		ctx._keybinds[self] = nil
		if ctx._listening == self then
			ctx._listening = nil
		end
	end)
	button.Activated:Connect(function()
		if ctx._listening and ctx._listening ~= self then
			ctx._listening:_finishListening(Enum.KeyCode.Escape)
		end
		state.listening = true
		ctx._listening = self
		render()
	end)
	return self
end

return { Keybind = Keybind }
