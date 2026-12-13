local ModelBuilder = require(game:GetService("ReplicatedStorage").Modules.ModelBuilder)

local MapSystem = {}

local mapsFolder
local currentMapName
local currentMap
local pads = { spawn = {}, vehicles = {}, props = {}, npc = {} }

local function part(props, size, cframe, parent)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function tree(position, parent, scale)
	scale = scale or 1
	local trunk = part({ Name = "Trunk", Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.Wood },
		Vector3.new(1.4, 7 * scale, 1.4), CFrame.new(position + Vector3.new(0, 3.5 * scale, 0)), parent)
	local crown = part({ Name = "Leaves", Shape = Enum.PartType.Ball, Color = Color3.fromRGB(70, 160, 80), Material = Enum.Material.Grass },
		Vector3.new(7 * scale, 6 * scale, 7 * scale), CFrame.new(position + Vector3.new(0, 8.5 * scale, 0)), parent)
	crown.CanCollide = false
	return trunk
end

local function addSpawnPad(position, parent)
	local pad = part({ Name = "SpawnPad", Color = Color3.fromRGB(90, 200, 255), Material = Enum.Material.Neon, Transparency = 0.4 },
		Vector3.new(6, 0.4, 6), CFrame.new(position + Vector3.new(0, 0.2, 0)), parent)
	table.insert(pads.spawn, pad.Position)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(90, 200, 255)
	light.Range = 10
	light.Parent = pad
	return pad
end

local function lab(position, parent)
	local base = Vector3.new(position.X, 0, position.Z)
	local wallColor = Color3.fromRGB(225, 230, 235)
	part({ Name = "LabFloor", Color = Color3.fromRGB(200, 205, 210), Material = Enum.Material.Concrete },
		Vector3.new(40, 0.6, 30), CFrame.new(base + Vector3.new(0, 0.3, 0)), parent)
	part({ Name = "WallBack", Color = wallColor, Material = Enum.Material.SmoothPlastic },
		Vector3.new(40, 14, 1), CFrame.new(base + Vector3.new(0, 7, -14.5)), parent)
	part({ Name = "WallLeft", Color = wallColor, Material = Enum.Material.SmoothPlastic },
		Vector3.new(1, 14, 30), CFrame.new(base + Vector3.new(-19.5, 7, 0)), parent)
	part({ Name = "WallRight", Color = wallColor, Material = Enum.Material.SmoothPlastic },
		Vector3.new(1, 14, 30), CFrame.new(base + Vector3.new(19.5, 7, 0)), parent)
	for i = -2, 2 do
		local win = part({ Name = "LabWindow", Color = Color3.fromRGB(150, 210, 240), Material = Enum.Material.Glass, Transparency = 0.4, CanCollide = false },
			Vector3.new(6, 5, 0.5), CFrame.new(base + Vector3.new(i * 7, 7, -14)), parent)
		win:SetAttribute("Destructible", true)
		win:SetAttribute("Health", 8)
		win:SetAttribute("PropKind", "GlassPane")
	end
	part({ Name = "LabRoof", Color = Color3.fromRGB(160, 165, 175), Material = Enum.Material.Metal },
		Vector3.new(42, 1, 32), CFrame.new(base + Vector3.new(0, 14.5, 0)), parent)
	local sign = part({ Name = "LabSign", Color = Color3.fromRGB(0, 200, 255), Material = Enum.Material.Neon },
		Vector3.new(10, 2, 0.5), CFrame.new(base + Vector3.new(0, 13, -14.2)), parent)
	local deco = Instance.new("SurfaceGui")
	deco.Face = Enum.NormalId.Front
	deco.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "RAGDOLL LAB"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(10, 20, 30)
	label.Parent = deco
	for i = 1, 3 do
		local pillar = part({ Name = "LabPillar", Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon },
			Vector3.new(1.5, 0.6, 1.5), CFrame.new(base + Vector3.new(-12 + i * 12, 15.6, 0)), parent)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(120, 200, 255)
		light.Range = 18
		light.Parent = pillar
	end
	addSpawnPad(base + Vector3.new(0, 0.6, 8), parent)
	addSpawnPad(base + Vector3.new(-10, 0.6, 4), parent)
	addSpawnPad(base + Vector3.new(10, 0.6, 4), parent)
end

