--!nonstrict
-- HSV picker: saturation/value square, hue bar, optional alpha bar, hex + RGB(A) inputs.
local Util = require("core/Util")
local Theme = require("core/Theme")
local Base = require("components/Base")

local WHITE, BLACK = Util.WHITE, Util.BLACK

local function ColorPicker(container, opts)
	opts = Util.options("ColorPicker", opts)
	local useAlpha = opts.Transparency == true
	local wrapper = Base.newWrapper(opts.Name)
	Util.list(wrapper)
	local row = Base.makeRow(opts, { clickable = true, control = { 40, 20 } })
	row.Root.LayoutOrder = 1
	row.Root.Parent = wrapper
	local self = Base.Component.new(container, "ColorPicker", opts, wrapper, row)
	local ctx = container.Ctx

	local swatch = Util.new("Frame", { Name = "Swatch", Size = UDim2.fromScale(1, 1), Parent = row.Control })
	Util.corner(swatch, 6)
	Util.stroke(swatch, "BorderStrong", 1)

	-- 4 (drawer offset) + 24 (padding) + sv 130 + hue 14 + inputs 28 (+ alpha 14) + gaps of 10
	local panelHeight = 4 + 24 + 130 + 14 + 28 + (useAlpha and 14 or 0) + (useAlpha and 30 or 20)
	local wrap, panel = Base.makeDrawer(wrapper)
	Util.padding(panel, 12)
	Util.list(panel, nil, 10)

	local startColor = typeof(opts.Default) == "Color3" and opts.Default or Color3.fromRGB(255, 255, 255)
	local hue, sat, val = startColor:ToHSV()
	local alpha = math.clamp(tonumber(opts.DefaultAlpha) or 1, 0, 1)

	local function overlay(parent, rotation, sequence)
		local layer = Util.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rotation == 0 and WHITE or BLACK, BorderSizePixel = 0, Parent = parent })
		Util.corner(layer, 8)
		Util.new("UIGradient", { Rotation = rotation, Transparency = sequence, Parent = layer })
	end

	local svBox = Util.new("TextButton", { Name = "SV", Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 130), BorderSizePixel = 0, LayoutOrder = 1, Parent = panel })
	Util.corner(svBox, 8)
	overlay(svBox, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }))
	overlay(svBox, 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }))
	local svThumb = Util.new("Frame", { Name = "Thumb", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Parent = svBox })
	Util.corner(svThumb, 7)
	Util.new("UIStroke", { Color = WHITE, Thickness = 2, Parent = svThumb })

	local function makeBar(order)
		local bar = Util.new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 14), BorderSizePixel = 0, LayoutOrder = order, Parent = panel })
		Util.corner(bar, 7)
		local thumb = Util.new("Frame", { Name = "Thumb", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(8, 20), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = bar })
		Util.corner(thumb, 4)
		Util.new("UIStroke", { Color = BLACK, Thickness = 1, Transparency = 0.5, Parent = thumb })
		return bar, thumb
	end
	local hueBar, hueThumb = makeBar(2)
	hueBar.BackgroundColor3 = WHITE
	local hueStops = {}
	for index = 0, 6 do
		table.insert(hueStops, ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(math.min(index / 6, 0.9999), 1, 1)))
	end
	Util.new("UIGradient", { Color = ColorSequence.new(hueStops), Parent = hueBar })

	local alphaBar, alphaThumb
	if useAlpha then
		alphaBar, alphaThumb = makeBar(3)
		Util.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }), Parent = alphaBar })
	end

	local inputs = Util.new("Frame", { Name = "Inputs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 4, Parent = panel })
	Util.list(inputs, Enum.FillDirection.Horizontal, 6)
	local hexBox = Util.field(inputs, { Name = "Hex", Mono = true, Size = UDim2.fromOffset(88, 28) })
	hexBox.LayoutOrder = 1
	local channelBoxes = {}
	for index, channel in { "R", "G", "B", "A" } do
		if channel ~= "A" or useAlpha then
			local box = Util.field(inputs, { Name = channel, Mono = true, Size = UDim2.fromOffset(40, 28), Align = Enum.TextXAlignment.Center })
			box.LayoutOrder = index + 1
			box.PlaceholderText = channel
			channelBoxes[channel] = box
		end
	end

	local function currentColor()
		return Color3.fromHSV(hue, sat, val)
	end
	local function render(skipInputs)
		local color = currentColor()
		swatch.BackgroundColor3 = color
		swatch.BackgroundTransparency = math.min(1 - alpha, 0.85)
		svBox.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
		svThumb.Position = UDim2.fromScale(sat, 1 - val)
		hueThumb.Position = UDim2.fromScale(hue, 0.5)
		if alphaBar then
			alphaBar.BackgroundColor3 = color
			alphaThumb.Position = UDim2.fromScale(alpha, 0.5)
		end
		if not skipInputs then
			hexBox.Text = Util.hex(color)
			channelBoxes.R.Text = tostring(math.round(color.R * 255))
			channelBoxes.G.Text = tostring(math.round(color.G * 255))
			channelBoxes.B.Text = tostring(math.round(color.B * 255))
			if channelBoxes.A then
				channelBoxes.A.Text = tostring(math.round(alpha * 255))
			end
		end
	end
	local function emit()
		self.Value = currentColor()
		self:_fire(self.Value, alpha)
	end

	function self:Set(color, silent, newAlpha)
		if self.Destroyed or typeof(color) ~= "Color3" then
			return
		end
		local h, s, v = color:ToHSV()
		if newAlpha ~= nil then
			alpha = math.clamp(newAlpha, 0, 1)
		end
		if s > 0 and v > 0 then
			hue = h
		end
		sat, val = s, v
		render()
		self.Value = color
		if not silent then
			self:_fire(color, alpha)
		end
	end
	function self:Get()
		return currentColor()
	end
	function self:GetAlpha()
		return alpha
	end
	function self:Serialize()
		local color = currentColor()
		return { __t = "Color3", r = color.R, g = color.G, b = color.B, a = alpha }
	end
	function self:Deserialize(value)
		if type(value) ~= "table" or value.__t ~= "Color3" or type(value.r) ~= "number" or type(value.g) ~= "number" or type(value.b) ~= "number" then
			return false
		end
		self:Set(Color3.new(math.clamp(value.r, 0, 1), math.clamp(value.g, 0, 1), math.clamp(value.b, 0, 1)), false, type(value.a) == "number" and value.a or 1)
		return true
	end

	local function unit(position, gui, axis)
		return math.clamp((position[axis] - gui.AbsolutePosition[axis]) / math.max(gui.AbsoluteSize[axis], 1), 0, 1)
	end
	local function dragOn(gui, onPosition)
		gui.InputBegan:Connect(function(input)
			if Util.isPress(input) then
				onPosition(input.Position)
				ctx:BeginDrag(input, onPosition)
			end
		end)
	end
	dragOn(svBox, function(position)
		sat, val = unit(position, svBox, "X"), 1 - unit(position, svBox, "Y")
		render()
		emit()
	end)
	dragOn(hueBar, function(position)
		hue = math.min(unit(position, hueBar, "X"), 0.999)
		render()
		emit()
	end)
	if alphaBar then
		dragOn(alphaBar, function(position)
			alpha = unit(position, alphaBar, "X")
			render()
			emit()
		end)
	end

	hexBox.FocusLost:Connect(function()
		local color, parsedAlpha = Util.parseHex(hexBox.Text)
		if color then
			local digits = hexBox.Text:gsub("^#", "")
			self:Set(color, false, useAlpha and #digits == 8 and parsedAlpha or nil)
		else
			render()
		end
	end)
	local function channelCommit()
		local r, g, b = tonumber(channelBoxes.R.Text), tonumber(channelBoxes.G.Text), tonumber(channelBoxes.B.Text)
		if r and g and b then
			local a = channelBoxes.A and tonumber(channelBoxes.A.Text)
			self:Set(Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255)), false, a and math.clamp(a, 0, 255) / 255 or nil)
		else
			render()
		end
	end
	for _, box in channelBoxes do
		box.FocusLost:Connect(channelCommit)
	end

	self.DefaultValue = startColor
	self.Value = startColor
	render()
	local open = false
	row.Root.Activated:Connect(function()
		open = not open
		if open then
			wrap.Visible = true
			Util.tween(wrap, { Size = UDim2.new(1, 0, 0, panelHeight) }, 0.2, Enum.EasingStyle.Quint)
		else
			Util.tween(wrap, { Size = UDim2.new(1, 0, 0, 0) }, 0.15).Completed:Once(function()
				if not open then
					wrap.Visible = false
				end
			end)
		end
	end)
	return self
end

return { ColorPicker = ColorPicker }
