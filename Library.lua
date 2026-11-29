-- Obsidian-style UI Library (Compact Mobile Size & Layout from Screenshot)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Library = {
	Version = "1.0.0",
	Toggles = {},
	Options = {},
	Registry = {},
	Signals = {},
	UnloadCallbacks = {},
	ForceCheckbox = false,
	ShowToggleFrameInKeybinds = true,
	ShowCustomCursor = false,
	NotifySide = "Right",
	DPIScale = 1,
	Unloaded = false,
	ToggleKeybind = nil,
	Scheme = {
		Background = Color3.fromRGB(17, 17, 20),
		MainColor = Color3.fromRGB(23, 24, 28),
		AccentColor = Color3.fromRGB(82, 148, 224),
		OutlineColor = Color3.fromRGB(44, 46, 52),
		FontColor = Color3.fromRGB(235, 237, 242),
		SubFontColor = Color3.fromRGB(145, 150, 160),
		Red = Color3.fromRGB(220, 75, 75),
		Dark = Color3.fromRGB(13, 13, 16),
	},
}

if getgenv then
	getgenv().Library = Library
	getgenv().Toggles = Library.Toggles
	getgenv().Options = Library.Options
end

local function New(className, props, children)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function BindScheme(inst, prop, key)
	table.insert(Library.Registry, { Instance = inst, Property = prop, Key = key })
	inst[prop] = Library.Scheme[key]
end

function Library:UpdateColorsUsingRegistry()
	for _, item in ipairs(Library.Registry) do
		if item.Instance and item.Instance.Parent then
			item.Instance[item.Property] = Library.Scheme[item.Key]
		end
	end
end

local function GetRootGui()
	local ok, res = pcall(function()
		return gethui and gethui() or CoreGui
	end)
	return (ok and res) or LocalPlayer:WaitForChild("PlayerGui")
end

local RootGui = New("ScreenGui", {
	Name = "ObsidianCompactUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = GetRootGui(),
})

local GuiScale = New("UIScale", {
	Scale = 1,
	Parent = RootGui,
})

function Library:SetDPIScale(percent)
	local n = tonumber(percent) or 100
	Library.DPIScale = math.clamp(n / 100, 0.5, 2)
	GuiScale.Scale = Library.DPIScale
end

function Library:SetNotifySide(side)
	Library.NotifySide = (side == "Left") and "Left" or "Right"
	if Library._NotifyFrame then
		local isLeft = Library.NotifySide == "Left"
		Library._NotifyFrame.AnchorPoint = Vector2.new(isLeft and 0 or 1, 0)
		Library._NotifyFrame.Position = UDim2.new(isLeft and 0 or 1, isLeft and 12 or -12, 0, 12)
	end
end

function Library:OnUnload(fn)
	table.insert(Library.UnloadCallbacks, fn)
end

function Library:Unload()
	Library.Unloaded = true
	for _, conn in ipairs(Library.Signals) do
		pcall(function() conn:Disconnect() end)
	end
	for _, fn in ipairs(Library.UnloadCallbacks) do
		pcall(fn)
	end
	if RootGui then
		RootGui:Destroy()
	end
end

-- Notifications
local NotifyFrame = New("Frame", {
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.new(0, 220, 1, -24),
	ZIndex = 120,
	Parent = RootGui,
})
Library._NotifyFrame = NotifyFrame

New("UIListLayout", {
	Padding = UDim.new(0, 5),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = NotifyFrame,
})

function Library:Notify(info, timeSec)
	local title, body, dur = "Obsidian", "", timeSec or 3
	if typeof(info) == "string" then
		body = info
	elseif typeof(info) == "table" then
		title = info.Title or title
		body = info.Description or info.Text or ""
		dur = info.Time or dur
	end

	local card = New("Frame", {
		BackgroundColor3 = Library.Scheme.MainColor,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, body ~= "" and 44 or 26),
		ZIndex = 121,
		Parent = NotifyFrame,
	}, {
		New("UICorner", { CornerRadius = UDim.new(0, 4) }),
		New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
		New("Frame", {
			BackgroundColor3 = Library.Scheme.AccentColor,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 2, 1, 0),
			ZIndex = 122,
		}),
		New("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 0, 3),
			Size = UDim2.new(1, -12, 0, 15),
			Font = Enum.Font.GothamBold,
			Text = title,
			TextColor3 = Library.Scheme.FontColor,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 122,
		}),
	})

	if body ~= "" then
		New("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 0, 18),
			Size = UDim2.new(1, -12, 0, 22),
			Font = Enum.Font.Gotham,
			Text = body,
			TextColor3 = Library.Scheme.SubFontColor,
			TextSize = 10,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 122,
			Parent = card,
		})
	end

	task.delay(dur, function()
		if card and card.Parent then
			card:Destroy()
		end
	end)
end

