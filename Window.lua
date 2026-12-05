--!nonstrict
-- Window shell: frame, topbar, sidebar (search, tabs host, user card), content panel, drag/resize/minimize, compact drawer.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Util = require("core/Util")
local Theme = require("core/Theme")
local Root = require("core/Root")
local Maid = require("core/Maid")
local Ctx = require("core/Context")
local Icons = require("systems/Icons")
local Notify = require("systems/Notify")
local Config = require("systems/Config")

local TOUCH = Util.TOUCH
local WHITE = Util.WHITE
local VERSION = "0.2.0"

local TOPBAR, SIDEBAR, MARGIN, COMPACT_BELOW = 56, 200, 10, 580

local Window = {}
Window.__index = Window
local Windows = {}
Window.Windows = Windows

-- Round icon button. Falls back to a plain text glyph only for window controls when Lucide is unavailable.
local function iconButton(parent, order, iconName, fallback, danger)
	local state = { hover = false }
	local size = TOUCH and 38 or 32
	local btn = Util.new("TextButton", {
		Name = "Control", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size), LayoutOrder = order, Parent = parent,
	})
	Util.corner(btn, 10)
	Theme:Bind(btn, "BackgroundColor3", function(c)
		return danger and c.Danger or c.SurfaceActive
	end)
	local function color(c)
		if state.hover then
			return danger and WHITE or c.Text
		end
		return c.TextMuted
	end
	local glyph
	if Icons:Has(iconName) then
		glyph = Icons:Create(btn, iconName, { Size = 16, Color = color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	else
		glyph = Util.label({ Text = fallback, Weight = "Bold", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Color = color, Parent = btn })
	end
	btn.MouseEnter:Connect(function()
		state.hover = true
		Util.tween(btn, { BackgroundTransparency = danger and 0.1 or 0.4 }, 0.1)
		Theme:Refresh(glyph, true)
	end)
	btn.MouseLeave:Connect(function()
		state.hover = false
		Util.tween(btn, { BackgroundTransparency = 1 }, 0.12)
		Theme:Refresh(glyph, true)
	end)
	return btn
end

local function addBadge(parent, badge, order)
	if type(badge) == "string" then
		badge = { Text = badge }
	end
	local pill = Util.new("Frame", { Name = "Badge", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = order, BorderSizePixel = 0, Parent = parent })
	if typeof(badge.Color) == "Color3" then
		pill.BackgroundColor3 = badge.Color
	else
		Theme:Bind(pill, "BackgroundColor3", "Accent")
	end
	Util.corner(pill, 10)
	Util.padding(pill, 9, 0)
	Util.label({
		Text = tostring(badge.Text or ""), Weight = "SemiBold", TextSize = 11, TextColor3 = Color3.fromRGB(16, 18, 24), AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 20), TextXAlignment = Enum.TextXAlignment.Center, Parent = pill,
	})
	return pill
end

function Window.new(opts)
	opts = type(opts) == "table" and opts or {}
	local main = Root.get()
	if opts.Theme then
		Theme:Set(opts.Theme)
	end

	local self = setmetatable({}, Window)
	self.Options = opts
	self.Title = tostring(opts.Title or "VidorUI")
	self.Subtitle = opts.Subtitle
	self.Author = opts.Author
	self.Icon = opts.Icon
	self.Ctx = Ctx.new(self)
	self.Maid = Maid.new()
	self.Tabs = {}
	self.Visible, self.Minimized, self.Destroyed = true, false, false
	self._tabCount, self._compact, self._drawerOpen = 0, false, false
	self.MinSize = typeof(opts.MinSize) == "Vector2" and opts.MinSize or Vector2.new(500, 340)
	self.MaxSize = typeof(opts.MaxSize) == "Vector2" and opts.MaxSize or Vector2.new(1200, 900)
	self.Draggable = opts.Draggable ~= false
	self.Resizable = opts.Resizable ~= false
	local toggleKey = opts.ToggleKey
	if toggleKey == nil then
		toggleKey = Enum.KeyCode.RightShift
	elseif toggleKey == false then
		toggleKey = nil
	end
	self.ToggleKey = toggleKey
	self.FloatingButton = opts.FloatingButton ~= false

	local viewport = Util.viewport()
	local requested = typeof(opts.Size) == "UDim2" and opts.Size or UDim2.fromOffset(720, 500)
	self._limitMin = Vector2.new(math.min(self.MinSize.X, viewport.X - 16), math.min(self.MinSize.Y, viewport.Y - 16))
	self._limitMax = Vector2.new(math.max(self._limitMin.X, math.min(self.MaxSize.X, viewport.X - 16)), math.max(self._limitMin.Y, math.min(self.MaxSize.Y, viewport.Y - 16)))
	local width = math.clamp(requested.X.Offset + requested.X.Scale * viewport.X, self._limitMin.X, self._limitMax.X)
	local height = math.clamp(requested.Y.Offset + requested.Y.Scale * viewport.Y, self._limitMin.Y, self._limitMax.Y)
	self._size = Vector2.new(width, height)
	self._pos = Vector2.new(math.floor((viewport.X - width) / 2), math.floor((viewport.Y - height) / 2))

	local ctx = self.Ctx

	-- Shell (unclipped: hosts the drag pill) > Frame (clipped, rounded) ------------
	local shell = Util.new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = Root.nextZ(), Parent = main })
	local scale = Util.new("UIScale", { Scale = 0.95, Parent = shell })
	local frame = Util.new("Frame", { Name = "Frame", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, BorderSizePixel = 0, Active = true, Parent = shell })
	Theme:Bind(frame, "BackgroundColor3", "Background")
	Util.corner(frame, 18)
	Util.stroke(frame, "Border", 1)
	self.Shell, self.Frame, self._scale = shell, frame, scale

	local glow = Util.new("Frame", { Name = "Glow", BackgroundColor3 = WHITE, Size = UDim2.new(1, 0, 0, 220), BorderSizePixel = 0, Parent = frame })
	local glowGradient = Util.gradient(glow, 70)
	glowGradient.Transparency = NumberSequence.new(0.88, 1)

	shell.InputBegan:Connect(function(input)
		if Util.isPress(input) and shell.ZIndex < Root._z then
			shell.ZIndex = Root.nextZ()
		end
	end)

	-- Topbar -------------------------------------------------------------------
	local top = Util.new("Frame", { Name = "Topbar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, TOPBAR), ZIndex = 4, Parent = frame })
	local dragHandle = Util.new("TextButton", { Name = "DragHandle", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = top })
	local cluster = Util.new("Frame", { Name = "Title", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -150, 1, 0), ZIndex = 5, Parent = top })
	Util.padding(cluster, 14, 0, 0, 0)
	Util.list(cluster, Enum.FillDirection.Horizontal, 10, nil, Enum.VerticalAlignment.Center)

	local menuButton = iconButton(cluster, 1, "menu", "≡", false)
	menuButton.Visible = false
	local logo = Util.new("Frame", { Name = "Logo", BackgroundColor3 = WHITE, Size = UDim2.fromOffset(32, 32), LayoutOrder = 2, BorderSizePixel = 0, Visible = self.Icon ~= nil, Parent = cluster })
	Util.corner(logo, 10)
	Util.gradient(logo, 45)
	if self.Icon then
		Icons:Create(logo, self.Icon, { Size = 18, Color = WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	end
	local titleBlock = Util.new("Frame", { Name = "Block", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), LayoutOrder = 3, Parent = cluster })
	Util.list(titleBlock, nil, 1, nil, Enum.VerticalAlignment.Center)
	self._titleLabel = Util.label({ Name = "Name", Text = self.Title, Weight = "Bold", TextSize = 15, Color = "Text", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), LayoutOrder = 1, Parent = titleBlock })
	self._subtitleLabel = Util.label({ Name = "Subtitle", Text = tostring(self.Subtitle or ""), TextSize = 11, Color = "TextMuted", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), LayoutOrder = 2, Visible = self.Subtitle ~= nil, Parent = titleBlock })
	self._badges = Util.new("Frame", { Name = "Badges", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 4, Parent = cluster })
	Util.list(self._badges, Enum.FillDirection.Horizontal, 6, nil, Enum.VerticalAlignment.Center)
	for index, badge in opts.Badges or {} do
		addBadge(self._badges, badge, index)
	end

	local controls = Util.new("Frame", { Name = "Controls", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32), ZIndex = 5, Parent = top })
	Util.list(controls, Enum.FillDirection.Horizontal, 2, nil, Enum.VerticalAlignment.Center)
	local searchButton = iconButton(controls, 1, "search", "?", false)
	local minimizeButton = iconButton(controls, 2, "minus", "–", false)
	local closeButton = iconButton(controls, 3, "x", "×", true)

	-- Body ---------------------------------------------------------------------
	local body = Util.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, TOPBAR), Size = UDim2.new(1, 0, 1, -TOPBAR), Parent = frame })
	self._body = body

	local content = Util.new("Frame", {
		Name = "Content", Position = UDim2.fromOffset(SIDEBAR, 0), Size = UDim2.new(1, -SIDEBAR - MARGIN, 1, -MARGIN), ClipsDescendants = true, ZIndex = 1, Parent = body,
	})
	Theme:Bind(content, "BackgroundColor3", "Panel")
	Util.corner(content, 14)
	Util.stroke(content, "Border", 1)
	local header = Util.new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), Parent = content })
	Util.padding(header, 20, 0)
	Util.list(header, nil, 1, nil, Enum.VerticalAlignment.Center)
	self._tabTitle = Util.label({ Name = "TabTitle", Weight = "SemiBold", TextSize = 16, Color = "Text", Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, Parent = header })
	self._tabDescription = Util.label({ Name = "TabDescription", TextSize = 12, Color = "TextMuted", Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 2, Visible = false, TextTruncate = Enum.TextTruncate.AtEnd, Parent = header })
	local headerLine = Util.new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 58), BorderSizePixel = 0, Parent = content })
	Theme:Bind(headerLine, "BackgroundColor3", "Border")
	self._pages = Util.new("Frame", { Name = "Pages", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(0, 59), Size = UDim2.new(1, 0, 1, -59), Parent = content })

	self._results = Util.new("ScrollingFrame", {
		Name = "Results", Visible = false, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 59), Size = UDim2.new(1, 0, 1, -59),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 3, ZIndex = 3, Parent = content,
	})
	Theme:Bind(self._results, "BackgroundColor3", "Panel")
	Theme:Bind(self._results, "ScrollBarImageColor3", "BorderStrong")
	Util.padding(self._results, 10, 10)
	Util.list(self._results, nil, 4)

	local scrim = Util.new("TextButton", {
		Name = "Scrim", Text = "", AutoButtonColor = false, BackgroundColor3 = Util.BLACK, BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 8, Parent = body,
	})
	self._scrim = scrim

	-- Sidebar --------------------------------------------------------------------
	local sidebar = Util.new("Frame", { Name = "Sidebar", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(0, SIDEBAR, 1, -MARGIN), ZIndex = 9, Parent = body })
	Theme:Bind(sidebar, "BackgroundColor3", "Panel")
	Util.corner(sidebar, 14)
	self._sidebar = sidebar

	local searchHolder = Util.new("Frame", { Name = "Search", Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, TOUCH and 40 or 36), ZIndex = 10, Parent = sidebar })
	Theme:Bind(searchHolder, "BackgroundColor3", "Surface")
	Util.corner(searchHolder, 10)
	local searchState = { focus = false }
	local searchStroke = Util.stroke(searchHolder, nil, 1)
	Theme:Bind(searchStroke, "Color", function(c)
		return searchState.focus and c.Accent or c.Border
	end)
	Icons:Create(searchHolder, "search", { Size = 14, Color = "TextFaint", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0), ZIndex = 11 })
	local searchBox = Util.label({
		Class = "TextBox", Name = "Box", PlaceholderText = tostring(opts.SearchPlaceholder or "Search"), ClearTextOnFocus = false,
		TextSize = 13, Color = "Text", Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -58, 1, 0), ZIndex = 11, Parent = searchHolder,
	})
	Theme:Bind(searchBox, "PlaceholderColor3", "TextFaint")
	local clearButton = Util.new("TextButton", { Name = "Clear", Text = "", BackgroundTransparency = 1, Visible = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 11, Parent = searchHolder })
	Icons:Create(clearButton, "x", { Size = 12, Color = "TextMuted", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 12 })
	self._searchBox = searchBox

	local showUser = opts.ShowUser ~= false
	local footerHeight = showUser and 60 or 8
	self._tabList = Util.new("ScrollingFrame", {
		Name = "Tabs", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48 - footerHeight),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 0, ZIndex = 10, Parent = sidebar,
	})
	Util.padding(self._tabList, 12, 2, 12, 4)
	Util.list(self._tabList, nil, 3)

	if showUser then
		local user = type(opts.User) == "table" and opts.User or {}
		local localPlayer = Players.LocalPlayer
		local footer = Util.new("Frame", { Name = "User", BackgroundTransparency = 1, Position = UDim2.new(0, 12, 1, -52), Size = UDim2.new(1, -24, 0, 44), ZIndex = 10, Parent = sidebar })
		local avatar = Util.new("ImageLabel", { Name = "Avatar", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(36, 36), BorderSizePixel = 0, ZIndex = 11, Parent = footer })
		Theme:Bind(avatar, "BackgroundColor3", "SurfaceActive")
		Util.corner(avatar, 18)
		task.spawn(function()
			local ok, image = pcall(Players.GetUserThumbnailAsync, Players, user.UserId or localPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if ok and avatar.Parent then
				avatar.Image = image
			end
		end)
		Util.label({ Name = "Name", Text = tostring(user.Name or localPlayer.DisplayName), Weight = "SemiBold", TextSize = 13, Color = "Text", TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(46, 4), Size = UDim2.new(1, -46, 0, 18), ZIndex = 11, Parent = footer })
		Util.label({ Name = "Subtitle", Text = tostring(user.Subtitle or self.Author and ("by " .. self.Author) or ("VidorUI " .. VERSION)), TextSize = 11, Color = "TextMuted", TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(46, 22), Size = UDim2.new(1, -46, 0, 16), ZIndex = 11, Parent = footer })
	end

	-- Resize grip ---------------------------------------------------------------
	local grip = Util.new("TextButton", { Name = "Grip", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.new(1, -22, 1, -22), Size = UDim2.fromOffset(22, 22), ZIndex = 30, Visible = self.Resizable, Parent = frame })
	for index = 1, 2 do
		local tick = Util.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2 + (index - 1) * 3, 0.5, 2 + (index - 1) * 3),
			Size = UDim2.fromOffset(index * 4 + 2, 1), Rotation = -45, BorderSizePixel = 0, ZIndex = 31, Parent = grip,
		})
		Theme:Bind(tick, "BackgroundColor3", "BorderStrong")
	end
	self._grip = grip

	-- Drag pill under the window ----------------------------------------------------
	local pill = Util.new("TextButton", { Name = "Pill", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(120, 18), Parent = shell })
	local pillBar = Util.new("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(84, 4), BorderSizePixel = 0, Parent = pill })
	Theme:Bind(pillBar, "BackgroundColor3", "BorderStrong")
	Util.corner(pillBar, 2)
	pillBar.BackgroundTransparency = 0.35

	-- Floating open button -------------------------------------------------------
	local float = Util.new("TextButton", {
		Name = "VidorUI_Open", Text = "", AutoButtonColor = false, BorderSizePixel = 0, Position = UDim2.new(0, 16, 0.5, -24), Size = UDim2.fromOffset(48, 48), Visible = false, ZIndex = 200, Parent = main,
	})
	Theme:Bind(float, "BackgroundColor3", "Surface")
	Util.corner(float, 14)
	Util.stroke(float, "BorderStrong", 1)
	Icons:Create(float, self.Icon or "layout-dashboard", { Size = 22, Color = "Accent", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	self._float = float

	-- Layout / state ---------------------------------------------------------------
	function self:_applyRect(animate)
		local currentHeight = self.Minimized and TOPBAR or self._size.Y
		local size = UDim2.fromOffset(self._size.X, currentHeight)
		local position = UDim2.fromOffset(self._pos.X + self._size.X / 2, self._pos.Y + currentHeight / 2)
		if animate then
			Util.tween(shell, { Size = size, Position = position }, 0.22, Enum.EasingStyle.Quint)
		else
			shell.Size, shell.Position = size, position
		end
	end

	function self:_setDrawer(open)
		if not self._compact then
			return
		end
		self._drawerOpen = open
		Util.tween(sidebar, { Position = UDim2.fromOffset(open and 0 or -SIDEBAR - 8, 0) }, 0.2, Enum.EasingStyle.Quint)
		scrim.Visible = true
		Util.tween(scrim, { BackgroundTransparency = open and 0.5 or 1 }, 0.2).Completed:Once(function()
			if not self._drawerOpen then
				scrim.Visible = false
			end
		end)
	end

	function self:_layout()
		local compact = self._size.X < COMPACT_BELOW
		if compact == self._compact then
			return
		end
		self._compact, self._drawerOpen = compact, false
		menuButton.Visible = compact
		scrim.Visible = false
		sidebar.BackgroundTransparency = compact and 0 or 1
		if compact then
			content.Position, content.Size = UDim2.fromOffset(MARGIN, 0), UDim2.new(1, -MARGIN * 2, 1, -MARGIN)
			sidebar.Position = UDim2.fromOffset(-SIDEBAR - 8, 0)
		else
			content.Position, content.Size = UDim2.fromOffset(SIDEBAR, 0), UDim2.new(1, -SIDEBAR - MARGIN, 1, -MARGIN)
			sidebar.Position = UDim2.fromOffset(0, 0)
		end
	end

	function self:_lockScroll(lock)
		local tab = self.CurrentTab
		if tab and not tab.Destroyed then
			tab.Page.ScrollingEnabled = not lock
		end
	end

	-- Interaction ------------------------------------------------------------------
	local function startDrag(input)
		if not Util.isPress(input) or not self.Draggable then
			return
		end
		local startMouse = Vector2.new(input.Position.X, input.Position.Y)
		local startPos = self._pos
		ctx:BeginDrag(input, function(position)
			local target = startPos + (Vector2.new(position.X, position.Y) - startMouse)
			local screen = Util.viewport()
			self._pos = Vector2.new(math.clamp(target.X, 80 - self._size.X, screen.X - 80), math.clamp(target.Y, 0, screen.Y - TOPBAR))
			self:_applyRect(false)
		end)
	end
	dragHandle.InputBegan:Connect(startDrag)
	pill.InputBegan:Connect(startDrag)

	grip.InputBegan:Connect(function(input)
		if not Util.isPress(input) or not self.Resizable or self.Minimized then
			return
		end
		local startMouse = Vector2.new(input.Position.X, input.Position.Y)
		local startSize = self._size
		ctx:BeginDrag(input, function(position)
			local screen = Util.viewport()
			local delta = Vector2.new(position.X, position.Y) - startMouse
			local maxX = math.max(self._limitMin.X, math.min(self._limitMax.X, screen.X - self._pos.X - 4))
			local maxY = math.max(self._limitMin.Y, math.min(self._limitMax.Y, screen.Y - self._pos.Y - 4))
			self._size = Vector2.new(math.clamp(startSize.X + delta.X, self._limitMin.X, maxX), math.clamp(startSize.Y + delta.Y, self._limitMin.Y, maxY))
			self:_applyRect(false)
			self:_layout()
		end)
	end)

	minimizeButton.Activated:Connect(function()
		self:ToggleMinimize()
	end)
	closeButton.Activated:Connect(function()
		self:Close()
	end)
	menuButton.Activated:Connect(function()
		self:_setDrawer(not self._drawerOpen)
	end)
	searchButton.Activated:Connect(function()
		if self.Minimized then
			self:Restore()
		end
		self:_setDrawer(true)
		task.defer(function()
			searchBox:CaptureFocus()
		end)
	end)
	scrim.Activated:Connect(function()
		self:_setDrawer(false)
	end)
	float.InputBegan:Connect(function(input)
		if not Util.isPress(input) then
			return
		end
		local startMouse = Vector2.new(input.Position.X, input.Position.Y)
		local startPos = float.AbsolutePosition
		local moved = false
		ctx:BeginDrag(input, function(position)
			local delta = Vector2.new(position.X, position.Y) - startMouse
			if delta.Magnitude > 6 then
				moved = true
			end
			if moved then
				local screen = Util.viewport()
				float.Position = UDim2.fromOffset(math.clamp(startPos.X + delta.X, 0, screen.X - 48), math.clamp(startPos.Y + delta.Y, 0, screen.Y - 48))
			end
		end, function()
			if not moved then
				self:Open()
			end
		end)
	end)

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		clearButton.Visible = searchBox.Text ~= ""
		self:_search(searchBox.Text)
	end)
	searchBox.Focused:Connect(function()
		searchState.focus = true
		Theme:Refresh(searchStroke, true)
	end)
	searchBox.FocusLost:Connect(function()
		searchState.focus = false
		Theme:Refresh(searchStroke, true)
	end)
	clearButton.Activated:Connect(function()
		searchBox.Text = ""
	end)

	-- Global input: one set of connections per window, all in the Maid -----------------
	self.Maid:Add(UserInputService.InputChanged:Connect(function(input)
		ctx:HandleChanged(input)
	end))
	self.Maid:Add(UserInputService.InputEnded:Connect(function(input)
		ctx:HandleEnded(input)
	end))
	self.Maid:Add(UserInputService.InputBegan:Connect(function(input, processed)
		if ctx:HandleKey(input, processed) then
			return
		end
		if not processed and self.ToggleKey and input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
	end))
	self.Maid:Add(shell:GetPropertyChangedSignal("Parent"):Connect(function()
		if not shell.Parent and not self.Destroyed then
			self:Destroy()
		end
	end))
	local camera = workspace.CurrentCamera
	if camera then
		self.Maid:Add(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			local screen = Util.viewport()
			self._limitMax = Vector2.new(math.max(self._limitMin.X, math.min(self.MaxSize.X, screen.X - 16)), math.max(self._limitMin.Y, math.min(self.MaxSize.Y, screen.Y - 16)))
			self._size = Vector2.new(math.min(self._size.X, self._limitMax.X), math.min(self._size.Y, self._limitMax.Y))
			self._pos = Vector2.new(math.clamp(self._pos.X, 80 - self._size.X, screen.X - 80), math.clamp(self._pos.Y, 0, screen.Y - TOPBAR))
			self:_applyRect(false)
			self:_layout()
		end))
	end

	self.Config = Config.new(self)
	self:_applyRect(false)
	self:_layout()
	Util.tween(scale, { Scale = 1 }, 0.25, Enum.EasingStyle.Quint)
	table.insert(Windows, self)
	if opts.StartMinimized then
		self:Minimize()
	end
	return self
end

---------------------------------------------------------------- State
function Window:Open()
	if self.Destroyed or self.Visible then
		return
	end
	self.Visible = true
	self.Shell.Visible = true
	self.Shell.ZIndex = Root.nextZ()
	self._scale.Scale = 0.94
	Util.tween(self._scale, { Scale = 1 }, 0.22, Enum.EasingStyle.Quint)
	self._float.Visible = false
end

function Window:Close()
	if self.Destroyed or not self.Visible then
		return
	end
	self.Visible = false
	self.Ctx:EndDrag()
	Util.tween(self._scale, { Scale = 0.94 }, 0.15)
	task.delay(0.15, function()
		if not self.Visible and not self.Destroyed then
			self.Shell.Visible = false
		end
	end)
	if self.FloatingButton then
		self._float.Visible = true
	end
	Util.safe(self.Options.OnClose, self)
end

function Window:Toggle()
	if self.Visible then
		self:Close()
	else
		self:Open()
	end
end

function Window:SetVisible(value)
	if value then
		self:Open()
	else
		self:Close()
	end
end

function Window:Minimize()
	if self.Destroyed or self.Minimized then
		return
	end
	self.Minimized = true
	self._grip.Visible = false
	self:_setDrawer(false)
	self:_applyRect(true)
	task.delay(0.22, function()
		if self.Minimized and not self.Destroyed then
			self._body.Visible = false
		end
	end)
end

function Window:Restore()
	if self.Destroyed or not self.Minimized then
		return
	end
	self.Minimized = false
	self._body.Visible = true
	self._grip.Visible = self.Resizable
	self:_applyRect(true)
end

function Window:ToggleMinimize()
	if self.Minimized then
		self:Restore()
	else
		self:Minimize()
	end
end

function Window:SetTitle(text)
	self.Title = tostring(text)
	self._titleLabel.Text = self.Title
end

function Window:SetSubtitle(text)
	self.Subtitle = text
	self._subtitleLabel.Text = tostring(text or "")
	self._subtitleLabel.Visible = text ~= nil
end

function Window:AddBadge(badge)
	addBadge(self._badges, badge, #self._badges:GetChildren() + 1)
end

function Window:Notify(opts)
	return Notify.push(opts)
end

function Window:GetFlag(flag)
	local component = self.Ctx.Flags[flag]
	return component and component:Get() or nil
end

function Window:SetFlag(flag, value, silent)
	local component = self.Ctx.Flags[flag]
	if component then
		component:Set(value, silent)
	end
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.Ctx:EndDrag()
	self.Config:Destroy()
	self.Maid:Clean()
	for _, tab in table.clone(self.Tabs) do
		tab.Destroyed = true
	end
	self.Shell:Destroy()
	self._float:Destroy()
	local index = table.find(Windows, self)
	if index then
		table.remove(Windows, index)
	end
end

require("window/Tabs")(Window)

Window.VERSION = VERSION
return Window
