local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local EventConfig = require(ReplicatedStorage.Config.EventConfig)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Security = require(script.Parent.Security)
local RagdollSystem = require(script.Parent.RagdollSystem)
local DamageSystem = require(script.Parent.DamageSystem)
local DestructionSystem = require(script.Parent.DestructionSystem)
local NPCSystem = require(script.Parent.NPCSystem)

local EventSystem = {}

local eventsFolder
local activeEvents = {}

local EVENT_DEFS = EventConfig.EVENTS

local function eventIdTag(id)
	return id
end

local function broadcast(eventId, state, intensity)
	Net.event("EventState"):FireAllClients({ id = eventId, state = state, intensity = intensity })
end

local function collectDummies()
	local out = {}
	for _, folderName in ipairs({ "SpawnedObjects", "NPCs" }) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			for _, model in ipairs(folder:GetChildren()) do
				if Util.isDummyModel(model) then
					table.insert(out, model)
				end
			end
		end
	end
	return out
end

local function getPhysicsTargets()
	local targets = {}
	for _, folderName in ipairs({ "SpawnedObjects", "SpawnedDebris", "Vehicles", "DestructibleObjects" }) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			for _, part in ipairs(folder:GetDescendants()) do
				if part:IsA("BasePart") and not part.Anchored then
					table.insert(targets, part)
					if #targets >= 160 then
						return targets
					end
				end
			end
		end
	end
	return targets
end

local handlers = {}

handlers.Tornado = function(event)
	local intensity = event.intensity
	local center = event.center
	local radius = 18 + intensity * 6
	local height = 90
	local cone = Instance.new("Part")
	cone.Name = eventIdTag(event.id)
	cone.Shape = Enum.PartType.Cylinder
	cone.Size = Vector3.new(height, radius * 2, radius * 2)
	cone.Material = Enum.Material.SmoothPlastic
	cone.Color = Color3.fromRGB(150, 150, 170)
	cone.Transparency = 0.55
	cone.Anchored = true
	cone.CanCollide = false
	cone.CanQuery = false
	cone.CFrame = CFrame.new(center + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	cone.Parent = eventsFolder

	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(Color3.fromRGB(160, 160, 180))
	particles.Rate = 60
	particles.Lifetime = NumberRange.new(1, 2)
	particles.Speed = NumberRange.new(20, 40)
	particles.SpreadAngle = Vector2.new(60, 60)
	particles.Size = NumberSequence.new(3)
	particles.Parent = cone

	event.heartbeat = function(dt)
		local spin = cone.CFrame.Rotation * CFrame.Angles(0, dt * (2 + intensity), 0)
		cone.CFrame = CFrame.new(center + Vector3.new(0, height / 2, 0)) * spin * CFrame.Angles(0, 0, math.rad(90))
		local targets = getPhysicsTargets()
		for _, part in ipairs(targets) do
			local offset = part.Position - center
			local dist = Vector3.new(offset.X, 0, offset.Z).Magnitude
			if dist < radius * 2.4 and dist > 0.5 then
				local pull = (1 - dist / (radius * 2.4)) * (28 + intensity * 14)
				local tangent = Vector3.new(-offset.Z, 0, offset.X).Unit
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(
					tangent * pull * 1.4 + Vector3.new(0, pull, 0) - offset.Unit * pull * 0.5, 0.2)
			end
		end
		for _, dummy in ipairs(collectDummies()) do
			if dummy.PrimaryPart then
				local offset = dummy.PrimaryPart.Position - center
				local dist = Vector3.new(offset.X, 0, offset.Z).Magnitude
				if dist < radius * 2.4 and dist > 0.5 then
					RagdollSystem.ragdoll(dummy, true)
					RagdollSystem.applyKnockback(dummy, Vector3.new(-offset.Z, 0, offset.X), (14 + intensity * 8))
				end
			end
		end
	end
end

handlers.MeteorRain = function(event)
	local intensity = event.intensity
	task.spawn(function()
		while event.active do
			local center = event.center + Vector3.new(math.random(-140, 140), 0, math.random(-140, 140))
			local meteor = Instance.new("Part")
			meteor.Name = eventIdTag(event.id)
			meteor.Shape = Enum.PartType.Ball
			meteor.Size = Vector3.new(3, 3, 3) * (0.6 + math.random() * 0.8)
			meteor.Color = Color3.fromRGB(255, 120, 50)
			meteor.Material = Enum.Material.Neon
			meteor.CanCollide = false
			meteor.CFrame = CFrame.new(center + Vector3.new(0, 160, 0))
			meteor.Parent = eventsFolder

			local fire = Instance.new("ParticleEmitter")
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 60, 30))
			fire.Rate = 80
			fire.Lifetime = NumberRange.new(0.4, 0.8)
			fire.Speed = NumberRange.new(6)
			fire.Size = NumberSequence.new(2.5)
			fire.Parent = meteor
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 130, 60)
			light.Range = 30
			light.Parent = meteor

			local hit
			hit = meteor.Touched:Connect(function()
				hit:Disconnect()
				local pos = meteor.Position
				meteor:Destroy()
				Net.event("WeaponFX"):FireAllClients({ fxType = "explosion", position = pos, radius = 18, color = Color3.fromRGB(255, 140, 60) })
				Util.playSound(workspace.Terrain, GameConfig.SOUNDS.boom, 1, 0.8)
				DestructionSystem.blast(pos, 18, 90)
				DamageSystem.explode(pos, 18, 90)
			end)
			meteor.AssemblyLinearVelocity = Vector3.new(math.random(-10, 10), -120 - intensity * 10, math.random(-10, 10))
			Debris:AddItem(meteor, 8)
			task.wait(math.max(0.25, 1.6 - intensity * 0.28))
		end
	end)
