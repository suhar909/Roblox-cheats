local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Net = require(ReplicatedStorage.Modules.Net)
local Util = require(ReplicatedStorage.Modules.Util)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local Security = require(script.Parent.Security)
local DamageSystem = require(script.Parent.DamageSystem)
local DestructionSystem = require(script.Parent.DestructionSystem)

local VehicleSystem = {}

local vehiclesFolder
local VEHICLE_KINDS = { "Car", "MonsterTruck", "Tank", "Plane", "UFO" }

local function part(props, size, cframe, parent)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function addWheel(model, chassis, position, radius, width, steerable, motorized)
	local chassisCF = chassis.CFrame
	local worldPos = chassisCF * position

	local knuckle = part({ Name = "Knuckle", Transparency = 1, CanCollide = false, Size = Vector3.new(0.4, 0.4, 0.4) }, Vector3.new(0.4, 0.4, 0.4), worldPos, model)
	local wheel = part({
		Name = "Wheel", Shape = Enum.PartType.Cylinder,
		Color = Color3.fromRGB(35, 35, 40), Material = Enum.Material.Rubber,
		Size = Vector3.new(width, radius * 2, radius * 2),
	}, Vector3.new(width, radius * 2, radius * 2), worldPos, model)

	local steerAtt0 = Instance.new("Attachment")
	steerAtt0.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	steerAtt0.Parent = chassis
	local steerAtt1 = Instance.new("Attachment")
	steerAtt1.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
	steerAtt1.Parent = knuckle

	if steerable then
		local steer = Instance.new("HingeConstraint")
		steer.Attachment0 = steerAtt0
		steer.Attachment1 = steerAtt1
		steer.ActuatorType = Enum.ActuatorType.ServoMotor
		steer.ServoMaxTorque = 100000
		steer.AngularSpeed = 4
		steer.TargetAngle = 0
		steer.LimitsEnabled = true
		steer.UpperAngle = 32
		steer.LowerAngle = -32
		steer.Name = "SteerHinge"
		steer.Parent = knuckle
	else
		local fixed = Instance.new("WeldConstraint")
		fixed.Part0 = chassis
		fixed.Part1 = knuckle
		fixed.Parent = knuckle
	end

	local spinAtt0 = Instance.new("Attachment")
	spinAtt0.Parent = knuckle
	local spinAtt1 = Instance.new("Attachment")
	spinAtt1.Parent = wheel
	local motor = Instance.new("HingeConstraint")
	motor.Attachment0 = spinAtt0
	motor.Attachment1 = spinAtt1
	motor.ActuatorType = Enum.ActuatorType.Motor
	motor.MotorMaxTorque = 30000
	motor.AngularVelocity = 0
	motor.Name = "WheelMotor"
	motor.Parent = wheel

	return { steer = steerable and steer or nil, motor = motorized and motor or nil, wheel = wheel }
end

local function addSeat(model, chassis, offsetY, name)
	local seat = Instance.new("VehicleSeat")
	seat.Name = name or "DriveSeat"
	seat.Size = Vector3.new(2, 0.5, 2)
	seat.Color = Color3.fromRGB(40, 40, 45)
	seat.Material = Enum.Material.Fabric
	seat.MaxSpeed = 0
	seat.CFrame = chassis.CFrame * CFrame.new(0, offsetY, -1)
	seat.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = chassis
	weld.Part1 = seat
	weld.Parent = seat
	return seat
end

local function wireGroundVehicle(model, chassis, seat, wheels, maxSpeed)
	seat.Changed:Connect(function(prop)
		if prop == "Throttle" then
			local speed = seat.Throttle * maxSpeed
			for _, w in ipairs(wheels) do
				if w.motor then
					w.motor.AngularVelocity = speed
					w.motor.MotorMaxTorque = 30000
				end
			end
		elseif prop == "Steer" then
			for _, w in ipairs(wheels) do
				if w.steer then
					w.steer.TargetAngle = seat.Steer * -28
				end
			end
		end
	end)
