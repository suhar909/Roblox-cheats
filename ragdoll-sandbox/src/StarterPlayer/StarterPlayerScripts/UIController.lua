local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Modules.Net)
local WeaponConfig = require(ReplicatedStorage.Config.WeaponConfig)
local EventConfig = require(ReplicatedStorage.Config.EventConfig)
local NPCConfig = require(ReplicatedStorage.Config.NPCConfig)
local Util = require(ReplicatedStorage.Modules.Util)

local UIController = {}

local COLORS = {
	Background = Color3.fromRGB(18, 20, 28),
	Panel = Color3.fromRGB(26, 29, 40),
	Card = Color3.fromRGB(36, 40, 56),
	CardHover = Color3.fromRGB(48, 54, 76),
	Accent = Color3.fromRGB(0, 200, 255),
	Accent2 = Color3.fromRGB(255, 120, 90),
	Text = Color3.fromRGB(235, 238, 245),
	SubText = Color3.fromRGB(150, 156, 175),
	Good = Color3.fromRGB(110, 255, 130),
}

local gui, mainFrame, contentFrame, navButtons = nil, nil, nil, {}
local currentPanel = nil
local activeEvents = {}
local eventIntensity = {}
local ownerPermissionRows = {}

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or COLORS.Accent
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function label(props, parent)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Gotham
	l.TextColor3 = COLORS.Text
	l.TextScaled = false
	l.TextSize = 16
	for key, value in pairs(props) do
		l[key] = value
	end
	l.Parent = parent
	return l
end

local function button(props, parent)
	local b = Instance.new("TextButton")
	b.Font = Enum.Font.GothamSemibold
	b.TextColor3 = COLORS.Text
	b.BackgroundColor3 = COLORS.Card
	b.AutoButtonColor = false
	b.TextSize = 16
	for key, value in pairs(props) do
		b[key] = value
	end
	b.Parent = parent
	corner(b, 10)
	local base = b.BackgroundColor3
	b.MouseEnter:Connect(function()
		b.BackgroundColor3 = COLORS.CardHover
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundColor3 = base
	end)
	return b
end

local function tween(object, props, time, style)
	local info = TweenInfo.new(time or 0.25, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local t = TweenService:Create(object, info, props)
	t:Play()
	return t
end

---------------------------------------------------------------------
-- Panels
---------------------------------------------------------------------

local panels = {}

local function clearContent()
	for _, child in ipairs(contentFrame:GetChildren()) do
		if not child:IsA("UIGridLayout") and not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function makeGrid(cellSize, cellPadding)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(cellSize, cellSize + 34)
	layout.CellPadding = UDim2.fromOffset(cellPadding, cellPadding)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	return layout
end

local function sectionTitle(text)
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, 30)
	holder.LayoutOrder = panels.nextOrder or 1
	panels.nextOrder = (panels.nextOrder or 1) + 1
	label({ Text = text, TextSize = 20, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 1, 0) }, holder)
	holder.Parent = contentFrame
end

local function iconCard(iconText, name, subtitle, color, onClick)
	local card = button({ Text = "", BackgroundColor3 = COLORS.Card, Size = UDim2.new(0, 120, 0, 150), LayoutOrder = panels.nextOrder or 1 }, nil)
	panels.nextOrder = (panels.nextOrder or 1) + 1
	local icon = label({ Text = iconText, TextSize = 44, Size = UDim2.new(1, 0, 0, 70), Position = UDim2.new(0, 0, 0, 8) }, card)
	label({ Text = name, TextSize = 14, Font = Enum.Font.GothamBold, Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0, 4, 0, 80) }, card)
	label({ Text = subtitle or "", TextSize = 11, TextColor3 = COLORS.SubText, TextWrapped = true, Size = UDim2.new(1, -8, 0, 44), Position = UDim2.new(0, 4, 0, 100) }, card)
	stroke(card, color or COLORS.Accent, 1.5, 0.6)
	if onClick then
		card.MouseButton1Click:Connect(onClick)
	end
	return card
end

