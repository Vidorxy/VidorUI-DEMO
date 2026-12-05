--!nonstrict
-- Modal dialogs: open (generic), confirm, prompt, loading, changelog.
local TweenService = game:GetService("TweenService")

local Util = require("core/Util")
local Theme = require("core/Theme")
local Root = require("core/Root")
local Icons = require("systems/Icons")
local Notify = require("systems/Notify")

local Dialog = {}

-- opts: Title, Content, Icon, Type, Width, RichText, Dismissable, Buttons = { { Name, Style, Callback(dialog), KeepOpen } }, Build(body, dialog), OnClose
function Dialog.open(opts)
	opts = opts or {}
	local _, overlay = Root.get()
	local kind = Notify.Types[opts.Type or "Info"] or Notify.Types.Info
	local dialog = { Closed = false, _cleanup = {} }

	local layer = Util.new("TextButton", {
		Name = "Dialog", Text = "", AutoButtonColor = false, BackgroundColor3 = Util.BLACK, BackgroundTransparency = 1,
		BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = overlay,
	})
	local card = Util.new("Frame", {
		Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(math.min(opts.Width or 390, Util.viewport().X - 32), 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true, Parent = layer,
	})
	Theme:Bind(card, "BackgroundColor3", "Surface")
	Util.corner(card, 16)
	Util.stroke(card, "BorderStrong", 1)
	local scale = Util.new("UIScale", { Scale = 0.94, Parent = card })
	Util.padding(card, 22, 20)
	Util.list(card, nil, 14)

	if opts.Title or opts.Icon then
		local head = Util.new("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = card })
		Util.list(head, Enum.FillDirection.Horizontal, 10, nil, Enum.VerticalAlignment.Center)
		if opts.Icon ~= false and (opts.Icon or opts.Type) then
			Icons:Create(head, opts.Icon or kind.Icon, { Size = 20, Color = kind.Color, LayoutOrder = 1 })
		end
		Util.label({
			Name = "Title", Text = opts.Title or "", Weight = "SemiBold", TextSize = 16, Color = "Text", TextWrapped = true,
			Size = UDim2.new(1, -32, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = head,
		})
	end
	local content = Util.label({
		Name = "Content", Text = opts.Content or "", TextSize = 13, Color = "TextMuted", TextWrapped = true, RichText = opts.RichText == true,
		TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
		Visible = (opts.Content or "") ~= "", Parent = card,
	})
	local bodyFrame = Util.new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = card })
	Util.list(bodyFrame, nil, 8)

	dialog.Layer, dialog.Card, dialog.Body, dialog.ContentLabel = layer, card, bodyFrame, content

	function dialog:Close()
		if self.Closed then
			return
		end
		self.Closed = true
		for _, fn in self._cleanup do
			fn()
		end
		Util.tween(layer, { BackgroundTransparency = 1 }, 0.15)
		Util.tween(scale, { Scale = 0.96 }, 0.15)
		task.delay(0.17, function()
			layer:Destroy()
		end)
		Util.safe(opts.OnClose)
	end

	function dialog:SetContent(text)
		content.Text = text
		content.Visible = text ~= ""
	end

	if type(opts.Build) == "function" then
		local ok, err = pcall(opts.Build, bodyFrame, dialog)
		if not ok then
			warn("[VidorUI] Dialog Build error: " .. tostring(err))
		end
	end

	if type(opts.Buttons) == "table" and #opts.Buttons > 0 then
		local row = Util.new("Frame", { Name = "Buttons", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, Parent = card })
		Util.list(row, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right)
		for index, spec in opts.Buttons do
			local button = Util.button(row, tostring(spec.Name or "OK"), spec.Style, function()
				if spec.Callback then
					Util.safe(spec.Callback, dialog)
				end
				if not spec.KeepOpen then
					dialog:Close()
				end
			end)
			button.LayoutOrder = index
		end
	end

	layer.Activated:Connect(function()
		if opts.Dismissable ~= false then
			dialog:Close()
		end
	end)
	Util.tween(layer, { BackgroundTransparency = 0.45 }, 0.18)
	Util.tween(scale, { Scale = 1 }, 0.22, Enum.EasingStyle.Back)
	return dialog
end

function Dialog.confirm(opts)
	opts = opts or {}
	return Dialog.open({
		Title = opts.Title or "Are you sure?", Content = opts.Content, Icon = opts.Icon, Type = opts.Danger and "Warning" or "Info",
		Buttons = {
			{ Name = opts.CancelText or "Cancel", Callback = opts.OnCancel },
			{ Name = opts.ConfirmText or "Confirm", Style = opts.Danger and "Danger" or "Primary", Callback = opts.OnConfirm },
		},
	})
end

function Dialog.prompt(opts)
	opts = opts or {}
	local box, setInvalid, errorLabel
	local function submit(dialog)
		local text = box.Text
		local valid, message = Util.validate(opts.Validate, text)
		if not valid then
			setInvalid(true)
			errorLabel.Text = message or "Invalid value"
			errorLabel.Visible = true
			return
		end
		dialog:Close()
		Util.safe(opts.OnSubmit, text)
	end
	local dialog = Dialog.open({
		Title = opts.Title or "Input", Content = opts.Content, Icon = opts.Icon,
		Build = function(body, dlg)
			box, setInvalid = Util.field(body, { Name = "Input", Placeholder = opts.Placeholder, Text = opts.Default or "", Size = UDim2.new(1, 0, 0, 34) })
			box.LayoutOrder = 1
			errorLabel = Util.label({ Name = "Error", TextSize = 11, Color = "Danger", Visible = false, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 2, Parent = body })
			box:GetPropertyChangedSignal("Text"):Connect(function()
				setInvalid(false)
				errorLabel.Visible = false
			end)
			box.FocusLost:Connect(function(enter)
				if enter and not dlg.Closed then
					submit(dlg)
				end
			end)
			task.defer(function()
				if box.Parent then
					box:CaptureFocus()
				end
			end)
		end,
		Buttons = {
			{ Name = opts.CancelText or "Cancel", Callback = opts.OnCancel },
			{ Name = opts.SubmitText or "Submit", Style = "Primary", KeepOpen = true, Callback = submit },
		},
	})
	dialog.Input = box
	return dialog
end

function Dialog.loading(opts)
	opts = opts or {}
	local dialog = Dialog.open({
		Title = opts.Title or "Loading", Content = opts.Content, Icon = false, Dismissable = false,
		Build = function(body, dlg)
			local track = Util.new("Frame", { Name = "Track", Size = UDim2.new(1, 0, 0, 5), ClipsDescendants = true, BorderSizePixel = 0, Parent = body })
			Theme:Bind(track, "BackgroundColor3", "SurfaceActive")
			Util.corner(track, 3)
			local runner = Util.new("Frame", { Name = "Runner", BackgroundColor3 = Util.WHITE, Size = UDim2.fromScale(0.35, 1), Position = UDim2.fromScale(-0.35, 0), BorderSizePixel = 0, Parent = track })
			Util.corner(runner, 3)
			Util.gradient(runner, 0)
			local sweep = TweenService:Create(runner, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromScale(1, 0) })
			sweep:Play()
			table.insert(dlg._cleanup, function()
				sweep:Cancel()
			end)
		end,
	})
	function dialog:SetText(text)
		self:SetContent(text)
	end
	return dialog
