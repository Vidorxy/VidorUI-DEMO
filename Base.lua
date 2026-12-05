--!nonstrict
-- Container + Component base classes and the shared row/drawer factories.
local Util = require("core/Util")
local Theme = require("core/Theme")
local Maid = require("core/Maid")
local Icons = require("systems/Icons")
local Tooltip = require("systems/Tooltip")

local TOUCH = Util.TOUCH

local Base = {}

---------------------------------------------------------------- Container
local Container = {}
Container.__index = Container

function Container.new(ctx, content, extra)
	return setmetatable({
		Ctx = ctx, Content = content, Tab = extra.Tab, Parent = extra.Parent, Horizontal = extra.Horizontal,
		_root = extra.Root, _order = 0, _children = {},
	}, Container)
end

function Container:_place(root)
	self._order += 1
	root.LayoutOrder = self._order
	if self.Horizontal then
		Util.new("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill, Parent = root })
	end
	root.Parent = self.Content
end

function Container:Destroy()
	for child in table.clone(self._children) do
		child:Destroy()
	end
	if self._entry then
		self.Ctx:Unindex(self._entry)
	end
	if self.Parent and self.Parent._children then
		self.Parent._children[self] = nil
	end
	if self._root then
		self._root:Destroy()
	end
end

Base.Container = Container

---------------------------------------------------------------- Component
local Component = {}
Component.__index = Component

function Component.new(container, kind, opts, root, row)
	local ctx = container.Ctx
	local self = setmetatable({
		Kind = kind, Container = container, Ctx = ctx, Options = opts, Frame = root, Name = opts.Name,
		Description = opts.Description, Destroyed = false, _maid = Maid.new(),
	}, Component)
	if row then
		self._row, self._title, self._desc = row, row.Title, row.Desc
	end
	container:_place(root)
	container._children[self] = true
	self._entry = ctx:Index({
		Kind = "component", Name = opts.Name, Description = opts.Description or "", Frame = root,
		Tab = container.Tab, Container = container, Component = self,
	})
	if opts.Flag then
		if ctx.Flags[opts.Flag] then
			warn("[VidorUI] Duplicate flag '" .. tostring(opts.Flag) .. "', the newest component wins")
		end
		ctx.Flags[opts.Flag] = self
		self.Flag = opts.Flag
	end
	if opts.Tooltip then
		Tooltip.attach(root, opts.Tooltip, self._maid)
	end
	if opts.Visible == false then
		root.Visible = false
	end
	if opts.Disabled then
		self:SetDisabled(true)
	end
	if opts.Locked then
		self:SetLocked(true)
	end
	return self
end

function Component:_block()
	if self._blockFrame then
		return self._blockFrame
	end
	local block = Util.new("TextButton", {
		Name = "Block", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 20,
		Visible = false, BorderSizePixel = 0, BackgroundTransparency = 0.35, Parent = self.Frame,
	})
	Theme:Bind(block, "BackgroundColor3", "Background")
	Util.corner(block, 10)
	self._lockIcon = Icons:Create(block, "lock", {
		Size = 14, Color = "TextMuted", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), ZIndex = 21,
	})
	self._lockIcon.Visible = false
	block.Activated:Connect(function()
		if self.Locked and self.Options.OnLockedClick then
			Util.safe(self.Options.OnLockedClick, self)
		end
	end)
	self._blockFrame = block
	return block
end

function Component:_refreshBlock()
	local block = self:_block()
	block.Visible = (self.Disabled or self.Locked) and true or false
	self._lockIcon.Visible = self.Locked and true or false
end

function Component:SetDisabled(value)
	if not self.Destroyed then
		self.Disabled = value == true
		self:_refreshBlock()
	end
end

function Component:SetLocked(value)
	if not self.Destroyed then
		self.Locked = value == true
		self:_refreshBlock()
	end
end

function Component:SetName(text)
	if self.Destroyed then
		return
	end
	self.Name = tostring(text)
	self._entry.Name = self.Name
	if self._title then
		self._title.Text = self.Name
	end
end

function Component:SetDescription(text)
	if self.Destroyed then
		return
	end
	self.Description = text
	self._entry.Description = text or ""
	if self._desc then
		self._desc.Text = text or ""
		self._desc.Visible = (text or "") ~= ""
	end
end