end

local function buildCar(model, chassis, kind)
	local wheelRadius = kind == "MonsterTruck" and 2.4 or 1.4
	local wheelWidth = kind == "MonsterTruck" and 2 or 1
	local height = kind == "MonsterTruck" and -1 or -0.4
	local wheels = {}
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			local w = addWheel(model, chassis, Vector3.new(x * 2.6, height, z * 4), wheelRadius, wheelWidth, z == -1, true)
			table.insert(wheels, w)
		end
	end
	local cabin = part({ Name = "Cabin", Color = Color3.fromRGB(60, 65, 75), Material = Enum.Material.Glass, Transparency = 0.3 },
		Vector3.new(4.5, 1.8, 4), chassis.CFrame * CFrame.new(0, 1.7, 0.5), model)
	local seat = addSeat(model, chassis, kind == "MonsterTruck" and 1.5 or 1, "DriveSeat")
	wireGroundVehicle(model, chassis, seat, wheels, kind == "MonsterTruck" and 45 or 35)
end

local function buildTank(model, chassis)
	local tracks = {}
	for _, x in ipairs({ -1, 1 }) do
		local track = part({ Name = "Track", Color = Color3.fromRGB(50, 50, 55), Material = Enum.Material.Rubber },
			Vector3.new(1.6, 1.8, 10), chassis.CFrame * CFrame.new(x * 2.6, -1, 0), model)
	end
	local turret = part({ Name = "Turret", Color = chassis.Color, Material = Enum.Material.Metal },
		Vector3.new(4, 1.6, 5), chassis.CFrame * CFrame.new(0, 1.4, 0), model)
	local turretAtt0 = Instance.new("Attachment")
	turretAtt0.CFrame = CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90))
	turretAtt0.Parent = chassis
	local turretAtt1 = Instance.new("Attachment")
	turretAtt1.CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
	turretAtt1.Parent = turret
	local yaw = Instance.new("HingeConstraint")
	yaw.Attachment0 = turretAtt0
	yaw.Attachment1 = turretAtt1
	yaw.ActuatorType = Enum.ActuatorType.ServoMotor
	yaw.ServoMaxTorque = 200000
	yaw.AngularSpeed = 2
	yaw.TargetAngle = 0
	yaw.Parent = turret

	local barrel = part({ Name = "Barrel", Color = Color3.fromRGB(70, 75, 65), Material = Enum.Material.Metal },
		Vector3.new(0.8, 0.8, 7), turret.CFrame * CFrame.new(0, 0.4, -5), model)
	local barrelWeld = Instance.new("WeldConstraint")
	barrelWeld.Part0 = turret
	barrelWeld.Part1 = barrel
	barrelWeld.Parent = barrel
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.CFrame = CFrame.new(0, 0, -3.5)
	muzzle.Parent = barrel

	local seat = addSeat(model, chassis, 1, "DriveSeat")

	local thrustAtt = Instance.new("Attachment")
	thrustAtt.Parent = chassis
	local thrust = Instance.new("VectorForce")
	thrust.Attachment0 = thrustAtt
	thrust.RelativeTo = Enum.ActuatorRelativeTo.World
	thrust.Force = Vector3.zero
	thrust.Name = "ThrustForce"
	thrust.Parent = chassis

	seat.Changed:Connect(function(prop)
		if prop == "Throttle" then
			thrust.Force = chassis.CFrame.LookVector * seat.Throttle * chassis.AssemblyMass * 40
		elseif prop == "Steer" then
			thrust.Force = thrust.Force
			yaw.TargetAngle = seat.Steer * -45
		end
	end)
	model:SetAttribute("TankSeat", true)
	return { turret = turret, barrel = barrel, muzzle = muzzle, yaw = yaw }
end

