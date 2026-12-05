--[[
================================================================================
   LeoTM Hub  |  Blox Fruits                          v1.0.0
   Bản viết lại sạch từ đầu (clean rebuild) - không VM, không obfuscate,
   không loadstring từ GitHub người khác.

   Cấu trúc tab:   Farm  |  Auto Get  |  Left  |  Hop  |  Setting
   - Left : ESP Fruit + di chuyển nhanh đi lấy fruit
   - Hop  : Hop server / Boss hop / Event hop / Fruit hop / Berry hop / Island
================================================================================
]]

--==============================================================================
-- 0. SERVICES
--==============================================================================
local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local HttpService       = game:GetService("HttpService")
local TeleportService   = game:GetService("TeleportService")
local CoreGui           = game:GetService("CoreGui")
local Workspace         = game:GetService("Workspace")
local VirtualUser       = game:GetService("VirtualUser")

local LP = Players.LocalPlayer
local PLACE_ID = game.PlaceId

local Hub = {
	Version = "1.0.0",
	Folder  = "LeoTMHub",
	Flags   = {},
	Toggles = {},
	Tasks   = {},
	Status  = "Sẵn sàng",
}

local Flags = Hub.Flags

-- chống chạy trùng: mỗi lần execute tăng generation, loop cũ tự thoát
local GEN = 1
if getgenv then
	GEN = (getgenv().LeoTM_Gen or 0) + 1
	getgenv().LeoTM_Gen = GEN
end
local function alive()
	if not getgenv then return true end
	return getgenv().LeoTM_Gen == GEN
end

--==============================================================================
-- 1. THEME
--==============================================================================
local Theme = {
	Bg       = Color3.fromRGB(17, 15, 23),
	Panel    = Color3.fromRGB(23, 20, 31),
	Row      = Color3.fromRGB(31, 28, 42),
	RowHover = Color3.fromRGB(40, 36, 54),
	Stroke   = Color3.fromRGB(58, 52, 78),
	Text     = Color3.fromRGB(240, 238, 250),
	Muted    = Color3.fromRGB(150, 145, 172),
	Accent   = Color3.fromRGB(168, 120, 255),
	Accent2  = Color3.fromRGB(120, 80, 210),
	Green    = Color3.fromRGB(110, 220, 160),
	Red      = Color3.fromRGB(240, 100, 100),
	Off      = Color3.fromRGB(70, 65, 90),
	Font     = Enum.Font.GothamMedium,
	Bold     = Enum.Font.GothamBold,
}

--==============================================================================
-- 2. UI HELPERS
--==============================================================================
local function create(class, props, parent)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			pcall(function() inst[k] = v end)
		end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function corner(inst, r)
	return create("UICorner", { CornerRadius = UDim.new(0, r or 6) }, inst)
end

local function stroke(inst, color, thick)
	return create("UIStroke", { Color = color or Theme.Stroke, Thickness = thick or 1 }, inst)
end

local function textLabel(parent, props)
	local p = props or {}
	p.BackgroundTransparency = 1
	p.Font = p.Font or Theme.Font
	p.TextSize = p.TextSize or 13
	p.TextColor3 = p.TextColor3 or Theme.Text
	p.TextXAlignment = p.TextXAlignment or Enum.TextXAlignment.Left
	p.TextTruncate = Enum.TextTruncate.AtEnd
	return create("TextLabel", p, parent)
end

--==============================================================================
-- 3. UI LIB
--==============================================================================
local Widget = {}
Widget.__index = Widget

local function fixedRow(parent, height)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 34),
		BackgroundColor3 = Theme.Row,
		BorderSizePixel = 0,
	}, parent)
	corner(row, 6)
	stroke(row, Theme.Stroke, 1)
	return row
end

function Widget:AddSection(title)
	local outer = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, self.Container)
	create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, outer)
	if title and title ~= "" then
		textLabel(outer, {
			Text = string.upper(title),
			Font = Theme.Bold,
			TextSize = 11,
			TextColor3 = Theme.Accent,
			Size = UDim2.new(1, 0, 0, 16),
			LayoutOrder = 1,
		})
	end
	local inner = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
	}, outer)
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, inner)
	return setmetatable({ Container = inner }, Widget)
end

