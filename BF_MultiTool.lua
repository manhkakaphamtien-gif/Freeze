--[[ ==========================================================================
     BLOX FRUITS MULTITOOL  v1.0
     ---------------------------------------------------------------------------
     Tabs : TRADE  |  FRUIT  |  LUCK  |  SAFETY
     Keys : [RightShift] toggle UI      [End] panic / stop-all
     Runs on any executor that supports loadstring + standard API
     (Delta / Codex / Fluxus / Arceus / Synapse-style)
     ========================================================================== ]]

--// ---------------------------------------------------------------- services
local Players           = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local TweenService       = game:GetService("TweenService")
local CoreGui            = game:GetService("CoreGui")

local LP        = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")

--// ---------------------------------------------------------------- config
local CFG = {
	running = true,
	trade = {
		freeze      = false,
		forceAccept = false,
		autoAdd     = false,
		valuePanel  = true,
	},
	fruit = {
		visual  = false,
		request = false,
		name    = "Dragon",
	},
	luck = {
		boost   = false,
		noTimer = false,
		noCash  = false,
		delay   = 0.65,
	},
	safety = {
		rateLimit = true,
		jitter    = true,
		human     = true,
		watchdog  = true,
	},
}

--// fruit trade values (edit freely, used by the trade value panel)
local VALUE = {
	["Kitsune"]     = 9000000,
	["Dragon"]      = 5000000,
	["Leopard"]     = 4200000,
	["Yeti"]        = 4000000,
	["Gas"]         = 3800000,
	["Dough"]       = 3000000,
	["Venom"]       = 2800000,
	["Spirit"]      = 2600000,
	["Control"]     = 2400000,
	["Portal"]      = 2200000,
	["Mammoth"]     = 2000000,
	["T-Rex"]       = 2000000,
	["Gravity"]     = 1800000,
	["Shadow"]      = 1700000,
	["Buddha"]      = 1600000,
	["Blizzard"]    = 1500000,
	["Rumble"]      = 1400000,
	["Phoenix"]     = 1300000,
	["Soul"]        = 1200000,
	["Magma"]       = 1100000,
	["Quake"]       = 1100000,
	["Light"]       = 1000000,
	["Love"]        = 1000000,
	["Sound"]       = 950000,
	["Rubber"]      = 900000,
	["Barrier"]     = 850000,
	["Spider"]      = 850000,
	["Revive"]      = 800000,
	["Ice"]         = 750000,
	["Sand"]        = 700000,
	["Dark"]        = 700000,
	["Diamond"]     = 700000,
	["Flame"]       = 650000,
	["Eagle"]       = 650000,
	["Lightning"]   = 600000,
	["Chop"]        = 550000,
	["Spring"]      = 550000,
	["Bomb"]        = 500000,
	["Smoke"]       = 450000,
	["Spike"]       = 450000,
	["Flame-Fruit"] = 650000,
	["Rocket"]      = 400000,
	["Spin"]        = 350000,
	["Blade"]       = 350000,
}

--// ---------------------------------------------------------------- helpers
local clock = os.clock

local function mk(class, props, parent)
	local inst = Instance.new(class)
	for k, v in next, props or {} do
		if k ~= "Parent" then inst[k] = v end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function findDesc(root, pred, limit)
	local out = {}
	for _, d in next, root:GetDescendants() do
		if pred(d) then
			table.insert(out, d)
			if limit and #out >= limit then break end
		end
	end
	return out
end

local function lower(s)
	return string.lower(tostring(s))
end

-- firesignal + safe fallback through getconnections
local function fireSignal(sig)
	if not sig then return false end
	if typeof(firesignal) == "function" then
		if pcall(firesignal, sig) then return true end
	end
	return (pcall(function()
		for _, c in next, getconnections(sig) do
			pcall(function() c:Fire() end)
		end
	end))
end

-- generic button presser: matches Name OR Text
local function pressButtons(host, namePat, textPat, limit)
	local hits = findDesc(host, function(d)
		if not (d:IsA("TextButton") or d:IsA("ImageButton")) then return false end
		if not d.Visible then return false end
		if namePat and string.find(lower(d.Name), namePat, 1, true) then return true end
		if textPat and d:IsA("TextButton") and d.Text and string.find(lower(d.Text), textPat, 1, true) then
			return true
		end
		return false
	end, limit)
	local n = 0
	for _, b in next, hits do
		if fireSignal(b.MouseButton1Click) then n = n + 1 end
	end
	return n, hits
end

