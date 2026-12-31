-- ReplicatedStorage.Quaternity.GameConfig (ModuleScript)
-- Game-wide tuning. Per-character numbers live in Quaternity.Characters.

local GameConfig = {}

GameConfig.Spawn = {
	RespawnDelay = 3, -- seconds between dying and respawning
	SwitchCooldown = 5, -- seconds between character changes
	LoadAttempts = 3,
}

GameConfig.Movement = {
	Deceleration = 140, -- studs/s^2 when slowing down (speeding up is per character)
	JumpRepeatGap = 0.08, -- JumpRequest repeats inside this gap count as one press
	HardLandingSpeed = 65, -- falling faster than this (studs/s) is a heavy landing
	MinActionInterval = { AirJump = 0.12, Land = 0.3 },
	EffectRange = 250, -- players further away than this are not sent movement effects
}

-- Server-side movement check. Players own their character's physics, so the
-- server keeps a travel budget for each one and pulls them back if they overspend.
GameConfig.AntiCheat = {
	SampleInterval = 0.25,
	SpeedTolerance = 1.15, -- multiplies the character's sprint speed
	BurstSeconds = 1.2, -- unspent travel that can be saved up (absorbs lag spikes)
	DashTolerance = 1.35,
	DashCooldownTolerance = 0.85, -- network jitter can make two dashes arrive close together
	RiseSlack = 12, -- studs above the highest possible jump
	CorrectionGrace = 0.5, -- time for a pull-back to reach the client
}

GameConfig.World = {
	MenuFocus = Vector3.new(0, 14, 0), -- the main menu camera circles this point
	MenuRadius = 52,
	MenuHeight = 12, -- above MenuFocus
	MenuSpeed = 0.06, -- radians per second
}

return GameConfig
