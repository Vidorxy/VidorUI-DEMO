--!nonstrict
-- Stacked toast notifications with a queue (MaxVisible), progress bar, buttons and per-type icons.
local Util = require("core/Util")
local Theme = require("core/Theme")
local Root = require("core/Root")
local Icons = require("systems/Icons")

local TOUCH = Util.TOUCH

local Notify = {
	Position = "TopRight",
	MaxVisible = 4,
	_queue = {},
	_activeCount = 0,
	_order = 0,
	Types = {
		Success = { Color = "Success", Icon = "circle-check" },
		Error = { Color = "Danger", Icon = "circle-alert" },
		Warning = { Color = "Warning", Icon = "triangle-alert" },
		Info = { Color = "Info", Icon = "info" },
	},
}

local POSITIONS = {
	TopRight = { anchor = Vector2.new(1, 0), pos = UDim2.new(1, -16, 0, 16), ha = Enum.HorizontalAlignment.Right, va = Enum.VerticalAlignment.Top, top = true, slide = Vector2.new(340, 0) },
	TopLeft = { anchor = Vector2.new(0, 0), pos = UDim2.new(0, 16, 0, 16), ha = Enum.HorizontalAlignment.Left, va = Enum.VerticalAlignment.Top, top = true, slide = Vector2.new(-340, 0) },
	TopCenter = { anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, 16), ha = Enum.HorizontalAlignment.Center, va = Enum.VerticalAlignment.Top, top = true, slide = Vector2.new(0, -20) },
	BottomRight = { anchor = Vector2.new(1, 1), pos = UDim2.new(1, -16, 1, -16), ha = Enum.HorizontalAlignment.Right, va = Enum.VerticalAlignment.Bottom, top = false, slide = Vector2.new(340, 0) },
	BottomLeft = { anchor = Vector2.new(0, 1), pos = UDim2.new(0, 16, 1, -16), ha = Enum.HorizontalAlignment.Left, va = Enum.VerticalAlignment.Bottom, top = false, slide = Vector2.new(-340, 0) },
	BottomCenter = { anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -16), ha = Enum.HorizontalAlignment.Center, va = Enum.VerticalAlignment.Bottom, top = false, slide = Vector2.new(0, 20) },
}

local function getContainer(position)
	local key = POSITIONS[position] and position or "TopRight"
	local info = POSITIONS[key]
	local _, overlay = Root.get()
	local name = "Notifications_" .. key
	local existing = overlay:FindFirstChild(name)
	if existing then
		return existing, info
	end
	local container = Util.new("Frame", {
		Name = name, BackgroundTransparency = 1, AnchorPoint = info.anchor,
		Position = info.pos + UDim2.fromOffset(0, TOUCH and (info.top and 20 or -20) or 0),
		Size = UDim2.new(0, math.min(330, Util.viewport().X - 32), 1, -32), Parent = overlay,
	})
	Util.list(container, nil, 8, info.ha, info.va)
	return container, info
end

function Notify._pump()
	while Notify._activeCount < Notify.MaxVisible and #Notify._queue > 0 do
		local handle = table.remove(Notify._queue, 1)
		handle.queued = false
		Notify._show(handle)
	end
end

