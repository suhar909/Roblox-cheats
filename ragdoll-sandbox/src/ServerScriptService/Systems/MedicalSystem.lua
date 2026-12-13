local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local ModelBuilder = require(ReplicatedStorage.Modules.ModelBuilder)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Security = require(script.Parent.Security)
local DamageSystem = require(script.Parent.DamageSystem)
local RagdollSystem = require(script.Parent.RagdollSystem)

local MedicalSystem = {}

local medkitsFolder

function MedicalSystem.init()
	medkitsFolder = workspace:FindFirstChild("SpawnedObjects") or Instance.new("Folder")
end

function MedicalSystem.healTarget(player, model, limbName)
	if not Security.checkRate(player, "heal", 2) then return end
	local character = player.Character
	if not character or not character.PrimaryPart then return end
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if (root.Position - character.PrimaryPart.Position).Magnitude > 30 then return end

	if model:GetAttribute("Detached_" .. tostring(limbName)) then
		DamageSystem.reattachLimb(model, limbName)
		Net.event("Notify"):FireClient(player, { text = "Limb reattached: " .. tostring(limbName), color = Color3.fromRGB(110, 255, 130) })
	else
		DamageSystem.heal(model, 35, true)
	end
	Util.playSound(root, GameConfig.SOUNDS.ping, 0.5, 1.5)
	Net.event("ToolFX"):FireAllClients({ fxType = "heal", position = root.Position, color = Color3.fromRGB(110, 255, 130) })
end

function MedicalSystem.revive(player, model)
	if not Security.checkRate(player, "revive", 1) then return end
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health > 0 then
		Net.event("Notify"):FireClient(player, { text = "Target is not down.", color = Color3.fromRGB(255, 200, 90) })
		return
	end
	local deathTime = model:GetAttribute("DeathTime")
	if not deathTime or os.clock() - deathTime > 30 then
		Net.event("Notify"):FireClient(player, { text = "Too late to revive.", color = Color3.fromRGB(255, 90, 90) })
		return
	end
	humanoid.Health = humanoid.MaxHealth * 0.6
	for _, limbName in ipairs({ "LeftLowerLeg", "RightLowerLeg", "LeftLowerArm", "RightLowerArm" }) do
		if model:GetAttribute("Detached_" .. limbName) then
			DamageSystem.reattachLimb(model, limbName)
		end
	end
	RagdollSystem.unragdoll(model)
	Util.playSound(model.PrimaryPart, GameConfig.SOUNDS.ping, 0.6, 1.2)
	Net.event("ToolFX"):FireAllClients({ fxType = "heal", position = model:GetPivot().Position, color = Color3.fromRGB(110, 255, 130) })
end

function MedicalSystem.spawnMedkit(player, position)
	if not Security.checkRate(player, "medkit", 2) then return end
	if typeof(position) ~= "Vector3" then return end
	local character = player.Character
	local origin = character and character:GetPivot().Position
	if not origin or (position - origin).Magnitude > 60 then return end

	local kit = Instance.new("Part")
	kit.Name = "Medkit"
	kit.Size = Vector3.new(2, 1.2, 1.6)
	kit.Color = Color3.fromRGB(240, 240, 245)
	kit.Material = Enum.Material.SmoothPlastic
	kit.CFrame = CFrame.new(position + Vector3.new(0, 2, 0))
	kit.Parent = medkitsFolder

	local cross = Instance.new("Part")
	cross.Size = Vector3.new(1.4, 0.3, 0.3)
	cross.Color = Color3.fromRGB(230, 60, 60)
	cross.Material = Enum.Material.Neon
	cross.CanCollide = false
	cross.CFrame = kit.CFrame * CFrame.new(0, 0.6, 0)
	cross.Parent = kit
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = kit
	weld.Part1 = cross
	weld.Parent = cross
	local cross2 = cross:Clone()
	cross2.Size = Vector3.new(0.3, 0.3, 1.4)
	cross2.CFrame = kit.CFrame * CFrame.new(0, 0.6, 0)
	cross2.Parent = kit
	local weld2 = Instance.new("WeldConstraint")
	weld2.Part0 = kit
	weld2.Part1 = cross2
	weld2.Parent = cross2

	local claimed = false
	kit.Touched:Connect(function(hit)
		if claimed then return end
		local model = Util.findDummy(hit)
		if model then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
				claimed = true
				DamageSystem.heal(model, 50, true)
				Util.playSound(kit, GameConfig.SOUNDS.ping, 0.6, 1.6)
				kit:Destroy()
			end
		end
	end)
	Debris:AddItem(kit, 120)
end

return MedicalSystem
