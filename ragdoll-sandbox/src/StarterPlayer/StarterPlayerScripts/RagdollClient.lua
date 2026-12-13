local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local RagdollClient = {}

local function watchCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false

	local lastState = nil
	RunService.Heartbeat:Connect(function()
		local ragdolled = character:GetAttribute("Ragdolled")
		if ragdolled == lastState then return end
		lastState = ragdolled
		if ragdolled then
			humanoid.PlatformStand = true
			humanoid.AutoRotate = false
			pcall(function()
				humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
				humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			end)
		else
			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
			pcall(function()
				humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			end)
		end
	end)
end

function RagdollClient.start()
	if player.Character then
		watchCharacter(player.Character)
	end
	player.CharacterAdded:Connect(watchCharacter)
end

return RagdollClient
