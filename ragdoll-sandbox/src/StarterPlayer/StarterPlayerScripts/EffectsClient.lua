local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Modules.Net)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Util = require(ReplicatedStorage.Modules.Util)

local EffectsClient = {}

local camera = workspace.CurrentCamera
local settings = { BloodEffects = true, ScreenShake = true }
local shakeIntensity = 0

function EffectsClient.setSettings(newSettings)
	if newSettings.BloodEffects ~= nil then settings.BloodEffects = newSettings.BloodEffects end
	if newSettings.ScreenShake ~= nil then settings.ScreenShake = newSettings.ScreenShake end
end

local function shake(amount)
	if not settings.ScreenShake then return end
	shakeIntensity = math.min(shakeIntensity + amount, 3)
end

local function bloodBurst(position, parentPart, amount)
	if not settings.BloodEffects then return end
	local holder = Instance.new("Part")
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Anchored = true
	holder.CFrame = CFrame.new(position)
	holder.Parent = workspace

	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(Color3.fromRGB(200, 30, 30))
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	particles.Lifetime = NumberRange.new(0.3, 0.7)
	particles.Speed = NumberRange.new(4, 10 + math.min(amount, 40) * 0.2)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Acceleration = Vector3.new(0, -50, 0)
	particles.Drag = 2
	particles.Rate = 0
	particles.Parent = holder
	particles:Emit(math.clamp(math.floor(amount * 0.8), 4, 26))
	Debris:AddItem(holder, 1.2)

	if amount >= 18 and parentPart and parentPart.Parent then
		local splat = Instance.new("Part")
		splat.Shape = Enum.PartType.Ball
		splat.Size = Vector3.new(0.3, 0.3, 0.3)
		splat.Color = Color3.fromRGB(190, 25, 25)
		splat.Material = Enum.Material.SmoothPlastic
		splat.CanCollide = false
		splat.Massless = true
		splat.CFrame = parentPart.CFrame * CFrame.new(
			(math.random() - 0.5) * parentPart.Size.X,
			(math.random() - 0.5) * parentPart.Size.Y,
			(math.random() - 0.5) * parentPart.Size.Z)
		splat.Parent = parentPart
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parentPart
		weld.Part1 = splat
		weld.Parent = splat
		Debris:AddItem(splat, 6)
	end
end

local function healGlow(position)
	local holder = Instance.new("Part")
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Anchored = true
	holder.CFrame = CFrame.new(position)
	holder.Parent = workspace
	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(Color3.fromRGB(110, 255, 130))
	particles.Size = NumberSequence.new(0.4)
	particles.Lifetime = NumberRange.new(0.6, 1)
	particles.Speed = NumberRange.new(2, 5)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Rate = 0
	particles.Parent = holder
	particles:Emit(16)
	Debris:AddItem(holder, 1.5)
end

local function drawBeam(from, to, color, width)
	local length = (to - from).Magnitude
	if length < 0.5 then return end
	local beam = Instance.new("Part")
	beam.Size = Vector3.new(width or 0.15, width or 0.15, length)
	beam.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	beam.Color = color
	beam.Material = Enum.Material.Neon
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.Parent = workspace
	Debris:AddItem(beam, 0.08)
end

local function explosion(position, radius, color)
	shake(math.min(radius * 0.04, 1.6))
	local flash = Instance.new("Part")
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(2, 2, 2)
	flash.Color = color or Color3.fromRGB(255, 170, 80)
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CFrame = CFrame.new(position)
	flash.Parent = workspace
	TweenService:Create(flash, TweenInfo.new(0.35, Enum.EasingStyle.Quart), {
		Size = Vector3.new(1, 1, 1) * (radius * 1.6),
		Transparency = 1,
	}):Play()
	Debris:AddItem(flash, 0.5)

	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(color or Color3.fromRGB(255, 170, 80), Color3.fromRGB(120, 60, 40))
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, radius * 0.25),
		NumberSequenceKeypoint.new(1, radius * 0.05),
	})
	particles.Lifetime = NumberRange.new(0.4, 0.9)
	particles.Speed = NumberRange.new(radius, radius * 2)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Rate = 0
	particles.Parent = flash
	particles:Emit(40)
end

