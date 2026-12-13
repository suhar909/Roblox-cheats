local Debris = game:GetService("Debris")
local GameConfig = require(game:GetService("ReplicatedStorage").Config.GameConfig)

local Util = {}

function Util.playSound(parent, soundId, volume, pitch, lifetime)
	if not parent or not parent.Parent then return nil end
	local sound = Instance.new("Sound")
	sound.SoundId = soundId or GameConfig.SOUNDS.impact
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = pitch or 1
	sound.RollOffMaxDistance = 180
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, lifetime or 4)
	return sound
end

function Util.burst(parent, color, size, count, lifetime, speed)
	local att = parent:FindFirstChildOfClass("Attachment")
	if not att then
		att = Instance.new("Attachment")
		att.Parent = parent
		Debris:AddItem(att, 1)
	end
	local p = Instance.new("ParticleEmitter")
	p.Color = ColorSequence.new(color)
	p.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, size * 0.2),
	})
	p.Lifetime = NumberRange.new(lifetime * 0.5, lifetime)
	p.Rate = 0
	p.Speed = NumberRange.new(speed * 0.4, speed)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Drag = 3
	p.Acceleration = Vector3.new(0, -40, 0)
	p.Parent = att
	p:Emit(count)
	Debris:AddItem(p, 2)
end

function Util.impactFlash(part, color)
	local size = math.clamp(part.Size.Magnitude * 0.35, 0.6, 3)
	local flash = Instance.new("Part")
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(size, size, size)
	flash.Color = color
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CanQuery = false
	flash.CanTouch = false
	flash.Transparency = 0.2
	flash.CFrame = part.CFrame
	flash.Parent = workspace
	Debris:AddItem(flash, 0.12)
	return flash
end

function Util.cleanAnchorPart(props, size, cframe)
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props or {}) do
		part[key] = value
	end
	return part
end

function Util.isDummyModel(model)
	return model and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") ~= nil
		and model:GetAttribute("IsDummy") == true
end

function Util.findDummy(ancestor)
	local current = ancestor
	while current and current ~= workspace do
		if Util.isDummyModel(current) then return current end
		current = current.Parent
	end
	return nil
end

function Util.getLimbName(part)
	return part and part:GetAttribute("LimbName")
end

function Util.shallowClone(t)
	local out = {}
	for k, v in pairs(t) do out[k] = v end
	return out
end

function Util.round(n, step)
	step = step or 1
	return math.floor(n / step + 0.5) * step
end

function Util.teleportCharacter(character, cframe)
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(cframe)
	end
end

return Util
