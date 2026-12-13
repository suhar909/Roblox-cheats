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
local MedicalSystem = require(script.Parent.MedicalSystem)

local ToolSystem = {}

local grabs = {}
local magnetOn = {}

local function getEquippedTool(player)
	local character = player.Character
	if not character then return nil end
	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") and item:GetAttribute("ToolName") then
			return item, item:GetAttribute("ToolName")
		end
	end
	return nil
end

function ToolSystem.equip(player, toolName)
	if not Security.validString(toolName, 40) then return false end
	if not Security.checkRate(player, "equip", 5) then return false end
	if not WeaponConfig.TOOLS[toolName] then return false end
	local character = player.Character
	if not character then return false end

	for _, item in ipairs(character:GetChildren()) do
		if item:IsA("Tool") and (item:GetAttribute("WeaponName") or item:GetAttribute("ToolName")) then
			item:Destroy()
		end
	end
	local tool = ModelBuilder.buildToolItem(toolName)
	tool.Parent = character
	Util.playSound(tool:FindFirstChild("Handle"), GameConfig.SOUNDS.ping, 0.4, 1.2)
	return true
end

local function releaseGrab(player, launch)
	local grab = grabs[player]
	if not grab then return end
	grabs[player] = nil
	if grab.anchor then grab.anchor:Destroy() end
	if grab.constraint then grab.constraint:Destroy() end
	if grab.orientation then grab.orientation:Destroy() end
	local part = grab.part
	if part and part.Parent then
		pcall(function() part:SetNetworkOwnershipAuto() end)
		if launch then
			local char = player.Character
			local look = char and char.PrimaryPart and char.PrimaryPart.CFrame.LookVector or Vector3.new(0, 0, -1)
			part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + look * 90 + Vector3.new(0, 10, 0)
			Util.playSound(part, GameConfig.SOUNDS.swoosh, 0.7, 1)
		end
	end
end

function ToolSystem.grab(player, targetPart, holdPos)
	local tool, toolName = getEquippedTool(player)
	if not toolName or (toolName ~= "Grabber" and toolName ~= "GravityGun" and toolName ~= "Mover") then return end
	if not Security.checkRate(player, "grab", 4) then return end
	if typeof(targetPart) ~= "Instance" or not targetPart:IsA("BasePart") then return end
	if targetPart.Anchored then return end
	local character = player.Character
	if not character or not character.PrimaryPart then return end
	if (targetPart.Position - character.PrimaryPart.Position).Magnitude > 18 then return end

	releaseGrab(player, false)

	local model = targetPart:FindFirstAncestorOfClass("Model")
	local anchor = Instance.new("Part")
	anchor.Name = "GrabAnchor"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Anchored = true
	anchor.CFrame = CFrame.new(targetPart.Position)
	anchor.Parent = character

	local att0 = Instance.new("Attachment")
	att0.Parent = anchor
	local att1 = Instance.new("Attachment")
	att1.Parent = targetPart

	local align = Instance.new("AlignPosition")
	align.Attachment0 = att0
	align.Attachment1 = att1
	align.MaxForce = 60000
	align.MaxVelocity = 60
	align.Responsiveness = 40
	align.Parent = anchor

	local orient = Instance.new("AlignOrientation")
	orient.Attachment0 = att0
	orient.Attachment1 = att1
	orient.MaxTorque = 20000
	orient.Responsiveness = 20
	orient.Parent = anchor

	pcall(function() targetPart:SetNetworkOwner(player) end)

	grabs[player] = { part = targetPart, anchor = anchor, constraint = align, orientation = orient }
	Util.playSound(targetPart, GameConfig.SOUNDS.ping, 0.35, 1.4)
end

function ToolSystem.grabUpdate(player, position)
	local grab = grabs[player]
	if not grab or not grab.anchor then return end
	if not Security.validPosition(position) then return end
	if not Security.checkRate(player, "grabUpdate", 25) then return end
	local character = player.Character
	if not character or not character.PrimaryPart then return end
	if (position - character.PrimaryPart.Position).Magnitude > 30 then return end
	grab.anchor.CFrame = CFrame.new(position)
end

function ToolSystem.release(player, launch)
	local grab = grabs[player]
	if not grab then return end
	releaseGrab(player, launch)
end

