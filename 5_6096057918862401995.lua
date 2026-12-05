--[[ ==========================================================================
     BF TOOLKIT v2.0  —  Blox Fruits (client-side)
     ---------------------------------------------------------------------
     - Mọi thứ trong menu đều chạy được ngay khi bật (không có nút chết)
     - TẮT HOÀN TOÀN:  nút X (góc phải) | phím END | tab ABOUT -> UNLOAD
       Hoặc chạy lại script lần nữa => bản cũ tự bị dọn sạch trước
     - ẨN/HIỆN: phím RightShift
     - Kéo thanh tiêu đề để di chuyển
     ========================================================================== ]]

local Players      = game:GetService("Players")
local UIS          = game:GetService("UserInputService")
local RunService   = game:GetService("RunService")
local Lighting     = game:GetService("Lighting")
local VirtualUser  = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local StarterGui   = game:GetService("StarterGui")

local LP = Players.LocalPlayer

--// ---------------------------------------------------------------- state
local S = {
	alive  = true,
	conns  = {},
	clean  = {},
	objs   = {},
}

local T = {}          -- widget registry
local UI = {}         -- ui refs

local function addConn(c)
	S.conns[#S.conns + 1] = c
	return c
end

--// ---------------------------------------------------------------- utils
local function new(class, props, parent)
	local inst = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				pcall(function() inst[k] = v end)
			end
		end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function corner(i, r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
end

local function stroke(i, color, thick)
	return new("UIStroke", { Color = color or Color3.fromRGB(48, 62, 86), Thickness = thick or 1, Transparency = 0.35 }, i)
end

local function lower(s)
	return string.lower(tostring(s or ""))
end

local function getHum()
	local ch = LP.Character
	if not ch then return nil end
	return ch:FindFirstChildOfClass("Humanoid")
end

local function getHRP()
	local ch = LP.Character
	if not ch then return nil end
	return ch:FindFirstChild("HumanoidRootPart")
end

local function fmtM(v)
	v = tonumber(v) or 0
	if v >= 1000 then return string.format("%.2fB", v / 1000) end
	return string.format("%gM", v)
end

--// ---------------------------------------------------------------- shutdown
local function shutdown(reason)
	if not S.alive then return end
	S.alive = false

	for i = #S.conns, 1, -1 do
		pcall(function() S.conns[i]:Disconnect() end)
	end
	S.conns = {}

	for i = #S.clean, 1, -1 do
		pcall(S.clean[i])
	end
	S.clean = {}

	for i = #S.objs, 1, -1 do
		pcall(function() S.objs[i]:Destroy() end)
	end
	S.objs = {}

	pcall(function()
		if UI.gui and UI.gui.Parent then UI.gui:Destroy() end
	end)

	pcall(function() print("[BF Toolkit] đã tắt sạch (" .. tostring(reason or "unload") .. ")") end)
end

-- chạy lại script => dọn bản cũ trước (không bị chồng 2 menu)
pcall(function()
	if getgenv then
		if type(getgenv().BF_TK_UNLOAD) == "function" then
			pcall(getgenv().BF_TK_UNLOAD)
		end
		getgenv().BF_TK_UNLOAD = shutdown
	end
end)

--// ---------------------------------------------------------------- VALUES
-- Giá tham khảo (đơn vị: M beli). Sửa theo server/bảng giá bạn đang theo dõi.
local VALUES = {
	["kitsune"] = 1500, ["dragon"] = 800, ["leopard"] = 700, ["yetis"] = 420,
	["dough"] = 380, ["trex"] = 330, ["t-rex"] = 330, ["mammoth"] = 300,
	["venom"] = 300, ["shadow"] = 260, ["spirit"] = 220, ["paw"] = 200,
	["control"] = 200, ["portal"] = 150, ["gas"] = 150, ["buddha"] = 120,
	["rumble"] = 95, ["magma"] = 90, ["blizzard"] = 85, ["light"] = 80,
	["ice"] = 70, ["quake"] = 70, ["gravity"] = 65, ["phoenix"] = 60,
	["sound"] = 55, ["spider"] = 55, ["rubber"] = 50, ["barrier"] = 50,
	["love"] = 45, ["sand"] = 45, ["dark"] = 42, ["flame"] = 40,
	["falcon"] = 40, ["blade"] = 35, ["diamond"] = 32, ["chop"] = 30,
	["spring"] = 28, ["bomb"] = 25, ["smoke"] = 24, ["spike"] = 22,
	["revive"] = 20, ["rocket"] = 15, ["spin"] = 10,
}

--// ---------------------------------------------------------------- THEME
local ACCENT  = Color3.fromRGB(80, 170, 255)
local ACCENT2 = Color3.fromRGB(0, 220, 165)
local RED     = Color3.fromRGB(255, 88, 88)
local GOLD    = Color3.fromRGB(255, 196, 60)
local BG      = Color3.fromRGB(16, 19, 27)
local PANEL   = Color3.fromRGB(22, 27, 38)
local ROWC    = Color3.fromRGB(28, 34, 48)
local TXT     = Color3.fromRGB(230, 238, 250)
local SUB     = Color3.fromRGB(140, 155, 180)

local function font(size, bold)
	return Enum.Font.Gotham, size
end

--// ---------------------------------------------------------------- GUI ROOT
local guiParent
do
	local ok, hui = pcall(function() return gethui() end)
	if ok and hui then
		guiParent = hui
	else
		guiParent = LP:WaitForChild("PlayerGui", 15)
	end
end

-- dọn window cũ (bản v1 hoặc lần chạy trước bị lỗi) để không bị chồng 2 menu
pcall(function()
	for _, d in ipairs(guiParent:GetChildren()) do
		if d:IsA("ScreenGui") and (d.Name == "BF_Toolkit" or d.Name == "BF_MultiTool" or lower(d.Name):find("bf", 1, true) == 1 and lower(d.Name):find("tool", 1, true)) then
			d:Destroy()
		end
	end
end)

local gui = new("ScreenGui", {
	Name = "BF_Toolkit",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
}, guiParent)
UI.gui = gui

local root = new("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(470, 540),
	Position = UDim2.new(0, 40, 0, 90),
	BackgroundColor3 = BG,
	BorderSizePixel = 0,
}, gui)
corner(root, 12)
stroke(root, Color3.fromRGB(50, 64, 88), 1)

do
	local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local sc = math.min(vp.Y / 640, vp.X / 520)
	sc = math.clamp(sc, 0.6, 1)
	new("UIScale", { Scale = sc }, root)
end

local topBar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 42),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
}, root)
corner(topBar, 12)