end

handlers.Tsunami = function(event)
	local intensity = event.intensity
	local height = 16 + intensity * 5
	local wave = Instance.new("Part")
	wave.Name = eventIdTag(event.id)
	wave.Size = Vector3.new(500, height, 26)
	wave.Color = Color3.fromRGB(70, 150, 230)
	wave.Material = Enum.Material.Glass
	wave.Transparency = 0.35
	wave.Anchored = true
	wave.CanCollide = false
	wave.CFrame = CFrame.new(event.center + Vector3.new(0, height / 2, -260))
	wave.Parent = eventsFolder
	local foam = Instance.new("ParticleEmitter")
	foam.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	foam.Rate = 100
	foam.Lifetime = NumberRange.new(0.6, 1.2)
	foam.Speed = NumberRange.new(15, 30)
	foam.SpreadAngle = Vector2.new(30, 30)
	foam.Size = NumberSequence.new(2)
	foam.Parent = wave

	local speed = 14 + intensity * 4
	event.heartbeat = function(dt)
		wave.CFrame = wave.CFrame * CFrame.new(0, 0, speed * dt)
		local wavePos = wave.Position
		for _, part in ipairs(getPhysicsTargets()) do
			local offset = part.Position - wavePos
			if math.abs(offset.X) < 250 and math.abs(offset.Z) < 30 and offset.Y < height then
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(Vector3.new(0, 8, speed * 2.2), 0.35)
			end
		end
		for _, dummy in ipairs(collectDummies()) do
			if dummy.PrimaryPart then
				local offset = dummy.PrimaryPart.Position - wavePos
				if math.abs(offset.X) < 250 and math.abs(offset.Z) < 30 then
					RagdollSystem.ragdoll(dummy, true)
					dummy.PrimaryPart.AssemblyLinearVelocity = Vector3.new(0, 20, speed * 2)
				end
			end
		end
	end
end

handlers.BlackHole = function(event)
	local intensity = event.intensity
	local core = Instance.new("Part")
	core.Name = eventIdTag(event.id)
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(8, 8, 8)
	core.Color = Color3.fromRGB(10, 5, 20)
	core.Material = Enum.Material.SmoothPlastic
	core.Anchored = true
	core.CanCollide = false
	core.CFrame = CFrame.new(event.center + Vector3.new(0, 14, 0))
	core.Parent = eventsFolder
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(140, 80, 255)
	glow.Range = 40
	glow.Brightness = 3
	glow.Parent = core
	local ring = Instance.new("ParticleEmitter")
	ring.Color = ColorSequence.new(Color3.fromRGB(150, 90, 255))
	ring.Rate = 120
	ring.Lifetime = NumberRange.new(0.8, 1.6)
	ring.Speed = NumberRange.new(25, 45)
	ring.SpreadAngle = Vector2.new(180, 180)
	ring.Size = NumberSequence.new(1.5)
	ring.Parent = core

	local pullRadius = 60 + intensity * 20
	event.heartbeat = function(dt)
		core.CFrame = core.CFrame * CFrame.Angles(0, dt * 2, 0)
		for _, part in ipairs(getPhysicsTargets()) do
			local offset = core.Position - part.Position
			local dist = offset.Magnitude
			if dist < pullRadius and dist > 6 then
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(offset.Unit * (30 + intensity * 12), 0.25)
			elseif dist <= 6 and part.Size.Magnitude < 12 then
				part:Destroy()
			end
		end
		for _, dummy in ipairs(collectDummies()) do
			if dummy.PrimaryPart then
				local offset = core.Position - dummy.PrimaryPart.Position
				if offset.Magnitude < pullRadius then
					RagdollSystem.ragdoll(dummy, true)
					dummy.PrimaryPart.AssemblyLinearVelocity = dummy.PrimaryPart.AssemblyLinearVelocity:Lerp(offset.Unit * 45, 0.2)
				end
			end
		end
	end