local function freezePart(part, frozen)
	if frozen then
		if part:GetAttribute("Frozen") then return end
		part:SetAttribute("Frozen", true)
		part:SetAttribute("_WasAnchored", part.Anchored)
		part.Anchored = true
		part:SetAttribute("_OldColor", part.Color)
		part.Color = Color3.fromRGB(160, 220, 255)
		part.Material = Enum.Material.Ice
		Util.playSound(part, GameConfig.SOUNDS.impact, 0.5, 1.4)
		Net.event("ToolFX"):FireAllClients({ fxType = "freeze", position = part.Position, color = Color3.fromRGB(160, 220, 255) })
	else
		if not part:GetAttribute("Frozen") then return end
		part.Anchored = part:GetAttribute("_WasAnchored") or false
		part.Color = part:GetAttribute("_OldColor") or part.Color
		part:SetAttribute("Frozen", false)
		Util.playSound(part, GameConfig.SOUNDS.snap, 0.4, 1.2)
	end
end

local function hammerSmash(player)
	local character = player.Character
	if not character or not character.PrimaryPart then return end
	if not Security.checkRate(player, "hammer", 2) then return end
	local root = character.PrimaryPart
	local look = root.CFrame.LookVector
	local center = root.Position + look * 5

	Net.event("WeaponFX"):FireAllClients({ fxType = "shockwave", position = center, radius = 10, color = Color3.fromRGB(255, 180, 90) })
	Util.playSound(root, GameConfig.SOUNDS.boom, 0.8, 1.1)

	for _, part in ipairs(workspace:GetPartBoundsInRadius(center, 10)) do
		if not part:IsDescendantOf(character) then
			local dummy = Util.findDummy(part)
			if dummy then
				DamageSystem.applyDamage(dummy, part, 20, root.Position, { knockback = 90, ragdollForce = 50 })
			elseif part:GetAttribute("Destructible") then
				DestructionSystem.tryDamage(part, 60, part.Position)
			elseif not part.Anchored and not part:GetAttribute("DebrisChunk") then
				part.AssemblyLinearVelocity = part.AssemblyLinearVelocity + ((part.Position - center).Unit + Vector3.new(0, 0.8, 0)) * 60
			end
		end
	end
end

function ToolSystem.useTool(player, action, data)
	local tool, toolName = getEquippedTool(player)
	if not toolName then return end
	data = data or {}

	if toolName == "Grabber" or toolName == "GravityGun" or toolName == "Mover" then
		if action == "grab" then
			ToolSystem.grab(player, data.part, data.position)
		elseif action == "release" then
			ToolSystem.release(player, toolName == "GravityGun" and data.launch == true)
		end
	elseif toolName == "Freezer" then
		if action == "activate" and Security.checkRate(player, "freeze", 3) then
			local part = data.part
			if typeof(part) == "Instance" and part:IsA("BasePart") and player.Character and player.Character.PrimaryPart
				and (part.Position - player.Character.PrimaryPart.Position).Magnitude < 60 then
				freezePart(part, not part:GetAttribute("Frozen"))
			end
		end
	elseif toolName == "Hammer" then
		if action == "activate" then
			hammerSmash(player)
		end
	elseif toolName == "Healer" then
		if action == "activate" and Security.checkRate(player, "heal", 2) then
			local model = data.model
			if typeof(model) == "Instance" and model:IsA("Model") then
				MedicalSystem.healTarget(player, model, data.limb)
			end
		end
	elseif toolName == "Scanner" then
		if action == "activate" then
			local model = data.model
			if typeof(model) == "Instance" and model:IsA("Model") then
				Net.event("DummyUpdate"):FireClient(player, {
					model = model,
					data = DamageSystem.getLimbData(model),
				})
			end
		end
	elseif toolName == "MegaMagnet" then
		if action == "toggle" then
			magnetOn[player] = not magnetOn[player]
			Util.playSound(player.Character and player.Character.PrimaryPart, GameConfig.SOUNDS.ping, 0.5, magnetOn[player] and 1.4 or 0.8)
		end
	end
end

local function magnetTick()
	for player, active in pairs(magnetOn) do
		if active then
			local character = player.Character
			local root = character and character.PrimaryPart
			if root then
				if getEquippedTool(player) then
					local count = 0
					for _, part in ipairs(workspace:GetPartBoundsInRadius(root.Position, 28)) do
						if count >= 30 then break end
						if not part.Anchored and not part:GetAttribute("DebrisChunk") and not part:IsDescendantOf(character)
							and not Util.findDummy(part) then
							count = count + 1
							local dir = (root.Position + Vector3.new(0, 4, 0) - part.Position)
							if dir.Magnitude > 4 then
								part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(dir.Unit * 40, 0.3)
							end
						end
					end
				end
			end
		end
	end
end

function ToolSystem.start()
	task.spawn(function()
		while true do
			task.wait(0.12)
			pcall(magnetTick)
		end
	end)
end

function ToolSystem.playerRemoved(player)
	releaseGrab(player, false)
	magnetOn[player] = nil
end

return ToolSystem
