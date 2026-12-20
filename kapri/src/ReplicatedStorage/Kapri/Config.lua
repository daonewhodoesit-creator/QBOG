-- ReplicatedStorage.Kapri.Config (ModuleScript)
-- Every number you'd want to tune for Kapri lives here. No logic.

local Config = {}

----------------------------------------------------------------------
-- ANIMATION IDS  (PLACEHOLDERS)
-- Leave a value as "" and the game builds that animation from
-- AnimationData at runtime. That only works in Studio playtests.
-- For a published game: upload each KeyframeSequence in
-- ServerStorage.KapriAnimations (right-click > Save to Roblox) and
-- paste the id here, e.g. "rbxassetid://1234567890".
----------------------------------------------------------------------
Config.AnimationIds = {
	TeleportDash       = "", -- PLACEHOLDER
	AirTeleport        = "", -- PLACEHOLDER
	BehindTeleport     = "", -- PLACEHOLDER
	TeleportStrike     = "", -- PLACEHOLDER
	VoidRend           = "", -- PLACEHOLDER
	PhantomExecution   = "", -- PLACEHOLDER
	TKGrab             = "", -- PLACEHOLDER
	TKSlam             = "", -- PLACEHOLDER
	TKThrow            = "", -- PLACEHOLDER
	ObjectBarrage      = "", -- PLACEHOLDER
	ForcePush          = "", -- PLACEHOLDER
	ForceCrush         = "", -- PLACEHOLDER
	FloatingCombo      = "", -- PLACEHOLDER
	BarrierHold        = "", -- PLACEHOLDER
	SkyBreaker         = "", -- PLACEHOLDER
	PhantomOrbit       = "", -- PLACEHOLDER
	ReversePull        = "", -- PLACEHOLDER
	Singularity        = "", -- PLACEHOLDER
}

----------------------------------------------------------------------
-- ABILITIES: key, animation, cooldown (s), range (studs)
----------------------------------------------------------------------
Config.Abilities = {
	-- Teleportation
	TeleportDash       = { key = Enum.KeyCode.Q,     anim = "TeleportDash",       cooldown = 0.12, range = 0, minDistance = 45, maxDistance = 85, lockTime = 0.12 }, -- spammable
	AirTeleport        = { key = nil,                anim = "AirTeleport",        cooldown = 0.12, range = 16, lockTime = 0.12 }, -- Q while airborne
	BehindTeleport     = { key = Enum.KeyCode.E,     anim = "BehindTeleport",     cooldown = 3,   range = 40 },
	TeleportStrike     = { key = Enum.KeyCode.R,     anim = "TeleportStrike",     cooldown = 3,   range = 40 },
	VoidRend           = { key = Enum.KeyCode.F,     anim = "VoidRend",           cooldown = 15,  range = 45, launchHeight = 24 }, -- finisher
	PhantomExecution   = { key = Enum.KeyCode.X,     anim = "PhantomExecution",   cooldown = 12,  range = 40 }, -- Rapid Combo + Execution
	-- Telekinesis
	TKGrab             = { key = Enum.KeyCode.Z,     anim = "TKGrab",             cooldown = 3,   range = 45 },
	TKSlam             = { key = Enum.KeyCode.One,   anim = "TKSlam",             cooldown = 5,   range = 45 },
	TKThrow            = { key = Enum.KeyCode.Two,   anim = "TKThrow",            cooldown = 5,   range = 45, liftHeight = 9, throwSpeed = 320, throwLift = 110 },
	ObjectBarrage      = { key = Enum.KeyCode.Three, anim = "ObjectBarrage",      cooldown = 7,   range = 80, floatHeight = 6 },
	ForcePush          = { key = Enum.KeyCode.Four,  anim = "ForcePush",          cooldown = 4,   range = 16 },
	ForceCrush         = { key = Enum.KeyCode.Five,  anim = "ForceCrush",         cooldown = 8,   range = 45 },
	FloatingCombo      = { key = Enum.KeyCode.Six,   anim = "FloatingCombo",      cooldown = 8,   range = 25 },
	TKBarrier          = { key = Enum.KeyCode.B,     anim = "BarrierHold",        cooldown = 5,   range = 0, hold = true, maxDuration = 4 },
	-- Combined
	SkyBreaker         = { key = Enum.KeyCode.C,     anim = "SkyBreaker",         cooldown = 10,  range = 40 }, -- Skyward Ambush + Gravity Drop
	PhantomOrbit       = { key = Enum.KeyCode.G,     anim = "PhantomOrbit",       cooldown = 10,  range = 40 },
	ReversePull        = { key = Enum.KeyCode.H,     anim = "ReversePull",        cooldown = 8,   range = 45 },
	Singularity        = { key = Enum.KeyCode.Y,     anim = "Singularity",        cooldown = 20,  range = 30 },
}

----------------------------------------------------------------------
-- DAMAGE (used only by the server ability/hit code)
----------------------------------------------------------------------
Config.Damage = {
	BehindStrike   = 14,
	TeleportStrike = 16,
	VoidPunch      = 25,
	VoidDestroy    = math.huge, -- the final crush destroys the body outright
	PhantomHit     = 5,
	PhantomFinal   = 40,
	GrabDrop       = 6,
	Slam           = 22,
	Throw          = 15,
	Rock           = 9,
	Push           = 10,
	Crush          = 30,
	FloatHit       = 6,
	FloatLaunch    = 12,
	SkyKick        = 15,
	SkySlam        = 28,
	OrbitHit       = 5,
	OrbitCrush     = 20,
	ReverseLaunch  = 20,
	SingularityHit = 6,
	SingularityBoom= 30,
}

-- Movement while casting: Kapri barely moves, everything comes to him.
Config.CastWalkSpeed = 4
Config.NormalWalkSpeed = 16

-- Power aura: every ability builds power (0 to 1); it fades when Kapri rests.
-- More power = more white-violet arcs whipping around him, more sparks, brighter glow.
Config.Power = {
	Gain = {
		Default = 0.08,
		TeleportDash = 0.025, AirTeleport = 0.025, -- spammable, so small
		TKBarrier = 0.05,
		PhantomExecution = 0.18, VoidRend = 0.25, Singularity = 0.25,
	},
	DecayDelay = 6,        -- seconds without an ability before it starts fading
	DecayPerSecond = 0.04, -- full to empty in about 25 seconds
	MaxSparkRate = 40,     -- sparks per second at full power
}

-- Visual theme
Config.Colors = {
	Primary = Color3.fromRGB(150, 90, 255),
	Core    = Color3.fromRGB(235, 220, 255),
	Dark    = Color3.fromRGB(45, 10, 90),
}

return Config
