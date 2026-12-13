local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local RagdollUtil = require(ReplicatedStorage.Modules.RagdollUtil)
local RagdollSystem = require(script.Parent.RagdollSystem)
local Security = require(script.Parent.Security)

local DamageSystem = {}

local registered = {}
local tracked = {}
local heartbeatConn
local detachLimbs = true

local LIMB_MULT = {
	Head = 2,
	UpperTorso = 1, LowerTorso = 1,
	UpperArm = 0.6, LowerArm = 0.6, Hand = 0.4,
	UpperLeg = 0.7, LowerLeg = 0.7, Foot = 0.3,
}

local LIMB_PARENT = {
	Head = "UpperTorso",
	LeftUpperArm = "UpperTorso", LeftLowerArm = "LeftUpperArm", LeftHand = "LeftLowerArm",
	RightUpperArm = "UpperTorso", RightLowerArm = "RightUpperArm", RightHand = "RightLowerArm",
	LeftUpperLeg = "LowerTorso", LeftLowerLeg = "LeftUpperLeg", LeftFoot = "LeftLowerLeg",
	RightUpperLeg = "LowerTorso", RightLowerLeg = "RightUpperLeg", RightFoot = "RightLowerLeg",
}

local function getLimbTable(model)
	local limbs = model:FindFirstChild("LimbHealth")
	if not limbs then
		limbs = Instance.new("Folder")
		limbs.Name = "LimbHealth"
		limbs.Parent = model
	end
	return limbs
end

local function initLimb(model, limbName)
	local limbs = getLimbTable(model)
	local value = limbs:FindFirstChild(limbName)
	if not value then
		value = Instance.new("NumberValue")
		value.Name = limbName
		value.Value = model:GetAttribute("MaxLimbHealth") or 60
		value.Parent = limbs
	end
	return value
end

function DamageSystem.register(model)
	if not model or registered[model] then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	registered[model] = true
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	model:SetAttribute("BaseWalkSpeed", humanoid.WalkSpeed)
	if not model.PrimaryPart then
		model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildOfClass("Model") and model:FindFirstChildWhichIsA("BasePart")
	end

	humanoid.Died:Connect(function()
		model:SetAttribute("DeathTime", os.clock())
		RagdollSystem.ragdoll(model, true)
		Util.playSound(model.PrimaryPart, GameConfig.SOUNDS.ouch, 0.8, 0.8 + math.random() * 0.4)
		tracked[model] = nil
		task.delay(25, function()
			if model.Parent and model:GetAttribute("IsDummy") and model:FindFirstChildOfClass("Humanoid").Health <= 0 then
				DamageSystem.unregister(model)
				model:Destroy()
			end
		end)
	end)

	if model:GetAttribute("IsDummy") and model.PrimaryPart then
		pcall(function() model.PrimaryPart:SetNetworkOwner(nil) end)
		tracked[model] = { lastVel = Vector3.zero, cooldown = 0 }
	end
end

function DamageSystem.unregister(model)
	registered[model] = nil
	tracked[model] = nil
end

function DamageSystem.setDetachLimbs(enabled)
	detachLimbs = enabled and true or false
end

local function findLimbPart(model, part)
	local current = part
	while current and current ~= workspace do
		if current:IsA("BasePart") and current:GetAttribute("LimbName") then
			return current
		end
		current = current.Parent
	end
	if model and model:FindFirstChild("Humanoid") then
		if part and (part.Name == "Head" or part.Name == "Torso" or part.Name:find("Torso") or part.Name:find("Arm") or part.Name:find("Leg")) then
			return part
		end
	end
	return nil
end

