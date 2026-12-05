--!nonstrict
local Util = require("core/Util")
local Theme = require("core/Theme")
local Base = require("components/Base")

local function Input(container, opts)
	opts = Util.options("Input", opts)
	local width = opts.Width or (Util.TOUCH and 140 or 176)
	local row = Base.makeRow(opts, { control = { width, 28 } })
	local self = Base.Component.new(container, "Input", opts, row.Root, row)
	local box, setInvalid = Util.field(row.Control, { Name = "Box", Placeholder = opts.Placeholder, Size = UDim2.fromScale(1, 1), Mono = opts.Mono })
	box.ClearTextOnFocus = opts.ClearOnFocus == true
	local value = ""
	local mask
	if opts.Password then
		box.TextTransparency = 1
		mask = Util.label({
			Name = "Mask", Weight = "Mono", TextSize = 12, Color = "Text", Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -18, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd, Active = false, Parent = box,
		})
	end

	local function showMessage(message)
		if message then
			Theme:Bind(row.Desc, "TextColor3", "Danger")
			row.Desc.Text = message
			row.Desc.Visible = true
		else
			Theme:Bind(row.Desc, "TextColor3", "TextMuted")
			row.Desc.Text = self.Description or ""
			row.Desc.Visible = (self.Description or "") ~= ""
		end
	end
	local function sanitize()
		local text = box.Text
		if opts.Numeric then
			text = text:gsub("[^%d%.%-]", "")
		end
		if opts.MaxLength and #text > opts.MaxLength then
			text = text:sub(1, opts.MaxLength)
		end
		if text ~= box.Text then
			box.Text = text
		end
		if mask then
			mask.Text = string.rep("•", #text)
		end
	end
	local function commit()
		local text = box.Text
		local valid, message = Util.validate(opts.Validate, text)
		setInvalid(not valid)
		showMessage(not valid and (message or "Invalid value") or nil)
		if not valid then
			return false
		end
		local changed = text ~= value
		value, self.Value = text, text
		if changed then
			self:_fire(text)
		end
		return true
	end

	function self:Set(text, silent)
		if self.Destroyed then
			return
		end
		box.Text = tostring(text)
		sanitize()
		if silent then
			local valid = Util.validate(opts.Validate, box.Text)
			setInvalid(not valid)
			if valid then
				value, self.Value = box.Text, box.Text
			end
		else
			commit()
		end
	end
	function self:Get()
		return value
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		sanitize()
		if opts.LiveUpdate then
			commit()
		end
	end)
	box.FocusLost:Connect(function()
		commit()
	end)

	self.DefaultValue = opts.Default ~= nil and tostring(opts.Default) or ""
	box.Text = self.DefaultValue
	sanitize()
	value, self.Value = box.Text, box.Text
	return self
end

return { Input = Input }
