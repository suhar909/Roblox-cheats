local RagdollUtil = require(script.Parent.RagdollUtil)
local WeaponConfig = require(game:GetService("ReplicatedStorage").Config.WeaponConfig)
local NPCConfig = require(game:GetService("ReplicatedStorage").Config.NPCConfig)

local ModelBuilder = {}

local function part(props, parent)
	local p = Instance.new("Part")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = true
	p.Anchored = false
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function weldTo(root, p)
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = p
	w.Parent = p
end

---------------------------------------------------------------------
-- DUMMY RIG (R15-style custom rig, fully physical)
---------------------------------------------------------------------

local DUMMY_LIMBS = {
	{ name = "Head", size = Vector3.new(1.2, 1.2, 1.2), offset = Vector3.new(0, 2.2, 0), color = "HeadColor", mesh = "Head", collide = true },
	{ name = "UpperTorso", size = Vector3.new(2, 1.6, 1), offset = Vector3.new(0, 0.8, 0), color = "ShirtColor", collide = true },
	{ name = "LowerTorso", size = Vector3.new(2, 1.4, 1), offset = Vector3.new(0, -0.7, 0), color = "ShirtColor", collide = true },
	{ name = "LeftUpperArm", size = Vector3.new(1, 1.2, 1), offset = Vector3.new(-1.5, 0.6, 0), color = "BodyColor" },
	{ name = "LeftLowerArm", size = Vector3.new(1, 1.3, 1), offset = Vector3.new(-1.5, -0.65, 0), color = "BodyColor" },
	{ name = "LeftHand", size = Vector3.new(0.9, 0.5, 0.9), offset = Vector3.new(-1.5, -1.55, 0), color = "BodyColor" },
	{ name = "RightUpperArm", size = Vector3.new(1, 1.2, 1), offset = Vector3.new(1.5, 0.6, 0), color = "BodyColor" },
	{ name = "RightLowerArm", size = Vector3.new(1, 1.3, 1), offset = Vector3.new(1.5, -0.65, 0), color = "BodyColor" },
	{ name = "RightHand", size = Vector3.new(0.9, 0.5, 0.9), offset = Vector3.new(1.5, -1.55, 0), color = "BodyColor" },
	{ name = "LeftUpperLeg", size = Vector3.new(1, 1.4, 1), offset = Vector3.new(-0.5, -2.1, 0), color = "LegColor" },
	{ name = "LeftLowerLeg", size = Vector3.new(1, 1.3, 1), offset = Vector3.new(-0.5, -3.45, 0), color = "LegColor" },
	{ name = "LeftFoot", size = Vector3.new(1, 0.4, 1.4), offset = Vector3.new(-0.5, -4.3, 0.2), color = "LegColor", collide = true },
	{ name = "RightUpperLeg", size = Vector3.new(1, 1.4, 1), offset = Vector3.new(0.5, -2.1, 0), color = "LegColor" },
	{ name = "RightLowerLeg", size = Vector3.new(1, 1.3, 1), offset = Vector3.new(0.5, -3.45, 0), color = "LegColor" },
	{ name = "RightFoot", size = Vector3.new(1, 0.4, 1.4), offset = Vector3.new(0.5, -4.3, 0.2), color = "LegColor", collide = true },
}