local function house(position, rotY, color, parent)
	local base = CFrame.new(position.X, 0, position.Z) * CFrame.Angles(0, rotY, 0)
	local wallColor = color or Color3.fromRGB(235, 200, 160)
	local function w(size, offset)
		return part({ Name = "HouseWall", Color = wallColor, Material = Enum.Material.WoodPlanks },
			size, base * CFrame.new(offset), parent)
	end
	w(Vector3.new(16, 10, 1), Vector3.new(0, 5, -6))
	w(Vector3.new(1, 10, 12), Vector3.new(-7.5, 5, 0))
	w(Vector3.new(1, 10, 12), Vector3.new(7.5, 5, 0))
	w(Vector3.new(5, 10, 1), Vector3.new(-5.5, 5, 6))
	w(Vector3.new(5, 10, 1), Vector3.new(5.5, 5, 6))
	part({ Name = "HouseRoof", Color = Color3.fromRGB(160, 70, 60), Material = Enum.Material.Slate },
		Vector3.new(18, 1, 14), base * CFrame.new(0, 10.5, 0), parent)
	local door = part({ Name = "Door", Color = Color3.fromRGB(120, 80, 50), Material = Enum.Material.Wood, CanCollide = false },
		Vector3.new(4, 8, 0.4), base * CFrame.new(0, 4, 6), parent)
	door.Transparency = 0.2
end

local function destructibleTower(position, height, parent)
	for i = 1, height do
		local block = part({ Name = "TowerBlock", Color = i % 2 == 0 and Color3.fromRGB(210, 150, 100) or Color3.fromRGB(230, 170, 120), Material = Enum.Material.WoodPlanks },
			Vector3.new(4, 2, 4), CFrame.new(position + Vector3.new(0, i * 2 - 1, 0)), parent)
		block.Anchored = false
		block:SetAttribute("Destructible", true)
		block:SetAttribute("Health", 30)
		block:SetAttribute("PropKind", "TowerBlock")
		block:SetAttribute("DebrisChunks", 6)
	end
end

local function crateStack(position, parent)
	for i = 1, 4 do
		local crate = ModelBuilder.buildProp("Crate", position + Vector3.new(math.random(-1, 1), (i - 1) * 3, math.random(-1, 1)))
		crate.Parent = parent
	end
end

local function glassWall(position, rotY, parent)
	local cf = CFrame.new(position.X, 0, position.Z) * CFrame.Angles(0, rotY, 0)
	for i = 1, 3 do
		for j = 1, 2 do
			local pane = part({ Name = "GlassPane", Color = Color3.fromRGB(180, 220, 240), Material = Enum.Material.Glass, Transparency = 0.45 },
				Vector3.new(4, 4, 0.4), cf * CFrame.new((i - 2) * 4.2, j * 4 - 2, 0), parent)
			pane.Anchored = j == 1
			pane:SetAttribute("Destructible", true)
			pane:SetAttribute("Health", 8)
			pane:SetAttribute("PropKind", "GlassPane")
			pane:SetAttribute("DebrisChunks", 5)
		end
	end
end

local function waterPool(position, size, parent)
	local water = part({ Name = "Water", Color = Color3.fromRGB(70, 150, 230), Material = Enum.Material.Glass, Transparency = 0.35, CanCollide = false },
		size, CFrame.new(position + Vector3.new(0, 0.4, 0)), parent)
	local rim = part({ Name = "PoolRim", Color = Color3.fromRGB(180, 185, 195), Material = Enum.Material.Concrete },
		Vector3.new(size.X + 2, 1.2, size.Z + 2), CFrame.new(position + Vector3.new(0, 0.6, 0)), parent)
	water.Parent = rim
	return water
end

local function baseplate(name, color, material, size, parent)
	local ground = part({ Name = "Ground", Color = color, Material = material }, size, CFrame.new(0, -0.5, 0), parent)
	ground.Name = name
	return ground
end

local function addGridLines(ground, parent, spacing, color)
	local half = ground.Size.X / 2
	local count = math.floor(half / spacing)
	for i = 1, count do
		local off = i * spacing
		if off < half - 2 then
			part({ Name = "GridLine", Color = color, Material = Enum.Material.Neon, Transparency = 0.75, CanCollide = false, CanQuery = false },
				Vector3.new(0.3, 0.1, ground.Size.Z - 4), CFrame.new(off, ground.Position.Y + 0.55, 0), parent)
			part({ Name = "GridLine", Color = color, Material = Enum.Material.Neon, Transparency = 0.75, CanCollide = false, CanQuery = false },
				Vector3.new(ground.Size.X - 4, 0.1, 0.3), CFrame.new(0, ground.Position.Y + 0.55, off), parent)
			part({ Name = "GridLine", Color = color, Material = Enum.Material.Neon, Transparency = 0.75, CanCollide = false, CanQuery = false },
				Vector3.new(0.3, 0.1, ground.Size.Z - 4), CFrame.new(-off, ground.Position.Y + 0.55, 0), parent)
			part({ Name = "GridLine", Color = color, Material = Enum.Material.Neon, Transparency = 0.75, CanCollide = false, CanQuery = false },
				Vector3.new(ground.Size.X - 4, 0.1, 0.3), CFrame.new(0, ground.Position.Y + 0.55, -off), parent)
		end
	end
