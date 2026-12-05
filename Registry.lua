--!nonstrict
-- Collects every builder and exposes it as Container:Create<Name>(opts). Add new components here.
local Base = require("components/Base")

local Components = {}
for _, path in { "components/Button", "components/Toggle", "components/Slider", "components/Dropdown", "components/Input",
	"components/Keybind", "components/ColorPicker", "components/Display", "components/Layout" } do
	for name, builder in require(path) do
		Components[name] = builder
	end
end

for name, builder in Components do
	Base.Container["Create" .. name] = function(self, opts)
		return builder(self, opts)
	end
end

return Components