local DUMMY_MOTORS = {
	{ name = "RootJoint", p0 = "HumanoidRootPart", p1 = "LowerTorso", c0 = Vector3.new(0, 0, 0), c1 = Vector3.new(0, -0.7, 0), limits = { 20, -10, 10 } },
	{ name = "Waist", p0 = "LowerTorso", p1 = "UpperTorso", c0 = Vector3.new(0, 0.7, 0), c1 = Vector3.new(0, 0.1, 0), limits = { 30, -25, 25 } },
	{ name = "Neck", p0 = "UpperTorso", p1 = "Head", c0 = Vector3.new(0, 0.8, 0), c1 = Vector3.new(0, 0.6, 0), limits = { 45, -45, 45 } },
	{ name = "LeftShoulder", p0 = "UpperTorso", p1 = "LeftUpperArm", c0 = Vector3.new(-1.5, 0.4, 0), c1 = Vector3.new(0, -0.6, 0), limits = { 100, -45, 45 } },
	{ name = "RightShoulder", p0 = "UpperTorso", p1 = "RightUpperArm", c0 = Vector3.new(1.5, 0.4, 0), c1 = Vector3.new(0, -0.6, 0), limits = { 100, -45, 45 } },
	{ name = "LeftElbow", p0 = "LeftUpperArm", p1 = "LeftLowerArm", c0 = Vector3.new(0, -0.6, 0), c1 = Vector3.new(0, -0.65, 0), limits = { 110, -10, 10 } },
	{ name = "RightElbow", p0 = "RightUpperArm", p1 = "RightLowerArm", c0 = Vector3.new(0, -0.6, 0), c1 = Vector3.new(0, -0.65, 0), limits = { 110, -10, 10 } },
	{ name = "LeftWrist", p0 = "LeftLowerArm", p1 = "LeftHand", c0 = Vector3.new(0, -0.65, 0), c1 = Vector3.new(0, -0.25, 0), limits = { 40, -30, 30 } },
	{ name = "RightWrist", p0 = "RightLowerArm", p1 = "RightHand", c0 = Vector3.new(0, -0.65, 0), c1 = Vector3.new(0, -0.25, 0), limits = { 40, -30, 30 } },
	{ name = "LeftHip", p0 = "LowerTorso", p1 = "LeftUpperLeg", c0 = Vector3.new(-0.5, -0.7, 0), c1 = Vector3.new(0, -0.7, 0), limits = { 90, -30, 30 } },
	{ name = "RightHip", p0 = "LowerTorso", p1 = "RightUpperLeg", c0 = Vector3.new(0.5, -0.7, 0), c1 = Vector3.new(0, -0.7, 0), limits = { 90, -30, 30 } },
	{ name = "LeftKnee", p0 = "LeftUpperLeg", p1 = "LeftLowerLeg", c0 = Vector3.new(0, -0.7, 0), c1 = Vector3.new(0, -0.65, 0), limits = { 110, -10, 10 } },
	{ name = "RightKnee", p0 = "RightUpperLeg", p1 = "RightLowerLeg", c0 = Vector3.new(0, -0.7, 0), c1 = Vector3.new(0, -0.65, 0), limits = { 110, -10, 10 } },
	{ name = "LeftAnkle", p0 = "LeftLowerLeg", p1 = "LeftFoot", c0 = Vector3.new(0, -0.65, 0), c1 = Vector3.new(0, -0.2, 0.2), limits = { 30, -25, 25 } },
	{ name = "RightAnkle", p0 = "RightLowerLeg", p1 = "RightFoot", c0 = Vector3.new(0, -0.65, 0), c1 = Vector3.new(0, -0.2, 0.2), limits = { 30, -25, 25 } },
}