function Component:SetVisible(value)
	if not self.Destroyed then
		self.Frame.Visible = value
	end
end

function Component:SetCallback(fn)
	if type(fn) == "function" then
		self.Options.Callback = fn
	end
end

function Component:Serialize()
	return self:Get()
end

function Component:Deserialize(value)
	self:Set(value)
	return true
end

function Component:_fire(...)
	Util.safe(self.Options.Callback, ...)
	self.Ctx:_changed()
end

function Component:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self._maid:Clean()
	self.Ctx:Unindex(self._entry)
	if self.Flag and self.Ctx.Flags[self.Flag] == self then
		self.Ctx.Flags[self.Flag] = nil
	end
	self.Container._children[self] = nil
	self.Frame:Destroy()
end

Base.Component = Component

---------------------------------------------------------------- Row (card) factory
-- Card: [icon] [title / description] [control]. cfg: clickable, hover, vertical (adds Below slot), control = { w, h }.
function Base.makeRow(opts, cfg)
	cfg = cfg or {}
	local clickable = cfg.clickable
	local state = { hover = false }
	local root = Util.new(clickable and "TextButton" or "Frame", {
		Name = opts.Name, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	})
	if clickable then
		root.Text = ""
		root.AutoButtonColor = false
	end
	Theme:Bind(root, "BackgroundColor3", function(c)
		return state.hover and c.SurfaceHover or c.Surface
	end)
	Util.corner(root, 10)
	local stroke = Util.stroke(root, nil, 1)
	Theme:Bind(stroke, "Color", function(c)
		return state.hover and c.BorderStrong or c.Border
	end)

	local body = Util.new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = root })
	Util.padding(body, 14, TOUCH and 11 or 9)
	Util.new("UISizeConstraint", { MinSize = Vector2.new(0, TOUCH and 50 or 42), Parent = body })
	Util.list(body, nil, 9, nil, Enum.VerticalAlignment.Center)

	local head = Util.new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = body })
	Util.list(head, Enum.FillDirection.Horizontal, 10, nil, Enum.VerticalAlignment.Center)

	local control = cfg.control
	local offset = (opts.Icon and 26 or 0) + (control and (control[1] + 10) or 0)
	local icon = opts.Icon and Icons:Create(head, opts.Icon, { Size = 16, Color = "TextMuted", LayoutOrder = 1 }) or nil

	local textColumn = Util.new("Frame", { Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, -offset, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = head })
	Util.list(textColumn, nil, 2)
	local title = Util.label({
		Name = "Title", Text = opts.Name, Weight = "Medium", TextSize = 13, Color = "Text", TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = textColumn,
	})
	local desc = Util.label({
		Name = "Description", Text = opts.Description or "", TextSize = 12, Color = "TextMuted", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Visible = (opts.Description or "") ~= "", Parent = textColumn,
	})

	local controlFrame
	if control then
		controlFrame = Util.new("Frame", { Name = "Control", BackgroundTransparency = 1, Size = UDim2.fromOffset(control[1], control[2]), LayoutOrder = 3, Parent = head })
	end
	local below
	if cfg.vertical then
		below = Util.new("Frame", { Name = "Below", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = body })
		Util.list(below, nil, 4)
	end

	local function setHover(value)
		state.hover = value
		Theme:Refresh(root, true)
		Theme:Refresh(stroke, true)
	end
	if cfg.hover ~= false then
		root.MouseEnter:Connect(function()
			setHover(true)
		end)
		root.MouseLeave:Connect(function()
			setHover(false)
		end)
	end

	return { Root = root, Body = body, Head = head, Title = title, Desc = desc, Icon = icon, Control = controlFrame, Below = below, Stroke = stroke }
end

function Base.newWrapper(name)
	return Util.new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
end

-- Animated inline panel under a row (dropdowns, color picker). Returns wrap (animate Size.Y) and panel.
function Base.makeDrawer(wrapper)
	local wrap = Util.new("Frame", {
		Name = "Drawer", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 0), Visible = false, LayoutOrder = 2, Parent = wrapper,
	})
	local panel = Util.new("Frame", { Name = "Panel", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 1, -4), Parent = wrap })
	Theme:Bind(panel, "BackgroundColor3", "Surface")
	Util.corner(panel, 10)
	Util.stroke(panel, "Border", 1)
	return wrap, panel
end

return Base