panels.Spawn = function()
	sectionTitle("DUMMIES")
	local dummyGrid = makeGrid(130, 10)
	dummyGrid.Parent = contentFrame
	for _, typeId in ipairs(NPCConfig.ORDER) do
		local cfg = NPCConfig.TYPES[typeId]
		iconCard(cfg.Icon, cfg.Name, cfg.Desc, COLORS.Accent, function()
			local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character.PrimaryPart
			if root then
				Net.event("SpawnDummy"):FireServer(typeId, root.Position + root.CFrame.LookVector * 8 + Vector3.new(0, 2, 0))
			end
		end).Parent = contentFrame
	end
	sectionTitle("CREATURES")
	local creatureGrid = makeGrid(130, 10)
	creatureGrid.Parent = contentFrame
	for _, kind in ipairs(NPCConfig.CREATURE_ORDER) do
		local cfg = NPCConfig.CREATURES[kind]
		iconCard(cfg.Icon, cfg.Name, cfg.Desc, COLORS.Accent2, function()
			local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character.PrimaryPart
			if root then
				Net.event("SpawnCreature"):FireServer(kind, root.Position + root.CFrame.LookVector * 10 + Vector3.new(0, 2, 0))
			end
		end).Parent = contentFrame
	end
	sectionTitle("OBJECTS")
	local propGrid = makeGrid(130, 10)
	propGrid.Parent = contentFrame
	for _, propName in ipairs({ "Crate", "Barrel", "Boulder", "Wall", "GlassPane", "TowerBlock", "Trampoline", "Ramp" }) do
		local icons = { Crate = "📦", Barrel = "🛢", Boulder = "🪨", Wall = "🧱", GlassPane = "🪟", TowerBlock = "🏗", Trampoline = "🤸", Ramp = "🛝" }
		iconCard(icons[propName] or "📦", propName, "Spawn physics object", COLORS.Accent, function()
			local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character.PrimaryPart
			if root then
				Net.event("SpawnProp"):FireServer(propName, root.Position + root.CFrame.LookVector * 10 + Vector3.new(0, 2, 0))
			end
		end).Parent = contentFrame
	end
end

panels.Weapons = function()
	sectionTitle("WEAPONS")
	local grid = makeGrid(130, 10)
	grid.Parent = contentFrame
	for _, name in ipairs(WeaponConfig.ORDER) do
		local cfg = WeaponConfig.WEAPONS[name]
		local icon = cfg.Class == "Melee" and (name == "Katana" and "🗡" or "⚔") or (name == "Railgun" and "⚡" or (name == "PlasmaCannon" and "🔮" or "🔫"))
		iconCard(icon, name, cfg.Desc, cfg.AccentColor, function()
			Net.event("EquipWeapon"):FireServer(name)
			UIController.notify("Equipped " .. name, cfg.AccentColor or COLORS.Good)
		end).Parent = contentFrame
	end
end

panels.Tools = function()
	sectionTitle("TOOLS")
	local grid = makeGrid(130, 10)
	grid.Parent = contentFrame
	local icons = { Grabber = "🦾", GravityGun = "🌀", MegaMagnet = "🧲", Hammer = "🔨", Freezer = "❄", Healer = "💉", Scanner = "🔎", Mover = "🖐" }
	for _, name in ipairs(WeaponConfig.TOOL_ORDER) do
		local cfg = WeaponConfig.TOOLS[name]
		iconCard(icons[name] or "🧰", name, cfg.Desc, cfg.Color, function()
			Net.event("EquipTool"):FireServer(name)
			UIController.notify("Equipped " .. name, cfg.Color or COLORS.Good)
		end).Parent = contentFrame
	end
	sectionTitle("MEDICAL")
	local medRow = Instance.new("Frame")
	medRow.BackgroundTransparency = 1
	medRow.Size = UDim2.new(1, 0, 0, 50)
	medRow.LayoutOrder = panels.nextOrder or 99
	panels.nextOrder = (panels.nextOrder or 99) + 1
	medRow.Parent = contentFrame
	local medkit = button({ Text = "💊  Drop Medkit", Size = UDim2.new(0, 200, 1, 0) }, medRow)
	medkit.MouseButton1Click:Connect(function()
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character.PrimaryPart
		if root then
			Net.event("MedicalAction"):FireServer("medkit", nil, nil, root.Position + root.CFrame.LookVector * 5)
		end
	end)