function ModelBuilder.buildDummy(cfg, position)
	cfg = cfg or {}
	local s = cfg.Scale or 1
	local model = Instance.new("Model")
	model.Name = cfg.Name or "Dummy"
	model:SetAttribute("IsDummy", true)
	model:SetAttribute("DummyType", cfg.TypeId or "Classic")
	model:SetAttribute("MaxLimbHealth", 60 * s)

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = cfg.Health or 100
	humanoid.Health = humanoid.MaxHealth
	humanoid.WalkSpeed = cfg.WalkSpeed or 0
	humanoid.JumpPower = 0
	humanoid.HipHeight = 3.5 * s
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.AutoRotate = cfg.WalkSpeed and cfg.WalkSpeed > 0 or false
	humanoid.NameDisplayDistance = 60
	humanoid.DisplayName = model.Name
	humanoid.Parent = model

	local hrp = part({
		Name = "HumanoidRootPart", Size = Vector3.new(2, 2, 1) * s,
		Transparency = 1, CanCollide = false, Material = Enum.Material.SmoothPlastic,
	}, model)
	hrp.CFrame = CFrame.new(position + Vector3.new(0, 4.5 * s + 1, 0))
	model.PrimaryPart = hrp

	local colors = {
		BodyColor = cfg.BodyColor or Color3.fromRGB(235, 200, 160),
		ShirtColor = cfg.ShirtColor or Color3.fromRGB(120, 170, 255),
		HeadColor = cfg.HeadColor or cfg.BodyColor or Color3.fromRGB(235, 200, 160),
		LegColor = cfg.LegColor or Color3.fromRGB(90, 100, 130),
	}
	local material = cfg.Metal and Enum.Material.Metal or Enum.Material.SmoothPlastic

	for _, def in ipairs(DUMMY_LIMBS) do
		local limb = part({
			Name = def.name,
			Size = def.size * s,
			Color = colors[def.color] or colors.BodyColor,
			Material = material,
			CanCollide = def.collide == true,
		}, model)
		limb:SetAttribute("LimbName", def.name)
		limb.CFrame = hrp.CFrame * CFrame.new(def.offset * s)
		if def.mesh == "Head" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Head
			mesh.Parent = limb
			local face = Instance.new("Decal")
			face.Texture = "rbxasset://textures/face.png"
			face.Face = Enum.NormalId.Front
			face.Parent = limb
		end
	end

	for _, def in ipairs(DUMMY_MOTORS) do
		local motor = Instance.new("Motor6D")
		motor.Name = def.name
		motor.Part0 = model:FindFirstChild(def.p0)
		motor.Part1 = model:FindFirstChild(def.p1)
		motor.C0 = CFrame.new(def.c0 * s)
		motor.C1 = CFrame.new(def.c1 * s)
		motor.Parent = motor.Part0
		model:SetAttribute("MotorC0_" .. def.name, def.c0 * s)
		model:SetAttribute("MotorC1_" .. def.name, def.c1 * s)
	end

	RagdollUtil.applyDummyCollision(model)
	model:SetAttribute("DummyHeight", 4.5 * s)
	return model
end

---------------------------------------------------------------------
-- CREATURES (stylized blocky models welded to a moving root)
---------------------------------------------------------------------