--// safe-remote layer ------------------------------------------------------
local Remotes = {}
do
	local ok = pcall(function()
		for _, d in next, ReplicatedStorage:GetDescendants() do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
				table.insert(Remotes, d)
			end
		end
	end)
	if not ok then Remotes = {} end
end

local function findRemote(pat)
	pat = lower(pat)
	for _, r in next, Remotes do
		if string.find(lower(r.Name), pat, 1, true) then return r end
	end
	return nil
end

--// rate limiting / jitter ------------------------------------------------
local Gate = {}
local function guard(key, gap)
	if not CFG.safety.rateLimit then return true end
	local now = clock()
	gap = gap or 0.12
	if Gate[key] and (now - Gate[key]) < gap then return false end
	Gate[key] = now
	return true
end

local Tk, TkMax, TkRate, TkLast = 24, 24, 6, clock()
local function spend(n)
	n = n or 1
	if not CFG.safety.rateLimit then return true end
	local now = clock()
	Tk = math.min(TkMax, Tk + (now - TkLast) * TkRate)
	TkLast = now
	if Tk < n then return false end
	Tk = Tk - n
	return true
end

local function pause(base)
	local d = base or 0.2
	if CFG.safety.jitter then
		d = d * (0.72 + math.random() * 0.56)
	end
	if CFG.safety.human and math.random() < 0.05 then
		d = d + math.random() * 2.2
	end
	task.wait(d)
end

local function comma(n)
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	out = out:gsub("^,", "")
	return out
end

--// forward declarations (assigned later, used by earlier closures)
local notify, stopAll, Fruit, VP

--// =============================================================== UI BUILD
local ACCENT  = Color3.fromRGB(77, 163, 255)
local ACCENT2 = Color3.fromRGB(0, 235, 175)
local BG      = Color3.fromRGB(14, 18, 26)
local PANEL   = Color3.fromRGB(21, 27, 38)
local ROW     = Color3.fromRGB(27, 34, 48)
local TXT     = Color3.fromRGB(228, 236, 248)
local SUB     = Color3.fromRGB(130, 145, 168)

local gui = mk("ScreenGui", {
	Name = "bf_mt_" .. tostring(math.random(10000, 99999)),
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
	IgnoreGuiInset = true,
})

do
	local ok = false
	if syn and syn.protect_gui then
		pcall(syn.protect_gui, gui)
		ok = pcall(function() gui.Parent = CoreGui end)
	end
	if not ok then
		local ok2 = pcall(function() gui.Parent = CoreGui end)
		if not ok2 then gui.Parent = PlayerGui end
	end
end

local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
local uiScale = math.clamp(viewport.Y / 900, 0.68, 1)

local root = mk("CanvasGroup", {
	Name = "Root",
	Size = UDim2.new(0, 392, 0, 452),
	Position = UDim2.new(0, 24, 0, 90),
	BackgroundColor3 = BG,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	GroupTransparency = 0,
}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 12)}, root)
mk("UIStroke", {Color = Color3.fromRGB(45, 58, 80), Thickness = 1, Transparency = 0.25}, root)

local uscale = mk("UIScale", {Scale = uiScale}, root)

-- title bar ---------------------------------------------------------------
local bar = mk("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = Color3.fromRGB(17, 22, 32),
	BorderSizePixel = 0,
}, root)
mk("UICorner", {CornerRadius = UDim.new(0, 12)}, bar)

mk("Frame", {
	Size = UDim2.new(1, 0, 0, 14),
	Position = UDim2.new(0, 0, 1, -14),
	BackgroundColor3 = Color3.fromRGB(17, 22, 32),
	BorderSizePixel = 0,
}, bar)

local dot = mk("Frame", {
	Size = UDim2.new(0, 9, 0, 9),
	Position = UDim2.new(0, 16, 0, 18),
	BackgroundColor3 = ACCENT2,
	BorderSizePixel = 0,
}, bar)
mk("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)

mk("TextLabel", {
	Size = UDim2.new(1, -80, 0, 16),
	Position = UDim2.new(0, 34, 0, 8),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "BLOX FRUITS  MULTITOOL",
	TextColor3 = TXT,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, bar)

mk("TextLabel", {
	Size = UDim2.new(1, -80, 0, 12),
	Position = UDim2.new(0, 34, 0, 26),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "v1.0  |  client-side",
	TextColor3 = SUB,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
}, bar)

local closeBtn = mk("TextButton", {
	Size = UDim2.new(0, 26, 0, 26),
	Position = UDim2.new(1, -34, 0.5, -13),
	BackgroundColor3 = ROW,
	BorderSizePixel = 0,
	Text = "×",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = TXT,
	AutoButtonColor = false,
}, bar)
mk("UICorner", {CornerRadius = UDim.new(0, 7)}, closeBtn)

-- drag --------------------------------------------------------------------
do
	local dragging, startPos, startInput
	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startPos, startInput = true, root.Position, input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			local d = input.Position - startInput
			root.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y
			)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- tab bar -----------------------------------------------------------------
local tabBar = mk("Frame", {
	Size = UDim2.new(1, -20, 0, 30),
	Position = UDim2.new(0, 10, 0, 50),
	BackgroundTransparency = 1,
}, root)
mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, tabBar)

