local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local ModelBuilder = require(ReplicatedStorage.Modules.ModelBuilder)
local WeaponConfig = require(ReplicatedStorage.Config.WeaponConfig)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Security = require(script.Parent.Security)
local DamageSystem = require(script.Parent.DamageSystem)
local RagdollSystem = require(script.Parent.RagdollSystem)
local DestructionSystem = require(script.Parent.DestructionSystem)

local WeaponSystem = {}

local cooldowns = {}
local weaponFolder

local function getEquippedWeapon(player)
	local character = player.Character
	if not character then return nil end
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") and item:GetAttribute("WeaponName") then
			return item, item:GetAttribute("WeaponName")
		end
	end
	return nil
end

function WeaponSystem.equip(player, weaponName)
	if not Security.validString(weaponName, 40) then return false end
	if not Security.checkRate(player, "equip", 5) then return false end
	local cfg = WeaponConfig.WEAPONS[weaponName]
	if not cfg then return false end
	local character = player.Character
	if not character then return false end

	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") and (item:GetAttribute("WeaponName") or item:GetAttribute("ToolName")) then
			item:Destroy()
		end
	end
	local tool = ModelBuilder.buildWeaponTool(weaponName)
	tool.Parent = character
	Util.playSound(tool:FindFirstChild("Handle"), GameConfig.SOUNDS.ping, 0.4, 1.2)
	return true
end

local function findTargetModel(part)
	return Util.findDummy(part)
end

local function rayHit(player, cfg, origin, direction, weaponName)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, weaponFolder }
	local exclude = workspace:FindFirstChild("SpawnedDebris")
	if exclude then table.insert(params.FilterDescendantsInstances, exclude) end

	local result = workspace:Raycast(origin, direction * cfg.Range, params)
	local endPoint = result and result.Position or (origin + direction * cfg.Range)

	if result then
		local part = result.Instance
		local dummy = findTargetModel(part)
		if dummy then
			local headMult = cfg.HeadMult or 1
			DamageSystem.applyDamage(dummy, part, cfg.Damage, origin, {
				knockback = cfg.Knockback or 0,
				ragdollForce = cfg.RagdollForce or 50,
				headMult = headMult,
			})
		else
			DestructionSystem.tryDamage(part, cfg.Damage, result.Position)
			if not part.Anchored then
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + direction * ((cfg.Knockback or 10) * 0.2)
			end
		end
	end

	Net.event("WeaponFX"):FireAllClients({
		fxType = cfg.BeamColor and "beam" or "bullet",
		from = origin,
		to = endPoint,
		color = cfg.BeamColor or Color3.fromRGB(255, 220, 150),
		width = weaponName == "Railgun" and 0.6 or 0.15,
	})
	Util.playSound(player.Character and player.Character.PrimaryPart or workspace.Terrain, GameConfig.SOUNDS.swoosh, 0.5, weaponName == "SniperRifle" and 0.8 or 1.2)
	return result
end

local function launchProjectile(player, cfg, origin, direction, weaponName)
	local projectile = Instance.new("Part")
	projectile.Shape = Enum.PartType.Ball
	projectile.Size = Vector3.new(1.2, 1.2, 1.2)
	projectile.Color = cfg.BeamColor or Color3.fromRGB(180, 100, 255)
	projectile.Material = Enum.Material.Neon
	projectile.CanCollide = false
	projectile.CFrame = CFrame.new(origin)
	projectile.Parent = weaponFolder
	projectile.AssemblyLinearVelocity = direction * (cfg.ProjectileSpeed or 140)

	local light = Instance.new("PointLight")
	light.Color = projectile.Color
	light.Range = 12
	light.Parent = projectile

	local traveled = 0
	local step
	step = projectile.Touched:Connect(function(hit)
		if hit:IsDescendantOf(player.Character or projectile) then return end
		step:Disconnect()
		local pos = projectile.Position
		projectile:Destroy()
		Net.event("WeaponFX"):FireAllClients({
			fxType = "explosion",
			position = pos,
			radius = cfg.BlastRadius or 20,
			color = cfg.BeamColor or Color3.fromRGB(180, 100, 255),
		})
		Util.playSound(workspace.Terrain, GameConfig.SOUNDS.boom, 1, 0.9)
		DestructionSystem.blast(pos, cfg.BlastRadius or 20, cfg.Damage)
		DamageSystem.explode(pos, cfg.BlastRadius or 20, cfg.Damage, player)
	end)
	Debris:AddItem(projectile, 4)
