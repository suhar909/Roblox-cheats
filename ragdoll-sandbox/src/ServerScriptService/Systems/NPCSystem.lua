local Players = game:GetService("Players")
local Chat = game:GetService("Chat")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local ModelBuilder = require(ReplicatedStorage.Modules.ModelBuilder)
local NPCConfig = require(ReplicatedStorage.Config.NPCConfig)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Security = require(script.Parent.Security)
local DamageSystem = require(script.Parent.DamageSystem)
local RagdollSystem = require(script.Parent.RagdollSystem)

local NPCSystem = {}

local npcFolder
local npcs = {}
local brainQueue = {}
local threatPosition = nil
local threatActive = false

local nextBrainIndex = 1

local function chat(model, text)
	if not text or text == "" then return end
	local head = model:FindFirstChild("Head")
	if not head then return end
	local last = model:GetAttribute("_lastChat") or 0
	if os.clock() - last < NPCConfig.CHAT_COOLDOWN then return end
	model:SetAttribute("_lastChat", os.clock())
	pcall(function()
		Chat:Chat(head, text, Enum.ChatColor.Blue)
	end)
end

local function pickChat(cfg)
	if not cfg.Chat or #cfg.Chat == 0 then return nil end
	return cfg.Chat[math.random(1, #cfg.Chat)]
end

local function nearestPlayerCharacter(position, maxDist)
	local best, bestDist = nil, maxDist or math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and player.Character:FindFirstChildOfClass("Humanoid") and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
			local dist = (root.Position - position).Magnitude
			if dist < bestDist then
				best, bestDist = char, dist
			end
		end
	end
	return best, bestDist
end

local function nearestDummy(position, maxDist, exclude)
	local best, bestDist = nil, maxDist or math.huge
	for _, model in ipairs(npcFolder:GetChildren()) do
		if model ~= exclude and Util.isDummyModel(model) and not model:GetAttribute("Ragdolled") then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = model.PrimaryPart
			if humanoid and root and humanoid.Health > 0 then
				local dist = (root.Position - position).Magnitude
				if dist < bestDist then
					best, bestDist = model, dist
				end
			end
		end
	end
	return best, bestDist
end

local function walkAnim(model, moving)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then return end
	local motors = {}
	for _, name in ipairs({ "LeftHip", "RightHip", "LeftShoulder", "RightShoulder" }) do
		local motor = model:FindFirstChild(name, true)
		if motor then
			motors[name] = motor
		end
	end
	if not moving or model:GetAttribute("Ragdolled") then
		for _, motor in pairs(motors) do
			motor.DesiredAngle = 0
			motor.MaxVelocity = 0.3
		end
		return
	end
	for _, motor in pairs(motors) do
		motor.MaxVelocity = 0.35
	end
	local swing = 0.7
	local hips = { motors.LeftHip, motors.RightHip }
	local shoulders = { motors.LeftShoulder, motors.RightShoulder }
	if motors.LeftHip and motors.RightHip then
		local phase = (os.clock() * 6) % (math.pi * 2)
		motors.LeftHip.DesiredAngle = math.sin(phase) * swing
		motors.RightHip.DesiredAngle = -math.sin(phase) * swing
		if motors.LeftShoulder then motors.LeftShoulder.DesiredAngle = -math.sin(phase) * swing * 0.7 end
		if motors.RightShoulder then motors.RightShoulder.DesiredAngle = math.sin(phase) * swing * 0.7 end
	end
end

local function brainTick(model, state, cfg)
	if not model.Parent then return false end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then return false end
	if humanoid.Health <= 0 or model:GetAttribute("Ragdolled") then
		walkAnim(model, false)
		return true
	end

	local brain = cfg.Brain or "None"
	if brain == "None" then return true end

	if threatActive and threatPosition and (brain == "Smart" or brain == "Patrol") then
		local away = (root.Position - threatPosition)
		if away.Magnitude < 90 then
			local fleePos = root.Position + away.Unit * 40
			humanoid:MoveTo(Vector3.new(fleePos.X, root.Position.Y, fleePos.Z))
			state.fleeing = true
			walkAnim(model, true)
			chat(model, pickChat(cfg) or "RUN!")
			return true
		end
		state.fleeing = false
	end

	if brain == "Chase" then
		local target = nearestPlayerCharacter(root.Position, 70) or nearestDummy(root.Position, 70, model)
		if target then
			local targetPos = target:GetPivot().Position
			humanoid:MoveTo(Vector3.new(targetPos.X, root.Position.Y, targetPos.Z))
			walkAnim(model, true)
			if (targetPos - root.Position).Magnitude < 5 then
				local victim = Util.findDummy(target.PrimaryPart or target) or target
				DamageSystem.applyDamage(victim, target.PrimaryPart, cfg.Damage or 15, root.Position, { knockback = 25 })
				Util.playSound(root, GameConfig.SOUNDS.ouch, 0.6, 0.9)
			end
			if math.random() < 0.05 then chat(model, pickChat(cfg)) end
		else
			humanoid:MoveTo(root.Position + Vector3.new(math.random(-20, 20), 0, math.random(-20, 20)))
			walkAnim(model, true)
		end
		return true
	end

	if brain == "Smart" then
		if state.fleeing then
			walkAnim(model, true)
			return true
		end
		local player = nearestPlayerCharacter(root.Position, 25)
		if player and math.random() < 0.3 then
			chat(model, pickChat(cfg))
		end
	end

	local wanderPos = state.wander
	if not wanderPos or (root.Position - wanderPos).Magnitude < 6 or os.clock() - (state.wanderTime or 0) > 8 then
		wanderPos = root.Position + Vector3.new(math.random(-40, 40), 0, math.random(-40, 40))
		state.wander = wanderPos
		state.wanderTime = os.clock()
	end
	humanoid:MoveTo(Vector3.new(wanderPos.X, root.Position.Y, wanderPos.Z))
	walkAnim(model, cfg.WalkSpeed and cfg.WalkSpeed > 0)
	return true
end

local function creatureTick(model, state, kind)
	if not model.Parent then return false end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not humanoid or not root or humanoid.Health <= 0 then return true end
	local cfg = NPCConfig.CREATURES[kind]

	local target = nearestPlayerCharacter(root.Position, 80) or nearestDummy(root.Position, 80, model)
	if target then
		local targetPos = target:GetPivot().Position
		local dist = (targetPos - root.Position).Magnitude
		if kind == "Dragon" and dist > 15 and dist < 70 then
			if os.clock() - (state.lastBreath or 0) > 3 then
				state.lastBreath = os.clock()
				Net.event("WeaponFX"):FireAllClients({
					fxType = "beam",
					from = root.Position + Vector3.new(0, 2, 0),
					to = targetPos,
					color = Color3.fromRGB(255, 120, 40),
					width = 1.2,
				})
				Util.playSound(root, GameConfig.SOUNDS.boom, 0.7, 1.4)
				local victim = Util.findDummy(target.PrimaryPart or target) or target
				DamageSystem.applyDamage(victim, target.PrimaryPart or target, cfg.Damage, root.Position, { knockback = 40 })
			end
		elseif dist < 6 then
			if os.clock() - (state.lastAttack or 0) > 1.2 then
				state.lastAttack = os.clock()
				local victim = Util.findDummy(target.PrimaryPart or target) or target
				DamageSystem.applyDamage(victim, target.PrimaryPart or target, cfg.Damage, root.Position, { knockback = 55, ragdollForce = 50 })
				Util.playSound(root, GameConfig.SOUNDS.impact, 0.8, 0.8)
			end
		end
		if kind ~= "Dragon" or dist >= 15 then
			humanoid:MoveTo(Vector3.new(targetPos.X, root.Position.Y, targetPos.Z))
		end
	else
		if not state.wander or (root.Position - state.wander).Magnitude < 8 then
			state.wander = root.Position + Vector3.new(math.random(-60, 60), 0, math.random(-60, 60))
		end
		humanoid:MoveTo(Vector3.new(state.wander.X, root.Position.Y, state.wander.Z))
	end
	return true
end

function NPCSystem.spawnNPC(player, typeId, position)
	if player and not Security.checkRate(player, "spawn", 2) then return nil end
	if not NPCConfig.TYPES[typeId] then return nil end
	if #npcFolder:GetChildren() >= GameConfig.MAX_NPCS then return nil end
	if typeof(position) ~= "Vector3" then return nil end
	local character = player.Character
	local origin = character and character:GetPivot().Position
	if not origin or (position - origin).Magnitude > 100 then return nil end

	local cfg = NPCConfig.TYPES[typeId]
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
	}, position)
	model.Parent = npcFolder
	DamageSystem.register(model)
	npcs[model] = { cfg = cfg, state = {}, isCreature = false }
	return model
