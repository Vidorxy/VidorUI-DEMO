--!nonstrict
-- Shared helpers: instance factories, text, buttons, fields, parsing.
local UserInputService = game:GetService("UserInputService")

local Tween = require("core/Tween")
local Theme = require("core/Theme")
local Root = require("core/Root")

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local FAMILY = "rbxasset://fonts/families/Inter.json"

local Util = {
	WHITE = WHITE,
	BLACK = BLACK,
	TOUCH = UserInputService.TouchEnabled and not UserInputService.MouseEnabled,
	Fonts = {
		Regular = Font.new(FAMILY, Enum.FontWeight.Regular),
		Medium = Font.new(FAMILY, Enum.FontWeight.Medium),
		SemiBold = Font.new(FAMILY, Enum.FontWeight.SemiBold),
		Bold = Font.new(FAMILY, Enum.FontWeight.Bold),
		Mono = Font.fromEnum(Enum.Font.RobotoMono),
	},
	tween = Tween,
}

local TOUCH = Util.TOUCH

function Util.new(class, props, children)
	local inst = Instance.new(class)
	local parent
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function onCallbackError(err)
	warn("[VidorUI] callback error: " .. tostring(err) .. "\n" .. debug.traceback())
end

function Util.safe(fn, ...)
	if type(fn) == "function" then
		task.spawn(xpcall, fn, onCallbackError, ...)
	end
end

function Util.options(kind, opts)
	if opts ~= nil and type(opts) ~= "table" then
		error(string.format("[VidorUI] Create%s expects an options table, got %s", kind, typeof(opts)), 3)
	end
	local out = {}
	for key, value in opts or {} do
		out[key] = value
	end
	if out.Name == nil then
		out.Name = kind
	elseif type(out.Name) ~= "string" then
		out.Name = tostring(out.Name)
	end
	if out.Callback ~= nil and type(out.Callback) ~= "function" then
		warn(string.format("[VidorUI] %s '%s': Callback must be a function (ignored)", kind, out.Name))
		out.Callback = nil
	end
	return out
end

function Util.corner(parent, radius)
	return Util.new("UICorner", { CornerRadius = type(radius) == "number" and UDim.new(0, radius) or radius, Parent = parent })
end

function Util.stroke(parent, token, thickness)
	local stroke = Util.new("UIStroke", {
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
	if token then
		Theme:Bind(stroke, "Color", token)
	end
	return stroke
end

function Util.padding(parent, left, top, right, bottom)
	return Util.new("UIPadding", {
		PaddingLeft = UDim.new(0, left),
		PaddingTop = UDim.new(0, top or left),
		PaddingRight = UDim.new(0, right or left),
		PaddingBottom = UDim.new(0, bottom or top or left),
		Parent = parent,
	})
end

function Util.list(parent, direction, gap, horizontal, vertical)
	return Util.new("UIListLayout", {
		FillDirection = direction or Enum.FillDirection.Vertical,
		Padding = UDim.new(0, gap or 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = horizontal or Enum.HorizontalAlignment.Left,
		VerticalAlignment = vertical or Enum.VerticalAlignment.Top,
		Parent = parent,
	})
end

-- Accent gradient (Accent -> Accent2) that follows theme changes. Host frame should be white.
function Util.gradient(inst, rotation)
	local gradient = Util.new("UIGradient", { Rotation = rotation or 0, Parent = inst })
	Theme:Bind(gradient, "Color", function(c)
		return ColorSequence.new(c.Accent, c.Accent2)
	end)
	return gradient
end

-- Text factory. Special keys: Class, Weight, Color (theme token or resolver). Everything else is a property.
function Util.label(props)
	local inst = Instance.new(props.Class or "TextLabel")
	inst.BackgroundTransparency = 1
	inst.BorderSizePixel = 0
	inst.TextSize = 13
	inst.TextXAlignment = Enum.TextXAlignment.Left
	inst.Text = ""
	for key, value in props do
		if key ~= "Class" and key ~= "Weight" and key ~= "Color" and key ~= "Parent" then
			inst[key] = value
		end
	end
	inst.FontFace = Util.Fonts[props.Weight or "Regular"]
	if props.Color then
		Theme:Bind(inst, "TextColor3", props.Color)
	end
	inst.Parent = props.Parent
	return inst
end

function Util.buttonTextColor(style)
	return function(c)
		if style == "Primary" then
			return c.AccentText
		elseif style == "Danger" then
			return WHITE
		end
		return c.Text
	end
end

-- Skins a TextButton by style (Default | Primary | Danger); returns setHover(bool).
function Util.buttonSkin(btn, style)
	local state = { hover = false }
	local stroke = Util.stroke(btn, nil, 1)
	if style == "Primary" then
		btn.BackgroundColor3 = WHITE
		Util.gradient(btn, 0)
		stroke.Transparency = 1
	elseif style == "Danger" then
		Theme:Bind(btn, "BackgroundColor3", "Danger")
		stroke.Transparency = 1
	else
		Theme:Bind(btn, "BackgroundColor3", function(c)
			return state.hover and c.SurfaceHover or c.Surface
		end)
		Theme:Bind(stroke, "Color", function(c)
			return state.hover and c.BorderStrong or c.Border
		end)
	end
	return function(value)
		state.hover = value
		if style == "Default" then
			Theme:Refresh(btn, true)
			Theme:Refresh(stroke, true)
		else
			Tween(btn, { BackgroundTransparency = value and 0.14 or 0 }, 0.12)
		end
	end
end

function Util.button(parent, text, style, onActivated)
	style = style or "Default"
	local btn = Util.new("TextButton", {
		Name = text, AutoButtonColor = false, Text = "", AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, TOUCH and 38 or 32), BorderSizePixel = 0, Parent = parent,
	})
	Util.corner(btn, 8)
	local setHover = Util.buttonSkin(btn, style)
	Util.padding(btn, 16, 0)
	Util.label({
		Name = "Text", Text = text, Weight = "SemiBold", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center,
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), Color = Util.buttonTextColor(style), Parent = btn,
	})
	local scale = Util.new("UIScale", { Parent = btn })
	btn.MouseEnter:Connect(function()
		setHover(true)
	end)
	btn.MouseLeave:Connect(function()
		setHover(false)
		Tween(scale, { Scale = 1 }, 0.1)
	end)
	btn.MouseButton1Down:Connect(function()
		Tween(scale, { Scale = 0.96 }, 0.07)
	end)
	btn.MouseButton1Up:Connect(function()
		Tween(scale, { Scale = 1 }, 0.12)
	end)
	if onActivated then
		btn.Activated:Connect(onActivated)
	end
	return btn
end

function Util.decimals(n)
	local frac = tostring(n):match("%.(%d+)")
	return frac and #frac or 0
end

local ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
function Util.escape(text)
	return (tostring(text):gsub("[&<>\"']", ESCAPES))
end

function Util.hex(color)
	return string.format("#%02X%02X%02X", math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255))