end

-- Entries = { { Version, Date, Changes = { "Added X" } } }
function Dialog.changelog(opts)
	opts = opts or {}
	return Dialog.open({
		Title = opts.Title or "Changelog", Icon = opts.Icon or "info", Width = opts.Width or 430,
		Build = function(body)
			local scroll = Util.new("ScrollingFrame", {
				Name = "Entries", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 260),
				AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 3, Parent = body,
			})
			Theme:Bind(scroll, "ScrollBarImageColor3", "BorderStrong")
			Util.list(scroll, nil, 14)
			Util.padding(scroll, 0, 0, 8, 0)
			for index, entry in opts.Entries or {} do
				local block = Util.new("Frame", { Name = "Entry", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index, Parent = scroll })
				Util.list(block, nil, 4)
				local header = Util.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Parent = block })
				Util.list(header, Enum.FillDirection.Horizontal, 8, nil, Enum.VerticalAlignment.Center)
				Util.label({ Text = tostring(entry.Version or ""), Weight = "Mono", TextSize = 12, Color = "Accent", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), LayoutOrder = 1, Parent = header })
				Util.label({ Text = tostring(entry.Date or ""), TextSize = 11, Color = "TextFaint", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18), LayoutOrder = 2, Parent = header })
				for lineIndex, change in entry.Changes or {} do
					Util.label({
						Text = "•  " .. tostring(change), TextSize = 12, Color = "TextMuted", TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
						Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = lineIndex, Parent = block,
					})
				end
			end
		end,
		Buttons = { { Name = "Close", Style = "Primary" } },
	})
end

return Dialog
