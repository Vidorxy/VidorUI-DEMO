--!nonstrict
-- Dropdown and MultiDropdown (inline drawer, optional search, per-option icon/description).
local Util = require("core/Util")
local Theme = require("core/Theme")
local Icons = require("systems/Icons")
local Base = require("components/Base")

local TOUCH = Util.TOUCH

local function normalizeItems(options)
	local items = {}
	for index, option in options or {} do
		if type(option) == "table" then
			local name = option.Name ~= nil and tostring(option.Name) or tostring(option.Value or index)
			local value = option.Value
			if value == nil then
				value = name
			end
			table.insert(items, { Name = name, Value = value, Icon = option.Icon, Description = option.Description })
		else
			table.insert(items, { Name = tostring(option), Value = option })
		end
	end
	return items
end

local function build(container, opts, multi)
	local kind = multi and "MultiDropdown" or "Dropdown"
	opts = Util.options(kind, opts)
	local wrapper = Base.newWrapper(opts.Name)
	Util.list(wrapper)
	local row = Base.makeRow(opts, { clickable = true, control = { 150, 28 } })
	row.Root.LayoutOrder = 1
	row.Root.Parent = wrapper
	local self = Base.Component.new(container, kind, opts, wrapper, row)

	local state = { open = false, items = normalizeItems(opts.Options), value = nil, selected = {}, filter = "" }

	local field = Util.new("Frame", { Name = "Field", Size = UDim2.fromScale(1, 1), Parent = row.Control })
	Theme:Bind(field, "BackgroundColor3", "Background")
	Util.corner(field, 7)
	Util.stroke(field, "Border", 1)
	local readout = Util.label({
		Name = "Readout", TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -32, 1, 0), Parent = field,
		Color = function(c)
			local empty = multi and next(state.selected) == nil or (not multi and state.value == nil)
			return empty and c.TextFaint or c.Text
		end,
	})
	local chevron = Icons:Create(field, "chevron-down", { Size = 14, Color = "TextMuted", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })

	local wrap, panel = Base.makeDrawer(wrapper)
	Util.padding(panel, 6)
	Util.list(panel, nil, 6)
	local searchBox
	if opts.Searchable then
		searchBox = Util.field(panel, { Name = "Search", Placeholder = "Search…", Size = UDim2.new(1, 0, 0, 28) })
		searchBox.LayoutOrder = 1
	end
	local listScroll = Util.new("ScrollingFrame", {
		Name = "Options", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 3, Parent = panel,
	})
	Theme:Bind(listScroll, "ScrollBarImageColor3", "BorderStrong")
	local listLayout = Util.list(listScroll, nil, 2)

	local function targetHeight()
		local listHeight = math.min(math.max(listLayout.AbsoluteContentSize.Y, 4), 190)
		listScroll.Size = UDim2.new(1, 0, 0, listHeight)
		return 4 + 12 + (searchBox and 34 or 0) + listHeight
	end
	local function selectedCount()
		local count = 0
		for _ in state.selected do
			count += 1
		end
		return count
	end
	local function isSelected(item)
		if multi then
			return state.selected[item.Value] == true
		end
		return state.value ~= nil and state.value == item.Value
	end
	local function updateReadout()
		if multi then
			local names = {}
			for _, item in state.items do
				if state.selected[item.Value] then
					table.insert(names, item.Name)
				end
			end
			if #names == 0 then
				readout.Text = opts.Placeholder or "None"
			elseif #names <= 2 then
				readout.Text = table.concat(names, ", ")
			else
				readout.Text = #names .. " selected"
			end
		else
			local text = opts.Placeholder or "Select…"
			for _, item in state.items do
				if isSelected(item) then
					text = item.Name
				end
			end
			readout.Text = text
		end
		Theme:Refresh(readout, true)
	end
	local function refreshItems()
		for _, item in state.items do
			local ui = item.ui
			if ui then
				Theme:Refresh(ui.Name, true)
				if multi then
					Theme:Refresh(ui.Stroke, true)
					Icons:SetTransparency(ui.Check, isSelected(item) and 0 or 1, true)
					Util.tween(ui.Fill, { BackgroundTransparency = isSelected(item) and 0 or 1 }, 0.12)
				else
					Util.tween(ui.Button, { BackgroundTransparency = isSelected(item) and 0.7 or 1 }, 0.12)
				end
			end
		end
		updateReadout()
	end
	local function orderedValues()
		local values = {}
		for _, item in state.items do
			if state.selected[item.Value] then
				table.insert(values, item.Value)
			end
		end
		return values
	end
	local function setOpen(open)
		state.open = open
		Util.tween(chevron, { Rotation = open and 180 or 0 }, 0.15)
		if open then
			wrap.Visible = true
			Util.tween(wrap, { Size = UDim2.new(1, 0, 0, targetHeight()) }, 0.2, Enum.EasingStyle.Quint)
		else
			Util.tween(wrap, { Size = UDim2.new(1, 0, 0, 0) }, 0.15).Completed:Once(function()
				if not state.open then
					wrap.Visible = false
				end
			end)
		end
	end
	local function choose(item)
		if multi then
			if state.selected[item.Value] then
				state.selected[item.Value] = nil
			else
				if opts.MaxSelection and selectedCount() >= opts.MaxSelection then
					return
				end
				state.selected[item.Value] = true
			end
			refreshItems()
			self:_fire(orderedValues())
		else
			local changed = state.value ~= item.Value
			state.value = item.Value
			refreshItems()
			if changed then
				self:_fire(item.Value)
			end
			if opts.CloseOnSelect ~= false then
				setOpen(false)
			end
		end
	end
	local function rebuild()
		for _, child in listScroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for index, item in state.items do
			local height = item.Description and 44 or (TOUCH and 38 or 32)
			local button = Util.new("TextButton", {
				Name = item.Name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, height), LayoutOrder = index, Parent = listScroll,
			})
			Theme:Bind(button, "BackgroundColor3", "SurfaceActive")
			Util.corner(button, 7)
			local ui = { Button = button }
			local inset = 10
			if multi then
				local box = Util.new("Frame", { Name = "Box", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.fromOffset(16, 16), Parent = button })
				Theme:Bind(box, "BackgroundColor3", "SurfaceActive")
				Util.corner(box, 5)
				ui.Stroke = Util.stroke(box, nil, 1)
				Theme:Bind(ui.Stroke, "Color", function(c)
					return isSelected(item) and c.Accent or c.BorderStrong
				end)
				ui.Fill = Util.new("Frame", { Name = "Fill", BackgroundColor3 = Util.WHITE, Size = UDim2.fromScale(1, 1), BackgroundTransparency = isSelected(item) and 0 or 1, Parent = box })
				Util.corner(ui.Fill, 5)
				Util.gradient(ui.Fill, 45)
				ui.Check = Icons:Create(box, "check", { Size = 11, Color = Util.WHITE, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2 })
				Icons:SetTransparency(ui.Check, isSelected(item) and 0 or 1)
				inset = 34
			else
				button.BackgroundTransparency = isSelected(item) and 0.7 or 1
			end
			if item.Icon then
				Icons:Create(button, item.Icon, { Size = 14, Color = "TextMuted", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, inset, 0.5, 0) })
				inset += 22
			end
			ui.Name = Util.label({
				Name = "Name", Text = item.Name, TextSize = 12, Weight = "Medium", TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(inset, item.Description and 6 or 0), Size = UDim2.new(1, -inset - 10, 0, item.Description and 16 or height), Parent = button,
				Color = function(c)
					return (not multi and isSelected(item)) and c.Accent or c.Text
				end,
			})
			if item.Description then
				Util.label({ Text = item.Description, TextSize = 11, Color = "TextMuted", TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(inset, 23), Size = UDim2.new(1, -inset - 10, 0, 14), Parent = button })
			end
			item.ui = ui
			button.MouseEnter:Connect(function()
				if multi or not isSelected(item) then
					Util.tween(button, { BackgroundTransparency = 0.5 }, 0.1)
				end
			end)
			button.MouseLeave:Connect(function()
				Util.tween(button, { BackgroundTransparency = (not multi and isSelected(item)) and 0.7 or 1 }, 0.12)
			end)
			button.Activated:Connect(function()
				choose(item)
			end)
		end
		updateReadout()
	end

	local function applyFilter()
		for _, item in state.items do
			if item.ui then
				local query = state.filter
				item.ui.Button.Visible = query == "" or Util.contains(item.Name, query) or (item.Description ~= nil and Util.contains(item.Description, query))
			end
		end
	end
	if searchBox then
		searchBox:GetPropertyChangedSignal("Text"):Connect(function()
			state.filter = searchBox.Text
			applyFilter()
		end)
	end
	listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if state.open then
			wrap.Size = UDim2.new(1, 0, 0, targetHeight())
		end
	end)

	local function findItem(value)
		for _, item in state.items do
			if item.Value == value or item.Name == value then
				return item
			end
		end
		return nil
	end
	function self:Set(value, silent)
		if self.Destroyed then
			return
		end
		if multi then
			if type(value) ~= "table" then
				return
			end
			state.selected = {}
			for _, entry in value do
				local item = findItem(entry)
				if item then
					state.selected[item.Value] = true
				end
			end
			refreshItems()
			if not silent then
				self:_fire(orderedValues())
			end
		else
			local item = value ~= nil and findItem(value) or nil
			if value ~= nil and not item then
				warn("[VidorUI] " .. kind .. " '" .. opts.Name .. "': unknown option '" .. tostring(value) .. "'")
				return
			end
			state.value = item and item.Value or nil
			refreshItems()
			if not silent then
				self:_fire(state.value)
			end
		end
	end
	function self:Get()
		if multi then
			return orderedValues()
		end
		return state.value
	end
	function self:Refresh(options, keepSelection)
		state.items = normalizeItems(options)
		if keepSelection then
			if multi then
				local kept = {}
				for _, item in state.items do
					kept[item.Value] = state.selected[item.Value]
				end
				state.selected = kept
			elseif not findItem(state.value) then
				state.value = nil
			end
		else
			state.value, state.selected = nil, {}
		end
		rebuild()
		applyFilter()
	end
	function self:Open()
		setOpen(true)
	end
	function self:Close()
		setOpen(false)
	end
	function self:Deserialize(value)
		if multi and type(value) ~= "table" then
			return false
		end
		self:Set(value)
		return true
	end

	rebuild()
	if multi then
		self.DefaultValue = type(opts.Default) == "table" and opts.Default or {}
		self:Set(self.DefaultValue, true)
	else
		self.DefaultValue = opts.Default
		if opts.Default ~= nil then
			self:Set(opts.Default, true)
		end
	end
	row.Root.Activated:Connect(function()
		setOpen(not state.open)
	end)
	return self
end

return {
	Dropdown = function(container, opts)
		return build(container, opts, false)
	end,
	MultiDropdown = function(container, opts)
		return build(container, opts, true)
	end,
}
