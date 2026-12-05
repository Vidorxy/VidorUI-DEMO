--!nonstrict
-- Sections, subsections, groups and horizontal/vertical stacks.
local Util = require("core/Util")
local Theme = require("core/Theme")
local Icons = require("systems/Icons")
local Base = require("components/Base")

local Container = Base.Container

local function section(container, opts, style)
	local kind = style == "group" and "Group" or style == "sub" and "Subsection" or "Section"
	opts = Util.options(kind, opts)
	local ctx = container.Ctx
	local root = Util.new("Frame", { Name = opts.Name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Util.list(root, nil, 6)
	local holder = root
	if style == "group" then
		holder = Util.new("Frame", { Name = "Box", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ClipsDescendants = true, Parent = root })
		Theme:Bind(holder, "BackgroundColor3", "Surface")
		Util.corner(holder, 12)
		Util.stroke(holder, "Border", 1)
		Util.padding(holder, 10)
		Util.list(holder, nil, 6)
	end

	local collapsible = opts.Collapsible == true
	local header = Util.new(collapsible and "TextButton" or "Frame", {
		Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, Parent = holder,
	})
	if collapsible then
		header.Text = ""
		header.AutoButtonColor = false
	end
	Util.padding(header, 4, 0)
	Util.list(header, Enum.FillDirection.Horizontal, 8, nil, Enum.VerticalAlignment.Center)
	local chevron
	if collapsible then
		chevron = Icons:Create(header, "chevron-down", { Size = 14, Color = "TextMuted", LayoutOrder = 1 })
	end
	if opts.Icon then
		Icons:Create(header, opts.Icon, { Size = 14, Color = style == "group" and "Accent" or "TextMuted", LayoutOrder = 2 })
	end
	local title = Util.label({
		Name = "Title", Text = opts.Name, Weight = "SemiBold", TextSize = style == "group" and 13 or 12, Color = style == "group" and "Text" or "TextMuted",
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), LayoutOrder = 3, Parent = header,
	})

	local content = Util.new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = holder })
	Util.list(content, nil, 6)
	if style == "sub" then
		Util.padding(content, 12, 0, 0, 0)
		local guide = Util.new("Frame", { Name = "Guide", Position = UDim2.fromOffset(-6, 0), Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0, Parent = content })
		Theme:Bind(guide, "BackgroundColor3", "Border")
		Util.corner(guide, 1)
	end

	local node = Container.new(ctx, content, { Tab = container.Tab, Parent = container, Root = root })
	node.Kind, node.Name, node.Open = kind, opts.Name, opts.Open ~= false
	container:_place(root)
	container._children[node] = true
	node._entry = ctx:Index({ Kind = "section", Name = opts.Name, Description = "", Frame = root, Tab = container.Tab, Container = container, Section = node })

	function node:SetOpen(open)
		self.Open = open
		content.Visible = open
		if chevron then
			Util.tween(chevron, { Rotation = open and 0 or -90 }, 0.15)
		end
	end
	function node:SetName(text)
		self.Name = tostring(text)
		self._entry.Name = self.Name
		title.Text = self.Name
	end
	function node:SetVisible(value)
		root.Visible = value
	end
	function node:Toggle()
		self:SetOpen(not self.Open)
	end
	if collapsible then
		header.Activated:Connect(function()
			node:Toggle()
		end)
	end
	node:SetOpen(node.Open)
	return node
end

local function stack(container, opts, horizontal)
	opts = Util.options(horizontal and "HorizontalStack" or "VerticalStack", opts)
	local root = Util.new("Frame", { Name = opts.Name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Util.list(root, horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical, tonumber(opts.Gap) or 6)
	local node = Container.new(container.Ctx, root, { Tab = container.Tab, Parent = container, Root = root, Horizontal = horizontal })
	node.Kind, node.Name = horizontal and "HorizontalStack" or "VerticalStack", opts.Name
	container:_place(root)
	container._children[node] = true
	return node
end

return {
	Section = function(c, o) return section(c, o, nil) end,
	Subsection = function(c, o) return section(c, o, "sub") end,
	Group = function(c, o) return section(c, o, "group") end,
	HorizontalStack = function(c, o) return stack(c, o, true) end,
	VerticalStack = function(c, o) return stack(c, o, false) end,
}
