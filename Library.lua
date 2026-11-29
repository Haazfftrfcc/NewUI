-- Custom Obsidian-Compatible UI Library (Cerus Dark Minimal Style + Mobile Optimized)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Library = {
	Version = "2.0.0",
	Toggles = {},
	Options = {},
	Registry = {},
	Themes = {},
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
		Background = Color3.fromRGB(16, 17, 20),
		MainColor = Color3.fromRGB(22, 24, 29),
		AccentColor = Color3.fromRGB(78, 138, 214),
		OutlineColor = Color3.fromRGB(42, 46, 54),
		FontColor = Color3.fromRGB(235, 238, 245),
		SubFontColor = Color3.fromRGB(150, 158, 172),
		Red = Color3.fromRGB(224, 78, 78),
		Dark = Color3.fromRGB(12, 13, 16),
	},
}

if getgenv then
	getgenv().Library = Library
	getgenv().Toggles = Library.Toggles
	getgenv().Options = Library.Options
end

local function Create(className, props, children)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function RegisterTheme(inst, prop, schemeKey)
	table.insert(Library.Registry, {
		Instance = inst,
		Property = prop,
		Key = schemeKey,
	})
	inst[prop] = Library.Scheme[schemeKey]
end

function Library:UpdateColorsUsingRegistry()
	for _, entry in ipairs(Library.Registry) do
		if entry.Instance and entry.Instance.Parent then
			entry.Instance[entry.Property] = Library.Scheme[entry.Key]
		end
	end
end

local function GetGuiParent()
	local ok, gui = pcall(function()
		return gethui and gethui() or CoreGui
	end)
	return (ok and gui) or LocalPlayer:WaitForChild("PlayerGui")
end

local ScreenGui = Create("ScreenGui", {
	Name = "ObsidianCerusUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = GetGuiParent(),
})

local UIScale = Create("UIScale", {
	Scale = 1,
	Parent = ScreenGui,
})

function Library:SetDPIScale(percent)
	local scale = math.clamp((tonumber(percent) or 100) / 100, 0.5, 2.0)
	Library.DPIScale = scale
	UIScale.Scale = scale
end

function Library:SetNotifySide(side)
	Library.NotifySide = (side == "Left") and "Left" or "Right"
	if Library._NotifyHolder then
		Library._NotifyHolder.AnchorPoint = Vector2.new(Library.NotifySide == "Left" and 0 or 1, 0)
		Library._NotifyHolder.Position = UDim2.new(Library.NotifySide == "Left" and 0 or 1, Library.NotifySide == "Left" and 14 or -14, 0, 14)
	end
end

function Library:OnUnload(cb)
	table.insert(Library.UnloadCallbacks, cb)
end

function Library:Unload()
	Library.Unloaded = true
	for _, conn in ipairs(Library.Signals) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	for _, cb in ipairs(Library.UnloadCallbacks) do
		pcall(cb)
	end
	if ScreenGui then
		ScreenGui:Destroy()
	end
end

-- Notification System
local NotifyHolder = Create("Frame", {
	Name = "Notifications",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	Size = UDim2.new(0, 250, 1, -28),
	ZIndex = 100,
	Parent = ScreenGui,
})
Library._NotifyHolder = NotifyHolder

Create("UIListLayout", {
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Top,
	Parent = NotifyHolder,
})

function Library:Notify(info, fallbackTime)
	local title = "Notification"
	local desc = ""
	local duration = fallbackTime or 3

	if typeof(info) == "string" then
		desc = info
	elseif typeof(info) == "table" then
		title = info.Title or title
		desc = info.Description or info.Text or ""
		duration = info.Time or duration
	end

	local card = Create("Frame", {
		BackgroundColor3 = Library.Scheme.MainColor,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, desc ~= "" and 48 or 30),
		ZIndex = 101,
		Parent = NotifyHolder,
	}, {
		Create("UIStroke", {
			Color = Library.Scheme.OutlineColor,
			Thickness = 1,
		}),
		Create("Frame", {
			BackgroundColor3 = Library.Scheme.AccentColor,
			BorderSizePixel = 0,
			Size = UDim2.new(0, 2, 1, 0),
			ZIndex = 102,
		}),
		Create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 10, 0, 4),
			Size = UDim2.new(1, -16, 0, 16),
			Font = Enum.Font.Code,
			Text = title,
			TextColor3 = Library.Scheme.FontColor,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 102,
		}),
	})

	if desc ~= "" then
		Create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 10, 0, 21),
			Size = UDim2.new(1, -16, 0, 22),
			Font = Enum.Font.Code,
			Text = desc,
			TextColor3 = Library.Scheme.SubFontColor,
			TextSize = 11,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 102,
			Parent = card,
		})
	end

	task.delay(duration, function()
		if card and card.Parent then
			card:Destroy()
		end
	end)
end

