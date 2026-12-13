local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local REQUEST_EVENTS = {
	"SpawnDummy", "SpawnCreature", "SpawnProp", "SpawnVehicle", "DeleteObject",
	"EquipWeapon", "EquipTool",
	"FireWeapon", "MeleeSwing",
	"ToolAction", "GrabUpdate",
	"EventControl", "SelectMap",
	"UpdateSetting", "PhysicsControl",
	"MedicalAction", "NPCAction", "VehicleAction", "PermissionControl",
}

local BROADCAST_EVENTS = {
	"DamageFX", "WeaponFX", "ToolFX", "EventState", "MapChanged",
	"Notify", "DummyUpdate", "VehicleFX", "ObjectUpdate", "PermissionState",
}

local FUNCTIONS = {
	"ScanDummy",
}

local folder

local function ensureFolder()
	if folder then return folder end
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	return folder
end

function Net.event(name)
	local f = ensureFolder()
	local remote = f:FindFirstChild(name)
	if not remote then
		if RunService:IsServer() then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = f
		else
			remote = f:WaitForChild(name, 15)
		end
	end
	return remote
end

function Net.func(name)
	local f = ensureFolder()
	local remote = f:FindFirstChild(name)
	if not remote then
		if RunService:IsServer() then
			remote = Instance.new("RemoteFunction")
			remote.Name = name
			remote.Parent = f
		else
			remote = f:WaitForChild(name, 15)
		end
	end
	return remote
end

function Net.initServer()
	for _, name in ipairs(REQUEST_EVENTS) do Net.event(name) end
	for _, name in ipairs(BROADCAST_EVENTS) do Net.event(name) end
	for _, name in ipairs(FUNCTIONS) do Net.func(name) end
end

Net.REQUEST_EVENTS = REQUEST_EVENTS
Net.BROADCAST_EVENTS = BROADCAST_EVENTS

return Net