end

function WeaponSystem.fire(player, origin, direction)
	local tool, weaponName = getEquippedWeapon(player)
	if not weaponName then return end
	if not Security.checkRate(player, "fire_" .. weaponName, 20) then return end
	local cfg = WeaponConfig.WEAPONS[weaponName]
	if not cfg or cfg.Class == "Melee" then return end
	if not Security.validPosition(origin) or not Security.validPosition(direction, Vector3.zero, 2) then return end

	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not character.PrimaryPart then return end
	if (origin - head.Position).Magnitude > 12 then return end

	local now = os.clock()
	local last = cooldowns[player] or 0
	if now - last < cfg.Cooldown then return end
	cooldowns[player] = now

	local dir = direction.Magnitude > 0 and direction.Unit or Vector3.new(0, 0, -1)
	if cfg.Class == "Launcher" then
		launchProjectile(player, cfg, origin + dir * 2, dir, weaponName)
	else
		rayHit(player, cfg, origin, dir, weaponName)
		if cfg.Pierce then
			local second = rayHit(player, cfg, origin + dir * (cfg.Range * 0.5), dir, weaponName)
		end
	end
end

function WeaponSystem.melee(player)
	local tool, weaponName = getEquippedWeapon(player)
	if not weaponName then return end
	local cfg = WeaponConfig.WEAPONS[weaponName]
	if not cfg or cfg.Class ~= "Melee" then return end
	if not Security.checkRate(player, "melee", 5) then return end

	local now = os.clock()
	local last = cooldowns[player] or 0
	if now - last < cfg.Cooldown then return end
	cooldowns[player] = now

	local character = player.Character
	if not character or not character.PrimaryPart then return end
	local rootPos = character.PrimaryPart.Position
	local look = character.PrimaryPart.CFrame.LookVector
	local center = rootPos + look * (cfg.Range * 0.5)

	local hitParts = workspace:GetPartBoundsInBox(CFrame.new(center, center + look), Vector3.new(cfg.Range, 6, cfg.Range))
	local damaged = {}
	for _, part in ipairs(hitParts) do
		local dummy = findTargetModel(part)
		if dummy and not damaged[dummy] and dummy ~= character then
			damaged[dummy] = true
			DamageSystem.applyDamage(dummy, part, cfg.Damage, rootPos, {
				knockback = cfg.Knockback,
				ragdollForce = cfg.RagdollForce,
			})
		elseif not part.Anchored and not part:GetAttribute("DebrisChunk") then
			part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + look * (cfg.Knockback * 0.15) + Vector3.new(0, 8, 0)
		elseif part:GetAttribute("Destructible") then
			DestructionSystem.tryDamage(part, cfg.Damage, part.Position)
		end
	end

	Net.event("WeaponFX"):FireAllClients({
		fxType = "slash",
		from = center,
		color = cfg.BladeColor or Color3.fromRGB(255, 255, 255),
	})
	Util.playSound(character.PrimaryPart, GameConfig.SOUNDS.swoosh, 0.7, 1.1)
end

function WeaponSystem.getEquippedWeapon(player)
	return getEquippedWeapon(player)
end

function WeaponSystem.init()
	weaponFolder = workspace:FindFirstChild("Projectiles")
	if not weaponFolder then
		weaponFolder = Instance.new("Folder")
		weaponFolder.Name = "Projectiles"
		weaponFolder.Parent = workspace
	end
end

return WeaponSystem