-- Keybind List Frame
local KeybindFrame = New("Frame", {
	Name = "KeybindFrame",
	BackgroundColor3 = Library.Scheme.MainColor,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 10, 0.5, -50),
	Size = UDim2.new(0, 155, 0, 100),
	Visible = false,
	ZIndex = 80,
	Parent = RootGui,
}, {
	New("UICorner", { CornerRadius = UDim.new(0, 4) }),
	New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
	New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 4),
		Size = UDim2.new(1, -16, 0, 16),
		Font = Enum.Font.GothamBold,
		Text = "Keybinds",
		TextColor3 = Library.Scheme.FontColor,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 81,
	}),
})
Library.KeybindFrame = KeybindFrame

local KeybindList = New("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 8, 0, 22),
	Size = UDim2.new(1, -16, 1, -26),
	ZIndex = 81,
	Parent = KeybindFrame,
}, {
	New("UIListLayout", { Padding = UDim.new(0, 2) }),
})

local function EnableDrag(target, grip, canMove)
	local active = false
	local originInput, originPos

	grip.InputBegan:Connect(function(input)
		if canMove and not canMove() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			active = true
			originInput = input.Position
			originPos = target.Position
		end
	end)

	local cMove = UserInputService.InputChanged:Connect(function(input)
		if active and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - originInput
			target.Position = UDim2.new(originPos.X.Scale, originPos.X.Offset + d.X, originPos.Y.Scale, originPos.Y.Offset + d.Y)
		end
	end)

	local cEnd = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			active = false
		end
	end)

	table.insert(Library.Signals, cMove)
	table.insert(Library.Signals, cEnd)
end