end

local MAPS = {}

MAPS.Sandbox = function(parent)
	baseplate("Ground", Color3.fromRGB(96, 170, 80), Enum.Material.Grass, Vector3.new(640, 1, 640), parent)
	addGridLines(parent.Ground, parent, 32, Color3.fromRGB(60, 130, 60))

	lab(Vector3.new(-60, 0, -60), parent)
	house(Vector3.new(80, 0, -80), math.rad(15), Color3.fromRGB(235, 200, 160), parent)
	house(Vector3.new(120, 0, -20), math.rad(-30), Color3.fromRGB(180, 200, 230), parent)

	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		tree(Vector3.new(math.cos(angle) * 220 + math.random(-30, 30), 0, math.sin(angle) * 220 + math.random(-30, 30)), parent, 0.8 + math.random() * 0.8)
	end
	tree(Vector3.new(-20, 0, 60), parent, 1.4)
	tree(Vector3.new(40, 0, 100), parent, 1.1)

	destructibleTower(Vector3.new(-140, 0, 40), 8, parent)
	destructibleTower(Vector3.new(-150, 0, 60), 6, parent)
	destructibleTower(Vector3.new(-130, 0, 65), 10, parent)
	crateStack(Vector3.new(60, 0, 60), parent)
	crateStack(Vector3.new(70, 0, 75), parent)
	glassWall(Vector3.new(0, 0, -120), 0, parent)
	waterPool(Vector3.new(160, 0, 120), Vector3.new(50, 1, 50), parent)

	local wall = part({ Name = "BrickWall", Color = Color3.fromRGB(170, 90, 70), Material = Enum.Material.Brick },
		Vector3.new(24, 8, 1.5), CFrame.new(-100, 4, 100), parent)
	wall:SetAttribute("Destructible", true)
	wall:SetAttribute("Health", 120)
	wall:SetAttribute("PropKind", "Wall")
	wall:SetAttribute("DebrisChunks", 10)

	for i = 1, 6 do
		addSpawnPad(Vector3.new(math.random(-40, 40), 0, math.random(80, 160)), parent)
	end

	for _, def in ipairs({
		{ Vector3.new(-20, 0, 20) }, { Vector3.new(-35, 0, 20) }, { Vector3.new(20, 0, -20) },
		{ Vector3.new(100, 0, 40) }, { Vector3.new(-160, 0, -100) }, { Vector3.new(140, 0, -120) },
	}) do
		table.insert(pads.props, def[1])
	end
	table.insert(pads.vehicles, Vector3.new(30, 0, 30))
	table.insert(pads.vehicles, Vector3.new(45, 0, 30))
	table.insert(pads.vehicles, Vector3.new(-90, 0, 20))
	table.insert(pads.vehicles, Vector3.new(-105, 0, 20))
	table.insert(pads.npc, Vector3.new(0, 0, 40))
	table.insert(pads.npc, Vector3.new(-40, 0, 80))
	table.insert(pads.npc, Vector3.new(60, 0, 110))
end

MAPS.MoonBase = function(parent)
	baseplate("Ground", Color3.fromRGB(150, 150, 155), Enum.Material.Slate, Vector3.new(560, 1, 560), parent)
	addGridLines(parent.Ground, parent, 32, Color3.fromRGB(110, 110, 120))
	for i = 1, 14 do
		local crater = part({ Name = "Crater", Shape = Enum.PartType.Ball, Color = Color3.fromRGB(120, 120, 128), Material = Enum.Material.Slate, CanCollide = false },
			Vector3.new(10 + math.random(0, 14), 4, 10 + math.random(0, 14)),
			CFrame.new(math.random(-240, 240), -1.2, math.random(-240, 240)), parent)
		crater.CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.7, 0.5)
	end
	local dome = part({ Name = "Dome", Shape = Enum.PartType.Ball, Color = Color3.fromRGB(150, 210, 250), Material = Enum.Material.Glass, Transparency = 0.7 },
		Vector3.new(70, 70, 70), CFrame.new(0, 10, 0), parent)
	dome.CanCollide = false
	addSpawnPad(Vector3.new(0, 0, 0), parent)
	addSpawnPad(Vector3.new(-12, 0, 0), parent)
	addSpawnPad(Vector3.new(12, 0, 0), parent)
	destructibleTower(Vector3.new(60, 0, 60), 8, parent)
	crateStack(Vector3.new(-70, 0, 40), parent)
	for i = 1, 4 do
		table.insert(pads.vehicles, Vector3.new(40 + i * 16, 0, -60))
	end
	table.insert(pads.props, Vector3.new(-60, 0, -60))
	table.insert(pads.props, Vector3.new(90, 0, 90))
	table.insert(pads.npc, Vector3.new(20, 0, 40))
	table.insert(pads.npc, Vector3.new(-30, 0, 70))
