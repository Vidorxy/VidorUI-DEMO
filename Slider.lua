--!nonstrict
local Util = require("core/Util")
local Theme = require("core/Theme")
local Base = require("components/Base")

local TOUCH = Util.TOUCH

local function Slider(container, opts)
	opts = Util.options("Slider", opts)
	local range = type(opts.Range) == "table" and opts.Range or { 0, 100 }
	local min, max = tonumber(range[1]) or 0, tonumber(range[2]) or 100
	if max <= min then
		warn("[VidorUI] Slider '" .. opts.Name .. "': invalid Range, using 0-100")
		min, max = 0, 100
	end
	local increment = tonumber(opts.Increment) or 1
	if increment <= 0 then
		increment = 1
	end
	local precision = opts.Precision or Util.decimals(increment)
	local suffix = opts.Suffix or ""

	local row = Base.makeRow(opts, { vertical = true, control = { 84, 20 } })
	local self = Base.Component.new(container, "Slider", opts, row.Root, row)
	local state = { value = min }

	local readout = Util.label({
		Class = "TextBox", Name = "Value", Weight = "Mono", TextSize = 12, Color = "TextMuted", ClearTextOnFocus = true,
		TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1), Parent = row.Control,
	})

	local hit = Util.new("TextButton", {
		Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, TOUCH and 30 or 22), LayoutOrder = 1, Parent = row.Below,
	})
	Util.padding(hit, 7, 0)
	local rail = Util.new("Frame", { Name = "Rail", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = hit })
	Theme:Bind(rail, "BackgroundColor3", "SurfaceActive")
	Util.corner(rail, 3)
	local fill = Util.new("Frame", { Name = "Fill", BackgroundColor3 = Util.WHITE, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = rail })
	Util.corner(fill, 3)
	Util.gradient(fill, 0)
	local handle = Util.new("Frame", { Name = "Handle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(16, 16), BorderSizePixel = 0, Parent = rail })
	Theme:Bind(handle, "BackgroundColor3", function(c)
		return Util.WHITE
	end)
	Util.corner(handle, 8)
	Util.stroke(handle, "BorderStrong", 1)

	if opts.MinMaxLabels then
		local labels = Util.new("Frame", { Name = "Bounds", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 12), LayoutOrder = 2, Parent = row.Below })
		Util.label({ Weight = "Mono", TextSize = 10, Color = "TextFaint", Text = tostring(min) .. suffix, Size = UDim2.fromScale(0.5, 1), Parent = labels })
		Util.label({ Weight = "Mono", TextSize = 10, Color = "TextFaint", Text = tostring(max) .. suffix, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), Parent = labels })
	end

	local format = "%." .. math.min(precision, 8) .. "f"
	local function snap(value)
		value = math.clamp(value, min, max)
		value = min + math.floor((value - min) / increment + 0.5) * increment
		return math.clamp(tonumber(string.format(format, value)) or min, min, max)
	end
	local function render(animate)
		local alpha = (state.value - min) / (max - min)
		if animate then
			Util.tween(fill, { Size = UDim2.fromScale(alpha, 1) }, 0.08)
			Util.tween(handle, { Position = UDim2.fromScale(alpha, 0.5) }, 0.08)
		else
			fill.Size = UDim2.fromScale(alpha, 1)
			handle.Position = UDim2.fromScale(alpha, 0.5)
		end
		readout.Text = string.format(format, state.value) .. suffix
	end

	function self:Set(value, silent)
		if self.Destroyed or type(value) ~= "number" or value ~= value then
			return
		end
		value = snap(value)
		local changed = value ~= state.value
		state.value, self.Value = value, value
		render(true)
		if changed and not silent then
			self:_fire(value)
		end
	end
	function self:Get()
		return state.value
	end

	self.DefaultValue = snap(tonumber(opts.Default) or min)
	state.value, self.Value = self.DefaultValue, self.DefaultValue
	render(false)

	local ctx = container.Ctx
	local function fromX(x)
		local alpha = math.clamp((x - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
		self:Set(min + alpha * (max - min))
	end
	hit.InputBegan:Connect(function(input)
		if Util.isPress(input) and not self.Disabled and not self.Locked then
			fromX(input.Position.X)
			Util.tween(handle, { Size = UDim2.fromOffset(20, 20) }, 0.08)
			ctx:BeginDrag(input, function(position)
				fromX(position.X)
			end, function()
				Util.tween(handle, { Size = UDim2.fromOffset(16, 16) }, 0.1)
			end)
		end
	end)
	readout.FocusLost:Connect(function()
		local typed = tonumber(readout.Text:match("-?%d+%.?%d*"))
		if typed then
			self:Set(typed)
		else
			render(false)
		end
	end)
	return self
end

return { Slider = Slider }