local function buildFlying(model, chassis, kind)
	local seat = addSeat(model, chassis, kind == "UFO" and 1.5 or 1.2, "DriveSeat")
	if kind == "Plane" then
		local wing = part({ Name = "Wing", Color = Color3.fromRGB(230, 230, 235), Material = Enum.Material.Metal },
			Vector3.new(16, 0.4, 3), chassis.CFrame * CFrame.new(0, 0.6, 0), model)
		local tail = part({ Name = "Tail", Color = Color3.fromRGB(230, 230, 235), Material = Enum.Material.Metal },
			Vector3.new(0.4, 3, 2), chassis.CFrame * CFrame.new(0, 1.5, 4.5), model)
	end
	if kind == "UFO" then
		local dome = part({ Name = "Dome", Shape = Enum.PartType.Ball, Color = Color3.fromRGB(140, 240, 200), Material = Enum.Material.Glass, Transparency = 0.35 },
			Vector3.new(5, 5, 5), chassis.CFrame * CFrame.new(0, 1.5, 0), model)
		local ring = part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(140, 240, 200), Material = Enum.Material.Neon, CanCollide = false },
			Vector3.new(0.4, 7.5, 7.5), chassis.CFrame * CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, math.rad(90)), model)
	end

	local att0 = Instance.new("Attachment")
	att0.Parent = chassis
	local thrust = Instance.new("VectorForce")
	thrust.Attachment0 = att0
	thrust.RelativeTo = Enum.ActuatorRelativeTo.World
	thrust.Force = Vector3.zero
	thrust.Name = "ThrustForce"
	thrust.Parent = chassis
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = att0
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.Force = Vector3.zero
	lift.Name = "LiftForce"
	lift.Parent = chassis

	local orientAtt = Instance.new("Attachment")
	orientAtt.Parent = chassis
	local orient = Instance.new("AlignOrientation")
	orient.Attachment0 = orientAtt
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.MaxTorque = 200000
	orient.Responsiveness = 12
	orient.CFrame = chassis.CFrame.Rotation
	orient.Parent = chassis

	local state = { yaw = chassis.CFrame.Rotation }
	seat.Changed:Connect(function(prop)
		if prop == "Throttle" then
			state.throttle = seat.Throttle
		elseif prop == "Steer" then
			state.steer = seat.Steer
		end
	end)

	local hoverHeight = kind == "UFO" and 22 or 12
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not chassis.Parent then
			conn:Disconnect()
			return
		end
		local occupied = seat.Occupant ~= nil
		if not occupied then
			thrust.Force = Vector3.zero
			lift.Force = Vector3.new(0, chassis.AssemblyMass * workspace.Gravity * (kind == "UFO" and 1 or 0), 0)
			if kind == "UFO" then
				local targetY = hoverHeight
				local heightError = targetY - chassis.Position.Y
				lift.Force = Vector3.new(0, chassis.AssemblyMass * (workspace.Gravity + math.clamp(heightError, -10, 10) * 8), 0)
			end
			return
		end
		local yaw = state.yaw
		if state.steer and state.steer ~= 0 then
			yaw = yaw * CFrame.Angles(0, -state.steer * 0.02, 0)
			state.yaw = yaw
		end
		orient.CFrame = yaw
		local look = yaw.LookVector
		local speed = (state.throttle or 0) * (kind == "Plane" and 90 or 40)
		thrust.Force = look * speed * chassis.AssemblyMass
		if kind == "UFO" then
			local heightError = hoverHeight - chassis.Position.Y
			lift.Force = Vector3.new(0, chassis.AssemblyMass * (workspace.Gravity + math.clamp(heightError, -15, 15) * 6), 0)
		else
			local airborne = chassis.Position.Y > 6
			local speedNow = chassis.AssemblyLinearVelocity.Magnitude
			lift.Force = Vector3.new(0, chassis.AssemblyMass * workspace.Gravity * (airborne and math.clamp(speedNow / 40, 0.2, 1.1) or 0), 0)
		end
	end)
	return { state = state }
end

