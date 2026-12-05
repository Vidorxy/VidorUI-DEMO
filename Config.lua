--!nonstrict
-- Save/load/reset of component flags. Storage is pluggable; files are used only when the executor exposes them.
local HttpService = game:GetService("HttpService")

local function sanitize(name)
	return (tostring(name):gsub("[^%w%-_ ]", "_"))
end

local function memoryStorage()
	local data = {}
	return {
		Kind = "memory",
		Read = function(name) return data[name] end,
		Write = function(name, text) data[name] = text end,
		Delete = function(name) data[name] = nil end,
		List = function()
			local names = {}
			for name in data do
				table.insert(names, name)
			end
			table.sort(names)
			return names
		end,
	}
end

local function filesSupported()
	return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
		and type(isfolder) == "function" and type(makefolder) == "function"
end

local function fileStorage(folder)
	pcall(function()
		local path = ""
		for part in string.gmatch(folder, "[^/]+") do
			path = path == "" and part or (path .. "/" .. part)
			if not isfolder(path) then
				makefolder(path)
			end
		end
	end)
	local function pathOf(name)
		return folder .. "/" .. name .. ".json"
	end
	return {
		Kind = "file",
		Read = function(name)
			if isfile(pathOf(name)) then
				return readfile(pathOf(name))
			end
			return nil
		end,
		Write = function(name, text) writefile(pathOf(name), text) end,
		Delete = function(name)
			if type(delfile) == "function" and isfile(pathOf(name)) then
				delfile(pathOf(name))
			end
		end,
		List = function()
			local names = {}
			if type(listfiles) == "function" then
				for _, path in listfiles(folder) do
					local name = tostring(path):match("([^/\\]+)%.json$")
					if name then
						table.insert(names, name)
					end
				end
			end
			table.sort(names)
			return names
		end,
	}
end

local Config = {}
Config.__index = Config

function Config.new(window)
	local self = setmetatable({ Window = window, AutoSaveEnabled = false, AutoSaveName = "default", _saveToken = 0 }, Config)
	self.Folder = "VidorUI/" .. sanitize(window.Title)
	self.Storage = filesSupported() and fileStorage(self.Folder) or memoryStorage()
	return self
end

function Config:SetStorage(adapter)
	if type(adapter) ~= "table" or type(adapter.Read) ~= "function" or type(adapter.Write) ~= "function" then
		error("[VidorUI] Config:SetStorage needs a table with Read(name) and Write(name, text)", 2)
	end
	self.Storage = adapter
end

function Config:UseFileStorage(folder)
	if not filesSupported() then
		return false, "file functions are not available in this environment"
	end
	self.Folder = folder or self.Folder
	self.Storage = fileStorage(self.Folder)
	return true
end

function Config:Collect()
	local values = {}
	for flag, component in self.Window.Ctx.Flags do
		local ok, value = pcall(component.Serialize, component)
		if ok and value ~= nil and not (type(value) == "number" and (value ~= value or math.abs(value) == math.huge)) then
			values[flag] = value
		end
	end
	return values
end

function Config:Export(name)
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, { Version = 1, Name = name or "export", Values = self:Collect() })
	if not ok then
		return nil, "could not encode configuration: " .. tostring(encoded)
	end
	return encoded
end

function Config:Validate(data)
	if type(data) ~= "table" then
		return false, "configuration is not a table"
	end
	if type(data.Version) ~= "number" then
		return false, "missing Version"
	end
	if data.Version > 1 then
		return false, "configuration was saved by a newer VidorUI"
	end
	if type(data.Values) ~= "table" then
		return false, "missing Values"
	end
	return true
end

-- Returns ok, problems (unknown flags / rejected values are reported, not fatal).
function Config:Import(text)
	local decoded, data = pcall(HttpService.JSONDecode, HttpService, text)
	if not decoded then
		return false, { "invalid JSON" }
	end
	local valid, reason = self:Validate(data)
	if not valid then
		return false, { reason }
	end
	local problems = {}
	self._loading = true
	for flag, value in data.Values do
		local component = self.Window.Ctx.Flags[flag]
		if not component then
			table.insert(problems, "unknown flag '" .. flag .. "'")
		else
			local ok, accepted = pcall(component.Deserialize, component, value)
			if not ok or accepted == false then
				table.insert(problems, "invalid value for '" .. flag .. "'")
			end
		end
	end
	self._loading = false
	return true, problems
end

function Config:Save(name)
	name = sanitize(name or "default")
	local encoded, err = self:Export(name)
	if not encoded then
		return false, err
	end
	local ok, writeError = pcall(self.Storage.Write, name, encoded)
	if not ok then
		return false, tostring(writeError)
	end
	return true
end

function Config:Load(name)
	name = sanitize(name or "default")
	local ok, text = pcall(self.Storage.Read, name)
	if not ok then
		return false, { tostring(text) }
	end
	if not text then
		return false, { "no saved configuration named '" .. name .. "'" }
	end
	return self:Import(text)
end

function Config:Reset()
	self._loading = true
	for _, component in self.Window.Ctx.Flags do
		if component.DefaultValue ~= nil then
			pcall(component.Set, component, component.DefaultValue)
		end
	end
	self._loading = false
end

function Config:Delete(name)
	if type(self.Storage.Delete) ~= "function" then
		return false
	end
	return (pcall(self.Storage.Delete, sanitize(name)))
end

function Config:List()
	if type(self.Storage.List) ~= "function" then
		return {}
	end
	local ok, names = pcall(self.Storage.List)
	return ok and names or {}
end

function Config:AutoSave(enabled, name)
	self.AutoSaveEnabled = enabled == true
	self.AutoSaveName = sanitize(name or self.AutoSaveName)
end

function Config:AutoLoad(name)
	return self:Load(name or self.AutoSaveName)
end

function Config:_queueSave()
	if self._loading then
		return
	end
	self._saveToken += 1
	local token = self._saveToken
	task.delay(1, function()
		if token == self._saveToken and self.AutoSaveEnabled and not self.Window.Destroyed then
			self:Save(self.AutoSaveName)
		end
	end)
end

function Config:Destroy()
	self._saveToken += 1
	self.AutoSaveEnabled = false
end

return Config