function Widget:AddLabel(text)
	return textLabel(self.Container, {
		Text = text,
		TextSize = 11,
		TextColor3 = Theme.Muted,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
end

function Widget:AddToggle(key, opts)
	opts = opts or {}
	local row = fixedRow(self.Container, 34)
	local value = opts.Default and true or false
	if Flags[key] ~= nil then value = Flags[key] end
	Flags[key] = value

	textLabel(row, {
		Text = opts.Title or key,
		Size = UDim2.new(1, -70, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		TextSize = 12.5,
	})

	local track = create("Frame", {
		Size = UDim2.new(0, 34, 0, 18),
		Position = UDim2.new(1, -46, 0.5, -9),
		BackgroundColor3 = value and Theme.Accent or Theme.Off,
		BorderSizePixel = 0,
	}, row)
	corner(track, 9)

	local knob = create("Frame", {
		Size = UDim2.new(0, 14, 0, 14),
		Position = value and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
		BackgroundColor3 = Color3.fromRGB(248, 246, 255),
		BorderSizePixel = 0,
	}, track)
	corner(knob, 7)

	local button = create("TextButton", {
		Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
		Size = UDim2.new(1, 0, 1, 0),
	}, row)

	local obj = { Value = value, Key = key }

	local function apply(v, silent)
		value = v and true or false
		obj.Value = value
		Flags[key] = value
		TweenService:Create(track, TweenInfo.new(0.16), {
			BackgroundColor3 = value and Theme.Accent or Theme.Off,
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.16), {
			Position = value and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
		}):Play()
		if not silent and opts.Callback then
			local ok, err = pcall(opts.Callback, value)
			if not ok then warn("[LeoTM] " .. tostring(key) .. ": " .. tostring(err)) end
		end
	end

	obj.Set = function(v) apply(v, true) end
	obj.Fire = function(v) apply(v, false) end
	Hub.Toggles[key] = obj
	button.MouseButton1Click:Connect(function() apply(not value) end)
	return obj
end

function Widget:AddDropdown(key, opts)
	opts = opts or {}
	local values = opts.Values or { "None" }
	local current = opts.Default or values[1]
	if Flags[key] ~= nil and table.find and table.find(values, Flags[key]) then current = Flags[key] end
	Flags[key] = current

	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Row,
		BorderSizePixel = 0,
	}, self.Container)
	corner(row, 6)
	stroke(row, Theme.Stroke, 1)
	create("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, row)

	local header = create("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 1 }, row)
	textLabel(header, {
		Text = opts.Title or key,
		Size = UDim2.new(0.55, -12, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		TextSize = 12.5,
	})
	local valueLabel = textLabel(header, {
		Text = tostring(current),
		Size = UDim2.new(0.45, -24, 1, 0),
		Position = UDim2.new(0.55, 12, 0, 0),
		TextSize = 11.5,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local list = create("Frame", {
		Size = UDim2.new(1, -12, 0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		LayoutOrder = 2,
	}, row)
	create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	create("UIPadding", { PaddingBottom = UDim.new(0, 6) }, list)

	local obj = { Value = current, Key = key, Options = values }
	local buttons = {}
	local isOpen = false

	local function setValue(v, silent)
		current = v
		obj.Value = v
		Flags[key] = v
		valueLabel.Text = tostring(v)
		if not silent and opts.Callback then
			local ok, err = pcall(opts.Callback, v)
			if not ok then warn("[LeoTM] " .. tostring(key) .. ": " .. tostring(err)) end
		end
	end

	obj.Set = function(v) setValue(v, true) end
	obj.Fire = function(v) setValue(v, false) end

	local function clearButtons()
		for _, b in ipairs(buttons) do
			pcall(function() b:Destroy() end)
		end
		buttons = {}
	end

	local function closeList()
		isOpen = false
		list.Visible = false
		list.AutomaticSize = Enum.AutomaticSize.None
		list.Size = UDim2.new(1, -12, 0, 0)
		clearButtons()
	end

	local function buildButtons()
		clearButtons()
		for i, v in ipairs(values) do
			local b = create("TextButton", {
				Text = tostring(v),
				Font = Theme.Font,
				TextSize = 11.5,
				TextColor3 = Theme.Text,
				BackgroundColor3 = Theme.Panel,
				AutoButtonColor = false,
				Size = UDim2.new(1, 0, 0, 26),
				LayoutOrder = i,
			}, list)
			corner(b, 5)
			b.MouseEnter:Connect(function() b.BackgroundColor3 = Theme.RowHover end)
			b.MouseLeave:Connect(function() b.BackgroundColor3 = Theme.Panel end)
			b.MouseButton1Click:Connect(function()
				setValue(v, false)
				closeList()
			end)
			buttons[#buttons + 1] = b
		end
	end

	local function openList()
		isOpen = true
		buildButtons()
		list.Visible = true
		list.AutomaticSize = Enum.AutomaticSize.Y
	end

	obj.Refresh = function(newValues)
		values = newValues
		obj.Options = newValues
		if isOpen then buildButtons() end
	end

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if isOpen then
				closeList()
			else
				openList()
			end
		end
	end)
	return obj
end

function Widget:AddSlider(key, opts)
	opts = opts or {}
	local min  = opts.Min or 0
	local max  = opts.Max or 100
	local init = opts.Default or min
	if Flags[key] ~= nil then init = Flags[key] end
	Flags[key] = init

	local row = fixedRow(self.Container, 46)
	textLabel(row, {
		Text = opts.Title or key,
		Size = UDim2.new(0.7, -12, 0, 18),
		Position = UDim2.new(0, 12, 0, 5),
		TextSize = 12.5,
	})
	local valueLabel = textLabel(row, {
		Text = tostring(init),
		Size = UDim2.new(0.3, -12, 0, 18),
		Position = UDim2.new(0.7, 0, 0, 5),
		TextSize = 11.5,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local bar = create("Frame", {
		Size = UDim2.new(1, -24, 0, 5),
		Position = UDim2.new(0, 12, 0, 30),
		BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0,
	}, row)
	corner(bar, 3)

	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
	}, bar)
	corner(fill, 3)

	local alpha = (init - min) / math.max(max - min, 0.0001)
	fill.Size = UDim2.new(alpha, 0, 1, 0)

	local obj = { Value = init, Key = key }
	local dragging = false

	local function setFromX(x)
		local rel = (x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)
		rel = math.clamp(rel, 0, 1)
		local raw = min + (max - min) * rel
		if opts.Rounding == 0 then
			raw = math.floor(raw + 0.5)
		elseif opts.Rounding and opts.Rounding > 0 then
			local step = opts.Rounding
			raw = math.floor(raw / step + 0.5) * step
		end
		raw = math.clamp(raw, min, max)
		obj.Value = raw
		Flags[key] = raw
		valueLabel.Text = tostring(raw)
		fill.Size = UDim2.new((raw - min) / math.max(max - min, 0.0001), 0, 1, 0)
		if opts.Callback then pcall(opts.Callback, raw) end
	end

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	return obj
end

function Widget:AddButton(opts)
	opts = opts or {}
	local btn = create("TextButton", {
		Text = opts.Title or "Button",
		Font = Theme.Font,
		TextSize = 12.5,
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Row,
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 0, 32),
	}, self.Container)
	corner(btn, 6)
	stroke(btn, Theme.Stroke, 1)
	btn.MouseEnter:Connect(function() btn.BackgroundColor3 = Theme.RowHover end)
	btn.MouseLeave:Connect(function() btn.BackgroundColor3 = Theme.Row end)
	btn.MouseButton1Click:Connect(function()
		if opts.Callback then
			local ok, err = pcall(opts.Callback)
			if not ok then warn("[LeoTM] button: " .. tostring(err)) end
		end
	end)
	return btn
end

--==============================================================================
-- 4. WINDOW
--==============================================================================
local Window = {}

function Window:AddTab(title)
	local index = #self.Tabs + 1
	local btn = create("TextButton", {
		Size = UDim2.new(1, -12, 0, 32),
		Position = UDim2.new(0, 6, 0, 6 + (index - 1) * 36),
		BackgroundColor3 = Theme.Row,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	}, self.Sidebar)
	corner(btn, 6)

	local indicator = create("Frame", {
		Size = UDim2.new(0, 3, 0, 16),
		Position = UDim2.new(0, 0, 0.5, -8),
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, btn)
	corner(indicator, 2)

	local label = textLabel(btn, {
		Text = title,
		Size = UDim2.new(1, -18, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
		TextSize = 12.5,
		TextColor3 = Theme.Muted,
	})

	local page = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, self.PageHolder)
	create("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 12),
	}, page)
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, page)

	self.Tabs[index] = { Button = btn, Label = label, Indicator = indicator, Page = page }
	btn.MouseButton1Click:Connect(function() self:SelectTab(index) end)

	return setmetatable({ Container = page, Window = self, Title = title }, Widget)
end

function Window:SelectTab(index)
	for i, tab in ipairs(self.Tabs) do
		local active = (i == index)
		tab.Page.Visible = active
		tab.Label.TextColor3 = active and Theme.Text or Theme.Muted
		tab.Indicator.BackgroundTransparency = active and 0 or 1
		tab.Button.BackgroundTransparency = active and 0.55 or 1
	end
	self.CurrentTab = index
end

function Window:SetStatus(text)
	Hub.Status = text
	if self.StatusLabel then
		self.StatusLabel.Text = text
	end
end

function Window.new(cfg)
	local self = setmetatable({ Tabs = {} }, { __index = Window })

	local old = CoreGui:FindFirstChild("LeoTM_Hub")
	if old then pcall(function() old:Destroy() end) end

	local gui = create("ScreenGui", {
		Name = "LeoTM_Hub",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
	})
	local ok = pcall(function() gui.Parent = CoreGui end)
	if not ok or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
	self.Gui = gui

	local main = create("Frame", {
		Name = "Main",
		Size = UDim2.new(0, 620, 0, 430),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Bg,
		BorderSizePixel = 0,
	}, gui)
	corner(main, 10)
	stroke(main, Theme.Stroke, 1)
	self.Main = main

	-- Title bar -----------------------------------------------------------
	local titleBar = create("Frame", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
	}, main)
	corner(titleBar, 10)

	local dot = create("Frame", {
		Size = UDim2.new(0, 8, 0, 8),
		Position = UDim2.new(0, 16, 0.5, -4),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
	}, titleBar)
	corner(dot, 4)

	textLabel(titleBar, {
		Text = cfg.Name,
		Font = Theme.Bold,
		TextSize = 14,
		Size = UDim2.new(0, 240, 1, 0),
		Position = UDim2.new(0, 32, 0, 0),
	})
	textLabel(titleBar, {
		Text = "v" .. cfg.Version,
		TextSize = 11,
		TextColor3 = Theme.Muted,
		Size = UDim2.new(0, 60, 1, 0),
		Position = UDim2.new(0, 32 + 100, 0, 0),
	})

	local close = create("TextButton", {
		Text = "✕",
		Font = Theme.Bold,
		TextSize = 14,
		TextColor3 = Theme.Muted,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 32, 0, 32),
		Position = UDim2.new(1, -40, 0, 3),
		AutoButtonColor = false,
	}, titleBar)
	close.MouseButton1Click:Connect(function() gui.Enabled = false end)

	local min = create("TextButton", {
		Text = "—",
		Font = Theme.Bold,
		TextSize = 14,
		TextColor3 = Theme.Muted,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 32, 0, 32),
		Position = UDim2.new(1, -72, 0, 3),
		AutoButtonColor = false,
	}, titleBar)
	local collapsed = false
	min.MouseButton1Click:Connect(function()
		collapsed = not collapsed
		main.Size = UDim2.new(0, 620, 0, collapsed and 38 or 430)
	end)

	-- Body ---------------------------------------------------------------
	local body = create("Frame", {
		Position = UDim2.new(0, 0, 0, 38),
		Size = UDim2.new(1, 0, 1, -64),
		BackgroundTransparency = 1,
	}, main)

	self.Sidebar = create("Frame", {
		Size = UDim2.new(0, 150, 1, 0),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
	}, body)

	self.PageHolder = create("Frame", {
		Position = UDim2.new(0, 150, 0, 0),
		Size = UDim2.new(1, -150, 1, 0),
		BackgroundTransparency = 1,
	}, body)

	-- Status bar ---------------------------------------------------------
	local statusBar = create("Frame", {
		Position = UDim2.new(0, 0, 1, -26),
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
	}, main)
	corner(statusBar, 8)
	self.StatusLabel = textLabel(statusBar, {
		Text = "Sẵn sàng",
		TextSize = 11,
		TextColor3 = Theme.Muted,
		Size = UDim2.new(1, -250, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
	})
	textLabel(statusBar, {
		Text = "[RightShift] ẩn/hiện",
		TextSize = 10,
		TextColor3 = Theme.Muted,
		Size = UDim2.new(0, 200, 1, 0),
		Position = UDim2.new(1, -214, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	-- Drag ---------------------------------------------------------------
	local dragging, dragStart, startPos = false, nil, nil
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and dragStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if input.KeyCode == Enum.KeyCode.RightShift then
			gui.Enabled = not gui.Enabled
		end
	end)

	self:SelectTab(1)
	return self
end

--==============================================================================
-- 5. NOTIFICATIONS
--==============================================================================
local NotifyGui
local function initNotify(gui)
	NotifyGui = create("Frame", {
		Name = "NotifyHolder",
		Size = UDim2.new(0, 300, 0, 400),
		Position = UDim2.new(1, -320, 0, 60),
		BackgroundTransparency = 1,
	}, gui)
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, NotifyGui)
end

local function notify(title, body, color)
	if not NotifyGui then return end
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
	}, NotifyGui)
	corner(card, 8)
	stroke(card, color or Theme.Accent, 1)
	local bar = create("Frame", {
		Size = UDim2.new(0, 3, 1, -12),
		Position = UDim2.new(0, 6, 0, 6),
		BackgroundColor3 = color or Theme.Accent,
		BorderSizePixel = 0,
	}, card)
	corner(bar, 2)
	textLabel(card, { Text = title, Font = Theme.Bold, TextSize = 12.5, Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 16, 0, 9) })
	textLabel(card, { Text = body or "", TextSize = 11, TextColor3 = Theme.Muted, Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0, 16, 0, 26), TextWrapped = true })
	task.delay(4, function()
		if card and card.Parent then
			TweenService:Create(card, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.wait(0.32)
			pcall(function() card:Destroy() end)
		end
	end)
end
Hub.Notify = notify

local function forceOff(key)
	Flags[key] = false
	local obj = Hub.Toggles[key]
	if obj and obj.Set then obj.Set(false) end
end
Hub.ForceOff = forceOff

--==============================================================================
-- 6. CONFIG FILE
--==============================================================================
local function ensureFolder()
	if not writefile then return false end
	if isfolder and makefolder then
		pcall(function()
			if not isfolder(Hub.Folder) then makefolder(Hub.Folder) end
		end)
	end
	return true
end

local function saveConfig()
	if not writefile then notify("Config", "Executor không hỗ trợ lưu file", Theme.Red) return false end
	ensureFolder()
	local ok = pcall(function()
		writefile(Hub.Folder .. "/config.json", HttpService:JSONEncode(Flags))
	end)
	if ok then notify("Config", "Đã lưu cấu hình", Theme.Green) end
	return ok
end

local function loadConfig()
	if not (readfile and isfile) then return end
	pcall(function()
		local path = Hub.Folder .. "/config.json"
		if isfile(path) then
			local data = HttpService:JSONDecode(readfile(path))
			if type(data) == "table" then
				for k, v in pairs(data) do Flags[k] = v end
			end
		end
	end)
end

local function savePendingHop(data)
	if not writefile then return end
	ensureFolder()
	pcall(function()
		writefile(Hub.Folder .. "/pending_hop.json", HttpService:JSONEncode(data))
	end)
end

local function readPendingHop()
	if not (readfile and isfile) then return nil end
	local result
	pcall(function()
		local path = Hub.Folder .. "/pending_hop.json"
		if isfile(path) then
			result = HttpService:JSONDecode(readfile(path))
		end
	end)
	return result
end

local function clearPendingHop()
	if not delfile then return end
	pcall(function() delfile(Hub.Folder .. "/pending_hop.json") end)
end

--==============================================================================
-- 7. GAME HELPERS
--==============================================================================
local function getChar()
	return LP.Character
end

local function getHRP()
	local c = LP.Character
	if not c then return nil end
	return c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
	local c = LP.Character
	if not c then return nil end
	return c:FindFirstChildOfClass("Humanoid")
end

local function instantTP(pos)
	local hrp = getHRP()
	if not hrp or not pos then return false end
	local ok = pcall(function()
		hrp.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end)
	local hum = getHum()
	if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end) end
	return ok
