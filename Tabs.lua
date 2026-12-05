--!nonstrict
-- Tabs, tab sections and window search. Mixed into the Window class.
local Util = require("core/Util")
local Theme = require("core/Theme")
local Icons = require("systems/Icons")
local Base = require("components/Base")

local TOUCH = Util.TOUCH

local function highlightMatch(text, query)
	local first, last = string.find(string.lower(text), string.lower(query), 1, true)
	if not first then
		return Util.escape(text)
	end
	return string.format('%s<b><font color="%s">%s</font></b>%s', Util.escape(text:sub(1, first - 1)), Util.hex(Theme.Colors.Accent), Util.escape(text:sub(first, last)), Util.escape(text:sub(last + 1)))
end

local function entryPath(entry)
	local names = {}
	local node = entry.Container
	while node do
		if node.Kind == "Section" or node.Kind == "Subsection" or node.Kind == "Group" then
			table.insert(names, 1, node.Name)
		end
		node = node.Parent
	end
	if entry.Tab then
		table.insert(names, 1, entry.Tab.Name)
	end
	return table.concat(names, "  ›  ")
end

local function flash(target)
	local glow = Util.new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 15, Parent = target })
	Theme:Bind(glow, "BackgroundColor3", "Accent")
	Util.corner(glow, 10)
	Util.tween(glow, { BackgroundTransparency = 1 }, 1.4).Completed:Once(function()
		glow:Destroy()
	end)
end