end

handlers.GravityAnomaly = function(event)
	event.oldGravity = workspace.Gravity
	workspace.Gravity = math.max(30, 196.2 / (1 + event.intensity * 0.8))
end

handlers.SandStorm = function(event)
	local intensity = event.intensity
	local storm = Instance.new("Part")
	storm.Name = eventIdTag(event.id)
	storm.Size = Vector3.new(600, 120, 600)
	storm.Transparency = 1
	storm.Anchored = true
	storm.CanCollide = false
	storm.CanQuery = false
	storm.CFrame = CFrame.new(event.center + Vector3.new(0, 60, 0))
	storm.Parent = eventsFolder
	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(Color3.fromRGB(210, 180, 120))
	particles.Rate = 300
	particles.Lifetime = NumberRange.new(2, 4)
	particles.Speed = NumberRange.new(30 + intensity * 10)
	particles.EmissionDirection = Enum.NormalId.Front
	particles.Size = NumberSequence.new(2.5)
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Parent = storm
	Lighting.Brightness = math.max(0.6, Lighting.Brightness - 0.8)
	event.lightingChanged = true

	local wind = Vector3.new(24 + intensity * 8, 0, math.random(-6, 6))
	event.heartbeat = function(dt)
		for _, part in ipairs(getPhysicsTargets()) do
			part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(wind, 0.015)
		end
	end
end

handlers.Earthquake = function(event)
	local intensity = event.intensity
	event.heartbeat = function(dt)
		for _, dummy in ipairs(collectDummies()) do
			if dummy.PrimaryPart and not dummy:GetAttribute("Ragdolled") and math.random() < 0.06 then
				RagdollSystem.ragdoll(dummy, true)
			end
		end
		for _, part in ipairs(getPhysicsTargets()) do
			if math.random() < 0.25 then
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + Vector3.new(
					math.random(-1, 1) * intensity * 8,
					math.random(0, 1) * intensity * 6,
					math.random(-1, 1) * intensity * 8)
			end
		end
	end
end

handlers.CreatureInvasion = function(event)
	local intensity = event.intensity
	local kinds = { "Shark", "Lion", "RobotSpider", "Trex" }
	task.spawn(function()
		local spawnedCount = 0
		while event.active and spawnedCount < intensity * 4 + 4 do
			local kind = kinds[math.random(1, #kinds)]
			local angle = math.random() * math.pi * 2
			local pos = event.center + Vector3.new(math.cos(angle) * 90, 5, math.sin(angle) * 90)
			NPCSystem.spawnCreature(nil, kind, pos)
			spawnedCount = spawnedCount + 1
			task.wait(math.max(0.8, 3 - intensity * 0.4))
		end
	end)
end

function EventSystem.start(player, eventId, intensity)
	if not EVENT_DEFS[eventId] then return false end
	if activeEvents[eventId] then return false end
	if player and not Security.checkRate(player, "event", 2) then return false end
	intensity = math.clamp(math.floor(tonumber(intensity) or 3), EVENT_DEFS[eventId].MinIntensity, EVENT_DEFS[eventId].MaxIntensity)

	local event = {
		id = eventId,
		intensity = intensity,
		active = true,
		center = Vector3.new(0, 0, 0),
	}
	activeEvents[eventId] = event

	local handler = handlers[eventId]
	if handler then
		handler(event)
	end

	if event.heartbeat then
		event.conn = RunService.Heartbeat:Connect(function(dt)
			if event.active then
				pcall(event.heartbeat, dt)
			end
		end)
	end

	broadcast(eventId, "started", intensity)
	NPCSystem.setThreat(event.center, true)
	return true
end

function EventSystem.stop(eventId)
	local event = activeEvents[eventId]
	if not event then return false end
	event.active = false
	activeEvents[eventId] = nil
	if event.conn then event.conn:Disconnect() end
	if event.lightingChanged then
		Lighting.Brightness = 3
	end
	if eventId == "GravityAnomaly" and event.oldGravity then
		workspace.Gravity = event.oldGravity
	end
	for _, inst in ipairs(eventsFolder:GetChildren()) do
		if inst.Name == eventId then
			inst:Destroy()
		end
	end
	broadcast(eventId, "stopped", event.intensity)
	if not next(activeEvents) then
		NPCSystem.setThreat(nil, false)
	end
	return true
end

function EventSystem.stopAll()
	for eventId in pairs(activeEvents) do
		EventSystem.stop(eventId)
	end
end

function EventSystem.getActive()
	local out = {}
	for id in pairs(activeEvents) do
		table.insert(out, id)
	end
	return out
end

function EventSystem.init(folder)
	eventsFolder = folder
	workspace.Gravity = 196.2
end

return EventSystem