new("TextLabel", {
	Size = UDim2.new(1, -110, 1, 0),
	Position = UDim2.fromOffset(14, 0),
	BackgroundTransparency = 1,
	Text = "BF TOOLKIT  v2.0",
	Font = Enum.Font.Gotham, TextSize = 15,
	TextColor3 = TXT,
	TextXAlignment = Enum.TextXAlignment.Left,
}, topBar)

local subLbl = new("TextLabel", {
	Size = UDim2.new(1, -110, 1, 0),
	Position = UDim2.fromOffset(150, 0),
	BackgroundTransparency = 1,
	Text = "client-side",
	Font = Enum.Font.Gotham, TextSize = 11,
	TextColor3 = SUB,
	TextXAlignment = Enum.TextXAlignment.Left,
}, topBar)

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -38, 0, 7),
	BackgroundColor3 = Color3.fromRGB(58, 30, 36),
	Text = "X",
	Font = Enum.Font.Gotham, TextSize = 14,
	TextColor3 = Color3.fromRGB(255, 140, 140),
	AutoButtonColor = true,
	BorderSizePixel = 0,
}, topBar)
corner(closeBtn, 7)

-- drag
do
	local dragging, startPos, startInput = false, nil, nil
	addConn(topBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startInput = input.Position
			startPos = root.Position
		end
	end))
	addConn(UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	addConn(UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

--// ---------------------------------------------------------------- TABS
local tabs = {
	{ id = "main",  name = "MAIN"  },
	{ id = "fruit", name = "FRUIT" },
	{ id = "trade", name = "TRADE" },
	{ id = "click", name = "CLICK" },
	{ id = "info",  name = "ABOUT" },
}

local tabBar = new("Frame", {
	Size = UDim2.new(1, -20, 0, 34),
	Position = UDim2.fromOffset(10, 50),
	BackgroundTransparency = 1,
}, root)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, tabBar)

local holder = new("Frame", {
	Size = UDim2.new(1, -20, 1, -134),
	Position = UDim2.fromOffset(10, 92),
	BackgroundTransparency = 1,
}, root)

local pages, tabBtns = {}, {}

local function makePage()
	local sf = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = ACCENT,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, holder)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	return sf
end

for i, info in ipairs(tabs) do
	local b = new("TextButton", {
		Size = UDim2.new(0, 84, 1, 0),
		LayoutOrder = i,
		BackgroundColor3 = ROWC,
		Text = info.name,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = SUB,
		BorderSizePixel = 0,
		AutoButtonColor = true,
	}, tabBar)
	corner(b, 8)
	tabBtns[info.id] = b
	pages[info.id] = makePage()