return function(Window)
	function Window:CreateTabSection(opts)
		opts = Util.options("TabSection", opts)
		self._tabCount += 1
		local window = self
		local root = Util.new("Frame", { Name = opts.Name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = self._tabCount, ZIndex = 10, Parent = self._tabList })
		Util.list(root, nil, 3)
		local expandable = opts.Expandable == true
		local header = Util.new(expandable and "TextButton" or "Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 1, ZIndex = 10, Parent = root })
		if expandable then
			header.Text = ""
			header.AutoButtonColor = false
		end
		Util.padding(header, 6, 6, 4, 0)
		Util.list(header, Enum.FillDirection.Horizontal, 0, nil, Enum.VerticalAlignment.Center)
		Util.label({ Name = "Title", Text = opts.Name, Weight = "Medium", TextSize = 12, Color = "TextFaint", Size = UDim2.new(1, -20, 1, 0), LayoutOrder = 1, ZIndex = 10, Parent = header })
		local chevron
		if expandable then
			chevron = Icons:Create(header, "chevron-down", { Size = 12, Color = "TextFaint", LayoutOrder = 2, ZIndex = 10 })
		end
		local list = Util.new("Frame", { Name = "List", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, ZIndex = 10, Parent = root })
		Util.list(list, nil, 3)

		local section = { Name = opts.Name, Open = opts.Open ~= false, _list = list, _root = root, Window = window }
		function section:SetOpen(open)
			self.Open = open
			list.Visible = open
			if chevron then
				Util.tween(chevron, { Rotation = open and 0 or -90 }, 0.15)
			end
		end
		function section:CreateTab(tabOpts)
			local copy = table.clone(type(tabOpts) == "table" and tabOpts or {})
			copy.Section = self
			return window:CreateTab(copy)
		end
		function section:Destroy()
			for _, tab in table.clone(window.Tabs) do
				if tab.Section == self then
					tab:Destroy()
				end
			end
			root:Destroy()
		end
		if expandable then
			header.Activated:Connect(function()
				section:SetOpen(not section.Open)
			end)
		end
		section:SetOpen(section.Open)
		return section
	end

	function Window:CreateTab(opts)
		opts = Util.options("Tab", opts)
		local window, ctx = self, self.Ctx
		self._tabCount += 1
		local parentList = opts.Section and opts.Section._list or self._tabList

		local state = { active = false, hover = false }
		local button = Util.new("TextButton", {
			Name = opts.Name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, TOUCH and 42 or 38), LayoutOrder = self._tabCount, ZIndex = 10, Parent = parentList,
		})
		Theme:Bind(button, "BackgroundColor3", "SurfaceActive")
		Util.corner(button, 10)
		local stroke = Util.stroke(button, "BorderStrong", 1)
		stroke.Transparency = 1

		local tab = Base.Container.new(ctx, nil, {})
		tab.Kind, tab.Name, tab.Window, tab.Button, tab.Options, tab.Section = "Tab", opts.Name, window, button, opts, opts.Section
		tab.Tab, tab._state = tab, state

		local function dimmed()
			return tab.Disabled or tab.Locked
		end
		local icon
		if opts.Icon then
			icon = Icons:Create(button, opts.Icon, {
				Size = 17, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ZIndex = 11,
				Color = function(c)
					if dimmed() then
						return c.TextFaint
					end
					return state.active and c.Accent or c.TextMuted
				end,
			})
		end
		local textInset = opts.Icon and 42 or 16
		local label = Util.label({
			Name = "Label", Text = opts.Name, Weight = "Medium", TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 11,
			Position = UDim2.fromOffset(textInset, 0), Size = UDim2.new(1, -textInset - 36, 1, 0), Parent = button,
			Color = function(c)
				if dimmed() then
					return c.TextFaint
				end
				return (state.active or state.hover) and c.Text or c.TextMuted
			end,
		})
		local badge = Util.new("Frame", { Name = "Badge", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), BorderSizePixel = 0, Visible = false, ZIndex = 11, BackgroundColor3 = Util.WHITE, Parent = button })
		Util.corner(badge, 9)
		Util.gradient(badge, 0)
		Util.padding(badge, 7, 0)
		local badgeLabel = Util.label({ Weight = "Bold", TextSize = 10, Color = "AccentText", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 12, Parent = badge })
		local lockIcon = Icons:Create(button, "lock", { Size = 13, Color = "TextFaint", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), ZIndex = 11 })
		lockIcon.Visible = false

		local page = Util.new("ScrollingFrame", {
			Name = opts.Name, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false,
			AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = TOUCH and 2 or 3,
			ScrollingDirection = Enum.ScrollingDirection.Y, Parent = self._pages,
		})
		Theme:Bind(page, "ScrollBarImageColor3", "BorderStrong")
		local pageContent = Util.new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = page })
		Util.list(pageContent, nil, 8)
		Util.padding(pageContent, 14, 12, 14, 28)
		tab.Content, tab.Page, tab._root = pageContent, page, button

		function tab:_refresh()
			Theme:Refresh(label, true)
			if icon then
				Theme:Refresh(icon, true)
			end
			Util.tween(button, { BackgroundTransparency = state.active and 0 or ((state.hover and not dimmed()) and 0.65 or 1) }, 0.14)
			Util.tween(stroke, { Transparency = state.active and 0.35 or 1 }, 0.14)
		end
		function tab:Select()
			window:SelectTab(self)
		end
		function tab:SetBadge(text)
			badgeLabel.Text = text ~= nil and tostring(text) or ""
			badge.Visible = text ~= nil and text ~= "" and not self.Locked
		end
		function tab:SetName(text)
			self.Name = tostring(text)
			label.Text, page.Name = self.Name, self.Name
			if self._entry then
				self._entry.Name = self.Name
			end
			if window.CurrentTab == self then
				window._tabTitle.Text = self.Name
			end
		end
		function tab:SetDescription(text)
			self.Description = text
			if self._entry then
				self._entry.Description = text or ""
			end
			if window.CurrentTab == self then
				window._tabDescription.Text = text or ""
				window._tabDescription.Visible = (text or "") ~= ""
			end
		end
		function tab:SetDisabled(value)
			self.Disabled = value == true
			self:_refresh()
		end
		function tab:SetLocked(value)
			self.Locked = value == true
			lockIcon.Visible = self.Locked
			badge.Visible = badgeLabel.Text ~= "" and not self.Locked
			self:_refresh()
		end
		local baseDestroy = Base.Container.Destroy
		function tab:Destroy()
			if self.Destroyed then
				return
			end
			self.Destroyed = true
			baseDestroy(self)
			local index = table.find(window.Tabs, self)
			if index then
				table.remove(window.Tabs, index)
			end
			page:Destroy()
			button:Destroy()
			if window.CurrentTab == self then
				window.CurrentTab = nil
				for _, other in window.Tabs do
					if not other.Disabled and not other.Locked then
						window:SelectTab(other)
						break
					end
				end
			end
		end

		button.MouseEnter:Connect(function()
			state.hover = true
			tab:_refresh()
		end)
		button.MouseLeave:Connect(function()
			state.hover = false
			tab:_refresh()
		end)
		button.Activated:Connect(function()
			if tab.Locked then
				Util.safe(opts.OnLockedClick, tab)
			else
				tab:Select()
			end
		end)

		tab.Description = opts.Description
		tab._entry = ctx:Index({ Kind = "tab", Name = opts.Name, Description = opts.Description or "", Frame = button, Target = tab, Tab = nil })
		table.insert(self.Tabs, tab)
		tab:SetBadge(opts.Badge)
		tab.Disabled = opts.Disabled == true
		tab:SetLocked(opts.Locked == true)
		if not self.CurrentTab and not tab.Disabled and not tab.Locked then
			self:SelectTab(tab)
		end
		return tab
	end

	function Window:SelectTab(tab)
		if self.Destroyed or tab.Destroyed or tab.Disabled or tab.Locked then
			return
		end
		self:_clearSearch()
		self:_setDrawer(false)
		if tab.Section and tab.Section.Open == false then
			tab.Section:SetOpen(true)
		end
		if self.CurrentTab == tab then
			return
		end
		local previous = self.CurrentTab
		if previous and not previous.Destroyed then
			previous.Page.Visible = false
			previous._state.active = false
			previous:_refresh()
		end
		self.CurrentTab = tab
		tab._state.active = true
		tab:_refresh()
		tab.Page.Visible = true
		tab.Page.Position = UDim2.fromOffset(0, 10)
		Util.tween(tab.Page, { Position = UDim2.fromOffset(0, 0) }, 0.24, Enum.EasingStyle.Quint)
		self._tabTitle.Text = tab.Name
		self._tabDescription.Text = tab.Description or ""
		self._tabDescription.Visible = (tab.Description or "") ~= ""
		Util.safe(tab.Options.OnSelect, tab)
	end

	function Window:GetTab(name)
		for _, tab in self.Tabs do
			if tab.Name == name then
				return tab
			end
		end
		return nil
	end

	-------------------------------------------------------------- Search
	function Window:_clearSearch()
		if self._searchActive then
			self._searchActive = false
			self._results.Visible = false
			self._pages.Visible = true
		end
		if self._searchBox.Text ~= "" then
			self._searchBox.Text = ""
		end
	end

	function Window:_search(query)
		query = query:match("^%s*(.-)%s*$")
		if query == "" then
			self._searchActive = false
			self._results.Visible = false
			self._pages.Visible = true
			return
		end
		self._searchActive = true
		self._results.Visible = true
		self._pages.Visible = false
		for _, child in self._results:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end

		local matches = {}
		for _, entry in self.Ctx._index do
			local name, description = entry.Name or "", entry.Description or ""
			local nameHit, descHit = Util.contains(name, query), Util.contains(description, query)
			if (nameHit or descHit) and not (entry.Component and entry.Component.Destroyed) and (entry.Target == nil or not entry.Target.Destroyed) then
				local score = descHit and 1 or 0
				if nameHit then
					score = string.sub(string.lower(name), 1, #query) == string.lower(query) and 4 or 3
				end
				if entry.Kind == "tab" then
					score += 0.5
				end
				table.insert(matches, { entry = entry, score = score, name = name })
			end
		end
		table.sort(matches, function(a, b)
			if a.score ~= b.score then
				return a.score > b.score
			end
			return a.name < b.name
		end)

		if #matches == 0 then
			Util.label({ Text = 'No results for "' .. query .. '"', TextSize = 12, Color = "TextFaint", Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, Parent = self._results })
			return
		end
		for index = 1, math.min(#matches, 40) do
			local entry = matches[index].entry
			local row = Util.new("TextButton", {
				Name = "Result", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index, Parent = self._results,
			})
			Theme:Bind(row, "BackgroundColor3", "SurfaceHover")
			Util.corner(row, 8)
			Util.padding(row, 12, 8)
			Util.list(row, nil, 2)
			Util.label({
				Text = highlightMatch(entry.Name, query), RichText = true, Weight = "Medium", TextSize = 13, Color = "Text",
				Size = UDim2.new(1, 0, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1, Parent = row,
			})
			local path = entry.Kind == "tab" and "Tab" or entryPath(entry)
			if entry.Kind == "section" then
				path = path .. "  ·  Section"
			end
			Util.label({ Text = path, TextSize = 11, Color = "TextFaint", Size = UDim2.new(1, 0, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, Parent = row })
			if (entry.Description or "") ~= "" and Util.contains(entry.Description, query) then
				Util.label({
					Text = highlightMatch(entry.Description, query), RichText = true, TextSize = 11, Color = "TextMuted",
					Size = UDim2.new(1, 0, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 3, Parent = row,
				})
			end
			row.MouseEnter:Connect(function()
				Util.tween(row, { BackgroundTransparency = 0.4 }, 0.1)
			end)
			row.MouseLeave:Connect(function()
				Util.tween(row, { BackgroundTransparency = 1 }, 0.12)
			end)
			row.Activated:Connect(function()
				self:_goto(entry)
			end)
		end
	end

	function Window:_goto(entry)
		if entry.Kind == "tab" then
			self:SelectTab(entry.Target)
			return
		end
		local tab = entry.Tab
		if not tab or tab.Destroyed then
			return
		end
		self:SelectTab(tab)
		local node = entry.Container
		while node do
			if node.SetOpen and node.Open == false then
				node:SetOpen(true)
			end
			node = node.Parent
		end
		if entry.Section and entry.Section.Open == false then
			entry.Section:SetOpen(true)
		end
		task.delay(0.26, function()
			if tab.Destroyed or not entry.Frame.Parent then
				return
			end
			local page = tab.Page
			page.CanvasPosition = Vector2.new(0, math.max(0, entry.Frame.AbsolutePosition.Y - page.AbsolutePosition.Y + page.CanvasPosition.Y - 12))
			flash(entry.Frame)
		end)
	end

	function Window:Search(query)
		self._searchBox.Text = tostring(query or "")
	end
end
