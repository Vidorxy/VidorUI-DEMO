--!nonstrict
-- Per-window context: flags, search index, the single shared drag session, keybind routing.
local Util = require("core/Util")

local Ctx = {}
Ctx.__index = Ctx

function Ctx.new(window)
	return setmetatable({ Window = window, Flags = {}, _index = {}, _drag = nil, _keybinds = {}, _listening = nil }, Ctx)
end

function Ctx:Index(entry)
	table.insert(self._index, entry)
	return entry
end

function Ctx:Unindex(entry)
	local position = table.find(self._index, entry)
	if position then
		table.remove(self._index, position)
	end
end

-- One drag session per window (sliders, color picker, window move/resize, floating button).
function Ctx:BeginDrag(input, onMove, onEnd)
	self:EndDrag()
	self._drag = { Start = input, Move = onMove, End = onEnd }
	self.Window:_lockScroll(true)
end

function Ctx:EndDrag()
	local drag = self._drag
	if not drag then
		return
	end
	self._drag = nil
	self.Window:_lockScroll(false)
	if drag.End then
		drag.End()
	end
end

function Ctx:HandleChanged(input)
	local drag = self._drag
	if not drag then
		return
	end
	local startType = drag.Start.UserInputType
	if (startType == Enum.UserInputType.Touch and input == drag.Start)
		or (startType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
		drag.Move(input.Position)
	end
end

function Ctx:HandleEnded(input)
	local drag = self._drag
	if not drag then
		return
	end
	if input == drag.Start or (drag.Start.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
		self:EndDrag()
	end
end

-- Returns true when the key press was consumed by a keybind being rebound.
function Ctx:HandleKey(input, processed)
	local listening = self._listening
	if listening then
		if input.UserInputType == Enum.UserInputType.Keyboard then
			listening:_finishListening(input.KeyCode)
			return true
		end
		return false
	end
	if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return false
	end
	for keybind in self._keybinds do
		if keybind.Value and keybind.Value == input.KeyCode and not keybind.Disabled and not keybind.Locked then
			Util.safe(keybind.Options.Callback, keybind.Value)
		end
	end
	return false
end

function Ctx:_changed()
	local config = self.Window.Config
	if config and config.AutoSaveEnabled then
		config:_queueSave()
	end
end

return Ctx
