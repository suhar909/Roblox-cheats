local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local WeaponConfig = require(ReplicatedStorage.Config.WeaponConfig)
local EventConfig = require(ReplicatedStorage.Config.EventConfig)
local NPCConfig = require(ReplicatedStorage.Config.NPCConfig)

local Security = require(script.Systems.Security)
local MapSystem = require(script.Systems.MapSystem)
local RagdollSystem = require(script.Systems.RagdollSystem)
local DamageSystem = require(script.Systems.DamageSystem)
local DestructionSystem = require(script.Systems.DestructionSystem)
local SpawnSystem = require(script.Systems.SpawnSystem)
local WeaponSystem = require(script.Systems.WeaponSystem)
local ToolSystem = require(script.Systems.ToolSystem)
local MedicalSystem = require(script.Systems.MedicalSystem)
local NPCSystem = require(script.Systems.NPCSystem)
local VehicleSystem = require(script.Systems.VehicleSystem)
local EventSystem = require(script.Systems.EventSystem)
local SettingsService = require(script.Systems.SettingsService)

Net.initServer()

Lighting.Technology = Enum.Technology.Future
Lighting.GlobalShadows = true
Lighting.ClockTime = 14.5
Lighting.Brightness = 3
Lighting.OutdoorAmbient = Color3.fromRGB(120, 120, 120)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.5
Lighting.FogEnd = 1000

local sky = Instance.new("Sky")
sky.SunAngularSize = 18
sky.MoonAngularSize = 12
sky.StarCount = 2500
sky.Parent = Lighting

for _, name in ipairs({ "Maps", "NPCs", "SpawnedObjects", "Vehicles", "DestructibleObjects", "EventFX", "Projectiles" }) do
	if not workspace:FindFirstChild(name) then
		local folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = workspace
	end
end

local activeEventsFolder = workspace:FindFirstChild("EventFX")
local npcsFolder = workspace:FindFirstChild("NPCs")

if not workspace:FindFirstChild("SpawnLocation") then
	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Size = Vector3.new(12, 1, 12)
	spawnLocation.Position = Vector3.new(0, 0.5, 0)
	spawnLocation.Anchored = true
	spawnLocation.Color = Color3.fromRGB(90, 200, 255)
	spawnLocation.Material = Enum.Material.Neon
	spawnLocation.Duration = 0
	spawnLocation.Neutral = true
	spawnLocation.Parent = workspace
end

MapSystem.init(workspace:FindFirstChild("Maps"))
MapSystem.loadMap(GameConfig.DEFAULT_MAP)

DestructionSystem.init()
SpawnSystem.init()
DamageSystem.start()
WeaponSystem.init()
MedicalSystem.init()
NPCSystem.init(npcsFolder)
NPCSystem.start()
VehicleSystem.init()
ToolSystem.start()
EventSystem.init(activeEventsFolder)

local function playerRoot(player)
	local character = player.Character
	return character and character.PrimaryPart
end

local function nearCheck(player, position, maxDist)
	local root = playerRoot(player)
	if not root or typeof(position) ~= "Vector3" then return false end
	return (position - root.Position).Magnitude <= (maxDist or 100)
end

Net.event("SpawnDummy").OnServerEvent:Connect(function(player, typeId, position)
	if not Security.validString(typeId, 32) then return end
	if typeof(position) ~= "Vector3" then return end
	SpawnSystem.spawnDummy(player, typeId, position)
end)

Net.event("SpawnCreature").OnServerEvent:Connect(function(player, kind, position)
	if not Security.validString(kind, 32) then return end
	if typeof(position) ~= "Vector3" then return end
	NPCSystem.spawnCreature(player, kind, position)
end)

Net.event("SpawnProp").OnServerEvent:Connect(function(player, propName, position)
	if not Security.validString(propName, 32) then return end
	if typeof(position) ~= "Vector3" then return end
	SpawnSystem.spawnProp(player, propName, position)
end)

Net.event("SpawnVehicle").OnServerEvent:Connect(function(player, kind, position)
	if not Security.validString(kind, 32) then return end
	if typeof(position) ~= "Vector3" then return end
	VehicleSystem.spawn(player, kind, position)
end)

