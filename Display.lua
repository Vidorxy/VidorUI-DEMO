--!nonstrict
-- Non-interactive / presentation components.
local RunService = game:GetService("RunService")

local Util = require("core/Util")
local Theme = require("core/Theme")
local Icons = require("systems/Icons")
local Base = require("components/Base")

local D = {}

function D.ProgressBar(container, opts)
	opts = Util.options("ProgressBar", opts)
	local maximum = tonumber(opts.Max) or 100
	local row = Base.makeRow(opts, { vertical = true, hover = false, control = { 72, 18 } })
	local self = Base.Component.new(container, "ProgressBar", opts, row.Root, row)
	local state = { value = 0 }
	local readout = Util.label({ Name = "Readout", Weight = "Mono", TextSize = 12, Color = "TextMuted", TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromScale(1, 1), Parent = row.Control })
	local track = Util.new("Frame", { Name = "Track", Size = UDim2.new(1, 0, 0, 8), BorderSizePixel = 0, Parent = row.Below })
	Theme:Bind(track, "BackgroundColor3", "SurfaceActive")
	Util.corner(track, 4)
	local fill = Util.new("Frame", { Name = "Fill", BackgroundColor3 = Util.WHITE, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = track })
	Util.corner(fill, 4)
	Util.gradient(fill, 0)
	local function render(animate)
		local ratio = math.clamp(state.value / maximum, 0, 1)
		if animate then
			Util.tween(fill, { Size = UDim2.fromScale(ratio, 1) }, 0.25, Enum.EasingStyle.Quint)
		else
			fill.Size = UDim2.fromScale(ratio, 1)
		end
		if type(opts.Format) == "function" then
			local ok, text = pcall(opts.Format, state.value, maximum)
			readout.Text = ok and tostring(text) or ""
		else
			readout.Text = math.floor(ratio * 100 + 0.5) .. "%"
		end
	end
	function self:Set(value, silent)
		if self.Destroyed or type(value) ~= "number" or value ~= value then
			return
		end
		state.value = math.clamp(value, 0, maximum)
		self.Value = state.value
		render(true)
		if not silent then
			self:_fire(state.value)
		end
	end
	function self:Get()
		return state.value
	end
	function self:SetText(text)
		readout.Text = tostring(text)
	end
	self.DefaultValue = math.clamp(tonumber(opts.Default) or 0, 0, maximum)
	state.value, self.Value = self.DefaultValue, self.DefaultValue
	render(false)
	return self
end

function D.Label(container, opts)
	opts = Util.options("Label", opts)
	if opts.Text ~= nil then
		opts.Name = tostring(opts.Text)
	end
	local row = Base.makeRow(opts, { hover = false })
	row.Title.FontFace = Util.Fonts.Regular
	Theme:Bind(row.Title, "TextColor3", opts.Color or "TextMuted")
	local self = Base.Component.new(container, "Label", opts, row.Root, row)
	function self:SetText(text)
		self:SetName(text)
	end
	function self:Get()
		return self.Name
	end
	function self:Set(text)
		self:SetName(text)
	end
	return self
end

