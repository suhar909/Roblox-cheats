local GameConfig = {}

GameConfig.GAME_NAME = "Ragdoll Physics Sandbox"

GameConfig.MAX_RAGDOLLS = 14
GameConfig.MAX_DEBRIS = 140
GameConfig.DEBRIS_LIFETIME = 18
GameConfig.MAX_OBJECTS_PER_PLAYER = 30
GameConfig.MAX_NPCS = 24
GameConfig.IMPACT_DAMAGE_THRESHOLD = 34
GameConfig.IMPACT_DAMAGE_SCALE = 1.6
GameConfig.RAGDOLL_ON_HEAVY_HIT = 55

GameConfig.DEFAULT_MAP = "Sandbox"

GameConfig.SOUNDS = {
	ping = "rbxasset://sounds/electronicpingshort.wav",
	impact = "rbxasset://sounds/impact_water.mp3",
	swoosh = "rbxasset://sounds/swoosh.wav",
	snap = "rbxasset://sounds/snap.mp3",
	splat = "rbxasset://sounds/splat.wav",
	boom = "rbxasset://sounds/bass.mp3",
	ouch = "rbxasset://sounds/uuhhh.mp3",
}

GameConfig.PERMISSION_DEFAULTS = {
	AllowSpawning = true,
	AllowEvents = true,
	AllowVehicles = true,
	AllowObjectControl = true,
}

return GameConfig