end

MAPS.Islands = function(parent)
	local ocean = part({ Name = "Ocean", Color = Color3.fromRGB(60, 130, 210), Material = Enum.Material.Glass, Transparency = 0.25 },
		Vector3.new(700, 1, 700), CFrame.new(0, -1.5, 0), parent)
	ocean.CanCollide = true
	local positions = {
		Vector3.new(0, 0, 0), Vector3.new(-120, 0, 60), Vector3.new(130, 0, -70),
		Vector3.new(100, 0, 130), Vector3.new(-140, 0, -110),
	}
	for index, pos in ipairs(positions) do
		local island = part({ Name = "Island" .. index, Color = Color3.fromRGB(200, 180, 130), Material = Enum.Material.Sand },
			Vector3.new(70, 2, 70), CFrame.new(pos.X, -0.5, pos.Z), parent)
		if index == 1 then
			house(pos + Vector3.new(10, 2, 0), math.rad(20), Color3.fromRGB(235, 210, 170), parent)
			addSpawnPad(pos, parent)
			addSpawnPad(pos + Vector3.new(-10, 2, 8), parent)
			addSpawnPad(pos + Vector3.new(10, 2, 8), parent)
		else
			tree(pos + Vector3.new(10, 2, 10), parent, 1)
			tree(pos + Vector3.new(-12, 2, -8), parent, 0.8)
			if index == 2 then
				destructibleTower(pos + Vector3.new(0, 2, 0), 7, parent)
			end
		end
		local bridge = part({ Name = "Bridge", Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.WoodPlanks },
			Vector3.new(60, 1, 6), CFrame.new((pos.X + positions[index % #positions + 1].X) / 2, 1.5, (pos.Z + positions[index % #positions + 1].Z) / 2)
				* CFrame.Angles(0, math.atan2(positions[index % #positions + 1].Z - pos.Z, positions[index % #positions + 1].X - pos.X), 0), parent)
		bridge.Name = "Bridge"
	end
	table.insert(pads.vehicles, Vector3.new(0, 2, 30))
	table.insert(pads.props, Vector3.new(-20, 2, 20))
	table.insert(pads.npc, Vector3.new(15, 2, -15))
end

local MAP_NAMES = { "Sandbox", "MoonBase", "Islands" }

function MapSystem.init(folder)
	mapsFolder = folder or workspace:FindFirstChild("Maps") or Instance.new("Folder")
	mapsFolder.Name = "Maps"
	mapsFolder.Parent = workspace
end

function MapSystem.loadMap(name)
	if currentMap then
		currentMap:Destroy()
		currentMap = nil
	end
	pads = { spawn = {}, vehicles = {}, props = {}, npc = {} }
	local builder = MAPS[name] or MAPS.Sandbox
	currentMapName = MAPS[name] and name or "Sandbox"
	local mapModel = Instance.new("Model")
	mapModel.Name = currentMapName
	builder(mapModel)
	mapModel.Parent = mapsFolder
	currentMap = mapModel
	return currentMapName
end

function MapSystem.getCurrentMap()
	return currentMapName
end

function MapSystem.getMapNames()
	local out = {}
	for _, name in ipairs(MAP_NAMES) do
		table.insert(out, name)
	end
	return out
end

function MapSystem.getSpawnPads()
	return pads.spawn
end

function MapSystem.getVehiclePads()
	return pads.vehicles
end

function MapSystem.getPropPads()
	return pads.props
end

function MapSystem.getNpcPads()
	return pads.npc
end

function MapSystem.getGroundPosition()
	return Vector3.new(0, 0, 0)
end

return MapSystem
