local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Modules.Net)
local WeaponConfig = require(ReplicatedStorage.Config.WeaponConfig)

local InputController = {}

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local firing = false
local grabbing = false
local grabbedPart = nil
local lastFire = 0

local function currentWeapon()
	local char = player.Character
	if not char then return nil end
	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Tool") and item:GetAttribute("WeaponName") then
			return item, item:GetAttribute("WeaponName")
		end
	end
	return nil
end

local function currentTool()
	local char = player.Character
	if not char then return nil end
	for _, item in ipairs(char:GetChildren()) do
		if item:IsA("Tool") and item:GetAttribute("ToolName") then
			return item, item:GetAttribute("ToolName")
		end
	end
	return nil
end

local function muzzleOrigin()
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local weapon, name = currentWeapon()
	if weapon then
		local handle = weapon:FindFirstChild("Handle")
		local muzzle = handle and handle:FindFirstChild("Muzzle")
		if muzzle then
			return muzzle.WorldPosition
		end
	end
	return head and head.Position or (char and char:GetPivot().Position)
end

local function aimRay()
	local origin = muzzleOrigin()
	local direction = (mouse.Hit.Position - origin)
	if direction.Magnitude < 1 then
		direction = workspace.CurrentCamera.CFrame.LookVector
	end
	return origin, direction.Unit
end

local function fireOnce()
	local weapon, name = currentWeapon()
	if not name then return end
	local cfg = WeaponConfig.WEAPONS[name]
	if not cfg then return end
	local now = os.clock()
	if now - lastFire < cfg.Cooldown * 0.95 then return end
	lastFire = now
	if cfg.Class == "Melee" then
		Net.event("MeleeSwing"):FireServer()
	else
		local origin, direction = aimRay()
		Net.event("FireWeapon"):FireServer(origin, direction)
	end
end

local function targetPartFromMouse()
	local unitRay = workspace.CurrentCamera:ScreenPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local result = workspace:Raycast(unitRay.Origin, unitRay.Direction * 120, params)
	if result then
		return result.Instance, result.Position
	end
	return nil, nil
end

local function hookTool(tool)
	local toolName = tool:GetAttribute("ToolName")
	if not toolName then return end
	tool.Activated:Connect(function()
		if toolName == "Grabber" or toolName == "GravityGun" or toolName == "Mover" then
			local part, pos = targetPartFromMouse()
			if part then
				grabbing = true
				grabbedPart = part
				Net.event("ToolAction"):FireServer("grab", { part = part, position = pos })
			end
		elseif toolName == "MegaMagnet" then
			Net.event("ToolAction"):FireServer("toggle")
		elseif toolName == "Hammer" then
			Net.event("ToolAction"):FireServer("activate")
		else
			local part, pos = targetPartFromMouse()
			Net.event("ToolAction"):FireServer("activate", { part = part, position = pos, model = part and part:FindFirstAncestorOfClass("Model"), limb = part and part:GetAttribute("LimbName") })
		end
	end)
	tool.Deactivated:Connect(function()
		if toolName == "Grabber" or toolName == "GravityGun" or toolName == "Mover" then
			grabbing = false
			grabbedPart = nil
			Net.event("ToolAction"):FireServer("release", { launch = toolName == "GravityGun" and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) })
		end
	end)
	tool.Unequipped:Connect(function()
		if grabbing then
			grabbing = false
			grabbedPart = nil
			Net.event("ToolAction"):FireServer("release", { launch = false })
		end
	end)
end

local function hookCharacter(character)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(hookTool, child)
		end
	end)
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") then
			hookTool(child)
		end
	end
end

function InputController.start()
	if player.Character then
		hookCharacter(player.Character)
	end
	player.CharacterAdded:Connect(hookCharacter)

	mouse.Button1Down:Connect(function()
		local weapon, name = currentWeapon()
		if weapon then
			firing = true
			fireOnce()
		end
	end)
	mouse.Button1Up:Connect(function()
		firing = false
	end)

	RunService.Heartbeat:Connect(function()
		if firing then
			local weapon, name = currentWeapon()
			if weapon then
				local cfg = name and WeaponConfig.WEAPONS[name]
				if cfg and cfg.Auto then
					fireOnce()
				end
			end
		end
		if grabbing and grabbedPart then
			local unitRay = workspace.CurrentCamera:ScreenPointToRay(mouse.X, mouse.Y)
			local hitPos = unitRay.Origin + unitRay.Direction * 14
			Net.event("GrabUpdate"):FireServer(hitPos)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.R then
			Net.event("PhysicsControl"):FireServer("selfRagdoll")
		elseif input.KeyCode == Enum.KeyCode.M then
			require(script.Parent.UIController).toggleMenu()
		elseif input.KeyCode == Enum.KeyCode.F then
			local char = player.Character
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			local seat = humanoid and humanoid.SeatPart
			if seat and seat:IsA("VehicleSeat") then
				local vehicle = seat:FindFirstAncestorOfClass("Model")
				if vehicle and vehicle:GetAttribute("VehicleKind") == "Tank" then
					Net.event("VehicleAction"):FireServer("fire", vehicle, mouse.Hit.Position)
				end
			end
		end
	end)
end

return InputController
