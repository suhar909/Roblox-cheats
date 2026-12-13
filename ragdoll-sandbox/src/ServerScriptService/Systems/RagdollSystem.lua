local GameConfig = require(game:GetService("ReplicatedStorage").Config.GameConfig)
local RagdollUtil = require(game:GetService("ReplicatedStorage").Modules.RagdollUtil)

local RagdollSystem = {}

local ragdolledCount = 0

local function onRagdollStart(model)
	ragdolledCount = ragdolledCount + 1
	model:SetAttribute("_wasAutoRotate", false)
end

function RagdollSystem.ragdoll(model, force)
	if not model or not model.Parent then return false end
	if model:GetAttribute("Ragdolled") then return false end
	if not force and ragdolledCount >= GameConfig.MAX_RAGDOLLS then
		return false
	end
	if not model:FindFirstChildOfClass("Humanoid") then return false end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			onRagdollStart(model)
			break
		end
	end
	RagdollUtil.ragdoll(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = 0
	end
	return true
end

function RagdollSystem.unragdoll(model)
	if not model or not model.Parent then return false end
	if not model:GetAttribute("Ragdolled") then return false end
	if ragdolledCount > 0 then
		ragdolledCount = ragdolledCount - 1
	end
	RagdollUtil.unragdoll(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local baseSpeed = model:GetAttribute("BaseWalkSpeed")
	if humanoid and baseSpeed then
		humanoid.WalkSpeed = baseSpeed
	end
	return true
end

function RagdollSystem.toggle(model)
	if model:GetAttribute("Ragdolled") then
		return RagdollSystem.unragdoll(model)
	end
	return RagdollSystem.ragdoll(model)
end

function RagdollSystem.count()
	return ragdolledCount
end

function RagdollSystem.applyKnockback(model, direction, force)
	local hrp = model and model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model.PrimaryPart
	if not hrp then return end
	hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity + direction.Unit * force + Vector3.new(0, force * 0.35, 0)
end

return RagdollSystem