end

local function selectTab(id)
	for k, pg in pairs(pages) do pg.Visible = (k == id) end
	for k, b in pairs(tabBtns) do
		b.BackgroundColor3 = (k == id) and ACCENT or ROWC
		b.TextColor3 = (k == id) and Color3.new(1, 1, 1) or SUB
	end
end

for id, b in pairs(tabBtns) do
	addConn(b.MouseButton1Click:Connect(function() selectTab(id) end))
end

--// ---------------------------------------------------------------- WIDGETS
local function section(parent, title)
	local head = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		Text = title,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	local box = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = PANEL,
		BorderSizePixel = 0,
	}, parent)
	corner(box, 10)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, box)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
	}, box)
	return box, head
end

local function addToggle(parent, id, label, default, onChange)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
	}, parent)
	new("TextLabel", {
		Size = UDim2.new(1, -50, 1, 0),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = TXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)

	local btn = new("TextButton", {
		Size = UDim2.fromOffset(40, 20),
		Position = UDim2.new(1, -40, 0.5, -10),
		BackgroundColor3 = Color3.fromRGB(52, 62, 82),
		Text = "",
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, row)
	corner(btn, 10)

	local knob = new("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(0, 2, 0.5, -8),
		BackgroundColor3 = Color3.fromRGB(230, 236, 246),
		BorderSizePixel = 0,
	}, btn)
	corner(knob, 8)

	local on = default and true or false

	local function render()
		btn.BackgroundColor3 = on and ACCENT2 or Color3.fromRGB(52, 62, 82)
		pcall(function()
			TweenService:Create(knob, TweenInfo.new(0.12), {
				Position = on and UDim2.new(1, -20, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
			}):Play()
		end)
	end

	local api = {}
	function api.get() return on end
	function api.set(v, silent)
		on = v and true or false
		render()
		if not silent and onChange then pcall(onChange, on) end
	end

	addConn(btn.MouseButton1Click:Connect(function() api.set(not on) end))
	render()

	T[id] = api
	return api
end

local function addButton(parent, label, color, onClick)
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = color or ACCENT,
		Text = label,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AutoButtonColor = true,
	}, parent)
	corner(b, 8)
	addConn(b.MouseButton1Click:Connect(function()
		pcall(onClick)
	end))
	return b
end

local function addSlider(parent, id, label, min, max, default, unit, onChange)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundTransparency = 1,
	}, parent)

	local lbl = new("TextLabel", {
		Size = UDim2.new(1, -70, 0, 18),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = TXT,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local valLbl = new("TextLabel", {
		Size = UDim2.fromOffset(70, 18),
		Position = UDim2.new(1, -70, 0, 0),
		BackgroundTransparency = 1,
		Text = tostring(default),
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = ACCENT2,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, row)

	local track = new("Frame", {
		Size = UDim2.new(1, 0, 0, 5),
		Position = UDim2.new(0, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(46, 56, 74),
		BorderSizePixel = 0,
	}, row)
	corner(track, 3)

	local fill = new("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = ACCENT,
		BorderSizePixel = 0,
	}, track)
	corner(fill, 3)

	local hit = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.new(0, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = "",
	}, row)

	local api = {}
	local value = default

	local function paint()
		local a = (max > min) and ((value - min) / (max - min)) or 0
		fill.Size = UDim2.new(a, 0, 1, 0)
		valLbl.Text = tostring(value) .. (unit or "")
	end

	function api.get() return value end
	function api.set(v, silent)
		v = tonumber(v) or min
		if v < min then v = min end
		if v > max then v = max end
		value = math.floor(v + 0.5)
		paint()
		if not silent and onChange then pcall(onChange, value) end
	end

	addConn(hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local function apply()
				local px = input.Position.X
				local ax = track.AbsolutePosition.X
				local aw = track.AbsoluteSize.X
				if aw <= 0 then return end
				local a = math.clamp((px - ax) / aw, 0, 1)
				api.set(min + a * (max - min))
			end
			apply()
			local dragging = true
			local conn
			conn = UIS.InputChanged:Connect(function(m)
				if not dragging then return end
				if m.UserInputType == Enum.UserInputType.MouseMovement or m.UserInputType == Enum.UserInputType.Touch then
					local px = m.Position.X
					local ax = track.AbsolutePosition.X
					local aw = track.AbsoluteSize.X
					if aw > 0 then
						local a = math.clamp((px - ax) / aw, 0, 1)
						api.set(min + a * (max - min))
					end
				end
			end)
			local endConn
			endConn = UIS.InputEnded:Connect(function(m)
				if m.UserInputType == Enum.UserInputType.MouseButton1 or m.UserInputType == Enum.UserInputType.Touch then
					dragging = false
					pcall(function() conn:Disconnect() end)
					pcall(function() endConn:Disconnect() end)
				end
			end)
		end
	end))

	paint()
	T[id] = api
	return api
end

local function addTextBox(parent, placeholder, default)
	local box = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(18, 22, 31),
		Text = default or "",
		PlaceholderText = placeholder,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = TXT,
		PlaceholderColor3 = SUB,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, parent)
	corner(box, 7)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)
	return box
