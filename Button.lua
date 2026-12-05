--!nonstrict
local Util = require("core/Util")
local Theme = require("core/Theme")
local Icons = require("systems/Icons")
local Base = require("components/Base")

local TOUCH = Util.TOUCH

local function Button(container, opts)
	opts = Util.options("Button", opts)
	local style = opts.Style or "Default"
	local wrapper = Base.newWrapper(opts.Name)
	local btn = Util.new("TextButton", {
		Name = "Button", Text = "", AutoButtonColor = false, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = wrapper,
	})
	Util.corner(btn, 10)
	local setHover = Util.buttonSkin(btn, style)
	Util.new("UISizeConstraint", { MinSize = Vector2.new(0, TOUCH and 48 or 40), Parent = btn })
	Util.padding(btn, 14, 9)
	Util.list(btn, nil, 0, nil, Enum.VerticalAlignment.Center)
	local scale = Util.new("UIScale", { Parent = btn })

	local textColor = Util.buttonTextColor(style)
	local function subColor(c)
		if style == "Default" then
			return c.TextMuted
		end
		return textColor(c):Lerp(c.Accent, 0.25)
	end

	local head = Util.new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = btn })
	Util.list(head, Enum.FillDirection.Horizontal, 10, nil, Enum.VerticalAlignment.Center)
	if opts.Icon then
		Icons:Create(head, opts.Icon, { Size = 16, Color = textColor, LayoutOrder = 1 })
	end
	local textColumn = Util.new("Frame", {
		Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(1, -((opts.Icon and 26 or 0) + 26), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = head,
	})
	Util.list(textColumn, nil, 2)
	local title = Util.label({ Name = "Title", Text = opts.Name, Weight = "Medium", TextSize = 13, Color = textColor, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = textColumn })
	local desc = Util.label({
		Name = "Description", Text = opts.Description or "", TextSize = 12, Color = subColor, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Visible = (opts.Description or "") ~= "", Parent = textColumn,
	})
	Icons:Create(head, opts.RightIcon or "chevron-right", { Size = 14, Color = subColor, LayoutOrder = 3 })

	local self = Base.Component.new(container, "Button", opts, wrapper, { Title = title, Desc = desc })
	btn.MouseEnter:Connect(function()
		setHover(true)
	end)
	btn.MouseLeave:Connect(function()
		setHover(false)
		Util.tween(scale, { Scale = 1 }, 0.1)
	end)
	btn.MouseButton1Down:Connect(function()
		Util.tween(scale, { Scale = 0.985 }, 0.06)
	end)
	btn.MouseButton1Up:Connect(function()
		Util.tween(scale, { Scale = 1 }, 0.12)
	end)
	function self:Fire()
		Util.safe(self.Options.Callback)
	end
	btn.Activated:Connect(function()
		self:Fire()
	end)
	function self:Get()
		return nil
	end
	function self:Set() end
	return self
end

return { Button = Button }