function ModelBuilder.buildCreature(kind, position)
	local cfg = NPCConfig.CREATURES[kind]
	local model = Instance.new("Model")
	model.Name = cfg.Name
	model:SetAttribute("IsDummy", true)
	model:SetAttribute("IsCreature", true)
	model:SetAttribute("CreatureKind", kind)
	model:SetAttribute("CreatureDamage", cfg.Damage)

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = cfg.Health
	humanoid.Health = cfg.Health
	humanoid.WalkSpeed = cfg.Speed
	humanoid.HipHeight = kind == "Shark" and 1.2 or (kind == "Trex" and 6 or 2.5)
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.NameDisplayDistance = 60
	humanoid.Parent = model

	local scale = kind == "Trex" and 2.4 or (kind == "Dragon" and 2 or (kind == "RobotSpider" and 1.2 or 1.4))
	local hrp = part({
		Name = "HumanoidRootPart", Size = Vector3.new(2, 2, 4) * scale,
		Transparency = 1, CanCollide = false,
	}, model)
	hrp.CFrame = CFrame.new(position + Vector3.new(0, 5, 0))
	model.PrimaryPart = hrp

	local body = part({
		Name = "Body", Size = Vector3.new(2.4, 2, 4.5) * scale,
		Color = cfg.Color, Material = Enum.Material.SmoothPlastic,
	}, model)
	body.CFrame = hrp.CFrame
	weldTo(hrp, body)

	local belly = part({
		Name = "Belly", Size = Vector3.new(2, 0.8, 4) * scale, Color = cfg.BellyColor,
		CanCollide = false, Material = Enum.Material.SmoothPlastic,
	}, model)
	belly.CFrame = hrp.CFrame * CFrame.new(0, -1.2 * scale, 0)
	weldTo(body, belly)

	local head = part({
		Name = "Head", Size = Vector3.new(1.6, 1.6, 2.2) * scale, Color = cfg.Color,
		Material = Enum.Material.SmoothPlastic, CanCollide = true,
	}, model)
	head.CFrame = hrp.CFrame * CFrame.new(0, 1.2 * scale, -2.8 * scale)
	weldTo(body, head)

	local eyeColor = kind == "RobotSpider" and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(20, 20, 20)
	for _, side in ipairs({ -1, 1 }) do
		local eye = part({
			Name = "Eye", Size = Vector3.new(0.35, 0.35, 0.35) * scale, Color = eyeColor,
			Material = Enum.Material.Neon, CanCollide = false,
		}, model)
		eye.CFrame = head.CFrame * CFrame.new(0.5 * side * scale, 0.3 * scale, -1.1 * scale)
		weldTo(head, eye)
	end

	if kind == "Shark" then
		local fin = part({ Name = "Fin", Size = Vector3.new(0.3, 1.4, 1.4) * scale, Color = cfg.Color, CanCollide = false }, model)
		fin.CFrame = hrp.CFrame * CFrame.new(0, 1.8 * scale, 0.5 * scale)
		weldTo(body, fin)
		local tail = part({ Name = "Tail", Size = Vector3.new(0.4, 2, 1.6) * scale, Color = cfg.Color, CanCollide = false }, model)
		tail.CFrame = hrp.CFrame * CFrame.new(0, 0.8 * scale, 3 * scale)
		weldTo(body, tail)
	elseif kind == "Trex" then
		local jaw = part({ Name = "Jaw", Size = Vector3.new(1.4, 0.5, 2) * scale, Color = cfg.BellyColor, CanCollide = false }, model)
		jaw.CFrame = head.CFrame * CFrame.new(0, -1 * scale, -0.4 * scale)
		weldTo(head, jaw)
		local tail = part({ Name = "Tail", Size = Vector3.new(1, 1.2, 4) * scale, Color = cfg.Color, CanCollide = false }, model)
		tail.CFrame = hrp.CFrame * CFrame.new(0, 0.5 * scale, 4 * scale) * CFrame.Angles(0.15, 0, 0)
		weldTo(body, tail)
		for _, side in ipairs({ -1, 1 }) do
			local leg = part({ Name = "Leg", Size = Vector3.new(0.9, 3, 1.2) * scale, Color = cfg.Color }, model)
			leg.CFrame = hrp.CFrame * CFrame.new(1 * side * scale, -2.2 * scale, -0.8 * scale)
			weldTo(body, leg)
		end
		for _, side in ipairs({ -1, 1 }) do
			local arm = part({ Name = "Arm", Size = Vector3.new(0.5, 1.6, 0.5) * scale, Color = cfg.Color, CanCollide = false }, model)
			arm.CFrame = hrp.CFrame * CFrame.new(1.4 * side * scale, 0.2 * scale, -1.6 * scale)
			weldTo(body, arm)
		end
	elseif kind == "Dragon" then
		for _, side in ipairs({ -1, 1 }) do
			local wing = part({ Name = "Wing", Size = Vector3.new(4.5, 0.3, 2.5) * scale, Color = cfg.BellyColor, CanCollide = false }, model)
			wing.CFrame = hrp.CFrame * CFrame.new(3.2 * side * scale, 1.2 * scale, 0.3 * scale) * CFrame.Angles(0, 0, math.rad(18 * side))
			weldTo(body, wing)
		end
		local tail = part({ Name = "Tail", Size = Vector3.new(0.8, 0.8, 4.5) * scale, Color = cfg.Color, CanCollide = false }, model)
		tail.CFrame = hrp.CFrame * CFrame.new(0, 0, 4 * scale) * CFrame.Angles(0.12, 0, 0)
		weldTo(body, tail)
	elseif kind == "Lion" then
		local mane = part({ Name = "Mane", Size = Vector3.new(2.4, 2.2, 1) * scale, Color = Color3.fromRGB(150, 100, 50), CanCollide = false }, model)
		mane.CFrame = head.CFrame * CFrame.new(0, 0, 0.9 * scale)
		weldTo(head, mane)
		for _, x in ipairs({ -1, 1 }) do
			for _, z in ipairs({ -1, 1 }) do
				local leg = part({ Name = "Leg", Size = Vector3.new(0.6, 1.8, 0.6) * scale, Color = cfg.BellyColor }, model)
				leg.CFrame = hrp.CFrame * CFrame.new(0.9 * x * scale, -1.6 * scale, 1.4 * z * scale)
				weldTo(body, leg)
			end
		end
		local tail = part({ Name = "Tail", Size = Vector3.new(0.3, 0.3, 2) * scale, Color = cfg.BellyColor, CanCollide = false }, model)
		tail.CFrame = hrp.CFrame * CFrame.new(0, 1 * scale, 3 * scale)
		weldTo(body, tail)
	elseif kind == "RobotSpider" then
		for _, x in ipairs({ -1, 1 }) do
			for i = 1, 4 do
				local leg = part({ Name = "Leg", Size = Vector3.new(2.2, 0.35, 0.35), Color = cfg.BellyColor, CanCollide = false }, model)
				leg.CFrame = hrp.CFrame * CFrame.new(1.8 * x, -0.8, (i - 2.5) * 0.8) * CFrame.Angles(0, 0, math.rad(-35 * x))
				weldTo(body, leg)
			end
		end
	end

	RagdollUtil.applyDummyCollision(model)
	return model