local function buildVehicle(kind, position)
	if not table.find(VEHICLE_KINDS, kind) then return nil end
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("IsVehicle", true)
	model:SetAttribute("VehicleKind", kind)

	local bodySize = kind == "MonsterTruck" and Vector3.new(7, 2, 12) or Vector3.new(6, 1.6, 11)
	local color = kind == "UFO" and Color3.fromRGB(160, 170, 190) or (kind == "Tank" and Color3.fromRGB(90, 110, 70) or Color3.fromRGB(220, 70, 70))
	local chassis = part({ Name = "Chassis", Color = color, Material = Enum.Material.Metal }, bodySize, CFrame.new(position + Vector3.new(0, 4, 0)), model)
	model.PrimaryPart = chassis

	if kind == "Car" or kind == "MonsterTruck" then
		buildCar(model, chassis, kind)
	elseif kind == "Tank" then
		buildTank(model, chassis)
	elseif kind == "Plane" or kind == "UFO" then
		buildFlying(model, chassis, kind)
	end
	return model
end

function VehicleSystem.spawn(player, kind, position)
	if not Security.checkRate(player, "vehicle", 1) then return nil end
	if not table.find(VEHICLE_KINDS, kind) then return nil end
	if typeof(position) ~= "Vector3" then return nil end
	local character = player.Character
	local origin = character and character:GetPivot().Position
	if not origin or (position - origin).Magnitude > 100 then return nil end

	local model = buildVehicle(kind, position)
	if not model then return nil end
	model.Parent = vehiclesFolder
	Util.playSound(model.PrimaryPart, GameConfig.SOUNDS.ping, 0.5, 0.9)
	return model
end

function VehicleSystem.fire(player, vehicle, targetPos)
	if typeof(vehicle) ~= "Instance" or not vehicle:IsA("Model") then return end
	if vehicle:GetAttribute("VehicleKind") ~= "Tank" then return end
	if not Security.checkRate(player, "tankFire", 1) then return end
	if typeof(targetPos) ~= "Vector3" then return end
	local character = player.Character
	if not character or not character.PrimaryPart then return end
	if (targetPos - character.PrimaryPart.Position).Magnitude > 400 then return end

	local barrel = vehicle:FindFirstChild("Barrel")
	local muzzle = barrel and barrel:FindFirstChild("Muzzle")
	if not muzzle then return end
	local origin = muzzle.WorldPosition
	local dir = (targetPos - origin).Unit

	local shell = Instance.new("Part")
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.new(1, 1, 1)
	shell.Color = Color3.fromRGB(60, 60, 60)
	shell.Material = Enum.Material.Metal
	shell.CanCollide = false
	shell.CFrame = CFrame.new(origin)
	shell.Parent = vehiclesFolder
	shell.AssemblyLinearVelocity = dir * 180
	Debris:AddItem(shell, 5)

	local hit
	hit = shell.Touched:Connect(function(part)
		if part:IsDescendantOf(vehicle) then return end
		hit:Disconnect()
		local pos = shell.Position
		shell:Destroy()
		Net.event("WeaponFX"):FireAllClients({ fxType = "explosion", position = pos, radius = 16, color = Color3.fromRGB(255, 150, 70) })
		Util.playSound(workspace.Terrain, GameConfig.SOUNDS.boom, 1, 0.8)
		DestructionSystem.blast(pos, 16, 70)
		DamageSystem.explode(pos, 16, 70)
	end)
	Util.playSound(workspace.Terrain, GameConfig.SOUNDS.boom, 1, 1.2)
end

function VehicleSystem.init()
	vehiclesFolder = workspace:FindFirstChild("Vehicles")
	if not vehiclesFolder then
		vehiclesFolder = Instance.new("Folder")
		vehiclesFolder.Name = "Vehicles"
		vehiclesFolder.Parent = workspace
	end
end

function VehicleSystem.clearAll()
	vehiclesFolder:ClearAllChildren()
end

VehicleSystem.VEHICLE_KINDS = VEHICLE_KINDS

return VehicleSystem
