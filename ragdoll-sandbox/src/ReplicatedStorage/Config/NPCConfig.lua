local NPCConfig = {}

NPCConfig.ORDER = { "Classic", "Smart", "Robot", "Zombie", "Giant", "Tiny" }

NPCConfig.TYPES = {
	Classic = {
		Name = "Classic Dummy",
		Icon = "🧍",
		Scale = 1,
		WalkSpeed = 0,
		Brain = "None",
		Health = 100,
		BodyColor = Color3.fromRGB(235, 200, 160),
		ShirtColor = Color3.fromRGB(120, 170, 255),
		Chat = {},
		Desc = "A plain physical dummy",
	},
	Smart = {
		Name = "Smart Dummy",
		Icon = "🧑‍🎓",
		Scale = 1,
		WalkSpeed = 12,
		Brain = "Smart",
		Health = 100,
		BodyColor = Color3.fromRGB(235, 200, 160),
		ShirtColor = Color3.fromRGB(90, 220, 120),
		Chat = {
			"Whoa, watch it!",
			"I felt that...",
			"Is it safe here?",
			"Nice weather for science!",
			"Please stop throwing me!",
			"Run! Something's coming!",
		},
		Desc = "Notices danger, runs away, talks",
	},
	Robot = {
		Name = "Robot",
		Icon = "🤖",
		Scale = 1.05,
		WalkSpeed = 10,
		Brain = "Patrol",
		Health = 150,
		BodyColor = Color3.fromRGB(170, 175, 190),
		ShirtColor = Color3.fromRGB(80, 90, 110),
		HeadColor = Color3.fromRGB(120, 210, 255),
		Metal = true,
		Chat = { "SCANNING...", "TARGET ACQUIRED", "SYSTEMS NOMINAL", "WHY DO YOU KEEP DOING THIS" },
		Desc = "Tough metal unit on patrol",
	},
	Zombie = {
		Name = "Zombie",
		Icon = "🧟",
		Scale = 1,
		WalkSpeed = 9,
		Brain = "Chase",
		Health = 80,
		BodyColor = Color3.fromRGB(140, 190, 120),
		ShirtColor = Color3.fromRGB(70, 90, 60),
		HeadColor = Color3.fromRGB(150, 200, 130),
		Chat = { "Grrr...", "BRAINS...", "Hmmmm..." },
		Desc = "Slowly chases players and dummies",
	},
	Giant = {
		Name = "Giant Dummy",
		Icon = "🦣",
		Scale = 2.2,
		WalkSpeed = 6,
		Brain = "None",
		Health = 400,
		BodyColor = Color3.fromRGB(235, 200, 160),
		ShirtColor = Color3.fromRGB(255, 120, 120),
		Chat = {},
		Desc = "Huge dummy, huge ragdoll",
	},
	Tiny = {
		Name = "Tiny Dummy",
		Icon = "🐜",
		Scale = 0.45,
		WalkSpeed = 14,
		Brain = "Smart",
		Health = 30,
		BodyColor = Color3.fromRGB(235, 200, 160),
		ShirtColor = Color3.fromRGB(255, 210, 90),
		Chat = { "Smol but brave!", "Eep!", "Put me down!" },
		Desc = "Small and flighty",
	},
}

NPCConfig.CREATURE_ORDER = { "Shark", "Trex", "Dragon", "Lion", "RobotSpider" }

NPCConfig.CREATURES = {
	Shark = { Name = "Shark", Icon = "🦈", Health = 120, Damage = 20, Speed = 18, Color = Color3.fromRGB(90, 120, 150), BellyColor = Color3.fromRGB(220, 230, 240), Desc = "Lunges at anything nearby" },
	Trex = { Name = "T-Rex", Icon = "🦖", Health = 400, Damage = 35, Speed = 14, Color = Color3.fromRGB(110, 150, 80), BellyColor = Color3.fromRGB(170, 200, 130), Desc = "Enormous predator" },
	Dragon = { Name = "Dragon", Icon = "🐉", Health = 350, Damage = 30, Speed = 16, Color = Color3.fromRGB(150, 60, 200), BellyColor = Color3.fromRGB(220, 150, 255), Desc = "Breathes fire from range" },
	Lion = { Name = "Lion", Icon = "🦁", Health = 150, Damage = 22, Speed = 20, Color = Color3.fromRGB(200, 160, 80), BellyColor = Color3.fromRGB(230, 210, 160), Desc = "Fast pouncer" },
	RobotSpider = { Name = "Robot Spider", Icon = "🕷", Health = 200, Damage = 18, Speed = 22, Color = Color3.fromRGB(60, 60, 75), BellyColor = Color3.fromRGB(120, 210, 255), Desc = "Skittering machine" },
}

NPCConfig.CHAT_COOLDOWN = 6
NPCConfig.BRAIN_TICK = 0.25

return NPCConfig
