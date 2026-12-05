--!nonstrict
-- The public surface. Everything a script author touches goes through this table.
local Theme = require("core/Theme")
local Root = require("core/Root")
local Icons = require("systems/Icons")
local Notify = require("systems/Notify")
local Dialog = require("systems/Dialog")
require("components/Registry")
local Window = require("window/Window")

local VidorUI = {
	Version = Window.VERSION,
	Theme = Theme,
	Icons = Icons,
	Windows = Window.Windows,
}

function VidorUI:CreateWindow(opts) return Window.new(opts) end
function VidorUI:Notify(opts) return Notify.push(opts) end
function VidorUI:Dialog(opts) return Dialog.open(opts) end
function VidorUI:Confirm(opts) return Dialog.confirm(opts) end
function VidorUI:Prompt(opts) return Dialog.prompt(opts) end
function VidorUI:Loading(opts) return Dialog.loading(opts) end
function VidorUI:Changelog(opts) return Dialog.changelog(opts) end

function VidorUI:SetTheme(name) return Theme:Set(name) end
function VidorUI:RegisterTheme(name, tokens) Theme:Register(name, tokens) end
function VidorUI:SetAccent(color, color2, textColor) Theme:SetAccent(color, color2, textColor) end
function VidorUI:GetThemes() return Theme:List() end
function VidorUI:SetNotificationPosition(position) Notify.Position = position end
function VidorUI:SetMaxNotifications(count) Notify.MaxVisible = math.max(1, math.floor(count)) end

-- Parent override, e.g. VidorUI:SetParent(gethui()) before creating windows.
function VidorUI:SetParent(instance) Root.parent = instance end

function VidorUI:Destroy()
	for _, window in table.clone(Window.Windows) do
		window:Destroy()
	end
	Root.destroy()
end

Icons:LoadLucide()
Theme:Set("Vidor")

-- Re-running the script replaces the previous instance instead of stacking windows.
do
	local ok, env = pcall(function()
		return getgenv()
	end)
	env = ok and type(env) == "table" and env or shared
	if type(env.VidorUI) == "table" and env.VidorUI.Destroy then
		pcall(env.VidorUI.Destroy, env.VidorUI)
	end
	env.VidorUI = VidorUI
end

return VidorUI