end

---------------------------------------------------------------------
-- WEAPON MODELS
---------------------------------------------------------------------

function ModelBuilder.buildWeaponTool(name)
	local cfg = WeaponConfig.WEAPONS[name]
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool:SetAttribute("WeaponName", name)
	tool.ToolTip = cfg.Desc
	tool.Grip = CFrame.new(0, -0.3, 0.4)

	local model = Instance.new("Model")
	model.Name = name .. "Model"

	local handle = part({
		Name = "Handle", Size = Vector3.new(0.4, 0.9, 0.4),
		Color = cfg.BodyColor, Material = Enum.Material.Metal, CanCollide = false, Massless = true,
	}, model)
	model.PrimaryPart = handle

	if cfg.Class == "Melee" then
		local blade = part({
			Name = "Blade", Size = Vector3.new(0.25, 3.2, 0.6),
			Color = cfg.BladeColor, Material = Enum.Material.Neon, CanCollide = false, Massless = true,
		}, model)
		blade.CFrame = handle.CFrame * CFrame.new(0, 2, 0)
		weldTo(handle, blade)
		local guard = part({
			Name = "Guard", Size = Vector3.new(1, 0.25, 0.7),
			Color = cfg.AccentColor, Material = Enum.Material.Metal, CanCollide = false, Massless = true,
		}, model)
		guard.CFrame = handle.CFrame * CFrame.new(0, 0.55, 0)
		weldTo(handle, guard)
		if name == "PlasmaSword" then
			local light = Instance.new("PointLight")
			light.Color = cfg.BladeColor
			light.Range = 8
			light.Brightness = 1.5
			light.Parent = blade
		end
	else
		local body = part({
			Name = "Body", Size = Vector3.new(0.45, 0.7, 2.2),
			Color = cfg.BodyColor, Material = Enum.Material.Metal, CanCollide = false, Massless = true,
		}, model)
		body.CFrame = handle.CFrame * CFrame.new(0, 0.55, -0.7)
		weldTo(handle, body)
		local barrel = part({
			Name = "Barrel", Size = Vector3.new(0.22, 0.22, 1.2),
			Color = cfg.AccentColor, Material = Enum.Material.Metal, CanCollide = false, Massless = true,
		}, model)
		barrel.CFrame = body.CFrame * CFrame.new(0, 0.05, -1.6)
		weldTo(body, barrel)
		if cfg.Class == "Launcher" then
			barrel.Size = Vector3.new(0.6, 0.6, 1.6)
		end
		local muzzle = Instance.new("Attachment")
		muzzle.Name = "Muzzle"
		muzzle.CFrame = CFrame.new(0, 0.6, -3.4)
		muzzle.Parent = handle
		local sight = part({
			Name = "Sight", Size = Vector3.new(0.15, 0.3, 0.5),
			Color = cfg.AccentColor, Material = Enum.Material.Neon, CanCollide = false, Massless = true,
		}, model)
		sight.CFrame = body.CFrame * CFrame.new(0, 0.5, 0.2)
		weldTo(body, sight)
	end

	model.Parent = tool
	tool.Parent = nil
	return tool