function D.Paragraph(container, opts)
	opts = Util.options("Paragraph", opts)
	if opts.Title then
		opts.Name = opts.Title
	end
	opts.Description = opts.Content or opts.Description
	local wrapper = Base.newWrapper(opts.Name)
	local box = Util.new("Frame", { Name = "Box", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = wrapper })
	Theme:Bind(box, "BackgroundColor3", "Surface")
	Util.corner(box, 10)
	Util.stroke(box, "Border", 1)
	Util.padding(box, 14, 12)
	Util.list(box, nil, 5)
	local head = Util.new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = box })
	Util.list(head, Enum.FillDirection.Horizontal, 8, nil, Enum.VerticalAlignment.Center)
	if opts.Icon then
		Icons:Create(head, opts.Icon, { Size = 16, Color = "Accent", LayoutOrder = 1 })
	end
	local title = Util.label({
		Name = "Title", Text = opts.Name, Weight = "SemiBold", TextSize = 13, Color = "Text", TextWrapped = true,
		Size = UDim2.new(1, opts.Icon and -24 or 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = head,
	})
	local desc = Util.label({
		Name = "Content", Text = opts.Description or "", TextSize = 12, Color = "TextMuted", TextWrapped = true, RichText = opts.RichText == true,
		TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
		Visible = (opts.Description or "") ~= "", Parent = box,
	})
	local self = Base.Component.new(container, "Paragraph", opts, wrapper, { Title = title, Desc = desc })
	function self:SetContent(text)
		self:SetDescription(text)
	end
	function self:Get()
		return self.Description
	end
	function self:Set(text)
		self:SetDescription(text)
	end
	return self
end

function D.Divider(container, opts)
	opts = Util.options("Divider", opts)
	local root = Util.new("Frame", { Name = "Divider", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20) })
	local line = Util.new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, 0.5), BorderSizePixel = 0, Parent = root })
	Theme:Bind(line, "BackgroundColor3", "Border")
	if opts.Text then
		local label = Util.label({
			Text = opts.Text, TextSize = 11, Weight = "Medium", Color = "TextFaint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), BackgroundTransparency = 0, Parent = root,
		})
		Theme:Bind(label, "BackgroundColor3", "Panel")
		Util.padding(label, 8, 0)
	end
	local self = Base.Component.new(container, "Divider", opts, root, nil)
	self._entry.Name = opts.Text or ""
	function self:Get() end
	function self:Set() end
	return self
end

function D.Spacer(container, opts)
	opts = Util.options("Spacer", opts)
	local root = Util.new("Frame", { Name = "Spacer", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, tonumber(opts.Height) or 12) })
	local self = Base.Component.new(container, "Spacer", opts, root, nil)
	self._entry.Name = ""
	function self:Get() end
	function self:Set() end
	return self
end

function D.CustomContainer(container, opts)
	opts = Util.options("CustomContainer", opts)
	local root = Util.new("Frame", { Name = opts.Name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, tonumber(opts.Height) or 0) })
	if not opts.Height then
		root.AutomaticSize = Enum.AutomaticSize.Y
	end
	local self = Base.Component.new(container, "CustomContainer", opts, root, nil)
	self.Content = root
	function self:Get() end
	function self:Set() end
	return self
end

local function frameCard(wrapper, height, class, props)
	local holder = Util.new(class or "Frame", props or {})
	holder.Name = "Holder"
	holder.Size = UDim2.new(1, 0, 0, height)
	holder.ClipsDescendants = true
	holder.Parent = wrapper
	Theme:Bind(holder, "BackgroundColor3", "Surface")
	Util.corner(holder, 10)
	Util.stroke(holder, "Border", 1)
	return holder
end

local function assetUrl(asset)
	if type(asset) == "number" then
		return "rbxassetid://" .. asset
	end
	return tostring(asset or "")
end

function D.Image(container, opts)
	opts = Util.options("Image", opts)
	local wrapper = Base.newWrapper(opts.Name)
	local holder = frameCard(wrapper, tonumber(opts.Height) or 140)
	local image = Util.new("ImageLabel", { Name = "Image", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = opts.ScaleType or Enum.ScaleType.Fit, Image = assetUrl(opts.Image), Parent = holder })
	local self = Base.Component.new(container, "Image", opts, wrapper, nil)
	function self:SetImage(asset)
		image.Image = assetUrl(asset)
	end
	function self:Get()
		return image.Image
	end
	function self:Set(asset)
		self:SetImage(asset)
	end
	return self
end

-- VideoFrame needs a video asset id you own.
function D.Video(container, opts)
	opts = Util.options("Video", opts)
	local wrapper = Base.newWrapper(opts.Name)
	local holder = frameCard(wrapper, tonumber(opts.Height) or 180)
	local video = Util.new("VideoFrame", { Name = "Video", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Looped = opts.Looped == true, Volume = tonumber(opts.Volume) or 0.5, Parent = holder })
	video.Video = assetUrl(opts.Video)
	if opts.Playing then
		video:Play()
	end
	local self = Base.Component.new(container, "Video", opts, wrapper, nil)
	self.VideoFrame = video
	function self:Get()
		return video.Playing
	end
	function self:Set(playing)
		if playing then
			video:Play()
		else
			video:Pause()
		end
	end
	return self