end

local function addNote(parent, text)
	local l = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Gotham, TextSize = 11,
		TextColor3 = SUB,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, parent)
	return l
end

--// ---------------------------------------------------------------- TOAST
local toastHolder = new("Frame", {
	Size = UDim2.fromOffset(300, 200),
	Position = UDim2.new(0.5, -150, 0, 24),
	BackgroundTransparency = 1,
	ZIndex = 20,
}, gui)
new("UIListLayout", {
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
}, toastHolder)

local function toast(text, color)
	if not S.alive then return end
	local box = new("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(24, 30, 42),
		BorderSizePixel = 0,
		ZIndex = 21,
	}, toastHolder)
	corner(box, 8)
	stroke(box, color or ACCENT, 1)
	new("TextLabel", {
		Size = UDim2.new(1, -12, 1, 0),
		Position = UDim2.fromOffset(6, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = color or TXT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, box)
	task.delay(2.6, function()
		pcall(function()
			if box and box.Parent then
				TweenService:Create(box, TweenInfo.new(0.25), { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }):Play()
				task.wait(0.3)
				box:Destroy()
			end
		end)
	end)
end

--// ================================================================ PAGE 1
local pMain = pages.main
local sMove, _ = section(pMain, "MOVEMENT")

local speedSlider, jumpSlider

speedSlider = addSlider(sMove, "speed", "Walk Speed", 16, 300, 16, "", function(v)
	local hum = getHum()
	if hum and T.speedon and T.speedon.get() then hum.WalkSpeed = v end
end)

jumpSlider = addSlider(sMove, "jump", "Jump Power", 50, 300, 50, "", function(v)
	local hum = getHum()
	if hum and T.jumpon and T.jumpon.get() then
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = v
		end)
	end
end)

addToggle(sMove, "speedon", "Bật Speed", true, function(on)
	local hum = getHum()
	if hum then hum.WalkSpeed = on and speedSlider.get() or 16 end
end)

addToggle(sMove, "jumpon", "Bật Jump", true, function(on)
	local hum = getHum()
	if hum then
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = on and jumpSlider.get() or 50
		end)
	end
end)

addToggle(sMove, "noclip", "Noclip (xuyên tường)", false, function(on)
	if not on then
		local ch = LP.Character
		if ch then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide == false then
					pcall(function() d.CanCollide = true end)
				end
			end
		end
	end
end)

local sVis, _ = section(pMain, "HIỂN THỊ")

addToggle(sVis, "fullbright", "Fullbright (sáng cả map)", false, function(on)
	if on then
		pcall(function()
			UI.oldLight = {
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
				Brightness = Lighting.Brightness,
				ClockTime = Lighting.ClockTime,
				FogEnd = Lighting.FogEnd,
			}
			Lighting.Ambient = Color3.fromRGB(190, 190, 190)
			Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
			Lighting.Brightness = 3
			Lighting.ClockTime = 14
			Lighting.FogEnd = 100000
		end)
	else
		pcall(function()
			if UI.oldLight then
				Lighting.Ambient = UI.oldLight.Ambient
				Lighting.OutdoorAmbient = UI.oldLight.OutdoorAmbient
				Lighting.Brightness = UI.oldLight.Brightness
				Lighting.ClockTime = UI.oldLight.ClockTime
				Lighting.FogEnd = UI.oldLight.FogEnd
			end
		end)
	end
end)

addToggle(sVis, "antiafk", "Anti AFK (không bị kick 20 phút)", true, nil)

local sMisc, _ = section(pMain, "TIỆN ÍCH")

addButton(sMisc, "Reset nhân vật (respawn)", Color3.fromRGB(70, 110, 170), function()
	local ch = LP.Character
	if ch then
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = 0 end
	end
end)

