--!nonstrict
-- Toggle (pill switch) and Checkbox share one boolean implementation.
local Util = require("core/Util")
local Theme = require("core/Theme")
local Icons = require("systems/Icons")
local Base = require("components/Base")

local function boolean(self, state, render)
	function self:Set(value, silent)
		if self.Destroyed then
			return
		end
		value = value == true
		local changed = value ~= state.on
		state.on = value
		self.Value = value
		render(true)
		if changed and not silent then
			self:_fire(value)
		end
	end
	function self:Get()
		return state.on
	end
	self.DefaultValue = self.Options.Default == true
	state.on, self.Value = self.DefaultValue, self.DefaultValue
	render(false)
end

local function Toggle(container, opts)
	opts = Util.options("Toggle", opts)
	local row = Base.makeRow(opts, { clickable = true, control = { 42, 24 } })
	local self = Base.Component.new(container, "Toggle", opts, row.Root, row)
	local state = { on = false }

	local track = Util.new("Frame", { Name = "Track", Size = UDim2.fromScale(1, 1), Parent = row.Control })
	Theme:Bind(track, "BackgroundColor3", "SurfaceActive")
	Util.corner(track, 12)
	local trackStroke = Util.stroke(track, "BorderStrong", 1)
	local fill = Util.new("Frame", { Name = "Fill", BackgroundColor3 = Util.WHITE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = track })
	Util.corner(fill, 12)
	Util.gradient(fill, 0)
	local knob = Util.new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 3, 0.5, 0), Parent = track })
	Util.corner(knob, 9)
	Theme:Bind(knob, "BackgroundColor3", function(c)
		return state.on and Util.WHITE or c.TextMuted
	end)

	local function render(animate)
		Theme:Refresh(knob, animate)
		local position = UDim2.new(0, state.on and 21 or 3, 0.5, 0)
		if animate then
			Util.tween(fill, { BackgroundTransparency = state.on and 0 or 1 }, 0.16)
			Util.tween(trackStroke, { Transparency = state.on and 1 or 0 }, 0.16)
			Util.tween(knob, { Position = position }, 0.18, Enum.EasingStyle.Quart)
		else
			fill.BackgroundTransparency = state.on and 0 or 1
			trackStroke.Transparency = state.on and 1 or 0
			knob.Position = position
		end
	end
	boolean(self, state, render)
	row.Root.Activated:Connect(function()
		self:Set(not state.on)
	end)
	return self
end

local function Checkbox(container, opts)
	opts = Util.options("Checkbox", opts)
	local row = Base.makeRow(opts, { clickable = true, control = { 20, 20 } })
	local self = Base.Component.new(container, "Checkbox", opts, row.Root, row)
	local state = { on = false }

	local box = Util.new("Frame", { Name = "Box", Size = UDim2.fromScale(1, 1), Parent = row.Control })
	Theme:Bind(box, "BackgroundColor3", "SurfaceActive")
	Util.corner(box, 6)
	local stroke = Util.stroke(box, "BorderStrong", 1)
	local fill = Util.new("Frame", { Name = "Fill", BackgroundColor3 = Util.WHITE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = box })
	Util.corner(fill, 6)
	Util.gradient(fill, 45)
	local mark = Icons:Create(box, "check", { Size = 13, Color = Util.WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2 })

	local function render(animate)
		local transparency = state.on and 0 or 1
		if animate then
			Util.tween(fill, { BackgroundTransparency = transparency }, 0.14)
			Util.tween(stroke, { Transparency = transparency }, 0.14)
		else
			fill.BackgroundTransparency = transparency
			stroke.Transparency = transparency
		end
		Icons:SetTransparency(mark, transparency, animate)
	end
	boolean(self, state, render)
	row.Root.Activated:Connect(function()
		self:Set(not state.on)
	end)
	return self
end

return { Toggle = Toggle, Checkbox = Checkbox }
