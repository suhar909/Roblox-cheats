local PhysicsService = game:GetService("PhysicsService")

local RagdollUtil = {}

local GROUP_DUMMY = "RagdollDummies"
local groupsReady = false

local function ensureGroups()
	if groupsReady then return end
	local ok = pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP_DUMMY)
	end)
	if not ok then
		pcall(function()
			PhysicsService:CollisionGroupSetCollidable(GROUP_DUMMY, GROUP_DUMMY, false)
		end)
	end
	groupsReady = true
end

function RagdollUtil.applyDummyCollision(model)
	ensureGroups()
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			pcall(function() part.CollisionGroup = GROUP_DUMMY end)
		end
	end
end

local function makeSocketAt(motor)
	local a0 = Instance.new("Attachment")
	a0.Name = "RagdollA0"
	a0.CFrame = motor.C0
	a0.Parent = motor.Part0
	local a1 = Instance.new("Attachment")
	a1.Name = "RagdollA1"
	a1.CFrame = motor.C1
	a1.Parent = motor.Part1
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket_" .. motor.Name
	socket.Attachment0 = a0
	socket.Attachment1 = a1
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true
	socket.UpperAngle = 60
	socket.TwistLowerAngle = -30
	socket.TwistUpperAngle = 30
	socket.MaxFrictionTorque = 6
	socket.Restitution = 0
	socket.Parent = motor.Part0
	return socket, a0, a1
end

local function relaxSocket(socket, motorName)
	local loose = 90
	if motorName:find("Elbow") or motorName:find("Knee") then
		socket.UpperAngle = 100
		socket.TwistLowerAngle = -10
		socket.TwistUpperAngle = 10
	else
		socket.UpperAngle = loose
	end
end

function RagdollUtil.ragdoll(model)
	if not model then return end
	if model:GetAttribute("Ragdolled") then return end
	model:SetAttribute("Ragdolled", true)

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.RequiresNeck = false
		humanoid.BreakJointsOnDeath = false
		humanoid.AutoRotate = false
		humanoid.PlatformStand = true
		pcall(function()
			humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		end)
	end

	local record = { sockets = {}, motors = {} }
	for _, motor in ipairs(model:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Part0 and motor.Part1 then
			local socket, a0, a1 = makeSocketAt(motor)
			relaxSocket(socket, motor.Name)
			record.sockets[motor] = { socket = socket, a0 = a0, a1 = a1 }
			motor.Enabled = false
			record.motors[motor.Name] = motor
		end
	end

	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CanCollide = false
	end
	model:SetAttribute("_ragdollRecord", true)
	return record
end

function RagdollUtil.unragdoll(model)
	if not model then return end
	if not model:GetAttribute("Ragdolled") then return end
	model:SetAttribute("Ragdolled", false)

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("Motor6D") then
			desc.Enabled = true
		elseif (desc.Name == "RagdollA0" or desc.Name == "RagdollA1") and desc:IsA("Attachment") then
			desc:Destroy()
		elseif desc:IsA("BallSocketConstraint") and desc.Name:sub(1, 14) == "RagdollSocket_" then
			desc:Destroy()
		end
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CanCollide = false
	end
	if humanoid and humanoid.Health > 0 then
		humanoid.PlatformStand = false
		humanoid.AutoRotate = true
		pcall(function()
			humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
	end
end

function RagdollUtil.setLimbLimp(model, limbName, limp)
	local motor = model:FindFirstChild(limp and ("Motor_" .. limbName) or limbName, true)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("Motor6D") and (desc.Part1 and desc.Part1.Name == limbName) then
			if limp then
				local socket, a0, a1 = makeSocketAt(desc)
				socket.UpperAngle = 100
				socket.TwistLowerAngle = -60
				socket.TwistUpperAngle = 60
				desc.Enabled = false
			else
				for _, sub in ipairs(desc.Part0:GetChildren()) do
					if sub:IsA("BallSocketConstraint") and sub.Name == "RagdollSocket_" .. desc.Name then
						sub:Destroy()
					end
				end
				desc.Enabled = true
			end
		end
	end
end

function RagdollUtil.detachLimb(model, limbName)
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("Motor6D") and desc.Part1 and desc.Part1.Name == limbName then
			for _, sub in ipairs(desc.Part0:GetChildren()) do
				if sub:IsA("BallSocketConstraint") and sub.Name == "RagdollSocket_" .. desc.Name then
					sub:Destroy()
				end
			end
			for _, sub in ipairs(desc.Part1:GetChildren()) do
				if sub:IsA("BallSocketConstraint") and sub.Name:sub(1, 14) == "RagdollSocket_" then
					sub:Destroy()
				end
			end
			desc:Destroy()
			break
		end
	end
	local limb = model:FindFirstChild(limbName, true)
	if limb then
		limb.CanCollide = true
		model:SetAttribute("Detached_" .. limbName, true)
	end
end

function RagdollUtil.reattachLimb(model, limbName, c0, c1, part0Name)
	local limb = model:FindFirstChild(limbName, true)
	local part0 = model:FindFirstChild(part0Name, true)
	if not limb or not part0 then return false end
	if not model:FindFirstChild("Motor_" .. limbName, true) then
		local motor = Instance.new("Motor6D")
		motor.Name = "Motor_" .. limbName
		motor.Part0 = part0
		motor.Part1 = limb
		motor.C0 = c0
		motor.C1 = c1
		motor.Parent = part0
	end
	model:SetAttribute("Detached_" .. limbName, false)
	return true
end

return RagdollUtil