function Library:CreateWindow(opts)
	opts = opts or {}
	-- 사진 속 컴팩트한 모바일 비율/크기 기준 (약 410x270)
	local size = opts.Size or UDim2.new(0, 410, 0, 270)
	local locked = false

	local WindowFrame = New("Frame", {
		Name = "ObsidianWindow",
		BackgroundColor3 = Library.Scheme.Background,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = opts.Position or UDim2.new(0.52, 0, 0.5, 0),
		Size = size,
		Visible = (opts.AutoShow == nil) and true or opts.AutoShow,
		ZIndex = 10,
		Parent = RootGui,
	})
	BindScheme(WindowFrame, "BackgroundColor3", "Background")

	New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = WindowFrame })
	local winStroke = New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1, Parent = WindowFrame })
	BindScheme(winStroke, "Color", "OutlineColor")

	-- Top Header (제목 중앙 + 우측 Footer/모드 표시)
	local TopBar = New("Frame", {
		BackgroundColor3 = Library.Scheme.MainColor,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 11,
		Parent = WindowFrame,
	})
	BindScheme(TopBar, "BackgroundColor3", "MainColor")
	New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = TopBar })

	local titleLbl = New("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 70, 0, 0),
		Size = UDim2.new(1, -140, 1, 0),
		Font = Enum.Font.GothamBold,
		Text = opts.Title or "mspaint",
		TextColor3 = Library.Scheme.FontColor,
		TextSize = 12,
		ZIndex = 12,
		Parent = TopBar,
	})
	BindScheme(titleLbl, "TextColor3", "FontColor")

	local footerLbl = New("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.new(0, 75, 1, 0),
		Font = Enum.Font.GothamMedium,
		Text = opts.Footer or "RIVALS",
		TextColor3 = Library.Scheme.AccentColor,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 12,
		Parent = TopBar,
	})
	BindScheme(footerLbl, "TextColor3", "AccentColor")

	EnableDrag(WindowFrame, TopBar, function()
		return not locked
	end)

	-- 사진 좌측의 Toggle / Unlock UI 배치
	local SidePad = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0.35, 0),
		Size = UDim2.new(0, 68, 0, 50),
		ZIndex = 50,
		Parent = RootGui,
	}, {
		New("UIListLayout", { Padding = UDim.new(0, 4) }),
	})

	local function MakeSideBtn(label, cb)
		local b = New("TextButton", {
			BackgroundColor3 = Library.Scheme.MainColor,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 22),
			Font = Enum.Font.GothamMedium,
			Text = label,
			TextColor3 = Library.Scheme.FontColor,
			TextSize = 10,
			AutoButtonColor = false,
			ZIndex = 51,
			Parent = SidePad,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 4) }),
			New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
		})
		BindScheme(b, "BackgroundColor3", "MainColor")
		BindScheme(b, "TextColor3", "FontColor")
		b.MouseButton1Click:Connect(function()
			cb(b)
		end)
		return b
	end

	MakeSideBtn("Toggle", function()
		WindowFrame.Visible = not WindowFrame.Visible
	end)

	MakeSideBtn("Unlock UI", function(btn)
		locked = not locked
		btn.Text = locked and "Lock UI" or "Unlock UI"
	end)

	-- Horizontal Tab Strip (사진처럼 상단 가로 탭 배치)
	local TabStrip = New("ScrollingFrame", {
		BackgroundColor3 = Library.Scheme.MainColor,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 8, 0, 30),
		Size = UDim2.new(1, -16, 0, 22),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ZIndex = 11,
		Parent = WindowFrame,
	})
	BindScheme(TabStrip, "BackgroundColor3", "MainColor")
	New("UICorner", { CornerRadius = UDim.new(0, 4), Parent = TabStrip })
	local tabStroke = New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1, Parent = TabStrip })
	BindScheme(tabStroke, "Color", "OutlineColor")

	New("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = TabStrip,
	})
	New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = TabStrip })

	-- 2-Column Content Area
	local Body = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 56),
		Size = UDim2.new(1, -16, 1, -64),
		ZIndex = 11,
		Parent = WindowFrame,
	})

	local Window = { Tabs = {}, ActiveTab = nil }

	local function BuildControls(holder)
		local API = {}

		function API:AddDivider()
			local d = New("Frame", {
				BackgroundColor3 = Library.Scheme.OutlineColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 1),
				ZIndex = 14,
				Parent = holder,
			})
			BindScheme(d, "BackgroundColor3", "OutlineColor")
		end

		function API:AddLabel(a1, a2, a3)
			local idx, txt, wrap = nil, "", false
			if typeof(a1) == "table" then
				txt = a1.Text or ""
				wrap = a1.DoesWrap == true
			elseif typeof(a2) == "table" then
				idx = a1
				txt = a2.Text or ""
				wrap = a2.DoesWrap == true
			else
				txt = tostring(a1 or "")
				wrap = a2 == true
				idx = a3
			end

			local row = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 16),
				AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
				ZIndex = 14,
				Parent = holder,
			})

			local lbl = New("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -60, 0, 16),
				AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
				Font = Enum.Font.Gotham,
				Text = txt,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 11,
				TextWrapped = wrap,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = row,
			})
			BindScheme(lbl, "TextColor3", "FontColor")

			local rightSide = New("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.new(0, 58, 0, 14),
				ZIndex = 15,
				Parent = row,
			}, {
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				}),
			})

			local obj = {
				Text = txt,
				SetText = function(self, s)
					self.Text = s
					lbl.Text = s
				end,
			}

			function obj:AddColorPicker(cpIdx, cpOpts)
				cpOpts = cpOpts or {}
				local col = cpOpts.Default or Color3.new(1, 1, 1)
				local trans = cpOpts.Transparency or 0
				local cbs = {}
				if cpOpts.Callback then table.insert(cbs, cpOpts.Callback) end

				local chip = New("TextButton", {
					BackgroundColor3 = col,
					BorderSizePixel = 0,
					Size = UDim2.new(0, 14, 0, 14),
					Text = "",
					AutoButtonColor = false,
					ZIndex = 16,
					Parent = rightSide,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 3) }),
					New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				})

				local presets = {
					Color3.fromRGB(82, 148, 224),
					Color3.fromRGB(220, 75, 75),
					Color3.fromRGB(76, 196, 120),
					Color3.fromRGB(235, 180, 60),
					Color3.fromRGB(165, 110, 245),
				}
				local p = 1

				local cp = {
					Value = col,
					Transparency = trans,
					OnChanged = function(_, fn) table.insert(cbs, fn) end,
					SetValueRGB = function(self, c, t)
						self.Value = c
						if t ~= nil then self.Transparency = t end
						chip.BackgroundColor3 = c
						for _, fn in ipairs(cbs) do task.spawn(fn, c) end
					end,
				}

				chip.MouseButton1Click:Connect(function()
					p = (p % #presets) + 1
					cp:SetValueRGB(presets[p])
				end)

				if cpIdx then Library.Options[cpIdx] = cp end
				return self
			end

			function obj:AddKeyPicker(kpIdx, kpOpts)
				kpOpts = kpOpts or {}
				local keyName = kpOpts.Default or "None"
				local mode = kpOpts.Mode or "Toggle"
				local activeState = false
				local waiting = false
				local cbs, clickCbs = {}, {}
				if kpOpts.Callback then table.insert(cbs, kpOpts.Callback) end

				local kb = New("TextButton", {
					BackgroundColor3 = Library.Scheme.Dark,
					BorderSizePixel = 0,
					Size = UDim2.new(0, 42, 0, 14),
					Font = Enum.Font.GothamMedium,
					Text = tostring(keyName),
					TextColor3 = Library.Scheme.SubFontColor,
					TextSize = 9,
					AutoButtonColor = false,
					ZIndex = 16,
					Parent = rightSide,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 3) }),
					New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				})

				local listItem
				if not kpOpts.NoUI then
					listItem = New("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 13),
						Font = Enum.Font.Gotham,
						Text = string.format("[%s] %s", tostring(keyName), kpOpts.Text or kpIdx or "Bind"),
						TextColor3 = Library.Scheme.SubFontColor,
						TextSize = 10,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 82,
						Parent = KeybindList,
					})
				end

				local kp = {
					Value = keyName,
					Mode = mode,
					GetState = function()
						return (mode == "Always") and true or activeState
					end,
					OnChanged = function(_, fn) table.insert(cbs, fn) end,
					OnClick = function(_, fn) table.insert(clickCbs, fn) end,
					SetValue = function(self, tbl)
						if typeof(tbl) == "table" then
							keyName = tbl[1] or keyName
							mode = tbl[2] or mode
							self.Value = keyName
							self.Mode = mode
							kb.Text = tostring(keyName)
							if listItem then
								listItem.Text = string.format("[%s] %s", tostring(keyName), kpOpts.Text or kpIdx or "Bind")
							end
						end
					end,
				}

				kb.MouseButton1Click:Connect(function()
					waiting = true
					kb.Text = "..."
				end)

				local c1 = UserInputService.InputBegan:Connect(function(input, gpe)
					if waiting then
						if input.KeyCode ~= Enum.KeyCode.Unknown then
							keyName = input.KeyCode.Name
							kp.Value = keyName
							kb.Text = keyName
							waiting = false
							if kpOpts.ChangedCallback then task.spawn(kpOpts.ChangedCallback, input.KeyCode) end
						end
						return
					end
					if gpe then return end
					local hit = (input.KeyCode.Name == keyName)
						or (keyName == "MB1" and input.UserInputType == Enum.UserInputType.MouseButton1)
						or (keyName == "MB2" and input.UserInputType == Enum.UserInputType.MouseButton2)
					if hit then
						if mode == "Hold" then
							activeState = true
						elseif mode == "Toggle" then
							activeState = not activeState
							for _, fn in ipairs(clickCbs) do task.spawn(fn, activeState) end
						end
						if listItem then
							listItem.TextColor3 = activeState and Library.Scheme.AccentColor or Library.Scheme.SubFontColor
						end
						for _, fn in ipairs(cbs) do task.spawn(fn, activeState) end
					end
				end)

				local c2 = UserInputService.InputEnded:Connect(function(input)
					if mode == "Hold" then
						local hit = (input.KeyCode.Name == keyName)
							or (keyName == "MB1" and input.UserInputType == Enum.UserInputType.MouseButton1)
							or (keyName == "MB2" and input.UserInputType == Enum.UserInputType.MouseButton2)
						if hit then
							activeState = false
							if listItem then listItem.TextColor3 = Library.Scheme.SubFontColor end
						end
					end
				end)

				table.insert(Library.Signals, c1)
				table.insert(Library.Signals, c2)

				if kpIdx then Library.Options[kpIdx] = kp end
				return self
			end

			if idx then Library.Options[idx] = obj end
			return obj
		end

		function API:AddToggle(idx, tOpts)
			tOpts = tOpts or {}
			local val = tOpts.Default or false
			local dis = tOpts.Disabled or false
			local cbs = {}
			if tOpts.Callback then table.insert(cbs, tOpts.Callback) end

			local row = New("TextButton", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 18),
				Visible = (tOpts.Visible == nil) and true or tOpts.Visible,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 14,
				Parent = holder,
			})

			local box = New("Frame", {
				BackgroundColor3 = val and Library.Scheme.AccentColor or Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0.5, -6),
				Size = UDim2.new(0, 12, 0, 12),
				ZIndex = 15,
				Parent = row,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 3) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			local lbl = New("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 17, 0, 0),
				Size = UDim2.new(1, -65, 1, 0),
				Font = Enum.Font.Gotham,
				Text = tOpts.Text or idx,
				TextColor3 = tOpts.Risky and Library.Scheme.Red or (dis and Library.Scheme.SubFontColor or Library.Scheme.FontColor),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = row,
			})
			BindScheme(lbl, "TextColor3", tOpts.Risky and "Red" or "FontColor")

			local rightSide = New("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.new(0, 58, 0, 14),
				ZIndex = 15,
				Parent = row,
			}, {
				New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				}),
			})

			local tog = {
				Value = val,
				OnChanged = function(_, fn) table.insert(cbs, fn) end,
				SetValue = function(self, v)
					self.Value = v and true or false
					box.BackgroundColor3 = self.Value and Library.Scheme.AccentColor or Library.Scheme.Dark
					for _, fn in ipairs(cbs) do task.spawn(fn, self.Value) end
				end,
			}

			row.MouseButton1Click:Connect(function()
				if dis then return end
				tog:SetValue(not tog.Value)
			end)

			function tog:AddColorPicker(cpIdx, cpOpts)
				local tmp = API:AddLabel("", false)
				tmp:AddColorPicker(cpIdx, cpOpts)
				for _, child in ipairs(holder:GetChildren()) do
					if child:IsA("Frame") and child ~= row and child.Size.Y.Offset == 16 then
						for _, b in ipairs(child:GetDescendants()) do
							if b:IsA("TextButton") and b.Size == UDim2.new(0, 14, 0, 14) then
								b.Parent = rightSide
							end
						end
						if #child:GetChildren() <= 2 then child:Destroy() end
					end
				end
				return self
			end

			function tog:AddKeyPicker(kpIdx, kpOpts)
				local tmp = API:AddLabel("", false)
				tmp:AddKeyPicker(kpIdx, kpOpts)
				for _, child in ipairs(holder:GetChildren()) do
					if child:IsA("Frame") and child ~= row and child.Size.Y.Offset == 16 then
						for _, b in ipairs(child:GetDescendants()) do
							if b:IsA("TextButton") and b.Size == UDim2.new(0, 42, 0, 14) then
								b.Parent = rightSide
							end
						end
						if #child:GetChildren() <= 2 then child:Destroy() end
					end
				end
				return self
			end

			if idx then Library.Toggles[idx] = tog end
			return tog
		end

		function API:AddCheckbox(idx, cOpts)
			return self:AddToggle(idx, cOpts)
		end

		function API:AddButton(a1, a2)
			local bOpts = typeof(a1) == "table" and a1 or { Text = tostring(a1), Func = a2 }
			local dis = bOpts.Disabled or false
			local lastClick = 0

			local wrap = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				Visible = (bOpts.Visible == nil) and true or bOpts.Visible,
				ZIndex = 14,
				Parent = holder,
			})

			local btn = New("TextButton", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				Font = Enum.Font.GothamMedium,
				Text = bOpts.Text or "Button",
				TextColor3 = bOpts.Risky and Library.Scheme.Red or (dis and Library.Scheme.SubFontColor or Library.Scheme.FontColor),
				TextSize = 10,
				AutoButtonColor = false,
				ZIndex = 15,
				Parent = wrap,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 4) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			btn.MouseButton1Click:Connect(function()
				if dis then return end
				if bOpts.DoubleClick then
					local now = os.clock()
					if now - lastClick > 1.2 then
						lastClick = now
						btn.Text = "Click again"
						task.delay(1.2, function()
							if btn and btn.Parent then btn.Text = bOpts.Text or "Button" end
						end)
						return
					end
					btn.Text = bOpts.Text or "Button"
				end
				if bOpts.Func then task.spawn(bOpts.Func) end
			end)

			local bObj = {}
			function bObj:AddButton(subOpts)
				subOpts = typeof(subOpts) == "table" and subOpts or { Text = tostring(subOpts) }
				btn.Size = UDim2.new(0.5, -2, 1, 0)
				local sub = New("TextButton", {
					BackgroundColor3 = Library.Scheme.Dark,
					BorderSizePixel = 0,
					Position = UDim2.new(0.5, 2, 0, 0),
					Size = UDim2.new(0.5, -2, 1, 0),
					Font = Enum.Font.GothamMedium,
					Text = subOpts.Text or "Sub",
					TextColor3 = Library.Scheme.FontColor,
					TextSize = 10,
					AutoButtonColor = false,
					ZIndex = 15,
					Parent = wrap,
				}, {
					New("UICorner", { CornerRadius = UDim.new(0, 4) }),
					New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				})
				sub.MouseButton1Click:Connect(function()
					if subOpts.Func then task.spawn(subOpts.Func) end
				end)
				return bObj
			end
			return bObj
		end

		function API:AddSlider(idx, sOpts)
			sOpts = sOpts or {}
			local minV = sOpts.Min or 0
			local maxV = sOpts.Max or 100
			local rnd = sOpts.Rounding or 0
			local suf = sOpts.Suffix or ""
			local val = math.clamp(sOpts.Default or minV, minV, maxV)
			local dis = sOpts.Disabled or false
			local cbs = {}
			if sOpts.Callback then table.insert(cbs, sOpts.Callback) end

			local block = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, sOpts.Compact and 16 or 28),
				Visible = (sOpts.Visible == nil) and true or sOpts.Visible,
				ZIndex = 14,
				Parent = holder,
			})

			if not sOpts.Compact then
				New("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 12),
					Font = Enum.Font.Gotham,
					Text = sOpts.Text or idx,
					TextColor3 = dis and Library.Scheme.SubFontColor or Library.Scheme.FontColor,
					TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 15,
					Parent = block,
				})
			end

			local track = New("Frame", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, sOpts.Compact and 2 or 14),
				Size = UDim2.new(1, 0, 0, 12),
				ZIndex = 15,
				Parent = block,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 3) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			local fill = New("Frame", {
				BackgroundColor3 = Library.Scheme.AccentColor,
				BorderSizePixel = 0,
				Size = UDim2.new((val - minV) / math.max(maxV - minV, 0.0001), 0, 1, 0),
				ZIndex = 16,
				Parent = track,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 3) }),
			})

			local txt = New("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Font = Enum.Font.GothamMedium,
				Text = "",
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 9,
				ZIndex = 17,
				Parent = track,
			})

			local function Fmt(v)
				local f = "%." .. tostring(rnd) .. "f"
				local a = string.format(f, v)
				if sOpts.HideMax or sOpts.Compact then return a .. suf end
				return a .. "/" .. string.format(f, maxV) .. suf
			end
			txt.Text = Fmt(val)

			local sl = {
				Value = val,
				OnChanged = function(_, fn) table.insert(cbs, fn) end,
				SetValue = function(self, v)
					local m = 10 ^ rnd
					local c = math.floor(math.clamp(v, minV, maxV) * m + 0.5) / m
					self.Value = c
					fill.Size = UDim2.new(math.clamp((c - minV) / math.max(maxV - minV, 0.0001), 0, 1), 0, 1, 0)
					txt.Text = Fmt(c)
					for _, fn in ipairs(cbs) do task.spawn(fn, c) end
				end,
			}

			local drag = false
			local function ReadX(inp)
				local r = (inp.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
				sl:SetValue(minV + (maxV - minV) * math.clamp(r, 0, 1))
			end

			track.InputBegan:Connect(function(inp)
				if dis then return end
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					drag = true
					ReadX(inp)
				end
			end)
			local c1 = UserInputService.InputChanged:Connect(function(inp)
				if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
					ReadX(inp)
				end
			end)
			local c2 = UserInputService.InputEnded:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					drag = false
				end
			end)
			table.insert(Library.Signals, c1)
			table.insert(Library.Signals, c2)

			if idx then Library.Options[idx] = sl end
			return sl
		end

		function API:AddInput(idx, iOpts)
			iOpts = iOpts or {}
			local cbs = {}
			if iOpts.Callback then table.insert(cbs, iOpts.Callback) end

			local block = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 32),
				ZIndex = 14,
				Parent = holder,
			})

			New("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 12),
				Font = Enum.Font.Gotham,
				Text = iOpts.Text or idx,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = block,
			})

			local tb = New("TextBox", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 14),
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.Gotham,
				Text = iOpts.Default or "",
				PlaceholderText = iOpts.Placeholder or "",
				PlaceholderColor3 = Library.Scheme.SubFontColor,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 10,
				ClearTextOnFocus = (iOpts.ClearTextOnFocus == nil) and true or iOpts.ClearTextOnFocus,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = block,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 3) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
			})

			local inpObj = {
				Value = tb.Text,
				OnChanged = function(_, fn) table.insert(cbs, fn) end,
				SetValue = function(self, s)
					self.Value = tostring(s or "")
					tb.Text = self.Value
					for _, fn in ipairs(cbs) do task.spawn(fn, self.Value) end
				end,
			}

			local function Commit()
				local v = tb.Text
				if iOpts.Numeric then
					v = v:gsub("[^%d%.%-]", "")
					tb.Text = v
				end
				inpObj.Value = v
				for _, fn in ipairs(cbs) do task.spawn(fn, v) end
			end

			if iOpts.Finished then
				tb.FocusLost:Connect(Commit)
			else
				tb:GetPropertyChangedSignal("Text"):Connect(Commit)
			end

			if idx then Library.Options[idx] = inpObj end
			return inpObj
		end

		function API:AddDropdown(idx, dOpts)
			dOpts = dOpts or {}
			local multi = dOpts.Multi or false
			local dis = dOpts.Disabled or false
			local cbs = {}
			if dOpts.Callback then table.insert(cbs, dOpts.Callback) end

			local function FetchVals()
				if dOpts.SpecialType == "Player" then
					local t = {}
					for _, p in ipairs(Players:GetPlayers()) do
						if not (dOpts.ExcludeLocalPlayer and p == LocalPlayer) then
							table.insert(t, p.Name)
						end
					end
					return t
				elseif dOpts.SpecialType == "Team" then
					local t = {}
					for _, tm in ipairs(game:GetService("Teams"):GetTeams()) do
						table.insert(t, tm.Name)
					end
					return t
				end
				return dOpts.Values or {}
			end

			local vals = FetchVals()
			local cur
			if multi then
				cur = {}
				if typeof(dOpts.Default) == "number" and vals[dOpts.Default] then
					cur[vals[dOpts.Default]] = true
				elseif typeof(dOpts.Default) == "string" then
					cur[dOpts.Default] = true
				end
			else
				cur = (typeof(dOpts.Default) == "number") and vals[dOpts.Default] or (dOpts.Default or vals[1])
			end

			local block = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 32),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = (dOpts.Visible == nil) and true or dOpts.Visible,
				ZIndex = 14,
				Parent = holder,
			})

			New("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 12),
				Font = Enum.Font.Gotham,
				Text = dOpts.Text or idx,
				TextColor3 = dis and Library.Scheme.SubFontColor or Library.Scheme.FontColor,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = block,
			})

			local dropBtn = New("TextButton", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 14),
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.Gotham,
				Text = "",
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				AutoButtonColor = false,
				ZIndex = 15,
				Parent = block,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 3) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
			})

			local menu = New("ScrollingFrame", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 31),
				Size = UDim2.new(1, 0, 0, 76),
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 2,
				Visible = false,
				ZIndex = 25,
				Parent = block,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 3) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				New("UIListLayout", { Padding = UDim.new(0, 1) }),
			})

			local function Disp(v)
				return dOpts.FormatDisplayValue and tostring(dOpts.FormatDisplayValue(v)) or tostring(v)
			end

			local function SyncLabel()
				if multi then
					local arr = {}
					for k, on in pairs(cur) do
						if on then table.insert(arr, Disp(k)) end
					end
					dropBtn.Text = (#arr > 0 and table.concat(arr, ", ") or "None") .. "  ▾"
				else
					dropBtn.Text = (cur ~= nil and Disp(cur) or "...") .. "  ▾"
				end
			end

			local dd
			local function RefreshItems()
				for _, c in ipairs(menu:GetChildren()) do
					if c:IsA("TextButton") then c:Destroy() end
				end
				vals = FetchVals()
				local blocked = {}
				for _, dv in ipairs(dOpts.DisabledValues or {}) do blocked[dv] = true end

				for _, item in ipairs(vals) do
					local isBlocked = blocked[item] == true
					local sel = multi and (cur[item] == true) or (cur == item)
					local optBtn = New("TextButton", {
						BackgroundColor3 = sel and Library.Scheme.MainColor or Library.Scheme.Dark,
						BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, 16),
						Font = Enum.Font.Gotham,
						Text = " " .. Disp(item),
						TextColor3 = isBlocked and Library.Scheme.SubFontColor or (sel and Library.Scheme.AccentColor or Library.Scheme.FontColor),
						TextSize = 10,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutoButtonColor = false,
						ZIndex = 26,
						Parent = menu,
					})
					optBtn.MouseButton1Click:Connect(function()
						if isBlocked then return end
						if multi then
							cur[item] = not cur[item]
							dd:SetValue(cur)
						else
							dd:SetValue(item)
							menu.Visible = false
						end
					end)
				end
				local cap = dOpts.MaxVisibleDropdownItems or 5
				menu.Size = UDim2.new(1, 0, 0, math.min(#vals, cap) * 17 + 2)
			end

			dd = {
				Value = cur,
				Values = vals,
				OnChanged = function(_, fn) table.insert(cbs, fn) end,
				SetValues = function(self, nv)
					dOpts.Values = nv
					vals = nv
					self.Values = nv
					RefreshItems()
				end,
				SetValue = function(self, nv)
					cur = nv
					self.Value = nv
					SyncLabel()
					RefreshItems()
					for _, fn in ipairs(cbs) do task.spawn(fn, nv) end
				end,
			}

			dropBtn.MouseButton1Click:Connect(function()
				if dis then return end
				RefreshItems()
				menu.Visible = not menu.Visible
			end)

			SyncLabel()
			RefreshItems()

			if idx then Library.Options[idx] = dd end
			return dd
		end

		return API
	end

	function Window:AddTab(name, _icon)
		local tabBtn = New("TextButton", {
			BackgroundColor3 = Library.Scheme.Dark,
			BorderSizePixel = 0,
			Size = UDim2.new(0, math.max(#name * 6.5 + 14, 44), 0, 16),
			Font = Enum.Font.GothamMedium,
			Text = name,
			TextColor3 = Library.Scheme.SubFontColor,
			TextSize = 10,
			AutoButtonColor = false,
			ZIndex = 12,
			Parent = TabStrip,
		}, {
			New("UICorner", { CornerRadius = UDim.new(0, 3) }),
		})

		local page = New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Visible = false,
			ZIndex = 12,
			Parent = Body,
		})

		local leftCol = New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(0.5, -3, 1, 0),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 2,
			ZIndex = 12,
			Parent = page,
		}, {
			New("UIListLayout", { Padding = UDim.new(0, 6) }),
		})

		local rightCol = New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 3, 0, 0),
			Size = UDim2.new(0.5, -3, 1, 0),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 2,
			ZIndex = 12,
			Parent = page,
		}, {
			New("UIListLayout", { Padding = UDim.new(0, 6) }),
		})

		local function Activate()
			for _, t in pairs(Window.Tabs) do
				t._Page.Visible = false
				t._Btn.BackgroundColor3 = Library.Scheme.Dark
				t._Btn.TextColor3 = Library.Scheme.SubFontColor
			end
			page.Visible = true
			tabBtn.BackgroundColor3 = Library.Scheme.MainColor
			tabBtn.TextColor3 = Library.Scheme.FontColor
			Window.ActiveTab = name
		end

		tabBtn.MouseButton1Click:Connect(Activate)

		local function MakeBox(parentCol, title)
			local box = New("Frame", {
				BackgroundColor3 = Library.Scheme.MainColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 26),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 13,
				Parent = parentCol,
			})
			BindScheme(box, "BackgroundColor3", "MainColor")
			New("UICorner", { CornerRadius = UDim.new(0, 4), Parent = box })
			local st = New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1, Parent = box })
			BindScheme(st, "Color", "OutlineColor")

			local cap = New("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 7, 0, 3),
				Size = UDim2.new(1, -14, 0, 14),
				Font = Enum.Font.GothamBold,
				Text = title,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 14,
				Parent = box,
			})
			BindScheme(cap, "TextColor3", "FontColor")

			local inner = New("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 7, 0, 19),
				Size = UDim2.new(1, -14, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 14,
				Parent = box,
			}, {
				New("UIListLayout", { Padding = UDim.new(0, 4) }),
				New("UIPadding", { PaddingBottom = UDim.new(0, 6) }),
			})

			return BuildControls(inner)
		end

		local function MakeTabbox(parentCol)
			local box = New("Frame", {
				BackgroundColor3 = Library.Scheme.MainColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 26),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 13,
				Parent = parentCol,
			}, {
				New("UICorner", { CornerRadius = UDim.new(0, 4) }),
				New("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			local bar = New("Frame", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 18),
				ZIndex = 14,
				Parent = box,
			}, {
				New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal }),
			})

			local body = New("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 7, 0, 22),
				Size = UDim2.new(1, -14, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 14,
				Parent = box,
			})

			local list = {}
			return {
				AddTab = function(_, subTitle)
					local sb = New("TextButton", {
						BackgroundColor3 = Library.Scheme.Dark,
						BorderSizePixel = 0,
						Size = UDim2.new(0, 56, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = subTitle,
						TextColor3 = Library.Scheme.SubFontColor,
						TextSize = 10,
						AutoButtonColor = false,
						ZIndex = 15,
						Parent = bar,
					})
					local sp = New("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Visible = #list == 0,
						ZIndex = 15,
						Parent = body,
					}, {
						New("UIListLayout", { Padding = UDim.new(0, 4) }),
						New("UIPadding", { PaddingBottom = UDim.new(0, 6) }),
					})
					if #list == 0 then
						sb.BackgroundColor3 = Library.Scheme.MainColor
						sb.TextColor3 = Library.Scheme.FontColor
					end
					table.insert(list, { Btn = sb, Page = sp })
					sb.MouseButton1Click:Connect(function()
						for _, x in ipairs(list) do
							x.Page.Visible = false
							x.Btn.BackgroundColor3 = Library.Scheme.Dark
							x.Btn.TextColor3 = Library.Scheme.SubFontColor
						end
						sp.Visible = true
						sb.BackgroundColor3 = Library.Scheme.MainColor
						sb.TextColor3 = Library.Scheme.FontColor
					end)
					return BuildControls(sp)
				end,
			}
		end

		local tabObj = {
			_Page = page,
			_Btn = tabBtn,
			AddLeftGroupbox = function(_, t, _i) return MakeBox(leftCol, t) end,
			AddRightGroupbox = function(_, t, _i) return MakeBox(rightCol, t) end,
			AddLeftTabbox = function(_) return MakeTabbox(leftCol) end,
			AddRightTabbox = function(_) return MakeTabbox(rightCol) end,
		}

		Window.Tabs[name] = tabObj
		if not Window.ActiveTab then Activate() end
		return tabObj
	end

	function Window:AddKeyTab(name)
		local tab = self:AddTab(name or "Key System", "key")
		local gb = tab:AddLeftGroupbox("Key System")
		local typed = ""

		gb:AddInput("KeyInput", {
			Text = "Key",
			Placeholder = "Enter key...",
			Callback = function(v) typed = v end,
		})

		function tab:AddLabel(a, b, c) return gb:AddLabel(a, b, c) end
		function tab:AddKeyBox(expectedOrFn, maybeFn)
			local exp = typeof(expectedOrFn) == "string" and expectedOrFn or nil
			local cb = typeof(expectedOrFn) == "function" and expectedOrFn or maybeFn
			gb:AddButton({
				Text = "Check Key",
				Func = function()
					local ok = (exp == nil) or (typed == exp)
					if cb then cb(ok, typed) end
				end,
			})
		end

		return tab
	end

	local kConn = UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if Library.ToggleKeybind and input.KeyCode.Name == Library.ToggleKeybind.Value then
			WindowFrame.Visible = not WindowFrame.Visible
		end
	end)
	table.insert(Library.Signals, kConn)

	return Window
end

return Library