addButton(sMisc, "Bật lại toàn bộ chỉ số mặc định", Color3.fromRGB(60, 90, 140), function()
	speedSlider.set(16)
	jumpSlider.set(50)
	local hum = getHum()
	if hum then
		hum.WalkSpeed = 16
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = 50
		end)
	end
	toast("Đã về mặc định", ACCENT)
end)

--// ================================================================ PAGE 2
local pFruit = pages.fruit
local sFr, _ = section(pFruit, "FRUIT SPOTTER")

addToggle(sFr, "fruitnotify", "Báo khi có fruit mới spawn", true, function(on)
	if on then toast("Đang quét fruit quanh map...", ACCENT2) end
end)

addToggle(sFr, "fruitesp", "ESP fruit (khung + tên + khoảng cách)", true, nil)

addToggle(sFr, "fruittp", "Tự teleport tới fruit mới", false, nil)

addButton(sFr, "Quét lại ngay", ACCENT2, function()
	scanFruitsNow()
	toast("Đã quét: " .. tostring(#(UI.fruits or {})) .. " fruit", ACCENT2)
end)

UI.fruitListLbl = addNote(pFruit, "Chưa quét.")

addNote(pFruit,
	"Fruit rơi trên map là vật thể có thật trong workspace nên cái này chạy đúng: nó hiện tên fruit, khoảng cách và vị trí trước khi người khác lấy."
)

--// ================================================================ PAGE 3
local pTrade = pages.trade
local sTV, _ = section(pTrade, "TRADE VALUE")

addNote(sTV, "Nhập tên fruit, cách nhau bằng dấu phẩy. Ví dụ: kitsune, dough, portal")

local myBox = addTextBox(sTV, "Fruit của bạn...", "")
local thBox = addTextBox(sTV, "Fruit của đối phương...", "")

UI.tradeResult = new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.fromRGB(18, 22, 31),
	Text = "",
	Font = Enum.Font.Gotham, TextSize = 12,
	TextColor3 = TXT,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	BorderSizePixel = 0,
}, pTrade)
corner(UI.tradeResult, 8)
new("UIPadding", {
	PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
	PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
}, UI.tradeResult)

addButton(sTV, "Tính giá trị 2 bên", ACCENT, function()
	calcTrade()
end)

addButton(sTV, "Đổi bên (swap)", Color3.fromRGB(70, 90, 130), function()
	local a = myBox.Text
	myBox.Text = thBox.Text
	thBox.Text = a
	calcTrade()
end)

local sTA, _ = section(pTrade, "AUTO ACCEPT")

addToggle(sTA, "autoaccept", "Auto bấm Accept khi mở cửa sổ trade", false, function(on)
	if on then toast("Đang tìm nút Accept trong cửa sổ trade...", ACCENT) end
end)

addNote(sTA,
	"Cái này bấm chuột thật vào nút Accept của game (không phải giả lập). Nhưng bước xác nhận cuối vẫn do server duyệt, nên đừng spam quá nhanh."
)

--// ================================================================ PAGE 4
local pClick = pages.click
local sCl, _ = section(pClick, "AUTO CLICK")

addToggle(sCl, "autoclick", "Bật auto click", false, nil)
addSlider(sCl, "cps", "Tốc độ (click/giây)", 1, 20, 8, "", nil)

addNote(sCl, "Click chuột trái thật, dùng được cho mọi nút trong game (mua fruit ở shop, xác nhận, đổi vũ khí...).")

local sCl2, _ = section(pClick, "TIỆN TAY")

addButton(sCl2, "Click 1 phát", Color3.fromRGB(70, 110, 170), function()
	local ok = clickOnce()
	toast(ok and "Đã click" or "Thiết bị chặn click", ok and ACCENT2 or RED)
end)

addNote(sCl2, "Nếu nút 'Click 1 phát' không ăn, executor của bạn chưa hỗ trợ mouse1click — dùng auto click bên trên (nó dùng cách khác).")

--// ================================================================ PAGE 5
local pInfo = pages.info
local sAb, _ = section(pInfo, "BF TOOLKIT v2.0")

addNote(sAb, "Tắt hoàn toàn: nút X trên thanh tiêu đề, hoặc phím END, hoặc nút đỏ bên dưới. Ẩn/hiện: RightShift.")

addButton(pInfo, "TẮT SẠCH SCRIPT (unload)", RED, function()
	shutdown("user unload")
end)