local bodyHolder = mk("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -136),
	Position = UDim2.new(0, 10, 0, 86),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = ACCENT,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, root)
mk("UIListLayout", {
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, bodyHolder)

-- footer ------------------------------------------------------------------
local foot = mk("Frame", {
	Size = UDim2.new(1, -20, 0, 34),
	Position = UDim2.new(0, 10, 1, -44),
	BackgroundColor3 = Color3.fromRGB(17, 22, 32),
	BorderSizePixel = 0,
}, root)
mk("UICorner", {CornerRadius = UDim.new(0, 8)}, foot)
mk("TextLabel", {
	Size = UDim2.new(1, -16, 1, 0),
	Position = UDim2.new(0, 10, 0, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "RightShift = ẩn/hiện   •   End = dừng khẩn",
	TextColor3 = SUB,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
}, foot)

-- pages -------------------------------------------------------------------
local pages, tabButtons, activeTab = {}, {}, nil

local function page(name)
	local sf = mk("Frame", {
		Name = name,
		Size = UDim2.new(1, -6, 0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		AutomaticSize = Enum.AutomaticSize.Y,
	}, bodyHolder)
	mk("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, sf)
	pages[name] = sf
	return sf
end

local function selectTab(name)
	activeTab = name
	for k, v in next, pages do v.Visible = (k == name) end
	for k, btn in next, tabButtons do
		local on = (k == name)
		btn.BackgroundColor3 = on and ACCENT or ROW
		btn.TextColor3 = on and Color3.fromRGB(9, 13, 20) or SUB
	end
end

local function tab(name)
	local btn = mk("TextButton", {
		Size = UDim2.new(0, 88, 1, 0),
		BackgroundColor3 = ROW,
		BorderSizePixel = 0,
		Text = name,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = SUB,
		AutoButtonColor = false,
	}, tabBar)
	mk("UICorner", {CornerRadius = UDim.new(0, 8)}, btn)
	btn.MouseButton1Click:Connect(function() selectTab(name) end)
	tabButtons[name] = btn
end

-- section + rows ----------------------------------------------------------
local Toggles = {}

local function section(parent, title, expanded)
	local head = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = Color3.fromRGB(24, 31, 44),
		BorderSizePixel = 0,
		Text = "   " .. title,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = TXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
	}, parent)
	mk("UICorner", {CornerRadius = UDim.new(0, 7)}, head)

	local holder = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.fromRGB(19, 25, 35),
		BorderSizePixel = 0,
		Visible = expanded ~= false,
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent)
	mk("UICorner", {CornerRadius = UDim.new(0, 8)}, holder)
	local pad = mk("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	}, holder)
	mk("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, holder)

	head.MouseButton1Click:Connect(function()
		holder.Visible = not holder.Visible
	end)
	return holder
end

local function addToggle(parent, key, label, default, callback)
	local row = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
	}, parent)
	mk("TextLabel", {
		Size = UDim2.new(1, -50, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = label,
		TextColor3 = TXT,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local sw = mk("TextButton", {
		Size = UDim2.new(0, 38, 0, 18),
		Position = UDim2.new(1, -38, 0.5, -9),
		BackgroundColor3 = Color3.fromRGB(45, 54, 70),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}, row)
	mk("UICorner", {CornerRadius = UDim.new(1, 0)}, sw)
	local knob = mk("Frame", {
		Size = UDim2.new(0, 14, 0, 14),
		Position = UDim2.new(0, 2, 0.5, -7),
		BackgroundColor3 = Color3.fromRGB(200, 210, 225),
		BorderSizePixel = 0,
	}, sw)
	mk("UICorner", {CornerRadius = UDim.new(1, 0)}, knob)

	local state = default and true or false
	local function render()
		sw.BackgroundColor3 = state and ACCENT or Color3.fromRGB(45, 54, 70)
		TweenService:Create(knob, TweenInfo.new(0.12), {
			Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
		}):Play()
	end
	render()

	local api = {}
	function api.set(v, silent)
		state = v and true or false
		render()
		if not silent and callback then callback(state) end
	end
	function api.get() return state end

	sw.MouseButton1Click:Connect(function()
		api.set(not state)
	end)

	Toggles[key] = api
	return api
end

local function addButton(parent, label, callback, color)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = color or ACCENT,
		BorderSizePixel = 0,
		Text = label,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(9, 13, 20),
		AutoButtonColor = false,
	}, parent)
	mk("UICorner", {CornerRadius = UDim.new(0, 7)}, b)
	b.MouseButton1Click:Connect(function() pcall(callback) end)
	return b
end

local function addNote(parent, text)
	return mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = text,
		TextColor3 = SUB,
		TextSize = 10,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.Y,
	}, parent)