-- Keybind Overlay Frame
local KeybindFrame = Create("Frame", {
	Name = "KeybindMenu",
	BackgroundColor3 = Library.Scheme.Background,
	BorderSizePixel = 0,
	Position = UDim2.new(0, 14, 0.5, -60),
	Size = UDim2.new(0, 175, 0, 120),
	Visible = false,
	ZIndex = 50,
	Parent = ScreenGui,
}, {
	Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
	Create("Frame", {
		BackgroundColor3 = Library.Scheme.AccentColor,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 2),
		ZIndex = 51,
	}),
	Create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 4),
		Size = UDim2.new(1, -16, 0, 18),
		Font = Enum.Font.Code,
		Text = "Keybinds",
		TextColor3 = Library.Scheme.FontColor,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 51,
	}),
})
Library.KeybindFrame = KeybindFrame

local KeybindList = Create("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 8, 0, 24),
	Size = UDim2.new(1, -16, 1, -28),
	ZIndex = 51,
	Parent = KeybindFrame,
}, {
	Create("UIListLayout", { Padding = UDim.new(0, 3) }),
})

local function MakeDraggable(frame, handle, canDragFn)
	local dragging = false
	local dragStart, startPos

	handle.InputBegan:Connect(function(input)
		if canDragFn and not canDragFn() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)

	local conn1 = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	local conn2 = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	table.insert(Library.Signals, conn1)
	table.insert(Library.Signals, conn2)
end

