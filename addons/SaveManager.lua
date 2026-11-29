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
	self:EnsureDir()
end

function SaveManager:SetSubFolder(sub)
	self.SubFolder = sub or ""
	self:EnsureDir()
end

function SaveManager:GetPathDir()
	if self.SubFolder ~= "" then
		return self.Folder .. "/settings/" .. self.SubFolder
	end
	return self.Folder .. "/settings"
end

function SaveManager:EnsureDir()
	if not (makefolder and isfolder) then return end
	pcall(function()
		if not isfolder(self.Folder) then makefolder(self.Folder) end
		if not isfolder(self.Folder .. "/settings") then makefolder(self.Folder .. "/settings") end
		if self.SubFolder ~= "" and not isfolder(self:GetPathDir()) then
			makefolder(self:GetPathDir())
		end
	end)
end

function SaveManager:IgnoreThemeSettings()
	self:SetIgnoreIndexes({ "ThemeAccent", "ThemeMain", "ThemeBg", "ThemeList" })
end

function SaveManager:SetIgnoreIndexes(list)
	for _, k in ipairs(list or {}) do
		self.IgnoreIndexes[k] = true
	end
end

function SaveManager:GetConfigs()
	local out = {}
	if listfiles then
		pcall(function()
			for _, f in ipairs(listfiles(self:GetPathDir())) do
				local name = f:match("([^/\\]+)%.json$")
				if name then table.insert(out, name) end
			end
		end)
	end
	return out
end

function SaveManager:Save(name)
	if not name or name == "" then return false, "Empty name" end
	if not writefile then return false, "No writefile" end

	self:EnsureDir()
	local data = { Objects = {} }

	for idx, t in pairs(self.Library.Toggles) do
		if not self.IgnoreIndexes[idx] then
			data.Objects[idx] = { Type = "Toggle", Value = t.Value }
		end
	end

	for idx, o in pairs(self.Library.Options) do
		if not self.IgnoreIndexes[idx] and o.Value ~= nil then
			local v = o.Value
			if typeof(v) == "Color3" then
				data.Objects[idx] = { Type = "Color", R = v.R, G = v.G, B = v.B }
			elseif typeof(v) == "table" or typeof(v) == "string" or typeof(v) == "number" or typeof(v) == "boolean" then
				data.Objects[idx] = { Type = "Option", Value = v }
			end
		end
	end

	local ok, enc = pcall(function() return HttpService:JSONEncode(data) end)
	if not ok then return false, "Encode error" end

	writefile(self:GetPathDir() .. "/" .. name .. ".json", enc)
	return true
end

function SaveManager:Load(name)
	if not name or name == "" then return false, "Empty name" end
	local file = self:GetPathDir() .. "/" .. name .. ".json"
	if not (isfile and readfile and isfile(file)) then return false, "Missing file" end

	local ok, dec = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
	if not ok or not dec or not dec.Objects then return false, "Decode error" end

	for idx, item in pairs(dec.Objects) do
		if not self.IgnoreIndexes[idx] then
			if item.Type == "Toggle" and self.Library.Toggles[idx] then
				self.Library.Toggles[idx]:SetValue(item.Value)
			elseif item.Type == "Color" and self.Library.Options[idx] then
				self.Library.Options[idx]:SetValueRGB(Color3.new(item.R, item.G, item.B))
			elseif item.Type == "Option" and self.Library.Options[idx] and self.Library.Options[idx].SetValue then
				self.Library.Options[idx]:SetValue(item.Value)
			end
		end
	end
	return true
end

function SaveManager:Delete(name)
	local file = self:GetPathDir() .. "/" .. name .. ".json"
	if delfile and isfile and isfile(file) then
		delfile(file)
		return true
	end
	return false
end

function SaveManager:BuildConfigSection(tab)
	local gb = tab:AddRightGroupbox("Configuration", "folder")

	gb:AddInput("SaveCfgName", { Text = "Config name", Placeholder = "default" })
	gb:AddDropdown("SaveCfgList", { Text = "Config list", Values = self:GetConfigs() })

	gb:AddButton({
		Text = "Create",
		Func = function()
			local n = self.Library.Options.SaveCfgName.Value
			local ok, err = self:Save(n)
			if ok then
				self.Library.Options.SaveCfgList:SetValues(self:GetConfigs())
				self.Library:Notify("Saved: " .. n, 2)
			else
				self.Library:Notify("Error: " .. tostring(err), 3)
			end
		end,
	}):AddButton({
		Text = "Load",
		Func = function()
			local n = self.Library.Options.SaveCfgList.Value
			local ok, err = self:Load(n)
			self.Library:Notify(ok and ("Loaded: " .. tostring(n)) or ("Error: " .. tostring(err)), 2)
		end,
	})

	gb:AddButton({
		Text = "Overwrite",
		Func = function()
			local n = self.Library.Options.SaveCfgList.Value
			local ok, err = self:Save(n)
			self.Library:Notify(ok and ("Overwritten: " .. tostring(n)) or ("Error: " .. tostring(err)), 2)
		end,
	}):AddButton({
		Text = "Delete",
		Func = function()
			local n = self.Library.Options.SaveCfgList.Value
			if n and self:Delete(n) then
				self.Library.Options.SaveCfgList:SetValues(self:GetConfigs())
				self.Library:Notify("Deleted: " .. n, 2)
			end
		end,
	})

	gb:AddButton({
		Text = "Set autoload",
		Func = function()
			local n = self.Library.Options.SaveCfgList.Value
			if n and writefile then
				self:EnsureDir()
				writefile(self:GetPathDir() .. "/autoload.txt", tostring(n))
				self.Library:Notify("Autoload: " .. tostring(n), 2)
			end
		end,
	})
end

function SaveManager:LoadAutoloadConfig()
	local f = self:GetPathDir() .. "/autoload.txt"
	if isfile and readfile and isfile(f) then
		local n = readfile(f):gsub("%s+", "")
		if n ~= "" then self:Load(n) end
	end
end

return SaveManager
