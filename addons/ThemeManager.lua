local ThemeManager = {
	Library = nil,
	Folder = "ObsidianThemes",
	BuiltInThemes = {
		["Default"] = {
			Background = { 17, 17, 20 },
			MainColor = { 23, 24, 28 },
			AccentColor = { 82, 148, 224 },
			OutlineColor = { 44, 46, 52 },
			FontColor = { 235, 237, 242 },
			SubFontColor = { 145, 150, 160 },
		},
		["Obsidian"] = {
			Background = { 16, 16, 19 },
			MainColor = { 24, 24, 29 },
			AccentColor = { 115, 130, 235 },
			OutlineColor = { 46, 46, 56 },
			FontColor = { 238, 238, 244 },
			SubFontColor = { 150, 152, 165 },
		},
		["Ruby"] = {
			Background = { 17, 16, 18 },
			MainColor = { 25, 22, 24 },
			AccentColor = { 215, 72, 82 },
			OutlineColor = { 48, 42, 46 },
			FontColor = { 238, 236, 238 },
			SubFontColor = { 152, 146, 150 },
		},
		["Mint"] = {
			Background = { 15, 18, 17 },
			MainColor = { 21, 26, 25 },
			AccentColor = { 66, 192, 142 },
			OutlineColor = { 38, 48, 45 },
			FontColor = { 234, 242, 239 },
			SubFontColor = { 142, 160, 154 },
		},
	},
}

function ThemeManager:SetLibrary(lib)
	self.Library = lib
end

function ThemeManager:SetFolder(folder)
	self.Folder = folder
	if makefolder and isfolder then
		pcall(function()
			if not isfolder(folder) then makefolder(folder) end
			if not isfolder(folder .. "/themes") then makefolder(folder .. "/themes") end
		end)
	end
end

function ThemeManager:ApplyTheme(name)
	local t = self.BuiltInThemes[name]
	if not t or not self.Library then return end
	for k, rgb in pairs(t) do
		self.Library.Scheme[k] = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	self.Library:UpdateColorsUsingRegistry()
end

function ThemeManager:ApplyToGroupbox(gb)
	local names = {}
	for k in pairs(self.BuiltInThemes) do table.insert(names, k) end
	table.sort(names)

	gb:AddLabel("Accent"):AddColorPicker("ThemeAccent", {
		Default = self.Library.Scheme.AccentColor,
		Callback = function(c)
			self.Library.Scheme.AccentColor = c
			self.Library:UpdateColorsUsingRegistry()
		end,
	})

	gb:AddLabel("Main"):AddColorPicker("ThemeMain", {
		Default = self.Library.Scheme.MainColor,
		Callback = function(c)
			self.Library.Scheme.MainColor = c
			self.Library:UpdateColorsUsingRegistry()
		end,
	})

	gb:AddLabel("Background"):AddColorPicker("ThemeBg", {
		Default = self.Library.Scheme.Background,
		Callback = function(c)
			self.Library.Scheme.Background = c
			self.Library:UpdateColorsUsingRegistry()
		end,
	})

	gb:AddDropdown("ThemeList", {
		Text = "Themes",
		Values = names,
		Default = "Default",
		Callback = function(v) self:ApplyTheme(v) end,
	})
end

function ThemeManager:ApplyToTab(tab)
	self:ApplyToGroupbox(tab:AddLeftGroupbox("Themes", "paintbrush"))
end

return ThemeManager
