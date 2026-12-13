local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Modules.Net)
local UIController = require(script.Parent.UIController)
local EffectsClient = require(script.Parent.EffectsClient)
local InputController = require(script.Parent.InputController)
local RagdollClient = require(script.Parent.RagdollClient)

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "RagdollSandboxUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

UIController.init(gui)

Net.event("Notify").OnClientEvent:Connect(function(data)
	UIController.notify(data.text, data.color)
end)

Net.event("EventState").OnClientEvent:Connect(function(data)
	UIController.setEventState(data)
end)

Net.event("PermissionState").OnClientEvent:Connect(function(data)
	UIController.setPermissionsState(data)
	if data.settings then
		EffectsClient.setSettings(data.settings)
	end
end)

Net.event("DummyUpdate").OnClientEvent:Connect(function(data)
	if data and data.model then
		UIController.showScan(data.data, data.model.Name)
	end
end)

Net.event("MapChanged").OnClientEvent:Connect(function(mapName)
	UIController.notify("Map loaded: " .. tostring(mapName))
end)

EffectsClient.start()
InputController.start()
RagdollClient.start()

print("[ClientMain] Ragdoll Sandbox client ready")