end

panels.Events = function()
	sectionTitle("EVENTS")
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(280, 110)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.Parent = contentFrame
	for _, eventId in ipairs(EventConfig.ORDER) do
		local cfg = EventConfig.EVENTS[eventId]
		eventIntensity[eventId] = eventIntensity[eventId] or cfg.DefaultIntensity
		local card = Instance.new("Frame")
		card.BackgroundColor3 = COLORS.Card
		card.Size = UDim2.fromOffset(280, 110)
		corner(card, 12)
		stroke(card, cfg.Color, 1.5, 0.5)
		label({ Text = cfg.Icon .. "  " .. cfg.Name, TextSize = 18, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -24, 0, 22), TextXAlignment = Enum.TextXAlignment.Left }, card)
		label({ Text = cfg.Desc, TextSize = 12, TextColor3 = COLORS.SubText, TextWrapped = true, Position = UDim2.new(0, 12, 0, 32), Size = UDim2.new(1, -24, 0, 30), TextXAlignment = Enum.TextXAlignment.Left }, card)

		local sliderBack = Instance.new("Frame")
		sliderBack.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
		sliderBack.Size = UDim2.new(1, -140, 0, 10)
		sliderBack.Position = UDim2.new(0, 12, 0, 74)
		corner(sliderBack, 5)
		sliderBack.Parent = card
		local sliderFill = Instance.new("Frame")
		sliderFill.BackgroundColor3 = cfg.Color
		sliderFill.Size = UDim2.fromScale((eventIntensity[eventId] - cfg.MinIntensity) / (cfg.MaxIntensity - cfg.MinIntensity), 1)
		corner(sliderFill, 5)
		sliderFill.Parent = sliderBack
		local intensityLabel = label({ Text = "Power " .. eventIntensity[eventId], TextSize = 12, Position = UDim2.new(0, 12, 0, 88), Size = UDim2.new(0, 100, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COLORS.SubText }, card)

		local function setIntensity(x)
			local scale = math.clamp(x, 0, 1)
			eventIntensity[eventId] = math.floor(cfg.MinIntensity + scale * (cfg.MaxIntensity - cfg.MinIntensity) + 0.5)
			sliderFill.Size = UDim2.fromScale(scale, 1)
			intensityLabel.Text = "Power " .. eventIntensity[eventId]
		end
		local dragging = false
		sliderBack.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setIntensity((input.Position.X - sliderBack.AbsolutePosition.X) / sliderBack.AbsoluteSize.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setIntensity((input.Position.X - sliderBack.AbsolutePosition.X) / sliderBack.AbsoluteSize.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		local toggle = button({ Text = "START", TextSize = 14, Size = UDim2.new(0, 84, 0, 34), Position = UDim2.new(1, -96, 0, 66), BackgroundColor3 = COLORS.Good }, card)
		toggle.MouseButton1Click:Connect(function()
			if activeEvents[eventId] then
				Net.event("EventControl"):FireServer(eventId, "stop")
			else
				Net.event("EventControl"):FireServer(eventId, "start", eventIntensity[eventId])
			end
		end)
		card.Parent = contentFrame
	end
end

panels.Maps = function()
	sectionTitle("MAPS")
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(220, 130)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.Parent = contentFrame
	local mapDefs = {
		{ id = "Sandbox", icon = "🟩", desc = "The main testing field with lab, towers and pool" },
		{ id = "MoonBase", icon = "🌕", desc = "Low gravity lunar playground" },
		{ id = "Islands", icon = "🏝", desc = "Ocean islands connected by bridges" },
	}
	for _, def in ipairs(mapDefs) do
		local card = Instance.new("Frame")
		card.BackgroundColor3 = COLORS.Card
		card.Size = UDim2.fromOffset(220, 130)
		corner(card, 12)
		stroke(card, COLORS.Accent, 1.5, 0.6)
		label({ Text = def.icon, TextSize = 40, Size = UDim2.new(1, 0, 0, 50) }, card)
		label({ Text = def.id, TextSize = 16, Font = Enum.Font.GothamBold, Size = UDim2.new(1, 0, 0, 20) }, card)
		label({ Text = def.desc, TextSize = 11, TextColor3 = COLORS.SubText, TextWrapped = true, Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 0, 72) }, card)
		local loadBtn = button({ Text = "LOAD", TextSize = 14, Size = UDim2.new(0, 80, 0, 28), Position = UDim2.new(0.5, -40, 1, -34), BackgroundColor3 = COLORS.Accent }, card)
		loadBtn.TextColor3 = Color3.fromRGB(10, 15, 25)
		loadBtn.MouseButton1Click:Connect(function()
			Net.event("SelectMap"):FireServer(def.id)
			UIController.notify("Loading " .. def.id .. "...", COLORS.Accent)
		end)
		card.Parent = contentFrame
	end
end

panels.Settings = function()
	sectionTitle("GAME SETTINGS")
	local settings = UIController.settings or { BloodEffects = true, ScreenShake = true }

	local function toggleRow(rowText, key, currentValue, onChange)
		local row = Instance.new("Frame")
		row.BackgroundColor3 = COLORS.Card
		row.Size = UDim2.new(1, 0, 0, 46)
		row.LayoutOrder = panels.nextOrder or 1
		panels.nextOrder = (panels.nextOrder or 1) + 1
		corner(row, 10)
		row.Parent = contentFrame
		label({ Text = rowText, TextSize = 15, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -100, 1, 0), TextXAlignment = Enum.TextXAlignment.Left }, row)
		local toggleBtn = button({ Text = currentValue and "ON" or "OFF", TextSize = 14, Size = UDim2.new(0, 70, 0, 30), Position = UDim2.new(1, -82, 0.5, -15), BackgroundColor3 = currentValue and COLORS.Good or Color3.fromRGB(90, 95, 110) }, row)
		if currentValue then toggleBtn.TextColor3 = Color3.fromRGB(10, 20, 12) end
		toggleBtn.MouseButton1Click:Connect(function()
			local newValue = toggleBtn.Text == "OFF"
			toggleBtn.Text = newValue and "ON" or "OFF"
			toggleBtn.BackgroundColor3 = newValue and COLORS.Good or Color3.fromRGB(90, 95, 110)
			toggleBtn.TextColor3 = newValue and Color3.fromRGB(10, 20, 12) or COLORS.Text
			if onChange then onChange(newValue) end
		end)
		return row
	end

	toggleRow("Red damage effects", "BloodEffects", settings.BloodEffects, function(v)
		UIController.settings = UIController.settings or {}
		UIController.settings.BloodEffects = v
		Net.event("UpdateSetting"):FireServer("BloodEffects", v)
	end)
	toggleRow("Screen shake", "ScreenShake", settings.ScreenShake, function(v)
		UIController.settings = UIController.settings or {}
		UIController.settings.ScreenShake = v
		Net.event("UpdateSetting"):FireServer("ScreenShake", v)
	end)

	sectionTitle("PHYSICS")
	local function sliderRow(rowText, minValue, maxValue, defaultValue, suffix, onCommit)
		local row = Instance.new("Frame")
		row.BackgroundColor3 = COLORS.Card
		row.Size = UDim2.new(1, 0, 0, 60)
		row.LayoutOrder = panels.nextOrder or 1
		panels.nextOrder = (panels.nextOrder or 1) + 1
		corner(row, 10)
		row.Parent = contentFrame
		local valueLabel = label({ Text = rowText .. ": " .. math.floor(defaultValue) .. suffix, TextSize = 14, Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 18), TextXAlignment = Enum.TextXAlignment.Left }, row)
		local sliderBack = Instance.new("Frame")
		sliderBack.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
		sliderBack.Size = UDim2.new(1, -24, 0, 10)
		sliderBack.Position = UDim2.new(0, 12, 0, 36)
		corner(sliderBack, 5)
		sliderBack.Parent = row
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = COLORS.Accent
		fill.Size = UDim2.fromScale((defaultValue - minValue) / (maxValue - minValue), 1)
		corner(fill, 5)
		fill.Parent = sliderBack
		local dragging = false
		local function update(x)
			local scale = math.clamp(x, 0, 1)
			local value = minValue + scale * (maxValue - minValue)
			fill.Size = UDim2.fromScale(scale, 1)
			valueLabel.Text = rowText .. ": " .. math.floor(value) .. suffix
			onCommit(value)
		end
		sliderBack.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				update((input.Position.X - sliderBack.AbsolutePosition.X) / sliderBack.AbsoluteSize.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				update((input.Position.X - sliderBack.AbsolutePosition.X) / sliderBack.AbsoluteSize.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	sliderRow("Gravity", 30, 300, workspace.Gravity, " studs/s²", function(value)
		Net.event("PhysicsControl"):FireServer("gravity", value)
	end)
	sliderRow("Time of day", 5, 19, Lighting.ClockTime, ":00", function(value)
		Net.event("PhysicsControl"):FireServer("time", value)
	end)

	local actionRow = Instance.new("Frame")
	actionRow.BackgroundTransparency = 1
	actionRow.Size = UDim2.new(1, 0, 0, 46)
	actionRow.LayoutOrder = panels.nextOrder or 1
	panels.nextOrder = (panels.nextOrder or 1) + 1
	actionRow.Parent = contentFrame
	local ragdollBtn = button({ Text = "🤸  Ragdoll myself (R)", Size = UDim2.new(0, 220, 1, 0) }, actionRow)
	ragdollBtn.MouseButton1Click:Connect(function()
		Net.event("PhysicsControl"):FireServer("selfRagdoll")
	end)
	local cleanupBtn = button({ Text = "🧹  Cleanup sandbox", Size = UDim2.new(0, 220, 1, 0), Position = UDim2.new(0, 240, 0, 0) }, actionRow)
	cleanupBtn.MouseButton1Click:Connect(function()
		Net.event("PhysicsControl"):FireServer("cleanup")
	end)

	sectionTitle("SERVER PERMISSIONS (private server owner)")
	local perms = UIController.permissions or { AllowSpawning = true, AllowEvents = true, AllowVehicles = true, AllowObjectControl = true }
	for _, permName in ipairs({ "AllowSpawning", "AllowEvents", "AllowVehicles", "AllowObjectControl" }) do
		local row = toggleRow(permName, permName, perms[permName], function(v)
			Net.event("PermissionControl"):FireServer(permName, v)
		end)
		ownerPermissionRows[permName] = row
	end
end

local PANEL_TITLES = {
	Spawn = "SPAWN",
	Weapons = "WEAPONS",
	Tools = "TOOLS & MEDICAL",
	Events = "EVENTS",
	Maps = "MAPS",
	Settings = "SETTINGS",
}

function UIController.showPanel(name)
	currentPanel = name
	clearContent()
	panels.nextOrder = 1
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = contentFrame
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = contentFrame
	if panels[name] then
		panels[name]()
	end
	for panelName, btn in pairs(navButtons) do
		btn.BackgroundColor3 = panelName == name and COLORS.Accent or COLORS.Card
		btn.TextColor3 = panelName == name and Color3.fromRGB(10, 15, 25) or COLORS.Text
	end
end

function UIController.toggleMenu(force)
	local visible = force ~= nil and force or (mainFrame.Visible == false)
	mainFrame.Visible = visible
	if visible then
		mainFrame.Position = UDim2.new(0, -520, 0.5, 0)
		tween(mainFrame, { Position = UDim2.new(0, 16, 0.5, 0) }, 0.35)
		UIController.showPanel(currentPanel or "Spawn")
	else
		tween(mainFrame, { Position = UDim2.new(0, -520, 0.5, 0) }, 0.3)
	end
end

function UIController.notify(text, color)
	local toast = Instance.new("Frame")
	toast.BackgroundColor3 = COLORS.Panel
	toast.Size = UDim2.new(0, 320, 0, 44)
	toast.Position = UDim2.new(1, 360, 1, -80)
	toast.Parent = gui
	corner(toast, 10)
	stroke(toast, color or COLORS.Accent, 1.5, 0.3)
	label({ Text = text, TextSize = 14, TextWrapped = true, Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 10, 0, 0) }, toast)
	tween(toast, { Position = UDim2.new(1, -340, 1, -80) }, 0.3)
	task.delay(3.2, function()
		if toast.Parent then
			tween(toast, { Position = UDim2.new(1, 360, 1, -80) }, 0.3)
			task.delay(0.35, function() toast:Destroy() end)
		end
	end)
end

function UIController.showScan(result, modelName)
	local existing = gui:FindFirstChild("ScanWindow")
	if existing then existing:Destroy() end
	local window = Instance.new("Frame")
	window.Name = "ScanWindow"
	window.BackgroundColor3 = COLORS.Panel
	window.Size = UDim2.new(0, 300, 0, 200)
	window.Position = UDim2.new(1, -320, 0.5, -100)
	window.Parent = gui
	corner(window, 12)
	stroke(window, COLORS.Accent, 1.5, 0.4)
	label({ Text = "🩺 SCAN: " .. tostring(modelName), TextSize = 16, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -40, 0, 22), TextXAlignment = Enum.TextXAlignment.Left }, window)
	local closeBtn = button({ Text = "✕", TextSize = 14, Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(1, -34, 0, 6) }, window)
	closeBtn.MouseButton1Click:Connect(function() window:Destroy() end)

	if not result or not result.Limbs then
		label({ Text = "No data", TextSize = 14, TextColor3 = COLORS.SubText, Position = UDim2.new(0, 12, 0, 40), Size = UDim2.new(1, -24, 0, 20) }, window)
		return
	end
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.new(0, 10, 0, 36)
	list.Size = UDim2.new(1, -20, 1, -46)
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.Parent = window
	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 4)
	listLayout.Parent = list

	local hpBar = Instance.new("Frame")
	hpBar.BackgroundColor3 = Color3.fromRGB(20, 22, 32)
	hpBar.Size = UDim2.new(1, 0, 0, 20)
	corner(hpBar, 5)
	hpBar.Parent = list
	local hpFill = Instance.new("Frame")
	hpFill.BackgroundColor3 = result.Health / math.max(1, result.MaxHealth) > 0.35 and COLORS.Good or COLORS.Accent2
	hpFill.Size = UDim2.fromScale(math.clamp(result.Health / math.max(1, result.MaxHealth), 0, 1), 1)
	corner(hpFill, 5)
	hpFill.Parent = hpBar
	label({ Text = "HP " .. math.floor(result.Health) .. "/" .. math.floor(result.MaxHealth), TextSize = 12, Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.GothamBold }, hpBar)

	local sorted = {}
	for limbName, data in pairs(result.Limbs) do
		table.insert(sorted, { name = limbName, data = data })
	end
	table.sort(sorted, function(a, b) return a.name < b.name end)
	for _, entry in ipairs(sorted) do
		local row = Instance.new("Frame")
		row.BackgroundColor3 = COLORS.Card
		row.Size = UDim2.new(1, 0, 0, 20)
		corner(row, 5)
		row.Parent = list
		local frac = entry.data.health / math.max(1, entry.data.max)
		local fillRow = Instance.new("Frame")
		fillRow.BackgroundColor3 = entry.data.detached and Color3.fromRGB(255, 80, 80) or (frac > 0.5 and COLORS.Good or COLORS.Accent2)
		fillRow.Size = UDim2.fromScale(frac, 1)
		fillRow.Parent = row
		label({
			Text = entry.name .. (entry.data.detached and "  ✖ DETACHED" or ""),
			TextSize = 11, Size = UDim2.new(1, -8, 1, 0), Position = UDim2.new(0, 6, 0, 0),
			TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium,
			TextColor3 = Color3.fromRGB(15, 18, 26),
		}, row)
	end