Net.event("DeleteObject").OnServerEvent:Connect(function(player, model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	if model:GetAttribute("OwnerId") ~= player.UserId and not Security.isPrivateServerOwner(player) then return end
	DamageSystem.unregister(model)
	NPCSystem.command(model, "delete")
	model:Destroy()
end)

Net.event("EquipWeapon").OnServerEvent:Connect(function(player, weaponName)
	WeaponSystem.equip(player, weaponName)
end)

Net.event("EquipTool").OnServerEvent:Connect(function(player, toolName)
	ToolSystem.equip(player, toolName)
end)

Net.event("FireWeapon").OnServerEvent:Connect(function(player, origin, direction)
	WeaponSystem.fire(player, origin, direction)
end)

Net.event("MeleeSwing").OnServerEvent:Connect(function(player)
	WeaponSystem.melee(player)
end)

Net.event("ToolAction").OnServerEvent:Connect(function(player, action, data)
	if not Security.validString(action, 32) then return end
	if typeof(data) ~= "table" and data ~= nil then return end
	ToolSystem.useTool(player, action, data)
end)

Net.event("GrabUpdate").OnServerEvent:Connect(function(player, position)
	ToolSystem.grabUpdate(player, position)
end)

Net.event("MedicalAction").OnServerEvent:Connect(function(player, action, model, limb, position)
	if not Security.validString(action, 32) then return end
	if action == "heal" then
		MedicalSystem.healTarget(player, model, limb)
	elseif action == "revive" then
		MedicalSystem.revive(player, model)
	elseif action == "medkit" and typeof(position) == "Vector3" then
		MedicalSystem.spawnMedkit(player, position)
	end
end)

Net.event("NPCAction").OnServerEvent:Connect(function(player, model, command)
	if not Security.validString(command, 32) then return end
	NPCSystem.command(model, command)
end)

Net.event("VehicleAction").OnServerEvent:Connect(function(player, action, vehicle, targetPos)
	if not Security.validString(action, 32) then return end
	if action == "fire" then
		VehicleSystem.fire(player, vehicle, targetPos)
	end
end)

Net.event("EventControl").OnServerEvent:Connect(function(player, eventId, action, intensity)
	if not Security.validString(eventId, 32) or not Security.validString(action, 16) then return end
	if not EventConfig.EVENTS[eventId] then return end
	local permissions = SettingsService.getPermissions()
	if not permissions.AllowEvents and not Security.isPrivateServerOwner(player) then
		Net.event("Notify"):FireClient(player, { text = "Events are disabled on this server.", color = Color3.fromRGB(255, 90, 90) })
		return
	end
	if action == "start" then
		EventSystem.start(player, eventId, intensity)
	elseif action == "stop" then
		EventSystem.stop(eventId)
	end
end)

Net.event("SelectMap").OnServerEvent:Connect(function(player, mapName)
	if not Security.validString(mapName, 32) then return end
	if not Security.checkRate(player, "map", 0.5) then return end
	local names = MapSystem.getMapNames()
	if not table.find(names, mapName) then return end
	EventSystem.stopAll()
	SpawnSystem.clearAll()
	VehicleSystem.clearAll()
	MapSystem.loadMap(mapName)
	Net.event("MapChanged"):FireAllClients(mapName)
	task.wait(0.5)
	for _, plr in ipairs(Players:GetPlayers()) do
		local pads = MapSystem.getSpawnPads()
		if #pads > 0 then
			local pad = pads[math.random(1, #pads)]
			Util.teleportCharacter(plr.Character, CFrame.new(pad + Vector3.new(0, 6, 0)))
		end
	end
end)

Net.event("UpdateSetting").OnServerEvent:Connect(function(player, key, value)
	if not Security.validString(key, 32) then return end
	SettingsService.updateSetting(player, key, value)
end)

Net.event("PermissionControl").OnServerEvent:Connect(function(player, key, value)
	if not Security.validString(key, 32) then return end
	SettingsService.updatePermission(player, key, value)
end)

Net.event("PhysicsControl").OnServerEvent:Connect(function(player, action, value)
	if not Security.validString(action, 32) then return end
	if not Security.checkRate(player, "physics", 3) then return end
	if action == "gravity" and type(value) == "number" then
		workspace.Gravity = math.clamp(value, 30, 300)
	elseif action == "time" and type(value) == "number" then
		Lighting.ClockTime = math.clamp(value, 5, 19)
	elseif action == "selfRagdoll" then
		local character = player.Character
		if character then
			RagdollSystem.toggle(character)
		end
	elseif action == "cleanup" then
		SpawnSystem.clearAll()
		VehicleSystem.clearAll()
		local debris = workspace:FindFirstChild("SpawnedDebris")
		if debris then debris:ClearAllChildren() end
		Net.event("Notify"):FireAllClients({ text = player.Name .. " cleaned up the sandbox", color = Color3.fromRGB(120, 200, 255) })
	end
end)

Net.func("ScanDummy").OnServerInvoke = function(player, model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return nil end
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	if not nearCheck(player, root.Position, 120) then return nil end
	return DamageSystem.getLimbData(model)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		task.wait(0.4)
		local pads = MapSystem.getSpawnPads()
		if #pads > 0 then
			local pad = pads[math.random(1, #pads)]
			Util.teleportCharacter(character, CFrame.new(pad + Vector3.new(0, 5, 0)))
		end
	end)
	task.delay(3, function()
		Net.event("Notify"):FireClient(player, {
			text = "Welcome to " .. GameConfig.GAME_NAME .. "! Open the menu (M) to spawn dummies, grab weapons and start events.",
			color = Color3.fromRGB(120, 200, 255),
		})
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	ToolSystem.playerRemoved(player)
	SettingsService.playerRemoved(player)
	Security.resetPlayer(player)
end)

print("[MainServer] " .. GameConfig.GAME_NAME .. " loaded. Map: " .. MapSystem.getCurrentMap())
