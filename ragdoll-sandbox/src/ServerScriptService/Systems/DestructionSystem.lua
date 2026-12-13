local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

local DestructionSystem = {}

local debrisCount = 0
local debrisFolder

local CHUNK_COLORS = {
	GlassPane = { Color3.fromRGB(180, 220, 240) },
	TowerBlock = { Color3.fromRGB(210, 150, 100), Color3.fromRGB(230, 170, 120) },
	Wall = { Color3.fromRGB(170, 90, 70), Color3.fromRGB(140, 70, 55) },
	Crate = { Color3.fromRGB(170, 130, 80) },
	Barrel = { Color3.fromRGB(200, 60, 50) },
	Boulder = { Color3.fromRGB(130, 130, 135) },
}

local function spawnChunk(sourcePart, hitPos)
	if debrisCount >= GameConfig.MAX_DEBRIS then return end
	debrisCount = debrisCount + 1
	local kind = sourcePart:GetAttribute("PropKind") or "Generic"
	local colors = CHUNK_COLORS[kind] or { sourcePart.Color }
	local size = sourcePart.Size / 3
	local chunk = Instance.new("Part")
	chunk.Size = Vector3.new(
		math.max(0.4, size.X * (0.5 + math.random() * 0.7)),
		math.max(0.4, size.Y * (0.5 + math.random() * 0.7)),
		math.max(0.4, size.Z * (0.5 + math.random() * 0.7))
	)
	chunk.Color = colors[math.random(1, #colors)]
	chunk.Material = sourcePart.Material
	chunk.Transparency = math.max(0, sourcePart.Transparency + 0.1)
	chunk.CFrame = sourcePart.CFrame * CFrame.new(
		(math.random() - 0.5) * sourcePart.Size.X,
		(math.random() - 0.5) * sourcePart.Size.Y,
		(math.random() - 0.5) * sourcePart.Size.Z
	)
	chunk.CanCollide = true
	chunk:SetAttribute("DebrisChunk", true)
	chunk.Parent = debrisFolder
	chunk.AssemblyLinearVelocity = ((chunk.Position - hitPos).Unit + Vector3.new(0, 1.2, 0)) * (8 + math.random() * 14)
	chunk.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
	Debris:AddItem(chunk, GameConfig.DEBRIS_LIFETIME)
	task.delay(GameConfig.DEBRIS_LIFETIME, function()
		debrisCount = math.max(0, debrisCount - 1)
	end)
end

function DestructionSystem.init()
	debrisFolder = workspace:FindFirstChild("SpawnedDebris")
	if not debrisFolder then
		debrisFolder = Instance.new("Folder")
		debrisFolder.Name = "SpawnedDebris"
		debrisFolder.Parent = workspace
	end
end

function DestructionSystem.tryDamage(part, damage, hitPos)
	if not part or not part.Parent then return false end
	if not part:GetAttribute("Destructible") then return false end
	local health = part:GetAttribute("Health") or 40
	health = health - damage
	part:SetAttribute("Health", health)
	if health > 0 then
		Util.playSound(part, GameConfig.SOUNDS.impact, 0.4, 1.1)
		return false
	end

	local kind = part:GetAttribute("PropKind") or "Generic"
	local pos = hitPos or part.Position
	local chunks = part:GetAttribute("DebrisChunks") or 8
	local explode = kind == "Barrel"

	Net.event("DamageFX"):FireAllClients({
		position = pos,
		amount = 0,
		kind = "break",
		color = part.Color,
	})

	for i = 1, chunks do
		spawnChunk(part, pos)
	end
	Util.playSound(part, kind == "GlassPane" and GameConfig.SOUNDS.splat or GameConfig.SOUNDS.snap, 0.9, 0.9 + math.random() * 0.3)

	if explode then
		Net.event("WeaponFX"):FireAllClients({ fxType = "explosion", position = pos, radius = 14, color = Color3.fromRGB(255, 140, 60) })
		DestructionSystem.blast(pos, 14, 45)
	end

	local parentModel = part:FindFirstAncestorOfClass("Model")
	part:Destroy()
	return true
end

function DestructionSystem.blast(position, radius, damage)
	for _, part in ipairs(workspace:GetPartBoundsInRadius(position, radius)) do
		if part:GetAttribute("Destructible") then
			local dist = (part.Position - position).Magnitude
			if dist < radius then
				DestructionSystem.tryDamage(part, damage * (1 - dist / radius), position)
			end
		elseif not part.Anchored and not part:GetAttribute("DebrisChunk") then
			local dist = math.max(1, (part.Position - position).Magnitude)
			if dist < radius then
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + ((part.Position - position).Unit + Vector3.new(0, 0.5, 0)) * (40 * (1 - dist / radius))
			end
		end
	end
end

return DestructionSystem