addNote(pInfo,
	"Nói thẳng: speed, jump, noclip, fullbright, fruit spotter/ESP, auto click, value calculator — mấy cái này là phía client nên chạy thật. Còn kiểu 'unlock perm fruit', 'x100 luck', 'freeze trade' thì nằm phía server, không script client nào làm được — mấy video trên YouTube là câu view."
)

--// ================================================================ LOGIC
local function getFruits()
	local list = {}
	local seen = {}

	local function check(obj)
		if seen[obj] then return end
		seen[obj] = true
		if obj:IsA("Tool") and lower(obj.Name):find("fruit", 1, true) then
			list[#list + 1] = obj
		end
	end

	local ok, kids = pcall(function() return workspace:GetChildren() end)
	if not ok or not kids then return list end

	for _, obj in ipairs(kids) do
		check(obj)
		if obj:IsA("Folder") or obj:IsA("Model") then
			local ok2, kids2 = pcall(function() return obj:GetChildren() end)
			if ok2 and kids2 then
				for _, c in ipairs(kids2) do
					check(c)
				end
			end
		end
	end

	return list
end

local function fruitPos(tool)
	local h = tool:FindFirstChild("Handle")
	if h and h:IsA("BasePart") then return h.Position, h end
	if tool:IsA("BasePart") then return tool.Position, tool end
	return nil, nil
end

local function hrpPos()
	local hrp = getHRP()
	if hrp then return hrp.Position end
	return nil
end

local known = {}    -- [tool] = true
local espMap = {}   -- [tool] = {bill = , hl = }

local function clearESP(tool)
	local rec = espMap[tool]
	if rec then
		pcall(function() if rec.bill then rec.bill:Destroy() end end)
		pcall(function() if rec.hl then rec.hl:Destroy() end end)
		espMap[tool] = nil
	end
end

local function makeESP(tool, handle)
	local bill = new("BillboardGui", {
		Name = "BF_FruitBill",
		Size = UDim2.fromOffset(180, 44),
		StudsOffset = Vector3.new(0, 3, 0),
		AlwaysOnTop = true,
		Adornee = handle,
		Parent = handle,
	}, handle)
	local name = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 20),
		BackgroundTransparency = 1,
		Text = tool.Name,
		Font = Enum.Font.Gotham, TextSize = 13,
		TextColor3 = GOLD,
		TextStrokeTransparency = 0.4,
	}, bill)
	local dist = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 20),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.Gotham, TextSize = 11,
		TextColor3 = ACCENT2,
		TextStrokeTransparency = 0.4,
	}, bill)

	local hl = new("Highlight", {
		Adornee = handle,
		FillColor = GOLD,
		OutlineColor = Color3.fromRGB(255, 255, 255),
		FillTransparency = 0.7,
		OutlineTransparency = 0.2,
		Parent = handle,
	}, handle)

	espMap[tool] = { bill = bill, hl = hl, distLbl = dist, nameLbl = name }
end

function scanFruitsNow()
	local fruits = getFruits()
	UI.fruits = fruits

	-- ESP on/off
	local wantESP = T.fruitesp and T.fruitesp.get()
	for tool, rec in pairs(espMap) do
		if not wantESP or not tool.Parent then clearESP(tool) end
	end

	for _, tool in ipairs(fruits) do
		if wantESP then
			local pos, handle = fruitPos(tool)
			if handle and not espMap[tool] then
				pcall(makeESP, tool, handle)
			end
		end
	end

	-- new fruit notify
	if T.fruitnotify and T.fruitnotify.get() then
		for _, tool in ipairs(fruits) do
			if not known[tool] then
				known[tool] = true
				local pos = fruitPos(tool)
				local base = hrpPos()
				local d = (pos and base) and math.floor((pos - base).Magnitude) or 0
				toast("FRUIT: " .. tool.Name .. (d > 0 and ("  (" .. d .. "m)") or ""), GOLD)
				if T.fruittp and T.fruittp.get() and pos then
					tpTo(pos)
				end
			end
		end
	end

	-- cleanup dead
	for tool in pairs(known) do
		if not tool.Parent then known[tool] = nil end
	end

	-- label
	if UI.fruitListLbl then
		if #fruits == 0 then
			UI.fruitListLbl.Text = "Không thấy fruit nào đang rơi trên map (hoặc khác server/khu vực)."
		else
			local names = {}
			for i = 1, math.min(#fruits, 12) do names[#names + 1] = fruits[i].Name end
			UI.fruitListLbl.Text = "Đang thấy " .. #fruits .. " fruit:\n" .. table.concat(names, ", ")
		end
	end
end

function tpTo(pos)
	local ch = LP.Character
	local hrp = getHRP()
	if not (ch and hrp) then return false end
	local ok = pcall(function()
		ch:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 0)))
	end)
	return ok