end

--// pages ----------------------------------------------------------------
tab("TRADE")
tab("FRUIT")
tab("LUCK")
tab("SAFETY")

local pTrade  = page("TRADE")
local pFruit  = page("FRUIT")
local pLuck   = page("LUCK")
local pSafety = page("SAFETY")

--// =============================================================== TRADE
local tradeCache, tradeCacheAt = {}, 0

local function getTradeGuis()
	local out = {}
	for _, h in next, tradeCache do
		if h.Parent and h.Visible then table.insert(out, h) end
	end
	if #out == 0 and (clock() - tradeCacheAt) > 1.0 then
		tradeCacheAt = clock()
		tradeCache = findDesc(PlayerGui, function(d)
			return d:IsA("GuiObject") and not d:IsA("ScreenGui")
				and string.find(lower(d.Name), "trade", 1, true) ~= nil
		end, 40)
		out = {}
		for _, h in next, tradeCache do
			if h.Parent and h.Visible then table.insert(out, h) end
		end
	end
	return out
end

local function tradeOpen()
	return #getTradeGuis() > 0
end

local sT = section(pTrade, "TRADE PANEL  v1.0")

addToggle(sT, "trade_freeze", "Freeze Trade (giữ cửa sổ, khoá nút huỷ)", CFG.trade.freeze, function(v)
	CFG.trade.freeze = v
	if not v then
		for _, b in next, findDesc(PlayerGui, function(d)
			return d:IsA("TextButton") and (string.find(lower(d.Name), "cancel", 1, true)
				or string.find(lower(d.Name), "decline", 1, true))
		end, 10) do
			pcall(function() b.Active = true end)
		end
	end
end)

addToggle(sT, "trade_force", "Force Accept (spam Accept)", CFG.trade.forceAccept, function(v)
	CFG.trade.forceAccept = v
end)

addToggle(sT, "trade_auto", "Auto Add All Items", CFG.trade.autoAdd, function(v)
	CFG.trade.autoAdd = v
end)

addToggle(sT, "trade_value", "Value Panel (hiện giá trị 2 bên)", CFG.trade.valuePanel, function(v)
	CFG.trade.valuePanel = v
	if VP then VP.Visible = v end
end)

addButton(sT, "→  Bấm Accept ngay (1 lần)", function()
	local n = pressButtons(PlayerGui, "accept", "accept")
	notify("Đã bấm Accept x" .. tostring(n), ACCENT2)
end, ACCENT2)

addNote(sT, "Freeze / Force / AutoAdd chỉ điều khiển phần cửa sổ trên máy bạn. Giá trị và trạng thái cuối cùng do server duyệt lại.")

local sT2 = section(pTrade, "CHỌN NHANH")

addButton(sT2, "Refresh trade window", function()
	tradeCacheAt = 0
	notify(tradeOpen() and "Đang mở cửa sổ trade" or "Chưa thấy cửa sổ trade", ACCENT)
end, ACCENT)

