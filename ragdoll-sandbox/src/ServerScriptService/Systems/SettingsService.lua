local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)
local Security = require(script.Parent.Security)
local SpawnSystem = require(script.Parent.SpawnSystem)

local SettingsService = {}

local permissions = {
	AllowSpawning = true,
	AllowEvents = true,
	AllowVehicles = true,
	AllowObjectControl = true,
}

local playerSettings = {}

local function getSettings(player)
	if not playerSettings[player] then
		playerSettings[player] = {
			BloodEffects = true,
			ScreenShake = true,
			Quality = "High",
		}
	end
	return playerSettings[player]
end

function SettingsService.getPermissions()
	return permissions
end

function SettingsService.updatePermission(player, key, value)
	if not Security.isPrivateServerOwner(player) then
		Net.event("Notify"):FireClient(player, { text = "Only the private server owner can change permissions.", color = Color3.fromRGB(255, 90, 90) })
		return
	end
	if permissions[key] == nil then return end
	permissions[key] = value and true or false
	SpawnSystem.setPermissions(permissions)
end

function SettingsService.updateSetting(player, key, value)
	local settings = getSettings(player)
	if key == "BloodEffects" then
		settings.BloodEffects = value and true or false
	elseif key == "ScreenShake" then
		settings.ScreenShake = value and true or false
	elseif key == "Quality" then
		settings.Quality = tostring(value)
	end
	Net.event("PermissionState"):FireClient(player, {
		settings = settings,
		permissions = permissions,
	})
end

function SettingsService.getSettings(player)
	return getSettings(player)
end

function SettingsService.playerRemoved(player)
	playerSettings[player] = nil
end

return SettingsService