function Notify._show(handle)
	local opts = handle.opts
	local kind = Notify.Types[opts.Type or "Info"] or Notify.Types.Info
	local container, info = getContainer(opts.Position or Notify.Position)
	Notify._order += 1
	Notify._activeCount += 1

	local holder = Util.new("Frame", {
		Name = "Holder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = info.top and -Notify._order or Notify._order, Parent = container,
	})
	local card = Util.new("Frame", {
		Name = "Card", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ClipsDescendants = true,
		Position = UDim2.fromOffset(info.slide.X, info.slide.Y), Parent = holder,
	})
	Theme:Bind(card, "BackgroundColor3", "Surface")
	Util.corner(card, 12)
	Util.stroke(card, "BorderStrong", 1)

	local body = Util.new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = card })
	Util.padding(body, 14, 14, 12, 16)
	Util.list(body, nil, 8)

	local head = Util.new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = body })
	Util.list(head, Enum.FillDirection.Horizontal, 10, nil, Enum.VerticalAlignment.Top)
	local bubble = Util.new("Frame", { Name = "Bubble", Size = UDim2.fromOffset(28, 28), LayoutOrder = 1, Parent = head })
	Theme:Bind(bubble, "BackgroundColor3", kind.Color)
	bubble.BackgroundTransparency = 0.82
	Util.corner(bubble, 8)
	local icon = Icons:Create(bubble, opts.Icon or kind.Icon, { Size = 16, Color = kind.Color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })

	local textColumn = Util.new("Frame", { Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, -72, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = head })
	Util.list(textColumn, nil, 2)
	local title = Util.label({
		Name = "Title", Text = opts.Title or "", Weight = "SemiBold", TextSize = 13, Color = "Text", TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Visible = (opts.Title or "") ~= "", Parent = textColumn,
	})
	local content = Util.label({
		Name = "Content", Text = opts.Content or "", TextSize = 12, Color = "TextMuted", TextWrapped = true, RichText = opts.RichText == true,
		TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
		Visible = (opts.Content or "") ~= "", Parent = textColumn,
	})
	local close = Util.new("TextButton", { Name = "Close", Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 22), LayoutOrder = 3, Parent = head })
	Icons:Create(close, "x", { Size = 14, Color = "TextFaint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	close.Activated:Connect(function()
		handle:Dismiss()
	end)

	if type(opts.Buttons) == "table" and #opts.Buttons > 0 then
		local row = Util.new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = body })
		Util.list(row, Enum.FillDirection.Horizontal, 6)
		for _, spec in opts.Buttons do
			Util.button(row, tostring(spec.Name or "OK"), spec.Style, function()
				Util.safe(spec.Callback, handle)
				if not spec.KeepOpen then
					handle:Dismiss()
				end
			end)
		end
	end

	local duration = opts.Duration
	if duration == nil then
		duration = 4
	end
	local timed = duration > 0 and duration ~= math.huge
	if timed and opts.Progress ~= false then
		local track = Util.new("Frame", { Name = "Progress", Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -3), BorderSizePixel = 0, ZIndex = 2, Parent = card })
		Theme:Bind(track, "BackgroundColor3", "SurfaceActive")
		local fill = Util.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Parent = track })
		Theme:Bind(fill, "BackgroundColor3", kind.Color)
		Util.tween(fill, { Size = UDim2.fromScale(0, 1) }, duration, Enum.EasingStyle.Linear)
	end

	handle.card, handle.holder, handle.info, handle.title, handle.content, handle.icon = card, holder, info, title, content, icon
	Util.tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.24, Enum.EasingStyle.Quint)
	if timed then
		task.delay(duration, function()
			handle:Dismiss()
		end)
	end
end

function Notify.push(opts)
	if type(opts) ~= "table" then
		opts = { Content = tostring(opts) }
	end
	local handle = { opts = opts, Closed = false, queued = false }

	function handle:Dismiss()
		if self.Closed then
			return
		end
		self.Closed = true
		if self.queued then
			local index = table.find(Notify._queue, self)
			if index then
				table.remove(Notify._queue, index)
			end
			return
		end
		local card, holder, info = self.card, self.holder, self.info
		if card and card.Parent then
			Util.tween(card, { Position = UDim2.fromOffset(info.slide.X, info.slide.Y) }, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.2, function()
				holder:Destroy()
			end)
		end
		Notify._activeCount -= 1
		Util.safe(self.opts.OnClose)
		Notify._pump()
	end

	function handle:Update(new)
		if self.Closed or not self.title then
			return
		end
		if new.Title ~= nil then
			self.title.Text = new.Title
			self.title.Visible = new.Title ~= ""
		end
		if new.Content ~= nil then
			self.content.Text = new.Content
			self.content.Visible = new.Content ~= ""
		end
	end

	if Notify._activeCount >= Notify.MaxVisible then
		handle.queued = true
		table.insert(Notify._queue, handle)
	else
		Notify._show(handle)
	end
	return handle
end

return Notify
