--!nonstrict
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Util = require("core/Util")
local Theme = require("core/Theme")
local Root = require("core/Root")

local Tooltip = { _frame = nil, _token = 0 }

local function getFrame()
	if Tooltip._frame and Tooltip._frame.Parent then
		return Tooltip._frame
	end
	local _, overlay = Root.get()
	local frame = Util.new("Frame", {
		Name = "Tooltip", Visible = false, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), ZIndex = 100, Parent = overlay,
	})
	Theme:Bind(frame, "BackgroundColor3", "SurfaceActive")
	Util.corner(frame, 7)
	Util.stroke(frame, "BorderStrong", 1)
	Util.padding(frame, 9, 6)
	local text = Util.label({
		Name = "Text", TextSize = 12, Color = "Text", TextWrapped = true, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Parent = frame,
	})
	Util.new("UISizeConstraint", { MaxSize = Vector2.new(240, math.huge), Parent = text })
	Tooltip._frame = frame
	return frame
end

function Tooltip.hide()
	if Tooltip._frame then
		Tooltip._frame.Visible = false
	end
end

function Tooltip.show(text)
	local frame = getFrame()
	frame.Text.Text = text
	frame.Visible = true
	local mouse = UserInputService:GetMouseLocation()
	frame.Position = UDim2.fromOffset(mouse.X + 14, mouse.Y + 18)
	RunService.Heartbeat:Wait()
	local viewport, size = Util.viewport(), frame.AbsoluteSize
	frame.Position = UDim2.fromOffset(
		math.clamp(mouse.X + 14, 8, math.max(8, viewport.X - size.X - 8)),
		math.clamp(mouse.Y + 18, 8, math.max(8, viewport.Y - size.Y - 8))
	)
end

function Tooltip.attach(gui, text, maid)
	if type(text) ~= "string" or text == "" then
		return
	end
	maid:Add(gui.MouseEnter:Connect(function()
		Tooltip._token += 1
		local mine = Tooltip._token
		task.delay(0.45, function()
			if Tooltip._token ~= mine then
				return
			end
			Tooltip.show(text)
			task.delay(4, function()
				if Tooltip._token == mine then
					Tooltip.hide()
				end
			end)
		end)
	end))
	maid:Add(gui.MouseLeave:Connect(function()
		Tooltip._token += 1
		Tooltip.hide()
	end))
end

return Tooltip