local function shockwave(position, radius, color)
	shake(1.2)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, radius, radius)
	ring.Color = color or Color3.fromRGB(255, 180, 90)
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quart), {
		Size = Vector3.new(0.1, radius * 2.2, radius * 2.2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.5)
end

local function slashEffect(position, color)
	for i = 1, 3 do
		local arc = Instance.new("Part")
		arc.Size = Vector3.new(0.2, 4, 0.2)
		arc.Color = color or Color3.fromRGB(255, 255, 255)
		arc.Material = Enum.Material.Neon
		arc.Anchored = true
		arc.CanCollide = false
		arc.CanQuery = false
		arc.CFrame = CFrame.new(position) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3)
		arc.Parent = workspace
		TweenService:Create(arc, TweenInfo.new(0.15), { Transparency = 1, Size = Vector3.new(0.05, 6, 0.05) }):Play()
		Debris:AddItem(arc, 0.2)
	end
end

function EffectsClient.start()
	Net.event("DamageFX").OnClientEvent:Connect(function(data)
		if data.kind == "heal" then
			healGlow(data.position)
			return
		end
		if data.kind == "break" then
			local holder = Instance.new("Part")
			holder.Size = Vector3.new(0.2, 0.2, 0.2)
			holder.Transparency = 1
			holder.Anchored = true
			holder.CanCollide = false
			holder.CanQuery = false
			holder.CFrame = CFrame.new(data.position)
			holder.Parent = workspace
			local particles = Instance.new("ParticleEmitter")
			particles.Color = ColorSequence.new(data.color or Color3.fromRGB(180, 160, 140))
			particles.Size = NumberSequence.new(0.4)
			particles.Lifetime = NumberRange.new(0.4, 0.8)
			particles.Speed = NumberRange.new(6, 14)
			particles.SpreadAngle = Vector2.new(180, 180)
			particles.Acceleration = Vector3.new(0, -40, 0)
			particles.Rate = 0
			particles.Parent = holder
			particles:Emit(16)
			Debris:AddItem(holder, 1)
			return
		end
		if data.kind == "detach" then
			bloodBurst(data.position, data.part, 25)
			shake(0.6)
			return
		end
		bloodBurst(data.position, data.part, data.amount or 10)
		if data.amount and data.amount > 25 then
			shake(0.4)
		end
	end)

	Net.event("WeaponFX").OnClientEvent:Connect(function(data)
		if data.fxType == "beam" or data.fxType == "bullet" then
			drawBeam(data.from, data.to, data.color, data.width)
			if data.fxType == "beam" then shake(0.15) end
		elseif data.fxType == "explosion" then
			explosion(data.position, data.radius or 16, data.color)
		elseif data.fxType == "slash" then
			slashEffect(data.from, data.color)
		elseif data.fxType == "shockwave" then
			shockwave(data.position, data.radius or 10, data.color)
		end
	end)

	Net.event("ToolFX").OnClientEvent:Connect(function(data)
		if data.fxType == "freeze" then
			local holder = Instance.new("Part")
			holder.Shape = Enum.PartType.Ball
			holder.Size = Vector3.new(1, 1, 1)
			holder.Color = Color3.fromRGB(160, 220, 255)
			holder.Material = Enum.Material.Ice
			holder.Transparency = 0.5
			holder.Anchored = true
			holder.CanCollide = false
			holder.CanQuery = false
			holder.CFrame = CFrame.new(data.position)
			holder.Parent = workspace
			TweenService:Create(holder, TweenInfo.new(0.4), { Size = Vector3.new(5, 5, 5), Transparency = 1 }):Play()
			Debris:AddItem(holder, 0.5)
		elseif data.fxType == "heal" then
			healGlow(data.position)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if shakeIntensity > 0 then
			shakeIntensity = math.max(0, shakeIntensity - dt * 4)
			local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude < 2 then
				hum.CameraOffset = Vector3.new(
					(math.random() - 0.5) * shakeIntensity,
					(math.random() - 0.5) * shakeIntensity,
					(math.random() - 0.5) * shakeIntensity)
			end
		else
			local hum = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude > 0.01 then
				hum.CameraOffset = hum.CameraOffset:Lerp(Vector3.zero, 0.3)
			end
		end
	end)
end

return EffectsClient