local function recomputeWalkSpeed(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local base = model:GetAttribute("BaseWalkSpeed") or 0
	if base <= 0 then return end
	local legs = { "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }
	local total, damaged = 0, 0
	local limbs = model:FindFirstChild("LimbHealth")
	for _, legName in ipairs(legs) do
		total = total + 1
		local value = limbs and limbs:FindFirstChild(legName)
		local max = model:GetAttribute("MaxLimbHealth") or 60
		if model:GetAttribute("Detached_" .. legName) or (value and value.Value < max * 0.25) then
			damaged = damaged + 1
		end
	end
	local factor = 1 - (damaged / total) * 0.55
	humanoid.WalkSpeed = base * factor
	model:SetAttribute("Limping", damaged > 0)
end

function DamageSystem.applyDamage(model, hitPart, amount, sourcePos, opts)
	if not model or not model.Parent then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	amount = math.max(0, amount)
	if amount <= 0 then return end
	opts = opts or {}

	local limbPart = findLimbPart(model, hitPart)
	local limbName = limbPart and (limbPart:GetAttribute("LimbName") or limbPart.Name) or nil
	local mult = (limbName and LIMB_MULT[limbName]) or 1
	if limbName == "Head" and opts.headMult then
		mult = opts.headMult
	end

	if limbName then
		local value = initLimb(model, limbName)
		value.Value = math.max(0, value.Value - amount * 0.8)
		if detachLimbs and value.Value <= 0 and LIMB_PARENT[limbName] and not model:GetAttribute("Detached_" .. limbName) then
			RagdollUtil.detachLimb(model, limbName)
			model:SetAttribute("Detached_" .. limbName, true)
			Util.playSound(limbPart, GameConfig.SOUNDS.snap, 0.7, 0.9)
			DamageSystem.broadcastFX(model, limbPart, amount * 1.4, "detach")
			RagdollSystem.ragdoll(model, true)
		elseif value.Value < (model:GetAttribute("MaxLimbHealth") or 60) * 0.25 and not model:GetAttribute("Ragdolled") then
			recomputeWalkSpeed(model)
		end
	end

	humanoid:TakeDamage(amount * (opts.totalMult or 1))

	local knockback = opts.knockback or 0
	if knockback > 0 and sourcePos then
		local dir = (model:GetPivot().Position - sourcePos)
		if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, -1) end
		if not model:GetAttribute("Ragdolled") and (knockback >= (opts.ragdollForce or math.huge) or humanoid.Health - amount <= 0) then
			RagdollSystem.ragdoll(model, true)
		end
		RagdollSystem.applyKnockback(model, dir, knockback * (model:GetAttribute("IsDummy") and 1 or 0.5))
	end

	if opts.tracker then tracked[model] = nil end

	DamageSystem.broadcastFX(model, limbPart, amount, limbName == "Head" and "head" or "hit")

	if tracked[model] then
		tracked[model].cooldown = 0.2
	end
end

function DamageSystem.heal(model, amount, includeLimbs)
	if not model or not model.Parent then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	if humanoid.Health <= 0 then
		if model:GetAttribute("DeathTime") and os.clock() - model:GetAttribute("DeathTime") < 30 then
			humanoid.Health = humanoid.MaxHealth * 0.5
			RagdollSystem.unragdoll(model)
		end
		return
	end
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	if includeLimbs then
		local limbs = model:FindFirstChild("LimbHealth")
		local max = model:GetAttribute("MaxLimbHealth") or 60
		if limbs then
			for _, value in ipairs(limbs:GetChildren()) do
				if not model:GetAttribute("Detached_" .. value.Name) then
					value.Value = math.min(max, value.Value + amount * 0.8)
				end
			end
		end
	end
	DamageSystem.broadcastFX(model, model.PrimaryPart, -amount, "heal")
	recomputeWalkSpeed(model)
end

function DamageSystem.reattachLimb(model, limbName)
	if not model or not limbName then return false end
	if not model:GetAttribute("Detached_" .. limbName) then return false end
	local parentName = LIMB_PARENT[limbName]
	local c0 = model:GetAttribute("MotorC0_" .. limbName)
	local c1 = model:GetAttribute("MotorC1_" .. limbName)
	if not c0 then
		c0 = CFrame.new()
		c1 = CFrame.new()
	end
	local ok = RagdollUtil.reattachLimb(model, limbName, c0, c1, parentName)
	if ok then
		model:SetAttribute("Detached_" .. limbName, false)
		local limbs = getLimbTable(model)
		local value = limbs:FindFirstChild(limbName)
		if value then value.Value = (model:GetAttribute("MaxLimbHealth") or 60) * 0.5 end
		recomputeWalkSpeed(model)
		RagdollSystem.ragdoll(model, true)
		task.delay(0.5, function() RagdollSystem.unragdoll(model) end)
	end
	return ok
end

function DamageSystem.broadcastFX(model, part, amount, kind)
	local pos = part and part.Position or (model and model:GetPivot().Position)
	if not pos then return end
	Net.event("DamageFX"):FireAllClients({
		model = model,
		part = part,
		position = pos,
		amount = amount,
		kind = kind or "hit",
	})
end

function DamageSystem.explode(position, radius, damage, sourcePlayer)
	for _, model in ipairs(workspace:GetDescendants()) do
		if registered[model] and model.PrimaryPart then
			local dist = (model.PrimaryPart.Position - position).Magnitude
			if dist < radius then
				local falloff = 1 - dist / radius
				DamageSystem.applyDamage(model, model.PrimaryPart, damage * falloff, position, {
					knockback = 60 * falloff,
					ragdollForce = 40,
					tracker = false,
				})
			end
		end
	end
end

local function impactTick(dt)
	for model, state in pairs(tracked) do
		if not model.Parent then
			tracked[model] = nil
		else
			local root = model.PrimaryPart
			if root then
				local vel = root.AssemblyLinearVelocity
				local delta = (vel - state.lastVel).Magnitude
				state.lastVel = vel
				if state.cooldown > 0 then
					state.cooldown = state.cooldown - dt
				elseif delta > GameConfig.IMPACT_DAMAGE_THRESHOLD then
					local amount = (delta - GameConfig.IMPACT_DAMAGE_THRESHOLD) * GameConfig.IMPACT_DAMAGE_SCALE
					DamageSystem.applyDamage(model, root, math.min(amount, 60), nil, { knockback = 0 })
					Util.playSound(root, GameConfig.SOUNDS.impact, 0.6, 0.8 + math.random() * 0.4)
					state.cooldown = 0.35
				end
			end
		end
	end
end

function DamageSystem.start()
	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		impactTick(dt)
	end)
end

function DamageSystem.getLimbData(model)
	local out = {}
	if not model then return out end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	out.Health = humanoid and humanoid.Health or 0
	out.MaxHealth = humanoid and humanoid.MaxHealth or 100
	out.Ragdolled = model:GetAttribute("Ragdolled") or false
	out.Limbs = {}
	local max = model:GetAttribute("MaxLimbHealth") or 60
	for limbName, mult in pairs(LIMB_MULT) do
		local value = getLimbTable(model):FindFirstChild(limbName)
		local detached = model:GetAttribute("Detached_" .. limbName) == true
		out.Limbs[limbName] = {
			health = value and value.Value or max,
			max = max,
			detached = detached,
			mult = mult,
		}
	end
	return out
end

function DamageSystem.isRegistered(model)
	return registered[model] == true
end

return DamageSystem