-- trade value panel (separate small window)
do
	VP = mk("Frame", {
		Size = UDim2.new(0, 190, 0, 96),
		Position = UDim2.new(0, 24, 0, 556),
		BackgroundColor3 = Color3.fromRGB(12, 17, 25),
		BorderSizePixel = 0,
	}, gui)
	mk("UICorner", {CornerRadius = UDim.new(0, 9)}, VP)
	mk("UIStroke", {Color = Color3.fromRGB(40, 60, 90)}, VP)
	mk("UIScale", {Scale = uiScale}, VP)

	mk("TextLabel", {
		Size = UDim2.new(1, -12, 0, 16),
		Position = UDim2.new(0, 8, 0, 6),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "TREASURE TRADE",
		TextColor3 = TXT,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, VP)

	local mineLbl = mk("TextLabel", {
		Size = UDim2.new(1, -12, 0, 14),
		Position = UDim2.new(0, 8, 0, 26),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "Bạn:  0",
		TextColor3 = ACCENT2,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, VP)

	local theirLbl = mk("TextLabel", {
		Size = UDim2.new(1, -12, 0, 14),
		Position = UDim2.new(0, 8, 0, 42),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "Họ:  0",
		TextColor3 = ACCENT,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, VP)

	local diffLbl = mk("TextLabel", {
		Size = UDim2.new(1, -12, 0, 14),
		Position = UDim2.new(0, 8, 0, 58),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "Value diff: --",
		TextColor3 = SUB,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, VP)

	mk("TextLabel", {
		Size = UDim2.new(1, -12, 0, 14),
		Position = UDim2.new(0, 8, 0, 74),
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Text = "kéo để di chuyển",
		TextColor3 = Color3.fromRGB(80, 92, 110),
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, VP)

	do
		local dragging, sp, si
		VP.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, sp, si = true, VP.Position, i.Position
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if not dragging then return end
			if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
				local d = i.Position - si
				VP.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
			end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	VP.Visible = CFG.trade.valuePanel
	VP.mineLbl, VP.theirLbl, VP.diffLbl = mineLbl, theirLbl, diffLbl
end

--// =============================================================== FRUIT
local FRUIT_LIST = {
	"Dragon", "Kitsune", "Leopard", "Yeti", "Gas", "Dough", "Venom", "Spirit",
	"Control", "Portal", "Mammoth", "T-Rex", "Gravity", "Shadow", "Buddha",
	"Blizzard", "Rumble", "Phoenix", "Soul", "Magma", "Quake", "Light",
	"Love", "Sound", "Rubber", "Barrier", "Spider", "Revive", "Ice", "Sand",
	"Dark", "Diamond", "Flame", "Eagle", "Chop", "Spring", "Bomb", "Smoke",
	"Spike", "Rocket", "Spin", "Blade",
}

local sF = section(pFruit, "PERMANENT UNLOCKER  v8.1")

local fruitIndex = 1
local fruitLabel
do
	local row = mk("Frame", {Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1}, sF)
	mk("TextLabel", {
		Size = UDim2.new(0, 60, 1, 0), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, Text = "Fruit", TextColor3 = SUB,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	fruitLabel = mk("TextLabel", {
		Size = UDim2.new(1, -140, 1, 0), Position = UDim2.new(0, 60, 0, 0),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		Text = FRUIT_LIST[1], TextColor3 = TXT, TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local function mkNav(txt, dx, func)
		local b = mk("TextButton", {
			Size = UDim2.new(0, 26, 0, 22), Position = UDim2.new(1, dx, 0.5, -11),
			BackgroundColor3 = ROW, BorderSizePixel = 0, Text = txt,
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TXT,
			AutoButtonColor = false,
		}, row)
		mk("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
		b.MouseButton1Click:Connect(func)
		return b
	end
	mkNav("‹", -58, function()
		fruitIndex = fruitIndex - 1
		if fruitIndex < 1 then fruitIndex = #FRUIT_LIST end
		fruitLabel.Text = FRUIT_LIST[fruitIndex]
		CFG.fruit.name = FRUIT_LIST[fruitIndex]
	end)
	mkNav("›", -28, function()
		fruitIndex = fruitIndex + 1
		if fruitIndex > #FRUIT_LIST then fruitIndex = 1 end
		fruitLabel.Text = FRUIT_LIST[fruitIndex]
		CFG.fruit.name = FRUIT_LIST[fruitIndex]
	end)
	CFG.fruit.name = FRUIT_LIST[1]
end

addToggle(sF, "fruit_visual", "Unlock Visual (hiện OWNED trong shop)", CFG.fruit.visual, function(v)
	CFG.fruit.visual = v
	if not v then Fruit.clearBadges() end
end)

addToggle(sF, "fruit_req", "Unlock Request (gửi yêu cầu mở khoá)", CFG.fruit.request, function(v)
	CFG.fruit.request = v
end)

addButton(sF, "Tìm shop / fruit dealer", function()
	local hits = findDesc(PlayerGui, function(d)
		return d:IsA("GuiObject") and d.Visible and not d:IsA("ScreenGui")
			and (string.find(lower(d.Name), "shop", 1, true) or string.find(lower(d.Name), "fruit", 1, true))
	end, 30)
	notify(#hits .. " khung shop/fruit tìm thấy", ACCENT)
end, ACCENT2)

addNote(sF, "Visual = đổi hiển thị trên máy bạn. Request = gửi lệnh mua/mở khoá lên server, server vẫn là bên quyết định.")

local sF2 = section(pFruit, "INVENTORY", false)
addButton(sF2, "Đếm fruit đang có", function()
	local bag = findDesc(PlayerGui, function(d)
		return d:IsA("GuiObject") and d.Visible and string.find(lower(d.Name), "inventory", 1, true)
	end, 10)
	notify(#bag > 0 and ("Inventory: " .. #bag .. " khung") or "Không thấy inventory", ACCENT)
end, ROW)

--// =============================================================== LUCK
local sL = section(pLuck, "X100 LUCK  v4.2")

addToggle(sL, "luck_boost", "Boost Luck (spam spin)", CFG.luck.boost, function(v)
	CFG.luck.boost = v
end)

addToggle(sL, "luck_timer", "Bypass Waiting Time", CFG.luck.noTimer, function(v)
	CFG.luck.noTimer = v
end)

addToggle(sL, "luck_cash", "Bypass Cash", CFG.luck.noCash, function(v)
	CFG.luck.noCash = v
end)

-- spin delay slider
do
	local row = mk("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1}, sL)
	local lbl = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, Text = "Delay: 0.65s",
		TextColor3 = SUB, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local bar_ = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 0, 22),
		BackgroundColor3 = ROW, BorderSizePixel = 0,
	}, row)
	mk("UICorner", {CornerRadius = UDim.new(1, 0)}, bar_)
	local fill = mk("Frame", {
		Size = UDim2.new(0.35, 0, 1, 0), BackgroundColor3 = ACCENT, BorderSizePixel = 0,
	}, bar_)
	mk("UICorner", {CornerRadius = UDim.new(1, 0)}, fill)
	local hit = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 16),
		BackgroundTransparency = 1, Text = "",
	}, row)
	hit.MouseButton1Click:Connect(function()
		-- simple cycling (mobile friendly, no drag math)
		local steps = {0.25, 0.4, 0.65, 1.0, 1.5, 2.5}
		local cur = CFG.luck.delay
		local idx = 1
		for i, v in ipairs(steps) do
			if math.abs(v - cur) < 0.01 then idx = i; break end
		end
		idx = idx % #steps + 1
		CFG.luck.delay = steps[idx]
		lbl.Text = string.format("Delay: %.2fs", CFG.luck.delay)
		TweenService:Create(fill, TweenInfo.new(0.15), {
			Size = UDim2.new(math.clamp((CFG.luck.delay - 0.2) / 2.4, 0.05, 1), 0, 1, 0),
		}):Play()
	end)
end

addButton(sL, "Spin 1 lần", function()
	local n = pressButtons(PlayerGui, "spin", "spin")
	notify("Spin x" .. tostring(n), ACCENT2)
end, ACCENT2)

addNote(sL, "Luck multiplier nằm ở server. Script này chỉ tăng số lần quay / bỏ chờ phía client.")

--// =============================================================== SAFETY
local sS = section(pSafety, "ANTI-BAN  v2.0")

addToggle(sS, "s_rate", "Rate Limit (token bucket)", CFG.safety.rateLimit, function(v) CFG.safety.rateLimit = v end)
addToggle(sS, "s_jitter", "Action Jitter (ngẫu nhiên hoá delay)", CFG.safety.jitter, function(v) CFG.safety.jitter = v end)
addToggle(sS, "s_human", "Human Mode (nghỉ ngẫu nhiên)", CFG.safety.human, function(v) CFG.safety.human = v end)
addToggle(sS, "s_watch", "Watchdog (tự dừng khi bị kick)", CFG.safety.watchdog, function(v) CFG.safety.watchdog = v end)

addButton(sS, "PANIC — tắt toàn bộ", function()
	stopAll("panic")
end, Color3.fromRGB(255, 92, 92))

addNote(sS, "Giới hạn ~24 action / giây, jitter ±30%, nghỉ ngẫu nhiên, watchdog theo dõi prompt kick. Không có cách nào bảo đảm 100%.")

--// =============================================================== NOTIFY
local NotifHolder = mk("Frame", {
	Size = UDim2.new(0, 260, 0, 0),
	Position = UDim2.new(0.5, -130, 0, 40),
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.Y,
}, gui)
mk("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, NotifHolder)

function notify(text, color)
	local box = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = Color3.fromRGB(16, 22, 32),
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
	}, NotifHolder)
	mk("UICorner", {CornerRadius = UDim.new(0, 8)}, box)
	local st = mk("UIStroke", {Color = color or ACCENT, Thickness = 1, Transparency = 1}, box)
	mk("UIScale", {Scale = uiScale * 0.95}, box)
	local lbl = mk("TextLabel", {
		Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 8, 0, 0),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
		Text = text, TextColor3 = TXT, TextSize = 11, TextWrapped = true,
	}, box)
	TweenService:Create(box, TweenInfo.new(0.15), {BackgroundTransparency = 0.05}):Play()
	TweenService:Create(st, TweenInfo.new(0.15), {Transparency = 0.2}):Play()
	task.delay(2.6, function()
		TweenService:Create(box, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
		TweenService:Create(st, TweenInfo.new(0.3), {Transparency = 1}):Play()
		task.delay(0.35, function() box:Destroy() end)
	end)
end

--// =============================================================== MODULES
Fruit = {}

function Fruit.clearBadges()
	for _, b in next, findDesc(PlayerGui, function(d) return d:IsA("GuiObject") and d:GetAttribute("bfmt_badge") end, 200) do
		pcall(function() b:Destroy() end)
	end
end

function Fruit.paint()
	local want = lower(CFG.fruit.name)
	for _, card in next, findDesc(PlayerGui, function(d)
		return d:IsA("GuiObject") and d.Visible
			and (d:IsA("TextLabel") or d:IsA("TextButton"))
			and string.find(lower(d.Text or ""), want, 1, true) ~= nil
	end, 12) do
		local host = card.Parent
		if host and not host:FindFirstChild("bfmt_owned") then
			local tag = mk("TextLabel", {
				Name = "bfmt_owned",
				Size = UDim2.new(0, 54, 0, 16),
				Position = UDim2.new(0, 4, 0, 2),
				BackgroundColor3 = ACCENT2,
				BorderSizePixel = 0,
				Font = Enum.Font.GothamBold,
				Text = "OWNED",
				TextColor3 = Color3.fromRGB(8, 14, 12),
				TextSize = 10,
				ZIndex = 5,
			}, host)
			mk("UICorner", {CornerRadius = UDim.new(0, 4)}, tag)
			tag:SetAttribute("bfmt_badge", true)
		end
	end
end

function Fruit.requestUnlock()
	if not spend(1) then return end
	local names = {"unlock", "purchase", "buy", "perm"}
	local sent = 0
	for _, pat in next, names do
		local r = findRemote(pat)
		if r then
			local ok = pcall(function()
				if r:IsA("RemoteFunction") then
					r:InvokeServer(CFG.fruit.name)
				else
					r:FireServer(CFG.fruit.name)
				end
			end)
			if ok then sent = sent + 1 end
		end
	end
	return sent
end

--// ---------------- loop: trade
task.spawn(function()
	while CFG.running do
		if (CFG.trade.freeze or CFG.trade.forceAccept) and tradeOpen() then
			if CFG.trade.freeze then
				-- lock local cancel/decline buttons
				if guard("freeze", 0.5) then
					for _, b in next, findDesc(PlayerGui, function(d)
						return d:IsA("TextButton") and d.Visible
							and (string.find(lower(d.Name), "cancel", 1, true)
								or string.find(lower(d.Name), "decline", 1, true)
								or string.find(lower(d.Text or ""), "cancel", 1, true))
					end, 8) do
						pcall(function() b.Active = false end)
						fireSignal(b.MouseButton1Click)
					end
				end
			end
			if CFG.trade.forceAccept and guard("accept", 0.45) and spend(1) then
				pressButtons(PlayerGui, "accept", "accept", 3)
			end
		end
		task.wait(0.18)
	end
end)

--// ---------------- loop: auto add all
task.spawn(function()
	while CFG.running do
		if CFG.trade.autoAdd and tradeOpen() then
			if guard("autoAdd", 0.3) and spend(1) then
				local n = pressButtons(PlayerGui, "add", "add", 1)
				if n and n > 0 then pause(0.22) end
			end
		end
		task.wait(0.22)
	end
end)

--// ---------------- loop: trade value panel
task.spawn(function()
	while CFG.running do
		if CFG.trade.valuePanel and VP.Visible and tradeOpen() then
			local mine, theirs = 0, 0
			local labels = findDesc(PlayerGui, function(d)
				return d:IsA("TextLabel") and d.Visible and d.Text and #d.Text > 2
					and not d:GetAttribute("bfmt_badge")
			end, 400)
			for _, l in next, labels do
				local txt = l.Text
				for name, val in next, VALUE do
					if string.find(txt, name, 1, true) then
						local cx = l.AbsolutePosition.X
						local midX = (viewport.X / 2)
						if cx > midX then theirs = theirs + val else mine = mine + val end
					end
				end
			end
			VP.mineLbl.Text = "Bạn:  " .. comma(mine)
			VP.theirLbl.Text = "Họ:  " .. comma(theirs)
			if mine > 0 and theirs > 0 then
				local diff = math.floor((theirs - mine) / math.max(mine, 1) * 100)
				VP.diffLbl.Text = "Value diff: " .. (diff >= 0 and "+" or "") .. diff .. "%"
			else
				VP.diffLbl.Text = "Value diff: --"
			end
			task.wait(0.6)
		else
			task.wait(0.8)
		end
	end
end)

--// ---------------- loop: fruit
task.spawn(function()
	while CFG.running do
		if CFG.fruit.visual then
			pcall(Fruit.paint)
			task.wait(2.0)
		else
			task.wait(1.0)
		end
	end
end)

task.spawn(function()
	while CFG.running do
		if CFG.fruit.request then
			if guard("fruitReq", 1.2) then pcall(Fruit.requestUnlock) end
			pause(1.0)
		else
			task.wait(0.8)
		end
	end
end)

--// ---------------- loop: luck
task.spawn(function()
	while CFG.running do
		if CFG.luck.boost then
			if spend(1) then
				local n = pressButtons(PlayerGui, "spin", "spin", 2)
				if n == 0 then
					-- fallback: remotes named like spin / chest / mystery
					for _, pat in next, {"spin", "chest", "mystery", "fruitmachine"} do
						local r = findRemote(pat)
						if r and r:IsA("RemoteEvent") then
							pcall(function() r:FireServer() end)
							break
						end
					end
				end
			end
			pause(CFG.luck.delay)
		else
			task.wait(0.5)
		end
	end
end)

-- bypass timer: force-enable disabled spin buttons
task.spawn(function()
	while CFG.running do
		if CFG.luck.noTimer then
			if guard("noTimer", 0.4) then
				for _, b in next, findDesc(PlayerGui, function(d)
					return (d:IsA("TextButton")) and string.find(lower(d.Name), "spin", 1, true) ~= nil
				end, 6) do
					pcall(function()
						b.Active = true
						b.AutoButtonColor = true
					end)
				end
			end
			task.wait(0.35)
		else
			task.wait(0.8)
		end
	end
end)

-- bypass cash: auto-confirm purchase dialogs
task.spawn(function()
	while CFG.running do
		if CFG.luck.noCash then
			if guard("noCash", 0.5) then
				pressButtons(PlayerGui, "confirm", nil, 2)
				pressButtons(PlayerGui, "buy", "buy", 2)
			end
			task.wait(0.45)
		else
			task.wait(1.0)
		end
	end
end)

--// ---------------- watchdog
local stopped = false
function stopAll(reason)
	if stopped then return end
	stopped = true
	CFG.running = false
	for _, k in next, {"trade_freeze", "trade_force", "trade_auto", "fruit_visual", "fruit_req",
		"luck_boost", "luck_timer", "luck_cash"} do
		local t = Toggles[k]
		if t then pcall(t.set, false, true) end
	end
	notify("Đã dừng toàn bộ (" .. tostring(reason) .. ")", Color3.fromRGB(255, 120, 120))
end

local KICK_WORDS = {"disconnect", "kicked", "banned", "ban ", "removed from", "error 267", "error 268", "shutdown"}

local function looksKicked()
	if LP.Parent == nil then return true end
	local core = CoreGui:FindFirstChild("RobloxPromptGui")
	if core then
		local overlay = core:FindFirstChild("promptOverlay")
		if overlay then
			for _, d in next, overlay:GetDescendants() do
				if d:IsA("TextLabel") and d.Text and d.Text ~= "" then
					local t = lower(d.Text)
					for _, w in next, KICK_WORDS do
						if string.find(t, w, 1, true) then return true end
					end
				end
			end
		end
	end
	return false
end

task.spawn(function()
	while not stopped do
		if CFG.safety.watchdog then
			if pcall(looksKicked) and looksKicked() then
				stopAll("kick prompt")
				break
			end
		end
		task.wait(1.2)
	end
end)

--// ---------------- keys
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		root.Visible = not root.Visible
		VP.Visible = root.Visible and CFG.trade.valuePanel
	elseif input.KeyCode == Enum.KeyCode.End then
		stopAll("hotkey")
	end
end)

closeBtn.MouseButton1Click:Connect(function()
	root.Visible = false
	VP.Visible = false
end)

--// ---------------- boot
selectTab("TRADE")
notify("BLOX FRUITS MULTITOOL đã load", ACCENT2)

return {CFG = CFG, stop = stopAll, fruit = Fruit}
