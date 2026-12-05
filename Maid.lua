--!nonstrict
-- Collects connections, instances and cleanup functions and releases them together.
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ tasks = {} }, Maid)
end

function Maid:Add(task)
	table.insert(self.tasks, task)
	return task
end

function Maid:Clean()
	local tasks = self.tasks
	self.tasks = {}
	for _, item in tasks do
		local kind = typeof(item)
		if kind == "RBXScriptConnection" then
			item:Disconnect()
		elseif kind == "Instance" then
			item:Destroy()
		elseif kind == "function" then
			item()
		elseif kind == "table" and item.Destroy then
			item:Destroy()
		end
	end
end

return Maid
