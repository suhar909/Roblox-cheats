local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local ModelBuilder = require(ReplicatedStorage.Modules.ModelBuilder)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local NPCConfig = require(ReplicatedStorage.Config.NPCConfig)
local Security = require(script.Parent.Security)
local DamageSystem = require(script.Parent.DamageSystem)

local SpawnSystem = {}

local spawnedFolder
local ownership = {}
local permissions = GameConfig.PERMISSION_DEFAULTS

local PLACEABLE_PROPS = { "Crate", "Barrel", "Boulder", "Wall", "GlassPane", "TowerBlock", "Trampoline", "Ramp" }

function SpawnSystem.init()
	spawnedFolder = workspace:FindFirstChild("SpawnedObjects")
	if not spawnedFolder then
		spawnedFolder = Instance.new("Folder")
		spawnedFolder.Name = "SpawnedObjects"
		spawnedFolder.Parent = workspace
	end
end

function SpawnSystem.setPermissions(perms)
	for key, value in pairs(perms) do
		permissions[key] = value and true or false
	end
	Net.event("PermissionState"):FireAllClients(permissions)
end

function SpawnSystem.getPermissions()
	return permissions
end

local function canSpawn(player, category)
	if Security.isPrivateServerOwner(player) then return true end
	if category == "prop" then return permissions.AllowSpawning end
	if category == "vehicle" then return permissions.AllowVehicles end
	if category == "objectControl" then return permissions.AllowObjectControl end
	return permissions.AllowSpawning
end

local function groundPosition(position)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { spawnedFolder, workspace:FindFirstChild("NPCs") or spawnedFolder }
	local result = workspace:Raycast(position + Vector3.new(0, 50, 0), Vector3.new(0, -200, 0), params)
	if result then
		return result.Position
	end
	return position
end

local function registerOwnership(player, model)
	ownership[player] = ownership[player] or {}
	table.insert(ownership[player], model)
	model:SetAttribute("OwnerId", player.UserId)
	while #ownership[player] > GameConfig.MAX_OBJECTS_PER_PLAYER do
		local oldest = table.remove(ownership[player], 1)
		if oldest and oldest.Parent then
			DamageSystem.unregister(oldest)
			oldest:Destroy()
		end
	end
end

local function countPlayerObjects(player)
	local count = 0
	for _, model in ipairs(ownership[player] or {}) do
		if model.Parent then count = count + 1 end
	end
	return count
end

function SpawnSystem.spawnDummy(player, typeId, position)
	if not canSpawn(player, "dummy") then return nil end
	if not Security.checkRate(player, "spawn", 2) then return nil end
	local cfg = NPCConfig.TYPES[typeId]
	if not cfg then return nil end
	if not Security.validPosition(position) then return nil end
	local character = player.Character
	local origin = character and character:GetPivot().Position
	if not origin or (position - origin).Magnitude > 80 then return nil end
	if countPlayerObjects(player) >= GameConfig.MAX_OBJECTS_PER_PLAYER then return nil end

	local model = ModelBuilder.buildDummy({
		Name = cfg.Name,
		TypeId = typeId,
		Scale = cfg.Scale,
		WalkSpeed = cfg.WalkSpeed,
		Health = cfg.Health,
		BodyColor = cfg.BodyColor,
		ShirtColor = cfg.ShirtColor,
		HeadColor = cfg.HeadColor,
		Metal = cfg.Metal,
	}, groundPosition(position))
	model.Parent = spawnedFolder
	DamageSystem.register(model)
	registerOwnership(player, model)
	return model
end

function SpawnSystem.spawnCreature(player, kind, position)
	if not canSpawn(player, "dummy") then return nil end
	if not Security.checkRate(player, "spawn", 2) then return nil end
	if not NPCConfig.CREATURES[kind] then return nil end
	if not Security.validPosition(position) then return nil end
	local character = player.Character
	local origin = character and character:GetPivot().Position
	if not origin or (position - origin).Magnitude > 80 then return nil end

	local model = ModelBuilder.buildCreature(kind, groundPosition(position))
	model.Parent = spawnedFolder
	DamageSystem.register(model)
	registerOwnership(player, model)
	return model
end

function SpawnSystem.spawnProp(player, propName, position)
	if not canSpawn(player, "prop") then return nil end
	if not Security.checkRate(player, "spawn", 4) then return nil end
	if not table.find(PLACEABLE_PROPS, propName) then return nil end
	if not Security.validPosition(position) then return nil end
	local character = player.Character
	local origin = character and character:GetPivot().Position
	if not origin or (position - origin).Magnitude > 80 then return nil end
	if countPlayerObjects(player) >= GameConfig.MAX_OBJECTS_PER_PLAYER then return nil end

	local model = ModelBuilder.buildProp(propName, groundPosition(position))
	if not model then return nil end
	model.Parent = spawnedFolder
	registerOwnership(player, model)
	return model
end

function SpawnSystem.getFolder()
	return spawnedFolder
end

function SpawnSystem.cleanupPlayer(player)
	for _, model in ipairs(ownership[player] or {}) do
		if model.Parent then
			DamageSystem.unregister(model)
			model:Destroy()
		end
	end
	ownership[player] = nil
end

function SpawnSystem.clearAll()
	for _, model in ipairs(spawnedFolder:GetChildren()) do
		DamageSystem.unregister(model)
		model:Destroy()
	end
	ownership = {}
end

return SpawnSystem
