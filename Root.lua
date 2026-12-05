--!nonstrict
-- Owns the two ScreenGuis: main (windows) and overlay (notifications, dialogs, tooltips).
local Players = game:GetService("Players")

local Root = { main = nil, overlay = nil, parent = nil, _z = 0 }

local function makeGui(name, order, parent)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = order
	gui.Parent = parent
	return gui
end

function Root.get()
	if Root.main and Root.main.Parent and Root.overlay and Root.overlay.Parent then
		return Root.main, Root.overlay
	end
	if Root.main then
		Root.main:Destroy()
	end
	if Root.overlay then
		Root.overlay:Destroy()
	end
	local parent = Root.parent
	if not parent then
		local ok, hidden = pcall(function()
			return gethui and gethui()
		end)
		parent = ok and typeof(hidden) == "Instance" and hidden or Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	Root.main = makeGui("VidorUI", 50, parent)
	Root.overlay = makeGui("VidorUI_Overlay", 60, parent)
	return Root.main, Root.overlay
end

function Root.nextZ()
	Root._z += 1
	return Root._z
end

function Root.destroy()
	if Root.main then
		Root.main:Destroy()
	end
	if Root.overlay then
		Root.overlay:Destroy()
	end
	Root.main, Root.overlay = nil, nil
end

return Root
