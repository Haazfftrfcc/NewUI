-- ThemeManager Addon (Obsidian Compatible)
local HttpService = game:GetService("HttpService")

local ThemeManager = {
	Library = nil,
	Folder = "ObsidianThemes",
	BuiltInThemes = {
		["Cerus Default"] = {
			Background = { 16, 17, 20 },
			MainColor = { 22, 24, 29 },
			AccentColor = { 78, 138, 214 },
			OutlineColor = { 42, 46, 54 },
			FontColor = { 235, 238, 245 },
			SubFontColor = { 150, 158, 172 },
		},
		["Obsidian Slate"] = {
			Background = { 18, 18, 22 },
			MainColor = { 26, 26, 32 },
			AccentColor = { 112, 128, 235 },
			OutlineColor = { 48, 48, 58 },
			FontColor = { 240, 240, 245 },
			SubFontColor = { 155, 155, 170 },
		},
		["Crimson Steel"] = {
			Background = { 16, 16, 18 },
			MainColor = { 23, 23, 26 },
			AccentColor = { 210, 68, 78 },
			OutlineColor = { 45, 42, 46 },
			FontColor = { 238, 238, 240 },
			SubFontColor = { 155, 150, 155 },
		},
		["Emerald Carbon"] = {
			Background = { 14, 18, 17 },
			MainColor = { 20, 26, 24 },
			AccentColor = { 64, 186, 132 },
			OutlineColor = { 38, 50, 46 },
			FontColor = { 232, 242, 238 },
			SubFontColor = { 145, 165, 158 },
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
			if not isfolder(folder) then
				makefolder(folder)
			end
			if not isfolder(folder .. "/themes") then
				makefolder(folder .. "/themes")
			end
		end)
	end
end

function ThemeManager:ApplyTheme(themeName)
	local data = self.BuiltInThemes[themeName]
	if not data or not self.Library then
		return
	end
	for key, rgb in pairs(data) do
		self.Library.Scheme[key] = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	self.Library:UpdateColorsUsingRegistry()
end

function ThemeManager:ApplyToGroupbox(groupbox)
	local names = {}
	for k in pairs(self.BuiltInThemes) do
		table.insert(names, k)
	end
	table.sort(names)

	groupbox:AddLabel("Accent Color"):AddColorPicker("ThemeAccentPicker", {
		Default = self.Library.Scheme.AccentColor,
		Callback = function(col)
			self.Library.Scheme.AccentColor = col
			self.Library:UpdateColorsUsingRegistry()
		end,
	})

	groupbox:AddLabel("Main Color"):AddColorPicker("ThemeMainPicker", {
		Default = self.Library.Scheme.MainColor,
		Callback = function(col)
			self.Library.Scheme.MainColor = col
			self.Library:UpdateColorsUsingRegistry()
		end,
	})

	groupbox:AddLabel("Background Color"):AddColorPicker("ThemeBgPicker", {
		Default = self.Library.Scheme.Background,
		Callback = function(col)
			self.Library.Scheme.Background = col
			self.Library:UpdateColorsUsingRegistry()
		end,
	})

	groupbox:AddDropdown("ThemeManager_ThemeList", {
		Text = "Theme list",
		Values = names,
		Default = "Cerus Default",
		Callback = function(val)
			self:ApplyTheme(val)
		end,
	})
end

function ThemeManager:ApplyToTab(tab)
	local groupbox = tab:AddLeftGroupbox("Themes", "paintbrush")
	self:ApplyToGroupbox(groupbox)
end

return ThemeManager