end

local function tweenTP(target, speed)
	speed = speed or 400
	local startClock = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local hrp = getHRP()
		if not hrp then
			conn:Disconnect()
			return
		end
		local cur = hrp.Position
		local delta = target - cur
		if delta.Magnitude <= 2 or os.clock() - startClock > 6 then
			conn:Disconnect()
			return
		end
		hrp.CFrame = CFrame.new(cur + delta.Unit * math.min(speed * dt, delta.Magnitude))
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end)
end

local function travelTo(pos)
	if not pos then return end
	if Flags.FruitInstantTP then
		instantTP(pos)
	else
		tweenTP(pos, Flags.TravelSpeed or 400)
	end
end

local function scanWorkspace(filterFn, maxDepth)
	local results = {}
	maxDepth = maxDepth or 3
	local function walk(inst, depth)
		if depth > maxDepth then return end
		for _, child in ipairs(inst:GetChildren()) do
			local ok, matched = pcall(filterFn, child)
			if ok and matched then
				results[#results + 1] = child
			end
			if child:IsA("Model") or child:IsA("Folder") or child:IsA("Configuration") or child:IsA("Tool") then
				walk(child, depth + 1)
			end
		end
	end
	walk(Workspace, 1)
	return results
end

local function objectPosition(obj)
	if not obj then return nil end
	if obj:IsA("BasePart") then return obj.Position end
	if obj:IsA("Model") then
		local part = obj:FindFirstChild("HumanoidRootPart")
		if part and part:IsA("BasePart") then return part.Position end
		part = obj:FindFirstChild("Handle")
		if part and part:IsA("BasePart") then return part.Position end
		part = obj:FindFirstChildWhichIsA("BasePart", true)
		if part then return part.Position end
		local ok, pivot = pcall(function() return obj:GetPivot().Position end)
		if ok then return pivot end
	end
	if obj:IsA("Tool") then
		local handle = obj:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then return handle.Position end
	end
	return nil
end

local function firePrompts(root)
	if not root then return 0 end
	local count = 0
	local ok = pcall(function()
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("ProximityPrompt") then
				count = count + 1
				if fireproximityprompt then
					pcall(function() fireproximityprompt(d) end)
				else
					pcall(function()
						d:InputHoldBegin()
						task.wait(d.HoldDuration or 0.15)
						d:InputHoldEnd()
					end)
				end
			end
		end
	end)
	return count
end

local function autoDialog()
	if not firesignal then return end
	local pg = LP:FindFirstChild("PlayerGui")
	if not pg then return end
	for _, gui in ipairs(pg:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, d in ipairs(gui:GetDescendants()) do
				if d:IsA("TextButton") and d.Visible then
					local txt = string.lower(d.Text or "")
					if txt == "yes" or txt == "ok" or txt == "accept" or txt == "continue" or txt == "sure" then
						pcall(function() firesignal(d.MouseButton1Click) end)
					end
				end
			end
		end
	end
end

local function equipWeapon()
	local char = getChar()
	local hum = getHum()
	if not char or not hum then return nil end
	local wanted = string.lower(Flags.SelectedWeapon or "Melee")
	local best, fallback
	for _, tool in ipairs(char:GetChildren()) do
		if tool:IsA("Tool") then
			if not fallback then fallback = tool end
			local tip = string.lower(tostring(tool.ToolTip or ""))
			if string.find(tip, wanted, 1, true) or string.find(string.lower(tool.Name), wanted, 1, true) then
				best = tool
				break
			end
		end
	end
	best = best or fallback
	if best then
		pcall(function() hum:EquipTool(best) end)
	end
	return best
end

local function attack()
	local tool = equipWeapon()
	if tool then
		pcall(function() tool:Activate() end)
	end
end

local function faceTo(pos)
	local cam = Workspace.CurrentCamera
	if cam and pos then
		pcall(function()
			cam.CFrame = CFrame.new(cam.CFrame.Position, pos)
		end)
	end
end

local function findEnemy(nameFilter)
	local char = getChar()
	local results = scanWorkspace(function(obj)
		if obj == char then return false end
		if not obj:FindFirstChildOfClass("Humanoid") then return false end
		if not obj:FindFirstChild("HumanoidRootPart") then return false end
		local hum = obj:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false end
		if nameFilter and nameFilter ~= "" and nameFilter ~= "All" then
			if not string.find(string.lower(obj.Name), string.lower(nameFilter), 1, true) then
				return false
			end
		end
		return true
	end, 2)
	if #results == 0 then return nil end
	local hrp = getHRP()
	if not hrp then return results[1] end
	local best, bestDist
	for _, obj in ipairs(results) do
		local pos = obj.HumanoidRootPart.Position
		local d = (pos - hrp.Position).Magnitude
		if not bestDist or d < bestDist then
			best, bestDist = obj, d
		end
	end
	return best
end

--==============================================================================
-- 8. FRUIT MODULE  (Left tab)
--==============================================================================
local FRUITS = {
	"Rocket", "Spin", "Chop", "Spring", "Bomb", "Smoke", "Spike", "Flame",
	"Falcon", "Ice", "Sand", "Dark", "Diamond", "Light", "Rubber", "Barrier",
	"Ghost", "Magma", "Quake", "Buddha", "Love", "Spider", "Sound", "Phoenix",
	"Portal", "Rumble", "Pain", "Blizzard", "Gravity", "Mammoth", "T-Rex",
	"Dough", "Shadow", "Venom", "Control", "Spirit", "Dragon", "Leopard",
	"Kitsune", "Gas", "Yeti", "Creation", "Revive", "Kilo",
}

local FRUIT_LOOKUP = {}
for _, name in ipairs(FRUITS) do
	FRUIT_LOOKUP[string.lower(name)] = name
end

-- bảng tra nhanh: tên chính xác -> tên fruit
local FRUIT_EXACT = {}
for key, pretty in pairs(FRUIT_LOOKUP) do
	FRUIT_EXACT[key] = pretty
	FRUIT_EXACT[key .. "-" .. key] = pretty
	FRUIT_EXACT[key .. key] = pretty
end

local function matchFruitName(objName)
	local low = string.lower(objName or "")
	if low == "" or #low > 26 then return nil end
	local exact = FRUIT_EXACT[low]
	if exact then return exact end
	if string.find(low, "fruit", 1, true) then return objName end
	for key, pretty in pairs(FRUIT_LOOKUP) do
		if string.find(low, key, 1, true) then return pretty end
	end
	return nil
end

local FruitESP = {
	Active = false,
	Records = {},
	LastScan = 0,
	Cache = {},
}

local function isFruitCandidate(obj)
	if not obj or not obj.Parent then return false end
	local class = obj.ClassName
	if class ~= "Model" and class ~= "Tool" and class ~= "Part" and class ~= "MeshPart" and class ~= "UnionOperation" then
		return false
	end
	local char = getChar()
	if char and obj:IsDescendantOf(char) then return false end
	if obj:FindFirstChildOfClass("Humanoid") then return false end
	if matchFruitName(obj.Name) then return true end
	if class == "Model" or class == "Tool" then
		for _, child in ipairs(obj:GetChildren()) do
			if matchFruitName(child.Name) then return true end
		end
	end
	return false
end

function FruitESP:Scan()
	local list = {}
	local seenPos = {}
	local objects = scanWorkspace(isFruitCandidate, 2)
	for _, obj in ipairs(objects) do
		local pos = objectPosition(obj)
		if pos then
			local key = tostring(math.floor(pos.X / 4)) .. "|" .. tostring(math.floor(pos.Y / 4)) .. "|" .. tostring(math.floor(pos.Z / 4))
			if not seenPos[key] then
				seenPos[key] = true
				local pretty = matchFruitName(obj.Name)
				if not pretty then
					for _, child in ipairs(obj:GetChildren()) do
						pretty = matchFruitName(child.Name)
						if pretty then break end
					end
				end
				list[#list + 1] = {
					Object = obj,
					Name = pretty or obj.Name,
					Position = pos,
				}
			end
		end
	end
	self.Cache = list
	return list
end

function FruitESP:GetPart(obj)
	if obj:IsA("BasePart") then return obj end
	local part = obj:FindFirstChild("Handle")
	if part and part:IsA("BasePart") then return part end
	part = obj:FindFirstChildWhichIsA("BasePart", true)
	return part
end

function FruitESP:Create(item)
	local part = self:GetPart(item.Object)
	if not part then return nil end

	local hl = create("Highlight", {
		FillColor = Color3.fromRGB(170, 120, 255),
		FillTransparency = 0.65,
		OutlineColor = Color3.fromRGB(210, 175, 255),
		OutlineTransparency = 0.1,
		Adornee = part,
	}, part)

	local bill = create("BillboardGui", {
		Size = UDim2.new(0, 150, 0, 32),
		StudsOffset = Vector3.new(0, 2.4, 0),
		AlwaysOnTop = true,
		MaxDistance = 5000,
		Adornee = part,
	}, part)

	local nameLabel = textLabel(bill, {
		Text = item.Name,
		Font = Theme.Bold,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(225, 205, 255),
		Size = UDim2.new(1, 0, 0.6, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.3,
	})
	local distLabel = textLabel(bill, {
		Text = "",
		TextSize = 11,
		TextColor3 = Color3.fromRGB(190, 185, 210),
		Size = UDim2.new(1, 0, 0.4, 0),
		Position = UDim2.new(0, 0, 0.6, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.3,
	})

	return { Highlight = hl, Billboard = bill, NameLabel = nameLabel, DistLabel = distLabel }
end

function FruitESP:Clear()
	for _, rec in pairs(self.Records) do
		pcall(function() if rec.Highlight then rec.Highlight:Destroy() end end)
		pcall(function() if rec.Billboard then rec.Billboard:Destroy() end end)
	end
	self.Records = {}
end

function FruitESP:Render(list)
	local alive = {}
	for _, item in ipairs(list) do
		alive[item.Object] = item
		local rec = self.Records[item.Object]
		if not rec then
			rec = self:Create(item)
			if rec then self.Records[item.Object] = rec end
		end
		if rec then
			rec.NameLabel.Text = item.Name
			rec.DistLabel.Visible = Flags.FruitESPShowDist ~= false
		end
	end
	for obj, rec in pairs(self.Records) do
		if not alive[obj] or not obj.Parent then
			pcall(function() if rec.Highlight then rec.Highlight:Destroy() end end)
			pcall(function() if rec.Billboard then rec.Billboard:Destroy() end end)
			self.Records[obj] = nil
		end
	end
end

function FruitESP:UpdateDistances()
	local hrp = getHRP()
	local list = self.Cache
	for _, item in ipairs(list) do
		local rec = self.Records[item.Object]
		if rec and rec.DistLabel and item.Position then
			local distText = ""
			if hrp then
				distText = string.format("%d m", math.floor((item.Position - hrp.Position).Magnitude + 0.5))
			end
			rec.DistLabel.Text = distText
			rec.NameLabel.Text = item.Name
		end
	end
end

function FruitESP:Nearest(range)
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, nil
	for _, item in ipairs(self.Cache) do
		local d = (item.Position - hrp.Position).Magnitude
		if (not range or d <= range) and (not bestDist or d < bestDist) then
			best, bestDist = item, d
		end
	end
	return best, bestDist
end

-- vòng quét / vẽ ESP
task.spawn(function()
	while alive() do
		local ok, err = pcall(function()
			local needScan = Flags.FruitESP or Flags.AutoCollectFruit
			if needScan then
				local list = FruitESP:Scan()
				if Hub.FruitCounter then
					Hub.FruitCounter.Text = "Đang thấy: " .. #list .. " fruit"
				end
				if Flags.FruitESP then
					FruitESP:Render(list)
					FruitESP:UpdateDistances()
				elseif next(FruitESP.Records) ~= nil then
					FruitESP:Clear()
				end
			elseif next(FruitESP.Records) ~= nil then
				FruitESP:Clear()
			end
		end)
		if not ok then warn("[LeoTM] fruit loop: " .. tostring(err)) end
		task.wait(Flags.FruitESP and 0.8 or 1.2)
	end
end)

-- vòng auto lấy fruit
local collectBusy = false
task.spawn(function()
	while alive() do
		task.wait(0.4)
		if Flags.AutoCollectFruit and not collectBusy and #FruitESP.Cache > 0 then
			local item, dist = FruitESP:Nearest(Flags.FruitESPRange or 3000)
			if item and dist then
				collectBusy = true
				pcall(function()
					travelTo(item.Position)
					task.wait(Flags.FruitInstantTP and 0.5 or 1.0)
					if item.Object and item.Object.Parent then
						instantTP(item.Position)
						task.wait(0.3)
					end
					if Flags.AutoStoreFruit then
						task.wait(0.5)
						if autoStoreFruits then autoStoreFruits() end
					end
					if Flags.FruitESP or Flags.AutoCollectFruit then
						Hub.Notify("Fruit", "Đã lấy: " .. tostring(item.Name), Theme.Green)
					end
				end)
				task.wait(0.6)
				collectBusy = false
			end
		end
	end
end)

--==============================================================================
-- 9. HOP MODULE
--==============================================================================
local Hop = {}

local function httpGet(url)
	if request then
		local ok, res = pcall(function() return request({ Url = url, Method = "GET" }) end)
		if ok and res and res.Body then return res.Body end
	end
	if syn and syn.request then
		local ok, res = pcall(function() return syn.request({ Url = url, Method = "GET" }) end)
		if ok and res and res.Body then return res.Body end
	end
	if http and http.request then
		local ok, res = pcall(function() return http.request({ Url = url, Method = "GET" }) end)
		if ok and res and res.Body then return res.Body end
	end
	return game:HttpGet(url)
end

function Hop:GetServers(pages)
	pages = pages or 3
	local servers = {}
	local cursor = nil
	for i = 1, pages do
		local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true", PLACE_ID)
		if cursor and cursor ~= "" then
			url = url .. "&cursor=" .. cursor
		end
		local ok, body = pcall(httpGet, url)
		if not ok then break end
		local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
		if not ok2 or type(data) ~= "table" then break end
		for _, s in ipairs(data.data or {}) do
			if s.id and s.id ~= game.JobId then
				servers[#servers + 1] = s
			end
		end
		cursor = data.nextPageCursor
		if not cursor or cursor == "" then break end
		task.wait(0.25)
	end
	return servers
end

function Hop:Do()
	local servers = self:GetServers(3)
	if #servers == 0 then
		notify("Hop", "Không tìm thấy server nào", Theme.Red)
		return false
	end
	if Flags.HopSort == "Ngẫu nhiên" then
		for i = #servers, 2, -1 do
			local j = math.random(i)
			servers[i], servers[j] = servers[j], servers[i]
		end
	else
		table.sort(servers, function(a, b)
			return (a.playing or 0) < (b.playing or 0)
		end)
	end
	local target = servers[1]
	notify("Hop", string.format("Đang vào server %d/%d người", target.playing or 0, target.maxPlayers or 0), Theme.Accent)
	local ok = pcall(function()
		TeleportService:TeleportToPlaceInstance(PLACE_ID, target.id, LP)
	end)
	if not ok then
		notify("Hop", "Hop thất bại", Theme.Red)
	end
	return ok
end

local ISLANDS = {
	Mirage   = { "Mirage", "MirageIsland", "Mirage Island" },
	Volcanic = { "Volcanic", "Volcano", "VolcanicIsland", "Volcanic Island", "Hot and Cold" },
	Kitsune  = { "Kitsune", "KitsuneIsland", "Kitsune Island", "Kitsune Shrine" },
}

local function findIsland(key)
	local aliases = ISLANDS[key] or {}
	for _, alias in ipairs(aliases) do
		local low = string.lower(alias)
		local found = scanWorkspace(function(obj)
			return string.find(string.lower(obj.Name), low, 1, true) ~= nil
		end, 2)
		if #found > 0 then
			local pos = objectPosition(found[1])
			if pos then return pos, found[1] end
		end
	end
	return nil
end

local EVENT_ALIASES = {
	Factory = { "Factory", "FactoryRaid", "Factory Raid" },
	Pirate  = { "Pirate", "PirateRaid", "Pirate Raid", "PirateShip" },
	Fruit   = { "Fruit", "FruitSpawn", "Fruit Spawn" },
	Berry   = { "Berry", "Berries", "BerryBush", "Berry Bush" },
}

local function findEvent(key)
	local aliases = EVENT_ALIASES[key] or {}
	for _, alias in ipairs(aliases) do
		local low = string.lower(alias)
		local found = scanWorkspace(function(obj)
			if obj:FindFirstChildOfClass("Humanoid") then return false end
			return string.find(string.lower(obj.Name), low, 1, true) ~= nil
		end, 3)
		if #found > 0 then
			return found[1]
		end
	end
	return nil
end

local BOSS_FILTERS = {
	["Fruit"] = function()
		return #FruitESP:Scan() > 0
	end,
	["Factory"] = function() return findEvent("Factory") ~= nil end,
	["Pirate"]  = function() return findEvent("Pirate") ~= nil end,
	["Berry"]   = function() return findEvent("Berry") ~= nil end,
	["Boss"]    = function()
		local boss = Flags.PendingBoss or Flags.SelectedBoss
		return findEnemy(boss) ~= nil
	end,
	["Island"]  = function()
		return findIsland(Flags.HopIslandTarget or "Mirage") ~= nil
	end,
}

function Hop:CheckCondition(kind)
	local fn = BOSS_FILTERS[kind]
	if not fn then return false end
	local ok, result = pcall(fn)
	return ok and result
end

function Hop:QueueAndGo(kind, label, toggleKey)
	if self:CheckCondition(kind) then
		notify("Hop", "Đã có " .. tostring(label) .. " ở server này", Theme.Green)
		if toggleKey then forceOff(toggleKey) end
		return
	end
	savePendingHop({ kind = kind, label = label, value = Flags.SelectedBoss, toggleKey = toggleKey, time = os.time() })
	notify("Hop", "Đang hop tìm " .. tostring(label) .. "...", Theme.Accent)
	task.wait(0.4)
	self:Do()
end

function Hop:ResolvePending()
	local pending = readPendingHop()
	if not pending or type(pending) ~= "table" then return end
	local age = os.time() - (pending.time or 0)
	if age > 600 then
		clearPendingHop()
		return
	end
	task.wait(3)
	if pending.value and pending.kind == "Boss" then
		Flags.PendingBoss = pending.value
	end
	if self:CheckCondition(pending.kind) then
		notify("Hop", "Đã tới server có " .. tostring(pending.label), Theme.Green)
		clearPendingHop()
		if pending.toggleKey then forceOff(pending.toggleKey) end
		if pending.kind == "Boss" and pending.value then
			Flags.SelectedBoss = pending.value
			Flags.PendingBoss = nil
		end
	else
		notify("Hop", "Server này không có " .. tostring(pending.label) .. ", hop tiếp...", Theme.Accent)
		task.wait(1)
		self:Do()
	end
end

--==============================================================================
-- 10. FRUIT STORAGE
--==============================================================================
function autoStoreFruits()
	local char = getChar()
	if not char then return 0 end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then return 0 end
	local commF = remotes:FindFirstChild("CommF_")
	if not commF then return 0 end
	local stored = 0
	for _, tool in ipairs(char:GetChildren()) do
		if tool:IsA("Tool") and matchFruitName(tool.Name) then
			local ok = pcall(function() commF:InvokeServer("StoreFruit", tool.Name) end)
			if ok then stored = stored + 1 end
			task.wait(0.25)
		end
	end
	return stored
end

--==============================================================================
-- 11. QUEST / FARM RUNNERS
--==============================================================================
local Runners = {}

local function runLoop(key, worker)
	if Runners[key] then return end
	Runners[key] = true
	task.spawn(function()
		while Runners[key] and Flags[key] and alive() do
			local ok, err = pcall(worker)
			if not ok then warn("[LeoTM] " .. key .. ": " .. tostring(err)) end
			task.wait(0.35)
		end
		Runners[key] = false
	end)
end

local function stopLoop(key)
	Runners[key] = false
end

-- Farm boss --------------------------------------------------------------
local function bossWorker()
	local boss = Flags.PendingBoss or Flags.SelectedBoss
	local target = findEnemy(boss)
	if target then
		local hrp = getHRP()
		if not hrp then return end
		local tpos = target.HumanoidRootPart.Position
		local dist = (tpos - hrp.Position).Magnitude
		if dist > 6 then
			local behind = tpos - (tpos - hrp.Position).Unit * 4
			instantTP(behind)
			task.wait(0.15)
		end
		faceTo(tpos)
		attack()
		return
	end
	if Flags.AutoFarmBossHop then
		-- không thấy boss: hop tìm
		if not Hub.LastBossHop or os.clock() - Hub.LastBossHop > 8 then
			Hub.LastBossHop = os.clock()
			savePendingHop({ kind = "Boss", label = boss, toggleKey = nil, time = os.time() })
			Hop:Do()
		end
	end
end

-- Quest NPC tự động -------------------------------------------------------
local QUEST_DEFS = {
	AutoPullLevel   = { Names = { "Quest", "Objective" }, Mode = "npc" },
	AutoCyborgRace  = { Names = { "Cyborg" }, Mode = "npc" },
	AutoGhoulRace   = { Names = { "Ghoul" }, Mode = "npc" },
	AutoSoulGuitar  = { Names = { "Living Zombie", "Zombie" }, Mode = "combat" },
	AutoTTK         = { Names = { "TTK", "True Triple Katana" }, Mode = "npc" },
	AutoYama        = { Names = { "Yama" }, Mode = "npc" },
	AutoTushita     = { Names = { "Tushita" }, Mode = "npc" },
	AutoCDK         = { Names = { "Cursed Dual Katana", "Cursed Captain" }, Mode = "npc" },
	AutoHakiLegendary = { Names = { "Haki", "Haki Master" }, Mode = "npc" },
}

local function runQuest(key)
	local def = QUEST_DEFS[key]
	if not def then return end
	local target
	for _, name in ipairs(def.Names) do
		target = findEnemy(name)
		if target then break end
	end
	if not target then
		-- thử tìm theo tên trong workspace (NPC có thể không có Humanoid)
		for _, name in ipairs(def.Names) do
			local low = string.lower(name)
			local found = scanWorkspace(function(obj)
				return string.find(string.lower(obj.Name), low, 1, true) ~= nil
			end, 3)
			if #found > 0 then
				target = found[1]
				break
			end
		end
	end
	if not target then
		setStatus("Không tìm thấy NPC cho " .. key)
		return
	end
	local pos = objectPosition(target)
	if pos then
		local hrp = getHRP()
		if hrp and (pos - hrp.Position).Magnitude > 8 then
			instantTP(pos)
			task.wait(0.25)
		end
	end
	if def.Mode == "combat" then
		faceTo(pos)
		attack()
	else
		firePrompts(target)
		autoDialog()
	end
end

--==============================================================================
-- 12. BUILD UI
--==============================================================================
loadConfig()

local window = Window.new({ Name = "LeoTM Hub", Version = Hub.Version })
initNotify(window.Gui)

function setStatus(text)
	if window then window:SetStatus(text) end
end

--==============================================================================
-- 12.1 FARM TAB
--==============================================================================
local farm = window:AddTab("Farm")
local fs = farm:AddSection("Boss Farm")
fs:AddDropdown("SelectedBoss", {
	Title = "Selected Boss",
	Values = {
		"All", "Gorilla King", "Bobby", "Yeti", "Mob Leader", "Vice Admiral",
		"Saber Expert", "Jailer", "Chief Warden", "Swan", "Magma Admiral",
		"Greybeard", "Fishman Lord", "Wysper", "Thunder God", "Cyborg",
		"Ice Admiral", "Diamond", "Kilo Admiral", "Captain Caviar", "Longma",
		"Stone", "Hydra Leader", "Cursed Captain", "Darkbeard", "Order",
		"Rip Indra", "Dough King", "Cake Queen", "Beautiful Pirate",
		"Soul Reaper", "Awakened Ice Admiral",
	},
	Default = "All",
})

fs:AddToggle("AutoFarmBoss", {
	Title = "Auto Farm Boss",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("AutoFarmBoss", bossWorker)
		else
			stopLoop("AutoFarmBoss")
		end
	end,
})
fs:AddToggle("AutoFarmBossHop", {
	Title = "Auto Farm Boss [Hop]",
	Default = false,
	Callback = function(v)
		if v then
			notify("Boss Hop", "Sẽ hop khi không tìm thấy boss", Theme.Accent)
			Flags.AutoFarmBoss = true
			if Hub.Toggles.AutoFarmBoss then Hub.Toggles.AutoFarmBoss.Set(true) end
			runLoop("AutoFarmBoss", bossWorker)
		end
	end,
})

local buySec = farm:AddSection("Buy")
buySec:AddDropdown("BuySwordItem", {
	Title = "Sword cần mua",
	Values = { "Triple Katana", "Rengoku", "Saber", "Dark Blade", "Yama" },
	Default = "Triple Katana",
})
buySec:AddToggle("AutoBuySwordLegendary", {
	Title = "Auto Buy Sword Legendary",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("AutoBuySwordLegendary", function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remotes and remotes:FindFirstChild("CommF_")
				if commF then
					pcall(function() commF:InvokeServer("BuyItem", Flags.BuySwordItem or "Triple Katana") end)
				end
				task.wait(3)
			end)
		else
			stopLoop("AutoBuySwordLegendary")
		end
	end,
})
buySec:AddToggle("AutoBuyHakiLegendary", {
	Title = "Auto Buy Haki Legendary",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("AutoBuyHakiLegendary", function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remotes and remotes:FindFirstChild("CommF_")
				if commF then
					pcall(function() commF:InvokeServer("BuyHaki", "Buso") end)
				end
				task.wait(3)
			end)
		else
			stopLoop("AutoBuyHakiLegendary")
		end
	end,
})

--==============================================================================
-- 12.2 AUTO GET TAB
--==============================================================================
local autoGet = window:AddTab("Auto Get")
local agSec = autoGet:AddSection("Quest / Weapon")
local AUTO_LIST = {
	{ Key = "AutoPullLevel",      Title = "Auto Pull Level" },
	{ Key = "AutoCyborgRace",     Title = "Auto Cyborg Race" },
	{ Key = "AutoSoulGuitar",     Title = "Auto Soul Guitar" },
	{ Key = "AutoGhoulRace",      Title = "Auto Ghoul Race" },
	{ Key = "AutoTTK",            Title = "Auto Get TTK" },
	{ Key = "AutoYama",           Title = "Auto Yama" },
	{ Key = "AutoTushita",        Title = "Auto Tushita" },
	{ Key = "AutoCDK",            Title = "Auto Cursed Dual Katana" },
	{ Key = "AutoHakiLegendary",  Title = "Auto Haki Legendary" },
}
for _, item in ipairs(AUTO_LIST) do
	agSec:AddToggle(item.Key, {
		Title = item.Title,
		Default = false,
		Callback = function(v)
			if v then
				runLoop(item.Key, function()
					runQuest(item.Key)
				end)
			else
				stopLoop(item.Key)
			end
		end,
	})
end

--==============================================================================
-- 12.3 LEFT TAB  (ESP Fruit + di chuyển nhanh)
--==============================================================================
local leftTab = window:AddTab("Left")

local espSec = leftTab:AddSection("ESP Fruit")
espSec:AddToggle("FruitESP", {
	Title = "Bật ESP Fruit",
	Default = false,
	Callback = function(v)
		if not v then FruitESP:Clear() end
		window:SetStatus(v and "ESP Fruit: bật" or "ESP Fruit: tắt")
	end,
})
espSec:AddSlider("FruitESPRange", {
	Title = "Khoảng cách quét (studs)",
	Min = 100, Max = 10000, Default = 3000, Rounding = 0,
})
Hub.FruitCounter = espSec:AddLabel("Đang thấy: 0 fruit")
espSec:AddToggle("FruitESPShowDist", {
	Title = "Hiện tên + khoảng cách",
	Default = true,
	Callback = function(v)
		for _, rec in pairs(FruitESP.Records) do
			if rec.DistLabel then rec.DistLabel.Visible = v end
		end
	end,
})

local travelSec = leftTab:AddSection("Di chuyển nhanh tới Fruit")
travelSec:AddButton({
	Title = "TP tới fruit gần nhất",
	Callback = function()
		local list = FruitESP:Scan()
		if #list == 0 then
			notify("Fruit", "Không thấy fruit quanh đây", Theme.Red)
			return
		end
		local item, dist = FruitESP:Nearest(Flags.FruitESPRange or 3000)
		if not item then
			notify("Fruit", "Fruit ngoài tầm quét", Theme.Red)
			return
		end
		travelTo(item.Position)
		notify("Fruit", string.format("Tới %s (%dm)", item.Name, math.floor(dist or 0)), Theme.Green)
	end,
})
travelSec:AddToggle("AutoCollectFruit", {
	Title = "Auto lấy fruit",
	Default = false,
	Callback = function(v)
		window:SetStatus(v and "Auto lấy fruit: bật" or "Auto lấy fruit: tắt")
	end,
})
travelSec:AddSlider("TravelSpeed", {
	Title = "Tốc độ bay",
	Min = 50, Max = 1200, Default = 400, Rounding = 0,
})
travelSec:AddToggle("FruitInstantTP", {
	Title = "TP tức thì (không bay)",
	Default = false,
})
travelSec:AddToggle("AutoStoreFruit", {
	Title = "Auto lưu fruit sau khi lấy",
	Default = false,
})

--==============================================================================
-- 12.4 HOP TAB
--==============================================================================
local hopTab = window:AddTab("Hop")

local serverSec = hopTab:AddSection("Server Hop")
serverSec:AddDropdown("HopSort", {
	Title = "Ưu tiên server",
	Values = { "Ít người nhất", "Ngẫu nhiên" },
	Default = "Ít người nhất",
})
serverSec:AddButton({
	Title = "Hop server",
	Callback = function() Hop:Do() end,
})
serverSec:AddButton({
	Title = "Rejoin server hiện tại",
	Callback = function()
		pcall(function() TeleportService:Teleport(PLACE_ID, LP) end)
	end,
})

local bossHopSec = hopTab:AddSection("Boss Hop")
bossHopSec:AddDropdown("HopBossTarget", {
	Title = "Boss cần tìm",
	Values = { "Gorilla King", "Bobby", "Yeti", "Mob Leader", "Vice Admiral", "Saber Expert",
		"Jailer", "Chief Warden", "Swan", "Magma Admiral", "Greybeard", "Fishman Lord",
		"Wysper", "Thunder God", "Cyborg", "Ice Admiral", "Diamond", "Kilo Admiral",
		"Captain Caviar", "Longma", "Stone", "Hydra Leader", "Cursed Captain",
		"Darkbeard", "Order", "Rip Indra", "Dough King", "Cake Queen", "Beautiful Pirate" },
	Default = "Gorilla King",
})
bossHopSec:AddButton({
	Title = "Hop tới server có boss",
	Callback = function()
		Flags.SelectedBoss = Flags.HopBossTarget
		Hop:QueueAndGo("Boss", Flags.HopBossTarget, nil)
	end,
})

local eventSec = hopTab:AddSection("Event Game")
eventSec:AddToggle("HopFactory", {
	Title = "Factory Hop",
	Default = false,
	Callback = function(v)
		if v then Hop:QueueAndGo("Factory", "Factory", "HopFactory") end
	end,
})
eventSec:AddToggle("HopPirate", {
	Title = "Pirate Raid Hop",
	Default = false,
	Callback = function(v)
		if v then Hop:QueueAndGo("Pirate", "Pirate Raid", "HopPirate") end
	end,
})
eventSec:AddToggle("HopFruit", {
	Title = "Fruit Hop",
	Default = false,
	Callback = function(v)
		if v then Hop:QueueAndGo("Fruit", "Fruit", "HopFruit") end
	end,
})
eventSec:AddToggle("HopBerry", {
	Title = "Berry Hop",
	Default = false,
	Callback = function(v)
		if v then Hop:QueueAndGo("Berry", "Berry", "HopBerry") end
	end,
})

local fruitSafeSec = hopTab:AddSection("Fruit Safe")
fruitSafeSec:AddToggle("AutoRandomFruit", {
	Title = "Auto Random Fruit",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("AutoRandomFruit", function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remotes and remotes:FindFirstChild("CommF_")
				if commF then
					pcall(function() commF:InvokeServer("Cousin", "Buy") end)
				end
				task.wait(5)
			end)
		else
			stopLoop("AutoRandomFruit")
		end
	end,
})
fruitSafeSec:AddToggle("AutoStoreFruitHop", {
	Title = "Auto Store Fruit (hop tab)",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("AutoStoreFruitHop", function()
				autoStoreFruits()
				task.wait(2)
			end)
		else
			stopLoop("AutoStoreFruitHop")
		end
	end,
})

local islandSec = hopTab:AddSection("Island")
islandSec:AddButton({
	Title = "TP Mirage Island",
	Callback = function()
		local pos = findIsland("Mirage")
		if pos then travelTo(pos) notify("Island", "Tới Mirage", Theme.Green)
		else notify("Island", "Chưa thấy Mirage (chưa spawn / khác map)", Theme.Red) end
	end,
})
islandSec:AddButton({
	Title = "TP Volcanic Island",
	Callback = function()
		local pos = findIsland("Volcanic")
		if pos then travelTo(pos) notify("Island", "Tới Volcanic", Theme.Green)
		else notify("Island", "Chưa thấy Volcanic", Theme.Red) end
	end,
})
islandSec:AddButton({
	Title = "TP Kitsune Island",
	Callback = function()
		local pos = findIsland("Kitsune")
		if pos then travelTo(pos) notify("Island", "Tới Kitsune", Theme.Green)
		else notify("Island", "Chưa thấy Kitsune", Theme.Red) end
	end,
})

--==============================================================================
-- 12.5 SETTING TAB
--==============================================================================
local setting = window:AddTab("Setting")
local setSec = setting:AddSection("Nhân vật")
setSec:AddDropdown("SelectedTeam", {
	Title = "Selected Team",
	Values = { "Pirates", "Marines" },
	Default = "Pirates",
	Callback = function(v)
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local commF = remotes and remotes:FindFirstChild("CommF_")
		if commF then
			pcall(function() commF:InvokeServer("SetTeam", v) end)
		end
	end,
})
setSec:AddDropdown("SelectedWeapon", {
	Title = "Selected Weapon",
	Values = { "Melee", "Sword", "Fruit", "Gun" },
	Default = "Melee",
})

local buffSec = setting:AddSection("Buff")
buffSec:AddToggle("AutoBuso", {
	Title = "Auto Buso",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("AutoBuso", function()
				local char = getChar()
				local hum = getHum()
				if not char or not hum then return end
				local hasBuso = false
				for _, obj in ipairs(char:GetChildren()) do
					if string.find(string.lower(obj.Name), "buso", 1, true) then
						hasBuso = true
						break
					end
				end
				if not hasBuso and VirtualUser then
					pcall(function() VirtualUser:SendKeyEvent(true, Enum.KeyCode.Z, false, game) end)
					task.wait(0.1)
					pcall(function() VirtualUser:SendKeyEvent(false, Enum.KeyCode.Z, false, game) end)
				end
				task.wait(1)
			end)
		else
			stopLoop("AutoBuso")
		end
	end,
})
buffSec:AddToggle("TurnOnRaceV3", {
	Title = "Turn On Race V3",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("TurnOnRaceV3", function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remotes and remotes:FindFirstChild("CommF_")
				if commF then
					pcall(function() commF:InvokeServer("RaceV3") end)
				end
				task.wait(3)
			end)
		else
			stopLoop("TurnOnRaceV3")
		end
	end,
})
buffSec:AddToggle("TurnOnRaceV4", {
	Title = "Turn On Race V4",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("TurnOnRaceV4", function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remotes and remotes:FindFirstChild("CommF_")
				if commF then
					pcall(function() commF:InvokeServer("RaceV4") end)
				end
				task.wait(3)
			end)
		else
			stopLoop("TurnOnRaceV4")
		end
	end,
})
buffSec:AddToggle("TurnOnObservationHaki", {
	Title = "Auto Turn On Observation",
	Default = false,
	Callback = function(v)
		if v then
			runLoop("TurnOnObservationHaki", function()
				local remotes = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remotes and remotes:FindFirstChild("CommF_")
				if commF then
					pcall(function() commF:InvokeServer("KenbunshokuHaki") end)
				end
				task.wait(3)
			end)
		else
			stopLoop("TurnOnObservationHaki")
		end
	end,
})

local miscSec = setting:AddSection("Khác")
miscSec:AddSlider("TweenSpeed", {
	Title = "Tween Speed",
	Min = 50, Max = 600, Default = 200, Rounding = 0,
})
miscSec:AddToggle("AutoLoadScript", {
	Title = "Auto Load Script",
	Default = false,
})
miscSec:AddButton({
	Title = "Save Config",
	Callback = function() saveConfig() end,
})
miscSec:AddButton({
	Title = "Đóng UI",
	Callback = function() window.Gui.Enabled = false end,
})
miscSec:AddLabel("Nhấn RightShift để bật/tắt UI.")
miscSec:AddLabel("LeoTM Hub v" .. Hub.Version .. " - build sạch, không phụ thuộc VM.")

--==============================================================================
-- 13. START
--==============================================================================
notify("LeoTM Hub", "Đã load - v" .. Hub.Version, Theme.Green)
window:SetStatus("Sẵn sàng")

-- khôi phục các toggle đang bật từ config
for key, value in pairs(Flags) do
	if value == true and Runners[key] == nil then
		local def = QUEST_DEFS[key]
		if def then
			runLoop(key, function() runQuest(key) end)
		end
	end
end
if Flags.AutoFarmBoss then
	runLoop("AutoFarmBoss", bossWorker)
end

-- kiểm tra hop đang chờ
task.spawn(function()
	pcall(function() Hop:ResolvePending() end)
end)

-- tự lưu config mỗi 30s
task.spawn(function()
	while alive() do
		task.wait(30)
		if Flags.AutoLoadScript then
			pcall(saveConfig)
		end
	end
end)