function Library:CreateWindow(opts)
	opts = opts or {}
	local winSize = opts.Size or UDim2.new(0, 440, 0, 315)
	local uiLocked = false

	local MainFrame = Create("Frame", {
		Name = "MainWindow",
		BackgroundColor3 = Library.Scheme.Background,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = opts.Position or UDim2.new(0.5, 0, 0.5, 0),
		Size = winSize,
		Visible = (opts.AutoShow == nil) and true or opts.AutoShow,
		ZIndex = 10,
		Parent = ScreenGui,
	})
	RegisterTheme(MainFrame, "BackgroundColor3", "Background")

	local MainStroke = Create("UIStroke", {
		Color = Library.Scheme.OutlineColor,
		Thickness = 1,
		Parent = MainFrame,
	})
	RegisterTheme(MainStroke, "Color", "OutlineColor")

	-- Top Accent Bar (Cerus style)
	local TopAccent = Create("Frame", {
		BackgroundColor3 = Library.Scheme.AccentColor,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 2),
		ZIndex = 12,
		Parent = MainFrame,
	})
	RegisterTheme(TopAccent, "BackgroundColor3", "AccentColor")

	-- Header Bar
	local Header = Create("Frame", {
		BackgroundColor3 = Library.Scheme.Dark,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 2),
		Size = UDim2.new(1, 0, 0, 26),
		ZIndex = 11,
		Parent = MainFrame,
	})
	RegisterTheme(Header, "BackgroundColor3", "Dark")

	local TitleLabel = Create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -90, 1, 0),
		Font = Enum.Font.Code,
		Text = opts.Title or "cerus premium",
		TextColor3 = Library.Scheme.FontColor,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 12,
		Parent = Header,
	})
	RegisterTheme(TitleLabel, "TextColor3", "FontColor")

	local FooterLabel = Create("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 0),
		Size = UDim2.new(0, 90, 1, 0),
		Font = Enum.Font.Code,
		Text = opts.Footer or "RIVALS",
		TextColor3 = Library.Scheme.SubFontColor,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 12,
		Parent = Header,
	})
	RegisterTheme(FooterLabel, "TextColor3", "SubFontColor")

	MakeDraggable(MainFrame, Header, function()
		return not uiLocked
	end)

	-- Mobile Floating Buttons (Toggle & Unlock UI - matching screenshot left side)
	local MobileControls = Create("Frame", {
		Name = "MobileButtons",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0.34, 0),
		Size = UDim2.new(0, 74, 0, 56),
		ZIndex = 40,
		Parent = ScreenGui,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 5) }),
	})

	local function CreateMobilePill(text, callback)
		local btn = Create("TextButton", {
			BackgroundColor3 = Library.Scheme.MainColor,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 24),
			Font = Enum.Font.Code,
			Text = text,
			TextColor3 = Library.Scheme.FontColor,
			TextSize = 11,
			AutoButtonColor = false,
			ZIndex = 41,
			Parent = MobileControls,
		}, {
			Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			Create("UICorner", { CornerRadius = UDim.new(0, 4) }),
		})
		btn.MouseButton1Click:Connect(function()
			callback(btn)
		end)
		return btn
	end

	CreateMobilePill("Toggle", function()
		MainFrame.Visible = not MainFrame.Visible
	end)

	CreateMobilePill("Unlock UI", function(btn)
		uiLocked = not uiLocked
		btn.Text = uiLocked and "Lock UI" or "Unlock UI"
		btn.TextColor3 = uiLocked and Library.Scheme.AccentColor or Library.Scheme.FontColor
	end)

	-- Horizontal Tab Bar (Cerus style)
	local TabBar = Create("ScrollingFrame", {
		BackgroundColor3 = Library.Scheme.MainColor,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 8, 0, 32),
		Size = UDim2.new(1, -16, 0, 24),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ZIndex = 11,
		Parent = MainFrame,
	})
	RegisterTheme(TabBar, "BackgroundColor3", "MainColor")

	local TabBarStroke = Create("UIStroke", {
		Color = Library.Scheme.OutlineColor,
		Thickness = 1,
		Parent = TabBar,
	})
	RegisterTheme(TabBarStroke, "Color", "OutlineColor")

	Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = TabBar,
	})
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = TabBar,
	})

	-- Content Area
	local ContentContainer = Create("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 62),
		Size = UDim2.new(1, -16, 1, -70),
		ZIndex = 11,
		Parent = MainFrame,
	})

	local Window = {
		Tabs = {},
		ActiveTab = nil,
	}

	local function AttachElements(container)
		local GroupMethods = {}

		function GroupMethods:AddDivider()
			local div = Create("Frame", {
				BackgroundColor3 = Library.Scheme.OutlineColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 1),
				ZIndex = 14,
				Parent = container,
			})
			RegisterTheme(div, "BackgroundColor3", "OutlineColor")
		end

		function GroupMethods:AddLabel(arg1, arg2, arg3)
			local idx, text, doesWrap
			if typeof(arg1) == "table" then
				text = arg1.Text or ""
				doesWrap = arg1.DoesWrap
			elseif typeof(arg2) == "table" then
				idx = arg1
				text = arg2.Text or ""
				doesWrap = arg2.DoesWrap
			else
				text = tostring(arg1 or "")
				doesWrap = arg2 == true
				idx = arg3
			end

			local row = Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 18),
				AutomaticSize = doesWrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
				ZIndex = 14,
				Parent = container,
			})

			local lbl = Create("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -46, 0, 18),
				AutomaticSize = doesWrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
				Font = Enum.Font.Code,
				Text = text,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 11,
				TextWrapped = doesWrap or false,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = row,
			})
			RegisterTheme(lbl, "TextColor3", "FontColor")

			local rightHolder = Create("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.new(0, 65, 0, 16),
				ZIndex = 15,
				Parent = row,
			}, {
				Create("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				}),
			})

			local LabelObj = {
				Text = text,
				SetText = function(self, newText)
					self.Text = newText
					lbl.Text = newText
				end,
			}

			function LabelObj:AddColorPicker(cpIdx, cpOpts)
				cpOpts = cpOpts or {}
				local colorVal = cpOpts.Default or Color3.new(1, 1, 1)
				local transVal = cpOpts.Transparency or 0
				local changedCbs = {}
				if cpOpts.Callback then
					table.insert(changedCbs, cpOpts.Callback)
				end

				local swatch = Create("TextButton", {
					BackgroundColor3 = colorVal,
					BorderSizePixel = 0,
					Size = UDim2.new(0, 14, 0, 14),
					Text = "",
					AutoButtonColor = false,
					ZIndex = 16,
					Parent = rightHolder,
				}, {
					Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				})

				local palette = {
					Color3.fromRGB(78, 138, 214),
					Color3.fromRGB(224, 78, 78),
					Color3.fromRGB(82, 204, 122),
					Color3.fromRGB(235, 185, 65),
					Color3.fromRGB(178, 102, 255),
					Color3.fromRGB(255, 255, 255),
				}
				local pIdx = 1

				local cpObj = {
					Value = colorVal,
					Transparency = transVal,
					OnChanged = function(_, fn)
						table.insert(changedCbs, fn)
					end,
					SetValueRGB = function(self, col, trans)
						self.Value = col
						if trans ~= nil then
							self.Transparency = trans
						end
						swatch.BackgroundColor3 = col
						for _, fn in ipairs(changedCbs) do
							task.spawn(fn, col)
						end
					end,
				}

				swatch.MouseButton1Click:Connect(function()
					pIdx = (pIdx % #palette) + 1
					cpObj:SetValueRGB(palette[pIdx])
				end)

				if cpIdx then
					Library.Options[cpIdx] = cpObj
				end
				return self
			end

			function LabelObj:AddKeyPicker(kpIdx, kpOpts)
				kpOpts = kpOpts or {}
				local bindKey = kpOpts.Default or "None"
				local bindMode = kpOpts.Mode or "Toggle"
				local state = false
				local listening = false
				local changedCbs = {}
				local clickCbs = {}
				if kpOpts.Callback then
					table.insert(changedCbs, kpOpts.Callback)
				end

				local keyBtn = Create("TextButton", {
					BackgroundColor3 = Library.Scheme.Dark,
					BorderSizePixel = 0,
					Size = UDim2.new(0, 44, 0, 15),
					Font = Enum.Font.Code,
					Text = "[" .. tostring(bindKey) .. "]",
					TextColor3 = Library.Scheme.SubFontColor,
					TextSize = 10,
					AutoButtonColor = false,
					ZIndex = 16,
					Parent = rightHolder,
				}, {
					Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				})

				local overlayLabel
				if not kpOpts.NoUI then
					overlayLabel = Create("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 14),
						Font = Enum.Font.Code,
						Text = string.format("[%s] %s (%s)", tostring(bindKey), kpOpts.Text or kpIdx or "Bind", bindMode),
						TextColor3 = Library.Scheme.SubFontColor,
						TextSize = 10,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 52,
						Parent = KeybindList,
					})
				end

				local kpObj = {
					Value = bindKey,
					Mode = bindMode,
					GetState = function()
						if bindMode == "Always" then
							return true
						end
						return state
					end,
					OnChanged = function(_, fn)
						table.insert(changedCbs, fn)
					end,
					OnClick = function(_, fn)
						table.insert(clickCbs, fn)
					end,
					SetValue = function(self, tbl)
						if typeof(tbl) == "table" then
							bindKey = tbl[1] or bindKey
							bindMode = tbl[2] or bindMode
							self.Value = bindKey
							self.Mode = bindMode
							keyBtn.Text = "[" .. tostring(bindKey) .. "]"
							if overlayLabel then
								overlayLabel.Text = string.format("[%s] %s (%s)", tostring(bindKey), kpOpts.Text or kpIdx or "Bind", bindMode)
							end
						end
					end,
				}

				keyBtn.MouseButton1Click:Connect(function()
					listening = true
					keyBtn.Text = "[...]"
				end)

				local conn = UserInputService.InputBegan:Connect(function(input, gpe)
					if listening then
						if input.KeyCode ~= Enum.KeyCode.Unknown then
							bindKey = input.KeyCode.Name
							kpObj.Value = bindKey
							keyBtn.Text = "[" .. bindKey .. "]"
							listening = false
							if kpOpts.ChangedCallback then
								task.spawn(kpOpts.ChangedCallback, input.KeyCode)
							end
						end
						return
					end
					if gpe then
						return
					end
					local matched = (input.KeyCode.Name == bindKey)
						or (bindKey == "MB1" and input.UserInputType == Enum.UserInputType.MouseButton1)
						or (bindKey == "MB2" and input.UserInputType == Enum.UserInputType.MouseButton2)

					if matched then
						if bindMode == "Hold" then
							state = true
						elseif bindMode == "Toggle" then
							state = not state
							for _, fn in ipairs(clickCbs) do
								task.spawn(fn, state)
							end
						end
						if overlayLabel then
							overlayLabel.TextColor3 = state and Library.Scheme.AccentColor or Library.Scheme.SubFontColor
						end
						for _, fn in ipairs(changedCbs) do
							task.spawn(fn, state)
						end
					end
				end)

				local connEnd = UserInputService.InputEnded:Connect(function(input)
					if bindMode == "Hold" then
						local matched = (input.KeyCode.Name == bindKey)
							or (bindKey == "MB1" and input.UserInputType == Enum.UserInputType.MouseButton1)
							or (bindKey == "MB2" and input.UserInputType == Enum.UserInputType.MouseButton2)
						if matched then
							state = false
							if overlayLabel then
								overlayLabel.TextColor3 = Library.Scheme.SubFontColor
							end
						end
					end
				end)

				table.insert(Library.Signals, conn)
				table.insert(Library.Signals, connEnd)

				if kpIdx then
					Library.Options[kpIdx] = kpObj
				end
				return self
			end

			if idx then
				Library.Options[idx] = LabelObj
			end
			return LabelObj
		end

		function GroupMethods:AddToggle(idx, tOpts)
			tOpts = tOpts or {}
			local val = tOpts.Default or false
			local disabled = tOpts.Disabled or false
			local changedCbs = {}
			if tOpts.Callback then
				table.insert(changedCbs, tOpts.Callback)
			end

			local row = Create("TextButton", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 20),
				Visible = (tOpts.Visible == nil) and true or tOpts.Visible,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 14,
				Parent = container,
			})

			local box = Create("Frame", {
				BackgroundColor3 = val and Library.Scheme.AccentColor or Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0.5, -6),
				Size = UDim2.new(0, 12, 0, 12),
				ZIndex = 15,
				Parent = row,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			local lbl = Create("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 18, 0, 0),
				Size = UDim2.new(1, -66, 1, 0),
				Font = Enum.Font.Code,
				Text = tOpts.Text or idx,
				TextColor3 = tOpts.Risky and Library.Scheme.Red or (disabled and Library.Scheme.SubFontColor or Library.Scheme.FontColor),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = row,
			})

			local rightHolder = Create("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.new(0, 60, 0, 16),
				ZIndex = 15,
				Parent = row,
			}, {
				Create("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				}),
			})

			local ToggleObj = {
				Value = val,
				OnChanged = function(_, fn)
					table.insert(changedCbs, fn)
				end,
				SetValue = function(self, newVal)
					self.Value = newVal and true or false
					box.BackgroundColor3 = self.Value and Library.Scheme.AccentColor or Library.Scheme.Dark
					for _, fn in ipairs(changedCbs) do
						task.spawn(fn, self.Value)
					end
				end,
			}

			row.MouseButton1Click:Connect(function()
				if disabled then
					return
				end
				ToggleObj:SetValue(not ToggleObj.Value)
			end)

			function ToggleObj:AddColorPicker(cpIdx, cpOpts)
				local dummy = GroupMethods:AddLabel("", false)
				dummy:AddColorPicker(cpIdx, cpOpts)
				local last = Library.Options[cpIdx]
				for _, child in ipairs(rightHolder.Parent:GetChildren()) do
					-- keep clean layout
				end
				-- Move swatch into this toggle row
				for _, g in ipairs(container:GetChildren()) do
					if g:IsA("Frame") and g ~= row and g.Size.Y.Offset == 18 then
						for _, sub in ipairs(g:GetDescendants()) do
							if sub:IsA("TextButton") and sub.Size == UDim2.new(0, 14, 0, 14) then
								sub.Parent = rightHolder
							end
						end
						if #g:GetChildren() <= 2 then
							g:Destroy()
						end
					end
				end
				return self
			end

			function ToggleObj:AddKeyPicker(kpIdx, kpOpts)
				local dummy = GroupMethods:AddLabel("", false)
				dummy:AddKeyPicker(kpIdx, kpOpts)
				for _, g in ipairs(container:GetChildren()) do
					if g:IsA("Frame") and g ~= row and g.Size.Y.Offset == 18 then
						for _, sub in ipairs(g:GetDescendants()) do
							if sub:IsA("TextButton") and sub.Size == UDim2.new(0, 44, 0, 15) then
								sub.Parent = rightHolder
							end
						end
						if #g:GetChildren() <= 2 then
							g:Destroy()
						end
					end
				end
				return self
			end

			if idx then
				Library.Toggles[idx] = ToggleObj
			end
			return ToggleObj
		end

		function GroupMethods:AddCheckbox(idx, cOpts)
			return self:AddToggle(idx, cOpts)
		end

		function GroupMethods:AddButton(arg1, arg2)
			local bOpts = typeof(arg1) == "table" and arg1 or { Text = tostring(arg1), Func = arg2 }
			local disabled = bOpts.Disabled or false
			local lastClick = 0

			local row = Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 22),
				Visible = (bOpts.Visible == nil) and true or bOpts.Visible,
				ZIndex = 14,
				Parent = container,
			})

			local btn = Create("TextButton", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				Font = Enum.Font.Code,
				Text = bOpts.Text or "Button",
				TextColor3 = bOpts.Risky and Library.Scheme.Red or (disabled and Library.Scheme.SubFontColor or Library.Scheme.FontColor),
				TextSize = 11,
				AutoButtonColor = false,
				ZIndex = 15,
				Parent = row,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			btn.MouseButton1Click:Connect(function()
				if disabled then
					return
				end
				if bOpts.DoubleClick then
					local now = os.clock()
					if now - lastClick > 1.2 then
						lastClick = now
						btn.Text = "Confirm?"
						task.delay(1.2, function()
							if btn and btn.Parent then
								btn.Text = bOpts.Text or "Button"
							end
						end)
						return
					end
					btn.Text = bOpts.Text or "Button"
				end
				if bOpts.Func then
					task.spawn(bOpts.Func)
				end
			end)

			local BtnObj = {}
			function BtnObj:AddButton(subOpts)
				subOpts = typeof(subOpts) == "table" and subOpts or { Text = tostring(subOpts) }
				btn.Size = UDim2.new(0.5, -2, 1, 0)
				local subBtn = Create("TextButton", {
					BackgroundColor3 = Library.Scheme.Dark,
					BorderSizePixel = 0,
					Position = UDim2.new(0.5, 2, 0, 0),
					Size = UDim2.new(0.5, -2, 1, 0),
					Font = Enum.Font.Code,
					Text = subOpts.Text or "Sub",
					TextColor3 = Library.Scheme.FontColor,
					TextSize = 11,
					AutoButtonColor = false,
					ZIndex = 15,
					Parent = row,
				}, {
					Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				})
				subBtn.MouseButton1Click:Connect(function()
					if subOpts.Func then
						task.spawn(subOpts.Func)
					end
				end)
				return BtnObj
			end

			return BtnObj
		end

		function GroupMethods:AddSlider(idx, sOpts)
			sOpts = sOpts or {}
			local minVal = sOpts.Min or 0
			local maxVal = sOpts.Max or 100
			local rounding = sOpts.Rounding or 0
			local suffix = sOpts.Suffix or ""
			local val = math.clamp(sOpts.Default or minVal, minVal, maxVal)
			local disabled = sOpts.Disabled or false
			local changedCbs = {}
			if sOpts.Callback then
				table.insert(changedCbs, sOpts.Callback)
			end

			local block = Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, sOpts.Compact and 20 or 32),
				Visible = (sOpts.Visible == nil) and true or sOpts.Visible,
				ZIndex = 14,
				Parent = container,
			})

			if not sOpts.Compact then
				Create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 14),
					Font = Enum.Font.Code,
					Text = sOpts.Text or idx,
					TextColor3 = disabled and Library.Scheme.SubFontColor or Library.Scheme.FontColor,
					TextSize = 11,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 15,
					Parent = block,
				})
			end

			local barBg = Create("Frame", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, sOpts.Compact and 2 or 16),
				Size = UDim2.new(1, 0, 0, 14),
				ZIndex = 15,
				Parent = block,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			local fill = Create("Frame", {
				BackgroundColor3 = Library.Scheme.AccentColor,
				BorderSizePixel = 0,
				Size = UDim2.new((val - minVal) / math.max(maxVal - minVal, 0.0001), 0, 1, 0),
				ZIndex = 16,
				Parent = barBg,
			})

			local valLabel = Create("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Font = Enum.Font.Code,
				Text = "",
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 10,
				ZIndex = 17,
				Parent = barBg,
			})

			local function FormatValue(v)
				local fmt = "%." .. tostring(rounding) .. "f"
				local numStr = string.format(fmt, v)
				if sOpts.HideMax or sOpts.Compact then
					return numStr .. suffix
				end
				return string.format("%s/%s%s", numStr, string.format(fmt, maxVal), suffix)
			end

			valLabel.Text = FormatValue(val)

			local SliderObj = {
				Value = val,
				OnChanged = function(_, fn)
					table.insert(changedCbs, fn)
				end,
				SetValue = function(self, newVal)
					local mult = 10 ^ rounding
					local clamped = math.clamp(newVal, minVal, maxVal)
					clamped = math.floor(clamped * mult + 0.5) / mult
					self.Value = clamped
					local ratio = (clamped - minVal) / math.max(maxVal - minVal, 0.0001)
					fill.Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0)
					valLabel.Text = FormatValue(clamped)
					for _, fn in ipairs(changedCbs) do
						task.spawn(fn, clamped)
					end
				end,
			}

			local sliding = false
			local function UpdateFromInput(input)
				local rel = (input.Position.X - barBg.AbsolutePosition.X) / math.max(barBg.AbsoluteSize.X, 1)
				local raw = minVal + (maxVal - minVal) * math.clamp(rel, 0, 1)
				SliderObj:SetValue(raw)
			end

			barBg.InputBegan:Connect(function(input)
				if disabled then
					return
				end
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					sliding = true
					UpdateFromInput(input)
				end
			end)

			local c1 = UserInputService.InputChanged:Connect(function(input)
				if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					UpdateFromInput(input)
				end
			end)
			local c2 = UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					sliding = false
				end
			end)
			table.insert(Library.Signals, c1)
			table.insert(Library.Signals, c2)

			if idx then
				Library.Options[idx] = SliderObj
			end
			return SliderObj
		end

		function GroupMethods:AddInput(idx, iOpts)
			iOpts = iOpts or {}
			local changedCbs = {}
			if iOpts.Callback then
				table.insert(changedCbs, iOpts.Callback)
			end

			local block = Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 36),
				ZIndex = 14,
				Parent = container,
			})

			Create("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 14),
				Font = Enum.Font.Code,
				Text = iOpts.Text or idx,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = block,
			})

			local box = Create("TextBox", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 16),
				Size = UDim2.new(1, 0, 0, 18),
				Font = Enum.Font.Code,
				Text = iOpts.Default or "",
				PlaceholderText = iOpts.Placeholder or "...",
				PlaceholderColor3 = Library.Scheme.SubFontColor,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 11,
				ClearTextOnFocus = (iOpts.ClearTextOnFocus == nil) and true or iOpts.ClearTextOnFocus,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = block,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				Create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
			})

			local InputObj = {
				Value = box.Text,
				OnChanged = function(_, fn)
					table.insert(changedCbs, fn)
				end,
				SetValue = function(self, newText)
					self.Value = tostring(newText or "")
					box.Text = self.Value
					for _, fn in ipairs(changedCbs) do
						task.spawn(fn, self.Value)
					end
				end,
			}

			local function ApplyText()
				local txt = box.Text
				if iOpts.Numeric then
					txt = txt:gsub("[^%d%.%-]", "")
					box.Text = txt
				end
				InputObj.Value = txt
				for _, fn in ipairs(changedCbs) do
					task.spawn(fn, txt)
				end
			end

			if iOpts.Finished then
				box.FocusLost:Connect(ApplyText)
			else
				box:GetPropertyChangedSignal("Text"):Connect(ApplyText)
			end

			if idx then
				Library.Options[idx] = InputObj
			end
			return InputObj
		end

		function GroupMethods:AddDropdown(idx, dOpts)
			dOpts = dOpts or {}
			local multi = dOpts.Multi or false
			local disabled = dOpts.Disabled or false
			local changedCbs = {}
			if dOpts.Callback then
				table.insert(changedCbs, dOpts.Callback)
			end

			local function ResolveValues()
				if dOpts.SpecialType == "Player" then
					local list = {}
					for _, p in ipairs(Players:GetPlayers()) do
						if not (dOpts.ExcludeLocalPlayer and p == LocalPlayer) then
							table.insert(list, p.Name)
						end
					end
					return list
				elseif dOpts.SpecialType == "Team" then
					local list = {}
					for _, t in ipairs(game:GetService("Teams"):GetTeams()) do
						table.insert(list, t.Name)
					end
					return list
				end
				return dOpts.Values or {}
			end

			local values = ResolveValues()
			local currentVal
			if multi then
				currentVal = {}
				if typeof(dOpts.Default) == "number" and values[dOpts.Default] then
					currentVal[values[dOpts.Default]] = true
				elseif typeof(dOpts.Default) == "string" then
					currentVal[dOpts.Default] = true
				end
			else
				if typeof(dOpts.Default) == "number" then
					currentVal = values[dOpts.Default]
				else
					currentVal = dOpts.Default or values[1]
				end
			end

			local block = Create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 36),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = (dOpts.Visible == nil) and true or dOpts.Visible,
				ZIndex = 14,
				Parent = container,
			})

			Create("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 14),
				Font = Enum.Font.Code,
				Text = dOpts.Text or idx,
				TextColor3 = disabled and Library.Scheme.SubFontColor or Library.Scheme.FontColor,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15,
				Parent = block,
			})

			local headerBtn = Create("TextButton", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 16),
				Size = UDim2.new(1, 0, 0, 18),
				Font = Enum.Font.Code,
				Text = "",
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				AutoButtonColor = false,
				ZIndex = 15,
				Parent = block,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				Create("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
			})

			local listFrame = Create("ScrollingFrame", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 35),
				Size = UDim2.new(1, 0, 0, 90),
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 2,
				Visible = false,
				ZIndex = 20,
				Parent = block,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
				Create("UIListLayout", { Padding = UDim.new(0, 1) }),
			})

			local function FormatDisplay(v)
				if dOpts.FormatDisplayValue then
					return tostring(dOpts.FormatDisplayValue(v))
				end
				return tostring(v)
			end

			local function RefreshHeader()
				if multi then
					local picked = {}
					for k, on in pairs(currentVal) do
						if on then
							table.insert(picked, FormatDisplay(k))
						end
					end
					headerBtn.Text = (#picked > 0 and table.concat(picked, ", ") or "None") .. "  v"
				else
					headerBtn.Text = (currentVal ~= nil and FormatDisplay(currentVal) or "...") .. "  v"
				end
			end

			local DropObj
			local function RebuildList()
				for _, child in ipairs(listFrame:GetChildren()) do
					if child:IsA("TextButton") then
						child:Destroy()
					end
				end
				values = ResolveValues()
				local disabledMap = {}
				for _, dv in ipairs(dOpts.DisabledValues or {}) do
					disabledMap[dv] = true
				end

				for _, item in ipairs(values) do
					local isDis = disabledMap[item] == true
					local isSel = multi and (currentVal[item] == true) or (currentVal == item)
					local itemBtn = Create("TextButton", {
						BackgroundColor3 = isSel and Library.Scheme.MainColor or Library.Scheme.Dark,
						BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, 18),
						Font = Enum.Font.Code,
						Text = " " .. FormatDisplay(item),
						TextColor3 = isDis and Library.Scheme.SubFontColor or (isSel and Library.Scheme.AccentColor or Library.Scheme.FontColor),
						TextSize = 11,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutoButtonColor = false,
						ZIndex = 21,
						Parent = listFrame,
					})
					itemBtn.MouseButton1Click:Connect(function()
						if isDis then
							return
						end
						if multi then
							currentVal[item] = not currentVal[item]
							DropObj:SetValue(currentVal)
						else
							DropObj:SetValue(item)
							listFrame.Visible = false
						end
					end)
				end
				local maxItems = dOpts.MaxVisibleDropdownItems or 6
				listFrame.Size = UDim2.new(1, 0, 0, math.min(#values, maxItems) * 19 + 2)
			end

			DropObj = {
				Value = currentVal,
				Values = values,
				OnChanged = function(_, fn)
					table.insert(changedCbs, fn)
				end,
				SetValues = function(self, newVals)
					dOpts.Values = newVals
					values = newVals
					self.Values = newVals
					RebuildList()
				end,
				SetValue = function(self, newVal)
					currentVal = newVal
					self.Value = newVal
					RefreshHeader()
					RebuildList()
					for _, fn in ipairs(changedCbs) do
						task.spawn(fn, newVal)
					end
				end,
			}

			headerBtn.MouseButton1Click:Connect(function()
				if disabled then
					return
				end
				RebuildList()
				listFrame.Visible = not listFrame.Visible
			end)

			RefreshHeader()
			RebuildList()

			if idx then
				Library.Options[idx] = DropObj
			end
			return DropObj
		end

		return GroupMethods
	end

	function Window:AddTab(name, _icon)
		local tabBtn = Create("TextButton", {
			BackgroundColor3 = Library.Scheme.Dark,
			BorderSizePixel = 0,
			Size = UDim2.new(0, math.max(#name * 7 + 16, 48), 0, 18),
			Font = Enum.Font.Code,
			Text = name:lower(),
			TextColor3 = Library.Scheme.SubFontColor,
			TextSize = 11,
			AutoButtonColor = false,
			ZIndex = 12,
			Parent = TabBar,
		}, {
			Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
		})

		local page = Create("Frame", {
			Name = name .. "_Page",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Visible = false,
			ZIndex = 12,
			Parent = ContentContainer,
		})

		local leftCol = Create("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(0.5, -4, 1, 0),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 2,
			ZIndex = 12,
			Parent = page,
		}, {
			Create("UIListLayout", { Padding = UDim.new(0, 8) }),
		})

		local rightCol = Create("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 4, 0, 0),
			Size = UDim2.new(0.5, -4, 1, 0),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 2,
			ZIndex = 12,
			Parent = page,
		}, {
			Create("UIListLayout", { Padding = UDim.new(0, 8) }),
		})

		local function SelectTab()
			for _, t in pairs(Window.Tabs) do
				t._Page.Visible = false
				t._Button.TextColor3 = Library.Scheme.SubFontColor
				t._Button.BackgroundColor3 = Library.Scheme.Dark
			end
			page.Visible = true
			tabBtn.TextColor3 = Library.Scheme.FontColor
			tabBtn.BackgroundColor3 = Library.Scheme.MainColor
			Window.ActiveTab = name
		end

		tabBtn.MouseButton1Click:Connect(SelectTab)

		local function CreateGroupbox(col, title)
			local box = Create("Frame", {
				BackgroundColor3 = Library.Scheme.MainColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 30),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 13,
				Parent = col,
			})
			RegisterTheme(box, "BackgroundColor3", "MainColor")

			local stroke = Create("UIStroke", {
				Color = Library.Scheme.OutlineColor,
				Thickness = 1,
				Parent = box,
			})
			RegisterTheme(stroke, "Color", "OutlineColor")

			local accentLine = Create("Frame", {
				BackgroundColor3 = Library.Scheme.AccentColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 1),
				ZIndex = 14,
				Parent = box,
			})
			RegisterTheme(accentLine, "BackgroundColor3", "AccentColor")

			local head = Create("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0, 3),
				Size = UDim2.new(1, -16, 0, 16),
				Font = Enum.Font.Code,
				Text = title,
				TextColor3 = Library.Scheme.FontColor,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 14,
				Parent = box,
			})
			RegisterTheme(head, "TextColor3", "FontColor")

			local inner = Create("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0, 22),
				Size = UDim2.new(1, -16, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 14,
				Parent = box,
			}, {
				Create("UIListLayout", { Padding = UDim.new(0, 5) }),
				Create("UIPadding", { PaddingBottom = UDim.new(0, 8) }),
			})

			return AttachElements(inner)
		end

		local function CreateTabbox(col)
			local box = Create("Frame", {
				BackgroundColor3 = Library.Scheme.MainColor,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 30),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 13,
				Parent = col,
			}, {
				Create("UIStroke", { Color = Library.Scheme.OutlineColor, Thickness = 1 }),
			})

			local subBar = Create("Frame", {
				BackgroundColor3 = Library.Scheme.Dark,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 20),
				ZIndex = 14,
				Parent = box,
			}, {
				Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal }),
			})

			local subBody = Create("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0, 24),
				Size = UDim2.new(1, -16, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 14,
				Parent = box,
			})

			local subTabs = {}
			return {
				AddTab = function(_, subName)
					local sBtn = Create("TextButton", {
						BackgroundColor3 = Library.Scheme.Dark,
						BorderSizePixel = 0,
						Size = UDim2.new(0, 64, 1, 0),
						Font = Enum.Font.Code,
						Text = subName,
						TextColor3 = Library.Scheme.SubFontColor,
						TextSize = 11,
						AutoButtonColor = false,
						ZIndex = 15,
						Parent = subBar,
					})
					local sPage = Create("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Visible = #subTabs == 0,
						ZIndex = 15,
						Parent = subBody,
					}, {
						Create("UIListLayout", { Padding = UDim.new(0, 5) }),
						Create("UIPadding", { PaddingBottom = UDim.new(0, 8) }),
					})
					if #subTabs == 0 then
						sBtn.TextColor3 = Library.Scheme.FontColor
						sBtn.BackgroundColor3 = Library.Scheme.MainColor
					end
					table.insert(subTabs, { Btn = sBtn, Page = sPage })
					sBtn.MouseButton1Click:Connect(function()
						for _, st in ipairs(subTabs) do
							st.Page.Visible = false
							st.Btn.TextColor3 = Library.Scheme.SubFontColor
							st.Btn.BackgroundColor3 = Library.Scheme.Dark
						end
						sPage.Visible = true
						sBtn.TextColor3 = Library.Scheme.FontColor
						sBtn.BackgroundColor3 = Library.Scheme.MainColor
					end)
					return AttachElements(sPage)
				end,
			}
		end

		local TabObj = {
			_Page = page,
			_Button = tabBtn,
			AddLeftGroupbox = function(_, title, _icon)
				return CreateGroupbox(leftCol, title)
			end,
			AddRightGroupbox = function(_, title, _icon)
				return CreateGroupbox(rightCol, title)
			end,
			AddLeftTabbox = function(_)
				return CreateTabbox(leftCol)
			end,
			AddRightTabbox = function(_)
				return CreateTabbox(rightCol)
			end,
		}

		Window.Tabs[name] = TabObj
		if not Window.ActiveTab then
			SelectTab()
		end
		return TabObj
	end

	function Window:AddKeyTab(name)
		local tab = self:AddTab(name or "Key System", "key")
		local keyBox = tab:AddLeftGroupbox("Key Verification")
		local currentInput = ""

		keyBox:AddInput("InternalKeySystemInput", {
			Text = "Enter Key",
			Placeholder = "Paste key here...",
			Callback = function(v)
				currentInput = v
			end,
		})

		function tab:AddLabel(a, b, c)
			return keyBox:AddLabel(a, b, c)
		end

		function tab:AddKeyBox(expectedOrFn, maybeFn)
			local expected = typeof(expectedOrFn) == "string" and expectedOrFn or nil
			local cb = typeof(expectedOrFn) == "function" and expectedOrFn or maybeFn

			keyBox:AddButton({
				Text = "Verify Key",
				Func = function()
					local ok = (expected == nil) or (currentInput == expected)
					if cb then
						cb(ok, currentInput)
					end
				end,
			})
		end

		return tab
	end

	-- Toggle Menu via Keybind
	local toggleConn = UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then
			return
		end
		if Library.ToggleKeybind and input.KeyCode.Name == Library.ToggleKeybind.Value then
			MainFrame.Visible = not MainFrame.Visible
		end
	end)
	table.insert(Library.Signals, toggleConn)

	return Window
end

return Library