end

function UIController.setEventState(data)
	if data.state == "started" then
		activeEvents[data.id] = true
		UIController.notify(EventConfig.EVENTS[data.id].Icon .. " " .. EventConfig.EVENTS[data.id].Name .. " started!", EventConfig.EVENTS[data.id].Color)
	else
		activeEvents[data.id] = nil
		UIController.notify(EventConfig.EVENTS[data.id].Name .. " stopped", COLORS.SubText)
	end
end

function UIController.setPermissionsState(data)
	if data.permissions then
		UIController.permissions = data.permissions
	end
	if data.settings then
		UIController.settings = data.settings
	end
end

function UIController.init(parentGui)
	gui = parentGui

	local menuBtn = button({ Text = "☰  MENU  (M)", TextSize = 18, Size = UDim2.new(0, 170, 0, 44), Position = UDim2.new(0, 16, 0, 16), BackgroundColor3 = COLORS.Panel }, gui)
	stroke(menuBtn, COLORS.Accent, 2, 0.4)
	menuBtn.MouseButton1Click:Connect(function()
		UIController.toggleMenu()
	end)

	mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainMenu"
	mainFrame.BackgroundColor3 = COLORS.Background
	mainFrame.Size = UDim2.new(0, 500, 0, 520)
	mainFrame.Position = UDim2.new(0, -520, 0.5, 0)
	mainFrame.Visible = false
	mainFrame.Active = true
	mainFrame.Parent = gui
	corner(mainFrame, 16)
	stroke(mainFrame, COLORS.Accent, 2, 0.6)

	local title = label({ Text = "🧪 " .. "RAGDOLL SANDBOX", TextSize = 24, Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 16, 0, 12), Size = UDim2.new(1, -32, 0, 30), TextXAlignment = Enum.TextXAlignment.Left }, mainFrame)
	local closeBtn = button({ Text = "✕", TextSize = 16, Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -44, 0, 10) }, mainFrame)
	closeBtn.MouseButton1Click:Connect(function()
		UIController.toggleMenu(false)
	end)

	local navHolder = Instance.new("Frame")
	navHolder.BackgroundTransparency = 1
	navHolder.Position = UDim2.new(0, 16, 0, 52)
	navHolder.Size = UDim2.new(1, -32, 0, 44)
	navHolder.Parent = mainFrame
	local navLayout = Instance.new("UIListLayout")
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.Padding = UDim.new(0, 8)
	navLayout.Parent = navHolder
	for _, panelName in ipairs({ "Spawn", "Weapons", "Tools", "Events", "Maps", "Settings" }) do
		local navBtn = button({ Text = string.upper(panelName), TextSize = 13, Size = UDim2.new(0, 72, 1, 0) }, navHolder)
		navBtn.MouseButton1Click:Connect(function()
			UIController.showPanel(panelName)
		end)
		navButtons[panelName] = navBtn
	end

	contentFrame = Instance.new("ScrollingFrame")
	contentFrame.Name = "Content"
	contentFrame.BackgroundTransparency = 1
	contentFrame.BorderSizePixel = 0
	contentFrame.Position = UDim2.new(0, 16, 0, 108)
	contentFrame.Size = UDim2.new(1, -32, 1, -124)
	contentFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	contentFrame.ScrollBarThickness = 6
	contentFrame.Parent = mainFrame

	local healthBack = Instance.new("Frame")
	healthBack.Name = "HealthBar"
	healthBack.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	healthBack.Size = UDim2.new(0, 340, 0, 26)
	healthBack.Position = UDim2.new(0.5, -170, 1, -60)
	healthBack.Parent = gui
	corner(healthBack, 13)
	stroke(healthBack, COLORS.Panel, 2, 0.3)
	local healthFill = Instance.new("Frame")
	healthFill.Name = "Fill"
	healthFill.BackgroundColor3 = COLORS.Good
	healthFill.Size = UDim2.fromScale(1, 1)
	healthFill.Position = UDim2.new(0, 0, 0, 0)
	healthFill.Parent = healthBack
	corner(healthFill, 13)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(90, 255, 120), Color3.fromRGB(255, 200, 80))
	gradient.Parent = healthFill
	label({ Name = "HPText", Text = "100 HP", TextSize = 13, Font = Enum.Font.GothamBold, Size = UDim2.new(1, 0, 1, 0), TextColor3 = Color3.fromRGB(15, 18, 26) }, healthBack)

	RunService.RenderStepped:Connect(function()
		local char = Players.LocalPlayer.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local frac = math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1)
			healthFill.Size = UDim2.fromScale(frac, 1)
			healthBack.HPText.Text = math.floor(humanoid.Health) .. " HP"
		end
	end)

	UIController.showPanel("Spawn")
end

function UIController.isMenuOpen()
	return mainFrame and mainFrame.Visible
end

return UIController
