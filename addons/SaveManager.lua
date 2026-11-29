-- SaveManager Addon (Obsidian Compatible)
local HttpService = game:GetService("HttpService")

local SaveManager = {
	Library = nil,
	Folder = "ObsidianConfigs",
	SubFolder = "",
	IgnoreIndexes = {},
}

function SaveManager:SetLibrary(lib)
	self.Library = lib
end

function SaveManager:SetFolder(folder)
	self.Folder = folder
	self:EnsureFolders()
end

function SaveManager:SetSubFolder(sub)
	self.SubFolder = sub or ""
	self:EnsureFolders()
end

function SaveManager:GetBasePath()
	if self.SubFolder ~= "" then
		return self.Folder .. "/settings/" .. self.SubFolder
	end
	return self.Folder .. "/settings"
end

function SaveManager:EnsureFolders()
	if not (makefolder and isfolder) then
		return
	end
	pcall(function()
		if not isfolder(self.Folder) then
			makefolder(self.Folder)
		end
		if not isfolder(self.Folder .. "/settings") then
			makefolder(self.Folder .. "/settings")
		end
		if self.SubFolder ~= "" and not isfolder(self:GetBasePath()) then
			makefolder(self:GetBasePath())
		end
	end)
end

function SaveManager:IgnoreThemeSettings()
	self:SetIgnoreIndexes({
		"ThemeAccentPicker",
		"ThemeMainPicker",
		"ThemeBgPicker",
		"ThemeManager_ThemeList",
	})
end

function SaveManager:SetIgnoreIndexes(list)
	for _, idx in ipairs(list or {}) do
		self.IgnoreIndexes[idx] = true
	end
end

function SaveManager:GetConfigList()
	local out = {}
	if listfiles then
		pcall(function()
			for _, file in ipairs(listfiles(self:GetBasePath())) do
				local name = file:match("([^/\\]+)%.json$")
				if name then
					table.insert(out, name)
				end
			end
		end)
	end
	return out
end

function SaveManager:Save(name)
	if not name or name == "" then
		return false, "Empty config name"
	end
	if not writefile then
		return false, "Executor does not support writefile"
	end

	self:EnsureFolders()
	local payload = { Objects = {} }

	for idx, toggle in pairs(self.Library.Toggles) do
		if not self.IgnoreIndexes[idx] then
			payload.Objects[idx] = { Type = "Toggle", Value = toggle.Value }
		end
	end

	for idx, opt in pairs(self.Library.Options) do
		if not self.IgnoreIndexes[idx] and opt.Value ~= nil then
			local v = opt.Value
			if typeof(v) == "Color3" then
				payload.Objects[idx] = { Type = "ColorPicker", R = v.R, G = v.G, B = v.B }
			elseif typeof(v) == "table" or typeof(v) == "string" or typeof(v) == "number" or typeof(v) == "boolean" then
				payload.Objects[idx] = { Type = "Option", Value = v }
			end
		end
	end

	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if not ok then
		return false, "JSON encode failed"
	end

	writefile(self:GetBasePath() .. "/" .. name .. ".json", encoded)
	return true
end

function SaveManager:Load(name)
	if not name or name == "" then
		return false, "No config selected"
	end
	local path = self:GetBasePath() .. "/" .. name .. ".json"
	if not (isfile and readfile and isfile(path)) then
		return false, "Config file not found"
	end

	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(readfile(path))
	end)
	if not ok or not decoded or not decoded.Objects then
		return false, "Invalid JSON"
	end

	for idx, entry in pairs(decoded.Objects) do
		if not self.IgnoreIndexes[idx] then
			if entry.Type == "Toggle" and self.Library.Toggles[idx] then
				self.Library.Toggles[idx]:SetValue(entry.Value)
			elseif entry.Type == "ColorPicker" and self.Library.Options[idx] then
				self.Library.Options[idx]:SetValueRGB(Color3.new(entry.R, entry.G, entry.B))
			elseif entry.Type == "Option" and self.Library.Options[idx] and self.Library.Options[idx].SetValue then
				self.Library.Options[idx]:SetValue(entry.Value)
			end
		end
	end
	return true
end

function SaveManager:Delete(name)
	local path = self:GetBasePath() .. "/" .. name .. ".json"
	if delfile and isfile and isfile(path) then
		delfile(path)
		return true
	end
	return false
end

function SaveManager:BuildConfigSection(tab)
	local section = tab:AddRightGroupbox("Configuration", "folder")

	section:AddInput("SaveManager_ConfigName", {
		Text = "Config name",
		Placeholder = "default",
	})

	section:AddDropdown("SaveManager_ConfigList", {
		Text = "Config list",
		Values = self:GetConfigList(),
	})

	section:AddButton({
		Text = "Create config",
		Func = function()
			local name = self.Library.Options.SaveManager_ConfigName.Value
			local ok, err = self:Save(name)
			if ok then
				self.Library.Options.SaveManager_ConfigList:SetValues(self:GetConfigList())
				self.Library:Notify("Saved config: " .. name, 2)
			else
				self.Library:Notify("Save failed: " .. tostring(err), 3)
			end
		end,
	}):AddButton({
		Text = "Load config",
		Func = function()
			local name = self.Library.Options.SaveManager_ConfigList.Value
			local ok, err = self:Load(name)
			if ok then
				self.Library:Notify("Loaded config: " .. tostring(name), 2)
			else
				self.Library:Notify("Load failed: " .. tostring(err), 3)
			end
		end,
	})

	section:AddButton({
		Text = "Overwrite config",
		Func = function()
			local name = self.Library.Options.SaveManager_ConfigList.Value
			local ok, err = self:Save(name)
			if ok then
				self.Library:Notify("Overwritten: " .. tostring(name), 2)
			else
				self.Library:Notify("Overwrite failed: " .. tostring(err), 3)
			end
		end,
	}):AddButton({
		Text = "Delete config",
		Func = function()
			local name = self.Library.Options.SaveManager_ConfigList.Value
			if name and self:Delete(name) then
				self.Library.Options.SaveManager_ConfigList:SetValues(self:GetConfigList())
				self.Library:Notify("Deleted: " .. tostring(name), 2)
			end
		end,
	})

	section:AddButton({
		Text = "Set as autoload",
		Func = function()
			local name = self.Library.Options.SaveManager_ConfigList.Value
			if name and writefile then
				self:EnsureFolders()
				writefile(self:GetBasePath() .. "/autoload.txt", tostring(name))
				self.Library:Notify("Autoload set: " .. tostring(name), 2)
			end
		end,
	})
end

function SaveManager:LoadAutoloadConfig()
	local autoPath = self:GetBasePath() .. "/autoload.txt"
	if isfile and readfile and isfile(autoPath) then
		local name = readfile(autoPath):gsub("%s+", "")
		if name ~= "" then
			self:Load(name)
		end
	end
end

return SaveManager