end

function Util.parseHex(text)
	text = tostring(text):gsub("^#", "")
	if #text ~= 6 and #text ~= 8 then
		return nil
	end
	local r, g, b = tonumber(text:sub(1, 2), 16), tonumber(text:sub(3, 4), 16), tonumber(text:sub(5, 6), 16)
	if not (r and g and b) then
		return nil
	end
	local a = #text == 8 and tonumber(text:sub(7, 8), 16) or 255
	if not a then
		return nil
	end
	return Color3.fromRGB(r, g, b), a / 255
end

function Util.viewport()
	local main = Root.main
	if main and main.AbsoluteSize.X > 0 then
		return main.AbsoluteSize
	end
	local camera = workspace.CurrentCamera
	return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

function Util.isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Util.contains(haystack, needle)
	return string.find(string.lower(haystack), string.lower(needle), 1, true) ~= nil
end

-- Validate callbacks return true | false[, message] | "error message".
function Util.validate(fn, value)
	if type(fn) ~= "function" then
		return true
	end
	local ok, result, message = pcall(fn, value)
	if not ok then
		warn("[VidorUI] Validate callback errored: " .. tostring(result))
		return true
	end
	if result == false then
		return false, message
	elseif type(result) == "string" then
		return false, result
	end
	return true
end

-- Styled text field. Returns the TextBox and a SetInvalid(bool) function.
function Util.field(parent, props)
	props = props or {}
	local state = { focus = false, invalid = false }
	local box = Util.label({
		Class = "TextBox", Name = props.Name or "Field", Weight = props.Mono and "Mono" or "Regular", TextSize = 12, Color = "Text",
		PlaceholderText = props.Placeholder or "", ClearTextOnFocus = false, Text = props.Text or "",
		Size = props.Size or UDim2.new(1, 0, 0, 28), ClipsDescendants = true, BackgroundTransparency = 0,
		TextXAlignment = props.Align or Enum.TextXAlignment.Left, Parent = parent,
	})
	Theme:Bind(box, "BackgroundColor3", "Background")
	Theme:Bind(box, "PlaceholderColor3", "TextFaint")
	Util.corner(box, 7)
	local stroke = Util.stroke(box, nil, 1)
	Theme:Bind(stroke, "Color", function(c)
		if state.invalid then
			return c.Danger
		end
		return state.focus and c.Accent or c.Border
	end)
	Util.padding(box, 9, 0)
	box.Focused:Connect(function()
		state.focus = true
		Theme:Refresh(stroke, true)
	end)
	box.FocusLost:Connect(function()
		state.focus = false
		Theme:Refresh(stroke, true)
	end)
	return box, function(value)
		state.invalid = value
		Theme:Refresh(stroke, true)
	end
end

return Util