end

function NPCSystem.spawnCreature(player, kind, position)
	if player and not Security.checkRate(player, "spawn", 2) then return nil end
	if not NPCConfig.CREATURES[kind] then return nil end
	if #npcFolder:GetChildren() >= GameConfig.MAX_NPCS then return nil end
	if typeof(position) ~= "Vector3" then return nil end
	if player then
		local character = player.Character
		local origin = character and character:GetPivot().Position
		if not origin or (position - origin).Magnitude > 100 then return nil end
	end

	local model = ModelBuilder.buildCreature(kind, position)
	model.Parent = npcFolder
	DamageSystem.register(model)
	npcs[model] = { cfg = NPCConfig.CREATURES[kind], state = {}, isCreature = true, kind = kind }
	return model
end

function NPCSystem.setThreat(position, active)
	threatPosition = position
	threatActive = active
end

function NPCSystem.command(model, command)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	if command == "ragdoll" then
		RagdollSystem.toggle(model)
	elseif command == "delete" then
		DamageSystem.unregister(model)
		npcs[model] = nil
		model:Destroy()
	end
end

function NPCSystem.start()
	task.spawn(function()
		while true do
			task.wait(NPCConfig.BRAIN_TICK)
			local models = {}
			for model in pairs(npcs) do
				if model.Parent then
					table.insert(models, model)
				else
					npcs[model] = nil
				end
			end
			if #models > 0 then
				nextBrainIndex = (nextBrainIndex % #models) + 1
				for i = 1, math.min(4, #models) do
					local index = ((nextBrainIndex + i - 2) % #models) + 1
					local model = models[index]
					local data = npcs[model]
					if data then
						local ok, err = pcall(function()
							if data.isCreature then
								creatureTick(model, data.state, data.kind)
							else
								brainTick(model, data.state, data.cfg)
							end
						end)
					end
				end
			end
		end
	end)
end

function NPCSystem.init(folder)
	npcFolder = folder
end

return NPCSystem