end

function ModelBuilder.buildToolItem(name)
	local cfg = WeaponConfig.TOOLS[name]
	local color = cfg.Color or Color3.fromRGB(200, 200, 200)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.CanBeDropped = false
	tool:SetAttribute("ToolName", name)
	tool.ToolTip = cfg.Desc
	tool.Grip = CFrame.new(0, -0.3, 0.4)

	local model = Instance.new("Model")
	model.Name = name .. "Model"
	local handle = part({
		Name = "Handle", Size = Vector3.new(0.45, 0.9, 0.45),
		Color = color, Material = Enum.Material.Metal, CanCollide = false, Massless = true,
	}, model)
	model.PrimaryPart = handle

	if name == "Hammer" then
		local head = part({ Name = "Head", Size = Vector3.new(1.1, 0.9, 1.1), Color = Color3.fromRGB(120, 120, 130), Material = Enum.Material.Metal, CanCollide = false, Massless = true }, model)
		head.CFrame = handle.CFrame * CFrame.new(0, 1.6, 0)
		weldTo(handle, head)
		local stick = part({ Name = "Stick", Size = Vector3.new(0.3, 1.4, 0.3), Color = Color3.fromRGB(140, 100, 60), CanCollide = false, Massless = true }, model)
		stick.CFrame = handle.CFrame * CFrame.new(0, 0.7, 0)
		weldTo(handle, stick)
	elseif name == "GravityGun" or name == "MegaMagnet" or name == "Mover" then
		local body = part({ Name = "Body", Size = Vector3.new(0.5, 0.8, 1.6), Color = color, Material = Enum.Material.Metal, CanCollide = false, Massless = true }, model)
		body.CFrame = handle.CFrame * CFrame.new(0, 0.6, -0.6)
		weldTo(handle, body)
		local prongs = part({ Name = "Prongs", Size = Vector3.new(1, 0.2, 0.2), Color = Color3.fromRGB(230, 230, 240), Material = Enum.Material.Neon, CanCollide = false, Massless = true }, model)
		prongs.CFrame = body.CFrame * CFrame.new(0, 0.1, -1)
		weldTo(body, prongs)
	elseif name == "Freezer" or name == "Healer" or name == "Scanner" then
		local body = part({ Name = "Body", Size = Vector3.new(0.5, 0.7, 1), Color = color, Material = Enum.Material.SmoothPlastic, CanCollide = false, Massless = true }, model)
		body.CFrame = handle.CFrame * CFrame.new(0, 0.6, -0.3)
		weldTo(handle, body)
		local emitter = part({ Name = "Emitter", Size = Vector3.new(0.3, 0.3, 0.3), Color = color, Material = Enum.Material.Neon, CanCollide = false, Massless = true }, model)
		emitter.CFrame = body.CFrame * CFrame.new(0, 0, -0.7)
		weldTo(body, emitter)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 6
		light.Parent = emitter
	else
		local claw = part({ Name = "Claw", Size = Vector3.new(0.7, 0.25, 0.6), Color = color, Material = Enum.Material.Metal, CanCollide = false, Massless = true }, model)
		claw.CFrame = handle.CFrame * CFrame.new(0, 0.6, -0.5)
		weldTo(handle, claw)
	end

	model.Parent = tool
	return tool