end

--// click helpers
function clickOnce()
	local ok = pcall(function()
		if type(mouse1click) == "function" then
			mouse1click()
			return
		end
		VirtualUser:CaptureController()
		VirtualUser:Button1Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
		task.wait(0.05)
		VirtualUser:Button1Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
	end)
	return ok
end

function clickAt(pos)
	local ok = pcall(function()
		local cur = UIS:GetMouseLocation()
		local dx, dy = pos.X - cur.X, pos.Y - cur.Y
		if type(mousemoverel) == "function" then
			mousemoverel(dx, dy)
		elseif type(mousemoveabs) == "function" then
			mousemoveabs(pos.X, pos.Y)
		end
		task.wait(0.03)
		if type(mouse1click) == "function" then
			mouse1click()
		else
			VirtualUser:CaptureController()
			VirtualUser:Button1Down(Vector2.new(pos.X, pos.Y), workspace.CurrentCamera.CFrame)
			VirtualUser:Button1Up(Vector2.new(pos.X, pos.Y), workspace.CurrentCamera.CFrame)
		end
	end)
	return ok
end

--// value calc
local function parseList(str)
	local out, total = {}, 0
	if not str or str == "" then return out, 0 end
	for part in string.gmatch(str, "[^,;]+") do
		local raw = string.lower(part)
		raw = string.gsub(raw, "^%s*(.-)%s*$", "%1")
		if raw ~= "" then
			local val, label = 0, raw
			if VALUES[raw] then
				val = VALUES[raw]
				label = raw
			else
				local bestKey, bestVal = nil, nil
				for k, v in pairs(VALUES) do
					if string.find(raw, k, 1, true) or string.find(k, raw, 1, true) then
						if not bestVal or v > bestVal then bestKey, bestVal = k, v end
					end
				end
				if bestKey then
					val = bestVal
					label = bestKey
				end
			end
			out[#out + 1] = { name = label, value = val }
			total = total + val
		end
	end
	return out, total
end

function calcTrade()
	local mine, mt = parseList(myBox.Text)
	local theirs, tt = parseList(thBox.Text)

	local lines = {}
	lines[#lines + 1] = "BẠN: " .. fmtM(mt)
	if #mine > 0 then
		local n = {}
		for _, it in ipairs(mine) do n[#n + 1] = it.name .. " (" .. fmtM(it.value) .. ")" end
		lines[#lines + 1] = "  " .. table.concat(n, ", ")
	end

	lines[#lines + 1] = "ĐỐI PHƯƠNG: " .. fmtM(tt)
	if #theirs > 0 then
		local n = {}
		for _, it in ipairs(theirs) do n[#n + 1] = it.name .. " (" .. fmtM(it.value) .. ")" end
		lines[#lines + 1] = "  " .. table.concat(n, ", ")
	end

	if mt > 0 or tt > 0 then
		local diff = mt - tt
		local pct = 0
		if tt > 0 then
			pct = math.floor((mt - tt) / tt * 100)
		end
		if diff > 0 then
			lines[#lines + 1] = "=> Bạn LỜI " .. fmtM(diff) .. " (" .. pct .. "%)"
		elseif diff < 0 then
			lines[#lines + 1] = "=> Bạn LỖ " .. fmtM(-diff) .. " (" .. pct .. "%)"
		else
			lines[#lines + 1] = "=> Hòa, ngang giá"
		end
	end

	if UI.tradeResult then
		UI.tradeResult.Text = table.concat(lines, "\n")
		UI.tradeResult.TextColor3 = (mt >= tt) and ACCENT2 or Color3.fromRGB(255, 150, 150)
	end
end

--// auto accept finder
local function findAcceptButtons()
	local out = {}
	local ok, list = pcall(function() return LP.PlayerGui:GetDescendants() end)
	if not ok or not list then return out end
	for _, d in ipairs(list) do
		if d:IsA("TextButton") and d.Visible and d.AbsoluteSize.X > 10 then
			local t = lower(d.Text) .. " " .. lower(d.Name)
			if t:find("accept", 1, true) or t:find("đồng ý", 1, true) or t:find("chap nhan", 1, true) then
				out[#out + 1] = d
			end
		end
	end
	return out
end

--// ================================================================ LOOPS
task.spawn(function()
	while S.alive do
		pcall(function()
			local hum = getHum()
			if hum then
				if T.speedon and T.speedon.get() then
					local want = T.speed and T.speed.get() or 16
					if math.abs(hum.WalkSpeed - want) > 0.5 then hum.WalkSpeed = want end
				end
				if T.jumpon and T.jumpon.get() then
					local want = T.jump and T.jump.get() or 50
					if not hum.UseJumpPower then hum.UseJumpPower = true end
					if math.abs(hum.JumpPower - want) > 0.5 then hum.JumpPower = want end
				end
			end
		end)
		task.wait(0.4)
	end
end)

task.spawn(function()
	while S.alive do
		pcall(function()
			if T.noclip and T.noclip.get() then
				local ch = LP.Character
				if ch then
					for _, d in ipairs(ch:GetDescendants()) do
						if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
					end
				end
			end
		end)
		task.wait(0.15)
	end
end)

task.spawn(function()
	while S.alive do
		pcall(scanFruitsNow)
		task.wait(1.2)
	end
end)

task.spawn(function()
	while S.alive do
		pcall(function()
			for tool, rec in pairs(espMap) do
				if rec.bill and tool.Parent then
					local pos = fruitPos(tool)
					local base = hrpPos()
					if pos and base and rec.distLbl then
						rec.distLbl.Text = math.floor((pos - base).Magnitude) .. "m"
					end
				end
			end
		end)
		task.wait(0.5)
	end
end)

task.spawn(function()
	while S.alive do
		pcall(function()
			if T.autoclick and T.autoclick.get() then
				local cps = T.cps and T.cps.get() or 8
				local gap = 1 / math.max(cps, 1)
				clickOnce()
				task.wait(gap)
			else
				task.wait(0.15)
			end
		end)
		if not S.alive then break end
		task.wait(0.01)
	end
end)

task.spawn(function()
	while S.alive do
		pcall(function()
			if T.autoaccept and T.autoaccept.get() then
				local btns = findAcceptButtons()
				if #btns > 0 then
					local b = btns[1]
					local p = b.AbsolutePosition + b.AbsoluteSize / 2
					clickAt(Vector2.new(p.X, p.Y))
					task.wait(0.6)
				else
					task.wait(0.5)
				end
			else
				task.wait(0.4)
			end
		end)
		if not S.alive then break end
		task.wait(0.01)
	end
end)

--// anti afk
addConn(LP.Idled:Connect(function()
	if not S.alive then return end
	if T.antiafk and T.antiafk.get() then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
			task.delay(0.3, function()
				pcall(function()
					VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
				end)
			end)
		end)
	end
end))

--// re-apply on respawn
addConn(LP.CharacterAdded:Connect(function()
	task.wait(1)
	if not S.alive then return end
	pcall(function()
		local hum = getHum()
		if hum then
			if T.speedon and T.speedon.get() then hum.WalkSpeed = T.speed.get() end
			if T.jumpon and T.jumpon.get() then
				hum.UseJumpPower = true
				hum.JumpPower = T.jump.get()
			end
		end
	end)
end))

--// keys
addConn(UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		root.Visible = not root.Visible
		toastHolder.Visible = root.Visible
	elseif input.KeyCode == Enum.KeyCode.End then
		shutdown("phím END")
	end
end))

addConn(closeBtn.MouseButton1Click:Connect(function()
	shutdown("nút X")
end))

--// make sure it dies with the game session
addConn(game:GetService("Players").PlayerRemoving:Connect(function(p)
	if p == LP then shutdown("left game") end
end))

--// boot
selectTab("main")
toast("BF Toolkit v2.0 đã load — END để tắt", ACCENT2)
pcall(scanFruitsNow)

-- restore on unload is handled inside shutdown() via S.clean
S.clean[#S.clean + 1] = function()
	pcall(function()
		local hum = getHum()
		if hum then
			hum.WalkSpeed = 16
			hum.UseJumpPower = true
			hum.JumpPower = 50
		end
	end)
	pcall(function()
		if UI.oldLight then
			Lighting.Ambient = UI.oldLight.Ambient
			Lighting.OutdoorAmbient = UI.oldLight.OutdoorAmbient
			Lighting.Brightness = UI.oldLight.Brightness
			Lighting.ClockTime = UI.oldLight.ClockTime
			Lighting.FogEnd = UI.oldLight.FogEnd
		end
	end)
	pcall(function()
		local ch = LP.Character
		if ch then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("BasePart") then d.CanCollide = true end
			end
		end
	end)
	for tool in pairs(espMap) do clearESP(tool) end
end

return { unload = shutdown }