end

-- Options: Model (Instance, cloned), Height, Rotate (default true), Speed (radians/second)
function D.Viewport(container, opts)
	opts = Util.options("Viewport", opts)
	local wrapper = Base.newWrapper(opts.Name)
	local viewport = frameCard(wrapper, tonumber(opts.Height) or 180, "ViewportFrame")
	local self = Base.Component.new(container, "Viewport", opts, wrapper, nil)
	local camera = Util.new("Camera", { FieldOfView = 40, Parent = viewport })
	viewport.CurrentCamera = camera
	local model
	function self:SetModel(source)
		if model then
			model:Destroy()
			model = nil
		end
		if typeof(source) ~= "Instance" or not (source:IsA("Model") or source:IsA("BasePart")) then
			return
		end
		model = source:Clone()
		model.Parent = viewport
		local center, size
		if model:IsA("Model") then
			center, size = model:GetBoundingBox()
		else
			center, size = model.CFrame, model.Size
		end
		local distance = size.Magnitude / (2 * math.tan(math.rad(camera.FieldOfView / 2))) * 1.1
		camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(0, size.Y * 0.15, distance), center.Position)
		self._center, self._base = center.Position, model:GetPivot()
	end
	if opts.Rotate ~= false then
		local angle, speed = 0, tonumber(opts.Speed) or 0.8
		self._maid:Add(RunService.Heartbeat:Connect(function(dt)
			if model and viewport.Visible and viewport.AbsoluteSize.X > 0 then
				angle += dt * speed
				model:PivotTo(CFrame.new(self._center) * CFrame.Angles(0, angle, 0) * (CFrame.new(-self._center) * self._base))
			end
		end))
	end
	if opts.Model then
		self:SetModel(opts.Model)
	end
	function self:Get()
		return model
	end
	function self:Set(source)
		self:SetModel(source)
	end
	return self
end

-- Selectable, read-only code view.
function D.CodeBlock(container, opts)
	opts = Util.options("CodeBlock", opts)
	local code = tostring(opts.Code or "")
	local wrapper = Base.newWrapper(opts.Name)
	local box = Util.new("Frame", { Name = "Box", Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, Parent = wrapper })
	Theme:Bind(box, "BackgroundColor3", "Background")
	Util.corner(box, 10)
	Util.stroke(box, "Border", 1)
	local header = Util.new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Parent = box })
	Util.label({ Text = string.upper(opts.Language or opts.Name), Weight = "Mono", TextSize = 10, Color = "TextFaint", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Parent = header })
	local divider = Util.new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, Parent = header })
	Theme:Bind(divider, "BackgroundColor3", "Border")
	local scroll = Util.new("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 1, -26),
		AutomaticCanvasSize = Enum.AutomaticSize.XY, CanvasSize = UDim2.new(), ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.XY, Parent = box,
	})
	Theme:Bind(scroll, "ScrollBarImageColor3", "BorderStrong")
	local text = Util.label({
		Class = "TextBox", Name = "Code", Weight = "Mono", TextSize = 12, Color = "Text", TextEditable = false, ClearTextOnFocus = false, MultiLine = true,
		TextWrapped = false, TextYAlignment = Enum.TextYAlignment.Top, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Text = code, Parent = scroll,
	})
	Util.padding(text, 12)
	local function resize()
		local _, lines = code:gsub("\n", "")
		box.Size = UDim2.new(1, 0, 0, math.min((lines + 1) * 15 + 24, 240) + 26)
	end
	resize()
	local self = Base.Component.new(container, "CodeBlock", opts, wrapper, nil)
	function self:SetCode(newCode)
		code = tostring(newCode)
		text.Text = code
		resize()
	end
	function self:Get()
		return code
	end
	function self:Set(newCode)
		self:SetCode(newCode)
	end
	return self
end

return D