end

---------------------------------------------------------------------
-- PROPS (destructible & physical)
---------------------------------------------------------------------

function ModelBuilder.buildProp(name, position)
	local model = Instance.new("Model")
	model.Name = name
	local main

	if name == "Crate" then
		main = part({ Name = "Main", Size = Vector3.new(3, 3, 3), Color = Color3.fromRGB(170, 130, 80), Material = Enum.Material.WoodPlanks }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0))
	elseif name == "Barrel" then
		main = part({ Name = "Main", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3.4, 2.6, 2.6), Color = Color3.fromRGB(200, 60, 50), Material = Enum.Material.Metal }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 1.7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	elseif name == "Boulder" then
		main = part({ Name = "Main", Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), Color = Color3.fromRGB(130, 130, 135), Material = Enum.Material.Slate }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 2.5, 0))
	elseif name == "Wall" then
		main = part({ Name = "Main", Size = Vector3.new(12, 8, 1.5), Color = Color3.fromRGB(190, 170, 150), Material = Enum.Material.Concrete }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 4, 0))
	elseif name == "GlassPane" then
		main = part({ Name = "Main", Size = Vector3.new(8, 6, 0.4), Color = Color3.fromRGB(180, 220, 240), Material = Enum.Material.Glass, Transparency = 0.45 }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
	elseif name == "TowerBlock" then
		main = part({ Name = "Main", Size = Vector3.new(4, 2, 4), Color = Color3.fromRGB(210, 150, 100), Material = Enum.Material.WoodPlanks }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 1, 0))
	elseif name == "Trampoline" then
		main = part({ Name = "Main", Size = Vector3.new(8, 0.6, 8), Color = Color3.fromRGB(60, 180, 220), Material = Enum.Material.SmoothPlastic }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 0.3, 0))
		main.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.9, 10, 1)
	elseif name == "Ramp" then
		main = part({ Name = "Main", Size = Vector3.new(8, 0.6, 12), Color = Color3.fromRGB(150, 150, 160), Material = Enum.Material.Concrete }, model)
		main.CFrame = CFrame.new(position + Vector3.new(0, 3, -2)) * CFrame.Angles(math.rad(-18), 0, 0)
	else
		model:Destroy()
		return nil
	end

	main:SetAttribute("Destructible", name ~= "Trampoline" and name ~= "Ramp")
	main:SetAttribute("PropKind", name)
	if main:GetAttribute("Destructible") then
		main:SetAttribute("Health", name == "GlassPane" and 8 or (name == "Wall" and 120 or 45))
	end
	model.PrimaryPart = main
	return model
end

---------------------------------------------------------------------
-- VEHICLES
---------------------------------------------------------------------

function ModelBuilder.buildVehicleBase(kind, position)
	local model = Instance.new("Model")
	model.Name = kind
	model:SetAttribute("IsVehicle", true)
	model:SetAttribute("VehicleKind", kind)

	local bodySize = kind == "MonsterTruck" and Vector3.new(7, 2, 12) or Vector3.new(6, 1.6, 11)
	local chassis = part({
		Name = "Chassis", Size = bodySize,
		Color = kind == "UFO" and Color3.fromRGB(160, 170, 190) or (kind == "Tank" and Color3.fromRGB(90, 110, 70) or Color3.fromRGB(220, 70, 70)),
		Material = Enum.Material.Metal,
	}, model)
	chassis.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
	model.PrimaryPart = chassis
	return model, chassis
end

return ModelBuilder
