-- VidorUI demo. Copy build/VidorUI.lua into your executor workspace root, then run this file.
local VidorUI = loadstring(readfile("VidorUI.lua"), "=VidorUI")()
-- Modular source instead: local VidorUI = loadstring(readfile("VidorUI_build/loader.lua"), "=VidorUILoader")()

local Window = VidorUI:CreateWindow({
	Title = "Vidor Hub",
	Subtitle = "VidorUI demo · v" .. VidorUI.Version,
	Author = "Vidorxy",
	Icon = "layout-dashboard",
	Theme = "Vidor",
	Badges = { { Text = "Premium", Color = Color3.fromRGB(250, 196, 40) }, { Text = "Undetected", Color = Color3.fromRGB(52, 211, 110) } },
	Size = UDim2.fromOffset(720, 500),
	ToggleKey = Enum.KeyCode.RightShift,
})

local Nav = Window:CreateTabSection({ Name = "Main" })
local Home = Nav:CreateTab({ Name = "Home", Icon = "house", Description = "Core controls" })
local Farming = Nav:CreateTab({ Name = "Farming", Icon = "pickaxe", Description = "Automation settings", Badge = "New" })
local Visuals = Nav:CreateTab({ Name = "Visuals", Icon = "eye", Description = "Colors and layout" })
local More = Window:CreateTabSection({ Name = "Info" })
local Settings = More:CreateTab({ Name = "Settings", Icon = "settings", Description = "Theme and configuration" })

-- Home ---------------------------------------------------------------------------------
local General = Home:CreateSection({ Name = "General" })
General:CreateButton({ Name = "Primary action", Description = "Fires a notification", Icon = "play", Style = "Primary",
	Callback = function() VidorUI:Notify({ Title = "VidorUI", Content = "Button pressed", Type = "Success" }) end })
General:CreateToggle({ Name = "Auto Farm", Description = "Walks to the best target and farms it", Icon = "zap", Flag = "autofarm", Callback = function(v) print("toggle", v) end })
General:CreateCheckbox({ Name = "Show notifications", Default = true, Flag = "notify" })
General:CreateSlider({ Name = "Walk speed", Range = { 16, 120 }, Increment = 1, Default = 16, Suffix = " sp", MinMaxLabels = true, Flag = "speed" })
General:CreateDropdown({ Name = "Mode", Options = { "Legit", "Rage", "Blatant" }, Default = "Legit", Searchable = true, Flag = "mode" })
General:CreateMultiDropdown({ Name = "Targets", Options = { { Name = "Players", Description = "Other players" }, "NPCs", "Chests" }, Default = { "NPCs" }, Flag = "targets" })

-- Farming ------------------------------------------------------------------------------
local Mining = Farming:CreateSection({ Name = "Mining" })
Mining:CreateInput({ Name = "Webhook", Placeholder = "https://...", Flag = "webhook", Validate = function(t) return #t < 60 or "Too long" end })
Mining:CreateInput({ Name = "Key", Placeholder = "password", Password = true, Flag = "key" })
Mining:CreateKeybind({ Name = "Toggle ESP", Default = Enum.KeyCode.E, Flag = "espkey", Callback = function() print("key pressed") end })
local Progress = Mining:CreateProgressBar({ Name = "Backpack", Default = 40, Format = function(v, m) return v .. " / " .. m end })
Mining:CreateButton({ Name = "Fill backpack", Callback = function() Progress:Set(math.min(100, Progress:Get() + 20)) end })

-- Visuals ------------------------------------------------------------------------------
local Colors = Visuals:CreateSection({ Name = "Colors" })
Colors:CreateColorPicker({ Name = "ESP Color", Default = Color3.fromRGB(240, 170, 60), Transparency = true, Flag = "color" })
local Layout = Visuals:CreateSection({ Name = "Layout", Collapsible = true })
Layout:CreateParagraph({ Title = "Paragraph", Content = "Rich callout with <b>bold</b> text.", Icon = "info", RichText = true })
local Row = Layout:CreateHorizontalStack({ Gap = 8 })
Row:CreateButton({ Name = "Left" })
Row:CreateButton({ Name = "Right" })
local Col = Layout:CreateVerticalStack({ Gap = 6 })
Col:CreateLabel({ Text = "Vertical stack item" })
Layout:CreateDivider({ Text = "code" })
Layout:CreateCodeBlock({ Language = "lua", Code = "print('hello')\nprint('VidorUI')" })

-- Settings -----------------------------------------------------------------------------
local Look = Settings:CreateSection({ Name = "Appearance" })
Look:CreateDropdown({ Name = "Theme", Options = VidorUI:GetThemes(), Default = "Vidor", Callback = function(v) VidorUI:SetTheme(v) end })
local Cfg = Settings:CreateSection({ Name = "Configuration" })
Cfg:CreateButton({ Name = "Save config", Icon = "save", Callback = function()
	local ok, err = Window.Config:Save("demo")
	VidorUI:Notify({ Title = ok and "Saved" or "Save failed", Content = ok and "Configuration 'demo' saved" or tostring(err), Type = ok and "Success" or "Error" })
end })
Cfg:CreateButton({ Name = "Load config", Icon = "folder-open", Callback = function()
	local ok, problems = Window.Config:Load("demo")
	VidorUI:Notify({ Title = ok and "Loaded" or "Load failed", Content = ok and "Configuration 'demo' loaded" or tostring(problems[1]), Type = ok and "Success" or "Error" })
end })
Cfg:CreateButton({ Name = "Reset to defaults", Icon = "rotate-ccw", Callback = function()
	VidorUI:Confirm({ Title = "Reset?", Content = "Every value returns to its default.", Danger = true, OnConfirm = function() Window.Config:Reset() end })
end })
local Dialogs = Settings:CreateSection({ Name = "Dialogs", Collapsible = true, Open = false })
Dialogs:CreateButton({ Name = "Prompt", Callback = function()
	VidorUI:Prompt({ Title = "Rename", Placeholder = "New name", Validate = function(t) return #t > 0 or "Required" end, OnSubmit = function(t) VidorUI:Notify({ Title = "Hello", Content = t }) end })
end })
Dialogs:CreateButton({ Name = "Loading", Callback = function()
	local dialog = VidorUI:Loading({ Title = "Working", Content = "Please wait…" })
	task.delay(2, function() dialog:Close() end)
end })
Dialogs:CreateButton({ Name = "Changelog", Callback = function()
	VidorUI:Changelog({ Entries = { { Version = "0.2.0", Date = "2026-12-05", Changes = { "Real Lucide icons", "Modular source + build", "New visual design" } } } })
end })
Dialogs:CreateButton({ Name = "Notification types", Callback = function()
	for _, kind in { "Success", "Info", "Warning", "Error" } do VidorUI:Notify({ Title = kind, Content = "Example " .. kind .. " notification", Type = kind }) end
end })
