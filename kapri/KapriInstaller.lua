-- Kapri installer: paste into Studio's Command Bar (View > Command Bar) and press Enter.
-- Creates/overwrites every Kapri script, the Remotes, and the KeyframeSequences.
local RS = game:GetService("ReplicatedStorage")
local function ensure(parent, name, class)
	local o = parent:FindFirstChild(name)
	if o and o.ClassName ~= class then o:Destroy(); o = nil end
	if not o then o = Instance.new(class); o.Name = name; o.Parent = parent end
	return o
end
local kapri = ensure(RS, "Kapri", "Folder")
local remotes = ensure(kapri, "Remotes", "Folder")
ensure(remotes, "Ability", "RemoteEvent")
ensure(remotes, "Effect", "RemoteEvent")
local function put(parentPath, name, class, src)
	local parent = game
	for part in parentPath:gmatch("[^%.]+") do if part ~= "game" then parent = parent:FindFirstChild(part) or game:GetService(part) end end
	ensure(parent, name, class).Source = src
end
put("game.ReplicatedStorage.Kapri", "Config", "ModuleScript", [======[-- ReplicatedStorage.Kapri.Config (ModuleScript)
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
	RapidTeleportCombo = "", -- PLACEHOLDER
	TeleportExecution  = "", -- PLACEHOLDER
	TKGrab             = "", -- PLACEHOLDER
	TKSlam             = "", -- PLACEHOLDER
	TKThrow            = "", -- PLACEHOLDER
	ObjectBarrage      = "", -- PLACEHOLDER
	ForcePush          = "", -- PLACEHOLDER
	ForceCrush         = "", -- PLACEHOLDER
	FloatingCombo      = "", -- PLACEHOLDER
	BarrierHold        = "", -- PLACEHOLDER
	GravityDrop        = "", -- PLACEHOLDER
	SkywardAmbush      = "", -- PLACEHOLDER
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
	RapidTeleportCombo = { key = Enum.KeyCode.T,     anim = "RapidTeleportCombo", cooldown = 8,   range = 30 },
	TeleportExecution  = { key = Enum.KeyCode.X,     anim = "TeleportExecution",  cooldown = 12,  range = 40 },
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
	GravityDrop        = { key = Enum.KeyCode.C,     anim = "GravityDrop",        cooldown = 9,   range = 40 },
	SkywardAmbush      = { key = Enum.KeyCode.V,     anim = "SkywardAmbush",      cooldown = 9,   range = 25 },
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
	RapidHit       = 5,
	RapidFinal     = 14,
	Execution      = 40,
	GrabDrop       = 6,
	Slam           = 22,
	Throw          = 15,
	Rock           = 9,
	Push           = 10,
	Crush          = 30,
	FloatHit       = 6,
	FloatLaunch    = 12,
	GravityDrop    = 28,
	SkywardKick    = 22,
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
-- More power = bigger purple aura and darker, brighter glowing eyes.
Config.Power = {
	Gain = {
		Default = 0.08,
		TeleportDash = 0.025, AirTeleport = 0.025, -- spammable, so small
		TKBarrier = 0.05,
		TeleportExecution = 0.18, VoidRend = 0.25, Singularity = 0.25,
	},
	DecayDelay = 6,        -- seconds without an ability before it starts fading
	DecayPerSecond = 0.04, -- full to empty in about 25 seconds
	MaxAuraRate = 70,      -- particles per second per body part at full power
	EyeColorLow = Color3.fromRGB(170, 110, 255),
	EyeColorHigh = Color3.fromRGB(55, 0, 105), -- deep dark purple
}

-- Visual theme
Config.Colors = {
	Primary = Color3.fromRGB(150, 90, 255),
	Core    = Color3.fromRGB(235, 220, 255),
	Dark    = Color3.fromRGB(45, 10, 90),
}

return Config
]======])
put("game.ReplicatedStorage.Kapri", "AnimationData", "ModuleScript", [======[-- ReplicatedStorage.Kapri.AnimationData (ModuleScript)
-- Hand-keyed R15 poses for every Kapri animation.
--
-- Joint values: { pitchX, yawY, rollZ, offsetX, offsetY, offsetZ }  (degrees / studs)
-- R15 joint-space conventions used below:
--   Arms : +X raises the arm forward. Right arm +Z swings it out to the side (left arm -Z).
--          With the arm raised forward (X = 90), Z sweeps it sideways: right arm -Z = across the body.
--   Elbow: +X bends the forearm forward.   Wrist: +X bends the hand back (palm push).
--   Legs : +X brings the thigh forward.   Knee: -X bends it.   Right leg +Z = out to the side.
--   Torso: UpperTorso -X leans forward, +Y turns left.   LowerTorso offsetY lowers the hips.
--   Head : +X looks up, +Y looks left.
--
-- Each keyframe inherits the previous keyframe's full pose, so list only the joints that change.
-- reset = true starts that keyframe from STANCE.
-- e = easing INTO THE NEXT keyframe: "smooth" (default), "snap" (accelerate into an impact),
--     "settle" (fast out, soft stop), "linear", "hold".
-- m = KeyframeMarkers on this frame. The server times teleports, hits and lifts off these,
--     so animation and gameplay share one clock.

local Data = {}

local function join(...)
	local out = {}
	for _, t in ipairs({ ... }) do
		for k, v in pairs(t) do
			out[k] = v
		end
	end
	return out
end

----------------------------------------------------------------------
-- Shared poses
----------------------------------------------------------------------
-- Kapri's neutral: tall, relaxed, right hand slightly lifted like he is
-- always holding something invisible.
local STANCE = {
	LT = { 0, 0, 0, 0, -0.1, 0 },
	UT = { 2, -8, 0 }, H = { -2, 8, 0 },
	RUA = { 14, 0, 10 }, RLA = { 26, 0, 0 }, RH = { -8, 0, 0 },
	LUA = { 6, 0, -8 }, LLA = { 14, 0, 0 }, LH = { 0, 0, 0 },
	RUL = { 6, 0, 2 }, RLL = { -10, 0, 0 }, RF = { 4, 0, 0 },
	LUL = { 4, 0, -2 }, LLL = { -8, 0, 0 }, LF = { 4, 0, 0 },
}
Data.STANCE = STANCE

local STAND = { RUL = { 6, 0, 2 }, RLL = { -10, 0, 0 }, RF = { 4, 0, 0 }, LUL = { 4, 0, -2 }, LLL = { -8, 0, 0 }, LF = { 4, 0, 0 } }
local CROUCH = { RUL = { 35, 0, 4 }, RLL = { -60, 0, 0 }, RF = { 25, 0, 0 }, LUL = { 30, 0, -4 }, LLL = { -55, 0, 0 }, LF = { 25, 0, 0 } }
local DEEP = { RUL = { 75, 0, 8 }, RLL = { -110, 0, 0 }, RF = { 35, 0, 0 }, LUL = { 22, 0, -25 }, LLL = { -80, 0, 0 }, LF = { 58, 0, 0 } }
local TUCK = { RUL = { 65, 0, 4 }, RLL = { -100, 0, 0 }, RF = { 20, 0, 0 }, LUL = { 78, 0, -4 }, LLL = { -108, 0, 0 }, LF = { 20, 0, 0 } }
-- Hanging in the air: one knee drawn up, the other leg loose.
local FLOAT = { RUL = { 50, 0, 6 }, RLL = { -80, 0, 0 }, RF = { 20, 0, 0 }, LUL = { 12, 0, -6 }, LLL = { -30, 0, 0 }, LF = { 30, 0, 0 } }
local LUNGE_L = { LUL = { 55, 0, 0 }, LLL = { -45, 0, 0 }, LF = { -5, 0, 0 }, RUL = { -30, 0, 4 }, RLL = { -25, 0, 0 }, RF = { 25, 0, 0 } }
-- Compact "folding into nothing" pose used on every Vanish frame.
local VANISH = {
	UT = { -12, 0, 0 }, H = { -10, 0, 0 },
	RUA = { 35, 0, -30 }, RLA = { 115, 0, 0 }, RH = { 0, 0, 0 },
	LUA = { 35, 0, 30 }, LLA = { 115, 0, 0 }, LH = { 0, 0, 0 },
}

-- Strike shapes reused by the multi-hit moves.
local JAB = { UT = { -12, 28, 0 }, H = { 0, -20, 0 }, RUA = { 102, 0, 24 }, RLA = { 4, 0, 0 }, RH = { 10, 0, 0 }, LUA = { 50, 0, -10 }, LLA = { 95, 0, 0 } }
local HOOK = { UT = { -10, -42, 0 }, H = { 0, 25, 0 }, LUA = { 85, 0, 48 }, LLA = { 80, 0, 0 }, RUA = { 40, 0, 20 }, RLA = { 100, 0, 0 } }
local KNEE = { LT = { -6, 0, 0, 0, 0.3, 0 }, UT = { -22, 0, 0 }, RUL = { 100, 0, 0 }, RLL = { -115, 0, 0 }, RF = { 20, 0, 0 }, LUA = { 60, 0, -20 }, LLA = { 60, 0, 0 }, RUA = { 60, 0, 20 }, RLA = { 60, 0, 0 } }
local BACKFIST = { LT = { 0, -60, 0, 0, -0.2, 0 }, UT = { -6, -40, 0 }, H = { 0, 40, 0 }, RUA = { 80, 0, 72 }, RLA = { 15, 0, 0 }, LUA = { 30, 0, -20 }, LLA = { 70, 0, 0 } }
local DOUBLE_PALM = { LT = { -6, 0, 0, 0, -0.35, 0 }, UT = { -22, 0, 0 }, H = { 8, 0, 0 }, RUA = { 108, 0, -8 }, RLA = { 0, 0, 0 }, RH = { 55, 0, 0 }, LUA = { 108, 0, 8 }, LLA = { 0, 0, 0 }, LH = { 55, 0, 0 } }
local PALM_R = { UT = { -12, 30, 0 }, H = { 0, -20, 0 }, RUA = { 102, 0, 26 }, RLA = { 0, 0, 0 }, RH = { 55, 0, 0 }, LUA = { -30, 0, -20 }, LLA = { 50, 0, 0 } }
local PALM_L = { UT = { -12, -30, 0 }, H = { 0, 20, 0 }, LUA = { 102, 0, -26 }, LLA = { 0, 0, 0 }, LH = { 55, 0, 0 }, RUA = { -30, 0, 20 }, RLA = { 50, 0, 0 } }
-- Telekinetic "holding something heavy in the air" hand.
local TK_HOLD = { UT = { 6, 15, 0 }, H = { 8, -10, 0 }, RUA = { 108, 0, 14 }, RLA = { 8, 0, 0 }, RH = { -25, 0, 0 } }

----------------------------------------------------------------------
-- TELEPORTATION
----------------------------------------------------------------------
Data.TeleportDash = {
	-- short and snappy so it can be spammed; the blink lands at 0.08s
	priority = "Action", fadeIn = 0.03, fadeOut = 0.18,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		{ t = 0.04, e = "linear", m = { "Vanish" }, p = {
			LT = { -25, 0, 0, 0, -0.2, -0.6 }, UT = { -15, 0, 0 }, H = { 14, 0, 0 },
			RUA = { -70, 0, 12 }, RLA = { 10, 0, 0 }, LUA = { -70, 0, -12 }, LLA = { 10, 0, 0 },
			RUL = { -25, 0, 0 }, RLL = { -20, 0, 0 }, RF = { -10, 0, 0 }, LUL = { 45, 0, 0 }, LLL = { -30, 0, 0 }, LF = { 0, 0, 0 },
		} },
		-- arrive low, sliding to a stop with one hand trailing
		{ t = 0.08, e = "settle", m = { "Appear" }, p = join(DEEP, {
			LT = { -12, 10, 0, 0, -0.8, 0 }, UT = { -20, -12, 0 }, H = { 20, 10, 0 },
			RUA = { 30, 0, 25 }, RLA = { 40, 0, 0 }, LUA = { -30, 0, -35 }, LLA = { 20, 0, 0 },
		}) },
		{ t = 0.26, p = join(CROUCH, {
			LT = { -4, 6, 0, 0, -0.35, 0 }, UT = { -6, -6, 0 }, H = { 6, 4, 0 },
			RUA = { 18, 0, 14 }, RLA = { 28, 0, 0 }, LUA = { 0, 0, -14 }, LLA = { 18, 0, 0 },
		}) },
		{ t = 0.5, reset = true, m = { "End" } },
	},
}

Data.AirTeleport = {
	priority = "Action", fadeIn = 0.05, fadeOut = 0.25,
	keyframes = {
		{ t = 0, e = "snap", p = join(STANCE, TUCK, {
			LT = { 10, 0, 0 }, RUA = { 40, 0, 40 }, LUA = { 40, 0, -40 }, RLA = { 60, 0, 0 }, LLA = { 60, 0, 0 },
		}) },
		{ t = 0.04, e = "linear", m = { "Vanish" }, p = {
			LT = { 0, 0, 0 }, UT = { 6, 0, 0 }, H = { 12, 0, 0 },
			RUA = { 170, 0, 10 }, RLA = { 5, 0, 0 }, LUA = { 170, 0, -10 }, LLA = { 5, 0, 0 },
			RUL = { -5, 0, 0 }, RLL = { -5, 0, 0 }, RF = { -20, 0, 0 }, LUL = { -5, 0, 0 }, LLL = { -5, 0, 0 }, LF = { -20, 0, 0 },
		} },
		-- re-form floating, arms open, one knee drawn up
		{ t = 0.08, e = "settle", m = { "Appear" }, p = {
			UT = { 8, 0, 0 }, H = { -6, 0, 0 },
			RUA = { 20, 0, 70 }, RLA = { 12, 0, 0 }, RH = { -20, 0, 0 }, LUA = { 20, 0, -70 }, LLA = { 12, 0, 0 }, LH = { -20, 0, 0 },
			RUL = { 55, 0, 6 }, RLL = { -85, 0, 0 }, RF = { 20, 0, 0 }, LUL = { 0, 0, -4 }, LLL = { -15, 0, 0 }, LF = { 25, 0, 0 },
		} },
		{ t = 0.35, p = { UT = { 4, 0, 0 }, RUA = { 16, 0, 45 }, LUA = { 16, 0, -45 } } },
		{ t = 0.55, reset = true, m = { "End" } },
	},
}

Data.BehindTeleport = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.25,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		-- two-finger flick: "you're already late"
		{ t = 0.1, e = "linear", p = { UT = { 0, -15, 0 }, H = { -5, 15, 0 }, RUA = { 75, 0, -10 }, RLA = { 70, 0, 0 }, RH = { 0, 0, -10 } } },
		{ t = 0.18, e = "linear", m = { "Vanish" }, p = VANISH },
		-- appear behind, coiled low, palm cocked
		{ t = 0.26, e = "smooth", m = { "Appear" }, p = join(DEEP, {
			LT = { -6, -30, 0, 0, -0.6, 0 }, UT = { -15, -25, 0 }, H = { 5, 40, 0 },
			RUA = { -35, 0, 35 }, RLA = { 100, 0, 0 }, RH = { 30, 0, 0 }, LUA = { 60, 0, 20 }, LLA = { 40, 0, 0 },
		}) },
		-- hold the tension a beat (anticipation)
		{ t = 0.5, e = "snap", p = { UT = { -18, -35, 0 }, RUA = { -45, 0, 40 } } },
		{ t = 0.6, e = "settle", m = { "Hit" }, p = join(LUNGE_L, PALM_R, { LT = { -6, 20, 0, 0, -0.45, 0 } }) },
		{ t = 0.72, p = { UT = { -10, 34, 0 }, H = { -4, -26, 0 }, RUA = { 102, 0, 30 } } },
		{ t = 1.0, reset = true, m = { "End" } },
	},
}

Data.TeleportStrike = {
	priority = "Action2", fadeIn = 0.05, fadeOut = 0.25,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		{ t = 0.12, e = "linear", p = join(CROUCH, {
			LT = { 0, -15, 0, 0, -0.35, 0 }, UT = { -10, -35, 0 }, H = { 0, 30, 0 },
			RUA = { -45, 0, 25 }, RLA = { 115, 0, 0 }, LUA = { 60, 0, -15 }, LLA = { 60, 0, 0 },
		}) },
		{ t = 0.19, e = "linear", m = { "Vanish" }, p = VANISH },
		-- already mid-punch when he re-forms
		{ t = 0.26, e = "snap", m = { "Appear" }, p = join(LUNGE_L, {
			LT = { -10, 25, 0, 0, -0.4, 0 }, UT = { -14, 24, 0 }, H = { 0, -25, 0 },
			RUA = { 90, 0, 14 }, RLA = { 30, 0, 0 }, LUA = { -30, 0, -30 }, LLA = { 70, 0, 0 },
		}) },
		{ t = 0.3, e = "settle", m = { "Hit" }, p = { UT = { -16, 30, 0 }, RUA = { 104, 0, 26 }, RLA = { 0, 0, 0 }, RH = { 10, 0, 0 } } },
		{ t = 0.42, p = { UT = { -18, 34, 0 }, H = { -5, -28, 0 }, RUA = { 104, 0, 30 } } },
		{ t = 0.85, reset = true, m = { "End" } },
	},
}

-- Five blinks from five angles, then a falling chop.
do
	local kfs = { { t = 0, reset = true, e = "snap" }, { t = 0.08, e = "linear", p = join(CROUCH, VANISH, { LT = { 0, 0, 0, 0, -0.35, 0 } }) } }
	local strikes = { JAB, HOOK, KNEE, BACKFIST, DOUBLE_PALM }
	local s = 0.1
	for i, strike in ipairs(strikes) do
		local legs = (strike == KNEE) and {} or LUNGE_L
		table.insert(kfs, { t = s, e = "linear", m = { "Vanish" }, p = join(VANISH, { LT = { 0, 0, 0, 0, -0.2, 0 } }) })
		table.insert(kfs, { t = s + 0.05, e = "snap", m = { "Appear" }, p = join(STANCE, legs, strike) })
		table.insert(kfs, { t = s + 0.09, e = "settle", m = { "Hit" }, p = strike })
		s += 0.2
	end
	-- s == 1.1
	table.insert(kfs, { t = s, e = "linear", m = { "Vanish" }, p = VANISH })
	table.insert(kfs, { t = s + 0.07, e = "snap", m = { "Appear" }, p = join(TUCK, {
		LT = { 0, 0, 0 }, UT = { 10, 0, 0 }, H = { 10, 0, 0 },
		RUA = { 172, 0, 0 }, RLA = { 10, 0, 0 }, LUA = { 40, 0, -40 }, LLA = { 50, 0, 0 },
	}) })
	table.insert(kfs, { t = s + 0.17, e = "settle", m = { "Final" }, p = join(DEEP, {
		LT = { -12, 0, 0, 0, -0.9, 0 }, UT = { -35, 0, 0 }, H = { 15, 0, 0 },
		RUA = { 40, 0, 0 }, RLA = { 0, 0, 0 }, RH = { -10, 0, 0 }, LUA = { -40, 0, -30 }, LLA = { 30, 0, 0 },
	}) })
	table.insert(kfs, { t = s + 0.4, p = { UT = { -30, 0, 0 } } })
	table.insert(kfs, { t = s + 0.7, reset = true, m = { "End" } })
	Data.RapidTeleportCombo = { priority = "Action2", fadeIn = 0.05, fadeOut = 0.3, keyframes = kfs }
end

Data.TeleportExecution = {
	priority = "Action2", fadeIn = 0.15, fadeOut = 0.35,
	keyframes = {
		{ t = 0, reset = true },
		-- slow, deliberate: hand rises, head bows. He doesn't rush.
		{ t = 0.3, e = "snap", p = { UT = { 4, 0, 0 }, H = { -20, 0, 0 }, RUA = { 165, 0, 5 }, RLA = { 10, 0, 0 }, RH = { 0, 0, 0 } } },
		{ t = 0.36, e = "hold", m = { "Vanish" }, p = VANISH },
		-- (body hidden by the server during the pause)
		{ t = 0.9, e = "snap", m = { "Appear" }, p = join(TUCK, {
			LT = { 0, 0, 0 }, UT = { 12, 0, 0 }, H = { 10, 0, 0 },
			RUA = { 170, 0, 8 }, RLA = { 15, 0, 0 }, LUA = { 170, 0, -8 }, LLA = { 15, 0, 0 },
		}) },
		{ t = 1.02, e = "settle", m = { "Final" }, p = join(DEEP, {
			LT = { -15, 0, 0, 0, -1.0, 0 }, UT = { -40, 0, 0 }, H = { 20, 0, 0 },
			RUA = { 50, 0, 15 }, RLA = { 0, 0, 0 }, LUA = { 50, 0, -15 }, LLA = { 0, 0, 0 },
		}) },
		{ t = 1.3, p = { UT = { -36, 0, 0 }, H = { 10, 0, 0 } } },
		{ t = 1.75, reset = true, m = { "End" } },
	},
}

----------------------------------------------------------------------
-- TELEKINESIS
----------------------------------------------------------------------
Data.TKGrab = {
	priority = "Action", fadeIn = 0.08, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		{ t = 0.15, e = "settle", p = { UT = { 0, -10, 0 }, RUA = { 30, 0, -25 }, RLA = { 115, 0, 0 }, RH = { -20, 0, 0 } } },
		{ t = 0.3, m = { "Lift" }, p = TK_HOLD },
		{ t = 0.6, p = { UT = { 10, 15, 0 }, H = { 15, -10, 0 }, RUA = { 128, 0, 0 } } },
		{ t = 1.0, p = { RUA = { 126, 0, 3 } } },
		{ t = 1.4, e = "snap", p = { RUA = { 130, 0, -2 } } },
		{ t = 1.75, e = "settle", m = { "Release" }, p = { UT = { 2, 0, 0 }, H = { 0, 0, 0 }, RUA = { 70, 0, 30 }, RLA = { 20, 0, 0 } } },
		{ t = 2.1, reset = true, m = { "End" } },
	},
}

Data.TKSlam = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.12, m = { "Lift" }, p = TK_HOLD },
		{ t = 0.38, e = "snap", p = { LT = { 0, 0, 0, 0, 0.1, 0 }, UT = { 14, 10, 0 }, H = { 20, -5, 0 }, RUA = { 168, 0, 0 } } },
		{ t = 0.46, e = "settle", m = { "Slam" }, p = join(CROUCH, {
			LT = { -6, 0, 0, 0, -0.55, 0 }, UT = { -32, 10, 0 }, H = { -15, 0, 0 },
			RUA = { 25, 0, 0 }, RLA = { 0, 0, 0 }, RH = { -40, 0, 0 }, LUA = { -30, 0, -25 }, LLA = { 30, 0, 0 },
		}) },
		{ t = 0.56, p = { UT = { -36, 10, 0 } } },
		{ t = 1.2, reset = true, m = { "End" } },
	},
}

Data.TKThrow = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.12, m = { "Lift" }, p = { UT = { 4, 10, 0 }, RUA = { 95, 0, 0 }, RLA = { 8, 0, 0 }, RH = { -25, 0, 0 } } },
		-- wind the arm across the chest
		{ t = 0.35, e = "snap", p = { UT = { -5, 40, 0 }, H = { 0, 30, 0 }, RUA = { 90, 0, -60 }, RLA = { 25, 0, 0 } } },
		{ t = 0.48, e = "settle", m = { "Throw" }, p = join(LUNGE_L, {
			LT = { -4, -10, 0, 0, -0.3, 0 }, UT = { -8, -45, 0 }, H = { 0, -35, 0 },
			RUA = { 90, 0, 75 }, RLA = { 5, 0, 0 }, RH = { 20, 0, 0 }, LUA = { 30, 0, -40 }, LLA = { 30, 0, 0 },
		}) },
		{ t = 0.6, p = { UT = { -10, -50, 0 } } },
		{ t = 1.0, reset = true, m = { "End" } },
	},
}

Data.ObjectBarrage = {
	priority = "Action2", fadeIn = 0.1, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true },
		-- palms down: drawing the debris out of the floor
		{ t = 0.2, p = join(CROUCH, {
			LT = { 0, 0, 0, 0, -0.3, 0 }, UT = { -6, 0, 0 }, H = { -10, 0, 0 },
			RUA = { 15, 0, 30 }, RLA = { 35, 0, 0 }, RH = { -30, 0, 0 }, LUA = { 15, 0, -30 }, LLA = { 35, 0, 0 }, LH = { -30, 0, 0 },
		}) },
		{ t = 0.5, m = { "Lift" }, p = join(FLOAT, {
			LT = { 0, 0, 0, 0, 0, 0 }, UT = { 12, 0, 0 }, H = { 18, 0, 0 },
			RUA = { 100, 0, 35 }, RLA = { 15, 0, 0 }, RH = { -10, 0, 0 }, LUA = { 100, 0, -35 }, LLA = { 15, 0, 0 }, LH = { -10, 0, 0 },
		}) },
		{ t = 0.85, e = "snap", p = { UT = { 16, 0, 0 }, RUA = { 120, 0, 40 }, LUA = { 120, 0, -40 } } },
		{ t = 0.98, e = "settle", m = { "Launch" }, p = join(FLOAT, DOUBLE_PALM, { LT = { -10, 0, 0, 0, 0, 0 }, RUL = { 30, 0, 6 }, RLL = { -50, 0, 0 } }) },
		{ t = 1.1, p = { UT = { -24, 0, 0 } } },
		{ t = 1.4, p = join(FLOAT, { LT = { 0, 0, 0 }, UT = { 0, 0, 0 }, RUA = { 20, 0, 40 }, RLA = { 20, 0, 0 }, LUA = { 20, 0, -40 }, LLA = { 20, 0, 0 } }) },
		{ t = 1.6, reset = true, m = { "End" } },
	},
}

Data.ForcePush = {
	priority = "Action2", fadeIn = 0.05, fadeOut = 0.25,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		{ t = 0.13, e = "linear", p = join(CROUCH, {
			LT = { 0, -10, 0, 0, -0.3, 0 }, UT = { -6, -30, 0 },
			RUA = { -25, 0, 20 }, RLA = { 95, 0, 0 }, RH = { 20, 0, 0 }, LUA = { 45, 0, -20 }, LLA = { 50, 0, 0 },
		}) },
		{ t = 0.22, e = "settle", m = { "Push" }, p = join(LUNGE_L, {
			LT = { -4, 15, 0, 0, -0.35, 0 }, UT = { -12, 25, 0 }, H = { 0, -15, 0 },
			RUA = { 100, 0, 22 }, RLA = { 0, 0, 0 }, RH = { 60, 0, 0 }, LUA = { -25, 0, -25 }, LLA = { 30, 0, 0 },
		}) },
		{ t = 0.34, p = { UT = { -14, 28, 0 }, RUA = { 100, 0, 26 } } },
		{ t = 0.8, reset = true, m = { "End" } },
	},
}

Data.ForceCrush = {
	priority = "Action2", fadeIn = 0.08, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true },
		{ t = 0.15, m = { "Lift" }, p = { UT = { 4, 15, 0 }, H = { 0, -10, 0 }, RUA = { 100, 0, 0 }, RLA = { 5, 0, 0 }, RH = { -20, 0, 0 } } },
		-- the fist closes slowly against resistance; arm trembles
		{ t = 0.3, e = "linear", p = { UT = { 2, 17, 0 }, RUA = { 102, 0, 2 }, RH = { -12, 0, 0 } } },
		{ t = 0.4, e = "linear", p = { RUA = { 99, 0, -2 }, RH = { -5, 0, 0 } } },
		{ t = 0.5, e = "linear", p = { RUA = { 103, 0, 2 }, RH = { 2, 0, 0 } } },
		{ t = 0.6, e = "linear", p = { RUA = { 100, 0, -2 }, RH = { 10, 0, 0 } } },
		{ t = 0.7, e = "snap", p = { UT = { 6, 18, 0 }, RUA = { 106, 0, 0 }, RH = { 20, 0, 0 } } },
		{ t = 0.78, e = "settle", m = { "Crush" }, p = join(CROUCH, {
			LT = { 0, 0, 0, 0, -0.3, 0 }, UT = { -12, 20, 0 }, H = { -12, -10, 0 },
			RUA = { 80, 0, 0 }, RLA = { 35, 0, 0 }, RH = { -30, 0, 0 },
		}) },
		{ t = 0.9, p = { UT = { -14, 20, 0 } } },
		{ t = 1.3, reset = true, m = { "End" } },
	},
}

Data.FloatingCombo = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.2, m = { "Lift" }, p = TK_HOLD },
		{ t = 0.36, e = "snap", p = join(CROUCH, { LT = { 0, -15, 0, 0, -0.3, 0 }, UT = { -6, -30, 0 }, RUA = { -25, 0, 20 }, RLA = { 95, 0, 0 } }) },
		{ t = 0.45, e = "settle", m = { "Hit" }, p = join(LUNGE_L, PALM_R, { LT = { -4, 20, 0, 0, -0.35, 0 } }) },
		{ t = 0.58, e = "snap", p = join(STAND, { LT = { 0, 40, 0, 0, -0.1, 0 }, UT = { 0, 20, 0 }, RUA = { 20, 0, 50 }, LUA = { 20, 0, -50 } }) },
		-- spinning kick into the floating body
		{ t = 0.68, e = "settle", m = { "Hit" }, p = {
			LT = { 0, -70, 0, 0, 0.2, 0 }, UT = { -5, 0, 15 }, H = { 0, 60, 0 },
			RUL = { 20, 0, 80 }, RLL = { -10, 0, 0 }, RF = { 0, 0, 0 }, LUL = { 0, 0, -8 }, LLL = { -15, 0, 0 },
			RUA = { 10, 0, 60 }, RLA = { 20, 0, 0 }, LUA = { 10, 0, -60 }, LLA = { 20, 0, 0 },
		} },
		{ t = 0.8, e = "snap", p = join(CROUCH, { LT = { 0, 0, 0, 0, -0.5, 0 }, UT = { -15, -15, 0 }, H = { 0, 0, 0 }, RUA = { -10, 0, 20 }, RLA = { 110, 0, 0 }, LUA = { 40, 0, -20 }, LLA = { 80, 0, 0 } }) },
		{ t = 0.9, e = "settle", m = { "Hit" }, p = join(STAND, { LT = { 0, 15, 0, 0, 0.3, 0 }, UT = { 12, 25, 0 }, H = { 20, -10, 0 }, RUA = { 175, 0, -5 }, RLA = { 20, 0, 0 } }) },
		{ t = 1.1, e = "snap", p = join(CROUCH, { LT = { 0, 0, 0, 0, -0.35, 0 }, UT = { 0, 0, 0 }, H = { 0, 0, 0 }, RUA = { -25, 0, 20 }, RLA = { 110, 0, 0 }, LUA = { -25, 0, -20 }, LLA = { 110, 0, 0 } }) },
		{ t = 1.2, e = "settle", m = { "Launch" }, p = join(LUNGE_L, DOUBLE_PALM) },
		{ t = 1.35, p = { UT = { -24, 0, 0 } } },
		{ t = 1.8, reset = true, m = { "End" } },
	},
}

Data.BarrierHold = {
	priority = "Action3", fadeIn = 0.12, fadeOut = 0.2, looped = true, upperBody = true,
	keyframes = {
		{ t = 0, p = join(STANCE, { UT = { -6, 0, 0 }, H = { -4, 0, 0 }, RUA = { 95, 0, 45 }, RLA = { 25, 0, 0 }, RH = { 40, 0, 0 }, LUA = { 95, 0, -45 }, LLA = { 25, 0, 0 }, LH = { 40, 0, 0 } }) },
		{ t = 0.6, p = { UT = { -8, 0, 0 }, RUA = { 98, 0, 48 }, LUA = { 98, 0, -48 } } },
		{ t = 1.2, p = { UT = { -6, 0, 0 }, RUA = { 95, 0, 45 }, LUA = { 95, 0, -45 } } },
	},
}

-- VOID REND (F): blink the enemy to you, one enormous punch that detonates,
-- blink into the sky above them, catch them in telekinesis, and crush them out of existence.
Data.VoidRend = {
	priority = "Action4", fadeIn = 0.06, fadeOut = 0.35,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		-- a lazy beckoning hand: "come here"
		{ t = 0.12, e = "settle", p = { UT = { 2, 12, 0 }, H = { 0, -8, 0 }, RUA = { 100, 0, 10 }, RLA = { 10, 0, 0 }, RH = { -20, 0, 0 } } },
		{ t = 0.2, e = "snap", m = { "Pull" }, p = { RUA = { 70, 0, 20 }, RLA = { 60, 0, 0 }, RH = { 10, 0, 0 } } },
		-- coil everything into one punch
		{ t = 0.34, e = "snap", p = join(DEEP, {
			LT = { -6, -25, 0, 0, -0.7, 0 }, UT = { -12, -45, 0 }, H = { 0, 35, 0 },
			RUA = { -50, 0, 40 }, RLA = { 115, 0, 0 }, RH = { 0, 0, 0 }, LUA = { 70, 0, -10 }, LLA = { 70, 0, 0 },
		}) },
		{ t = 0.42, e = "settle", m = { "Hit" }, p = join(LUNGE_L, {
			LT = { -10, 30, 0, 0, -0.5, 0 }, UT = { -20, 34, 0 }, H = { 0, -25, 0 },
			RUA = { 106, 0, 30 }, RLA = { 0, 0, 0 }, RH = { 10, 0, 0 }, LUA = { -40, 0, -30 }, LLA = { 60, 0, 0 },
		}) },
		{ t = 0.62, p = { UT = { -22, 38, 0 }, RUA = { 106, 0, 34 } } },
		{ t = 0.8, e = "linear", m = { "Vanish" }, p = VANISH },
		-- waiting in the sky: calm, arms loose, one knee up
		{ t = 0.9, e = "smooth", m = { "Appear" }, p = join(FLOAT, {
			LT = { 0, 0, 0 }, UT = { 4, 0, 0 }, H = { -18, 0, 0 },
			RUA = { 10, 0, 25 }, RLA = { 30, 0, 0 }, RH = { 0, 0, 0 }, LUA = { 10, 0, -25 }, LLA = { 30, 0, 0 }, LH = { 0, 0, 0 },
		}) },
		{ t = 1.3, e = "snap", p = { UT = { 2, 0, 0 }, H = { -22, 0, 0 } } },
		-- the catch: hand snaps out, palm open
		{ t = 1.45, e = "settle", m = { "Grab" }, p = { UT = { -10, 15, 0 }, H = { -25, -10, 0 }, RUA = { 70, 0, 10 }, RLA = { 5, 0, 0 }, RH = { -30, 0, 0 } } },
		-- squeezing against resistance
		{ t = 1.65, e = "linear", p = { RUA = { 72, 0, 12 }, RH = { -15, 0, 0 }, UT = { -12, 17, 0 } } },
		{ t = 1.8, e = "linear", p = { RUA = { 68, 0, 8 }, RH = { -5, 0, 0 } } },
		{ t = 1.95, e = "linear", p = { RUA = { 73, 0, 12 }, RH = { 5, 0, 0 } } },
		{ t = 2.1, e = "snap", p = { UT = { -8, 20, 0 }, RUA = { 78, 0, 10 }, RH = { 20, 0, 0 } } },
		-- crush: fist slams shut and the whole body tenses
		{ t = 2.2, e = "settle", m = { "Destroy" }, p = {
			UT = { -24, 18, 0 }, H = { -30, -10, 0 },
			RUA = { 50, 0, 0 }, RLA = { 50, 0, 0 }, RH = { -30, 0, 0 }, LUA = { -20, 0, -40 }, LLA = { 40, 0, 0 },
		} },
		{ t = 2.5, p = { UT = { -20, 15, 0 } } },
		{ t = 3.1, reset = true, m = { "End" } },
	},
}

----------------------------------------------------------------------
-- COMBINED
----------------------------------------------------------------------
Data.GravityDrop = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.2, m = { "Lift" }, p = TK_HOLD },
		{ t = 0.45, e = "snap", p = { UT = { 12, 15, 0 }, H = { 22, -10, 0 }, RUA = { 165, 0, 0 } } },
		{ t = 0.5, e = "linear", m = { "Vanish" }, p = VANISH },
		{ t = 0.58, e = "snap", m = { "Appear" }, p = join(TUCK, {
			LT = { 0, 0, 0 }, UT = { 14, 0, 0 }, H = { -20, 0, 0 },
			RUA = { 170, 0, 8 }, RLA = { 10, 0, 0 }, LUA = { 170, 0, -8 }, LLA = { 10, 0, 0 },
		}) },
		{ t = 0.72, e = "settle", m = { "Slam" }, p = {
			LT = { -10, 0, 0 }, UT = { -40, 0, 0 }, H = { -10, 0, 0 },
			RUA = { 30, 0, 15 }, RLA = { 0, 0, 0 }, LUA = { 30, 0, -15 }, LLA = { 0, 0, 0 },
			RUL = { -10, 0, 4 }, RLL = { -5, 0, 0 }, LUL = { 20, 0, -4 }, LLL = { -20, 0, 0 },
		} },
		{ t = 0.95, p = { UT = { -20, 0, 0 }, RUA = { 30, 0, 40 }, LUA = { 30, 0, -40 } } },
		{ t = 1.2, e = "settle", p = join(DEEP, { LT = { -8, 0, 0, 0, -0.8, 0 }, UT = { -20, 0, 0 }, H = { 15, 0, 0 } }) },
		{ t = 1.6, reset = true, m = { "End" } },
	},
}

Data.SkywardAmbush = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "snap" },
		{ t = 0.14, e = "snap", p = join(CROUCH, { LT = { 0, 0, 0, 0, -0.45, 0 }, UT = { -15, 10, 0 }, RUA = { -20, 0, 15 }, RLA = { 40, 0, 0 }, RH = { -30, 0, 0 } }) },
		-- the upward fling
		{ t = 0.3, e = "settle", m = { "Launch" }, p = join(STAND, { LT = { 0, 0, 0, 0, 0.2, 0 }, UT = { 10, 10, 0 }, H = { 25, 0, 0 }, RUA = { 172, 0, 0 }, RLA = { 5, 0, 0 }, RH = { 10, 0, 0 } }) },
		{ t = 0.42, e = "linear", m = { "Vanish" }, p = VANISH },
		-- re-form midair, coiled for a roundhouse
		{ t = 0.5, e = "snap", m = { "Appear" }, p = {
			LT = { 0, 60, 0, 0, 0, 0 }, UT = { 0, -20, 0 }, H = { 0, -30, 0 },
			RUL = { 60, 0, 30 }, RLL = { -90, 0, 0 }, LUL = { 40, 0, -10 }, LLL = { -80, 0, 0 },
			RUA = { 20, 0, 60 }, RLA = { 30, 0, 0 }, LUA = { 20, 0, -60 }, LLA = { 30, 0, 0 },
		} },
		{ t = 0.6, e = "settle", m = { "Hit" }, p = { LT = { 0, -80, 0 }, UT = { -5, 10, 20 }, H = { 0, 70, 0 }, RUL = { 30, 0, 85 }, RLL = { -5, 0, 0 } } },
		{ t = 0.9, p = join(TUCK, { LT = { 0, -20, 0 }, UT = { 0, 0, 0 }, H = { 0, 0, 0 }, RUA = { 30, 0, 45 }, LUA = { 30, 0, -45 } }) },
		{ t = 1.4, reset = true, m = { "End" } },
	},
}

do
	local kfs = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.2, m = { "Lift" }, p = TK_HOLD },
	}
	local variants = {
		PALM_R,
		PALM_L,
		DOUBLE_PALM,
		join(TK_HOLD, { LUA = { 60, 0, -30 }, LLA = { 40, 0, 0 }, UT = { 0, 20, 0 } }),
	}
	local s = 0.45
	for _, v in ipairs(variants) do
		table.insert(kfs, { t = s, e = "linear", m = { "Vanish" }, p = VANISH })
		table.insert(kfs, { t = s + 0.05, e = "snap", m = { "Appear" }, p = join(STANCE, CROUCH, { LT = { 0, 0, 0, 0, -0.3, 0 } }, v) })
		table.insert(kfs, { t = s + 0.1, e = "settle", m = { "Hit" }, p = v })
		s += 0.25
	end
	-- s == 1.45
	table.insert(kfs, { t = s + 0.05, e = "snap", p = join(STANCE, TK_HOLD, { RH = { 20, 0, 0 } }) })
	table.insert(kfs, { t = s + 0.15, e = "settle", m = { "Crush" }, p = join(CROUCH, {
		LT = { 0, 0, 0, 0, -0.3, 0 }, UT = { -12, 20, 0 }, H = { -12, -10, 0 }, RUA = { 80, 0, 0 }, RLA = { 35, 0, 0 }, RH = { -30, 0, 0 },
	}) })
	table.insert(kfs, { t = 2.0, reset = true, m = { "End" } })
	Data.PhantomOrbit = { priority = "Action2", fadeIn = 0.06, fadeOut = 0.3, keyframes = kfs }
end

Data.ReversePull = {
	priority = "Action2", fadeIn = 0.06, fadeOut = 0.3,
	keyframes = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.12, e = "snap", p = { UT = { 0, 15, 0 }, RUA = { 95, 0, 0 }, RLA = { 0, 0, 0 }, RH = { -20, 0, 0 } } },
		-- yank: whole body leans back into it
		{ t = 0.22, e = "smooth", m = { "Pull" }, p = {
			LT = { 6, 0, 0, 0, -0.25, 0 }, UT = { 10, -35, 0 }, H = { 0, 20, 0 },
			RUA = { 20, 0, 10 }, RLA = { 125, 0, 0 }, RH = { -30, 0, 0 },
			LUL = { 25, 0, -4 }, LLL = { -30, 0, 0 }, RUL = { -5, 0, 2 }, RLL = { -20, 0, 0 },
		} },
		{ t = 0.42, e = "linear", m = { "Vanish" }, p = VANISH },
		{ t = 0.5, e = "snap", m = { "Appear" }, p = join(CROUCH, {
			LT = { 0, 0, 0, 0, -0.45, 0 }, UT = { -10, 0, 0 }, H = { 0, 0, 0 },
			RUA = { -30, 0, 20 }, RLA = { 100, 0, 0 }, LUA = { -30, 0, -20 }, LLA = { 100, 0, 0 },
		}) },
		{ t = 0.62, e = "settle", m = { "Launch" }, p = join(LUNGE_L, DOUBLE_PALM, { LT = { -8, 0, 0, 0, -0.4, 0 } }) },
		{ t = 0.75, p = { UT = { -24, 0, 0 } } },
		{ t = 1.3, reset = true, m = { "End" } },
	},
}

do
	local kfs = {
		{ t = 0, reset = true },
		{ t = 0.35, p = join(CROUCH, {
			LT = { 0, 0, 0, 0, -0.3, 0 }, UT = { -8, 0, 0 }, H = { -12, 0, 0 },
			RUA = { 10, 0, 55 }, RLA = { 20, 0, 0 }, RH = { -20, 0, 0 }, LUA = { 10, 0, -55 }, LLA = { 20, 0, 0 }, LH = { -20, 0, 0 },
		}) },
		{ t = 0.6, e = "snap", m = { "Lift" }, p = join(STAND, {
			LT = { 0, 0, 0, 0, -0.05, 0 }, UT = { 12, 0, 0 }, H = { 20, 0, 0 },
			RUA = { 10, 0, 115 }, RLA = { 10, 0, 0 }, LUA = { 10, 0, -115 }, LLA = { 10, 0, 0 },
		}) },
	}
	local s = 0.85
	for _, v in ipairs({ JAB, HOOK, DOUBLE_PALM }) do
		table.insert(kfs, { t = s, e = "linear", m = { "Vanish" }, p = VANISH })
		table.insert(kfs, { t = s + 0.05, e = "snap", m = { "Appear" }, p = join(STANCE, TUCK, { LT = { 0, 0, 0 } }, v) })
		table.insert(kfs, { t = s + 0.1, e = "settle", m = { "Hit" }, p = v })
		s += 0.25
	end
	-- s == 1.6
	table.insert(kfs, { t = 1.65, e = "linear", m = { "Vanish" }, p = VANISH })
	-- gather everything inward, balled up in midair
	table.insert(kfs, { t = 1.72, e = "smooth", m = { "Appear" }, p = join(TUCK, {
		LT = { 0, 0, 0 }, UT = { -25, 0, 0 }, H = { -25, 0, 0 },
		RUA = { 60, 0, -30 }, RLA = { 120, 0, 0 }, RH = { 0, 0, 0 }, LUA = { 60, 0, 30 }, LLA = { 120, 0, 0 }, LH = { 0, 0, 0 },
		RUL = { 70, 0, 4 }, LUL = { 70, 0, -4 }, LLL = { -100, 0, 0 },
	}) })
	table.insert(kfs, { t = 2.2, e = "snap", p = { UT = { -30, 0, 0 }, RUA = { 55, 0, -35 }, LUA = { 55, 0, 35 } } })
	table.insert(kfs, { t = 2.3, e = "settle", m = { "Explode" }, p = {
		UT = { 18, 0, 0 }, H = { 30, 0, 0 },
		RUA = { 20, 0, 125 }, RLA = { 0, 0, 0 }, RH = { 30, 0, 0 }, LUA = { 20, 0, -125 }, LLA = { 0, 0, 0 }, LH = { 30, 0, 0 },
		RUL = { -5, 0, 30 }, RLL = { -5, 0, 0 }, RF = { 0, 0, 0 }, LUL = { -5, 0, -30 }, LLL = { -5, 0, 0 }, LF = { 0, 0, 0 },
	} })
	table.insert(kfs, { t = 2.45, p = { UT = { 16, 0, 0 }, RUA = { 20, 0, 115 }, LUA = { 20, 0, -115 } } })
	table.insert(kfs, { t = 3.0, reset = true, m = { "End" } })
	Data.Singularity = { priority = "Action4", fadeIn = 0.1, fadeOut = 0.35, keyframes = kfs }
end

return Data
]======])
put("game.ReplicatedStorage.Kapri", "AnimationLibrary", "ModuleScript", [======[-- ReplicatedStorage.Kapri.AnimationLibrary (ModuleScript)
-- Turns AnimationData into:
--   * Definitions (priority, length, markers) that client AND server read,
--     so ability timing always matches the animation.
--   * KeyframeSequences (Build) for Studio preview and for uploading.

local AnimationData = require(script.Parent.AnimationData)

local Library = {}

local SHORT = {
	LT = "LowerTorso", UT = "UpperTorso", H = "Head",
	RUA = "RightUpperArm", RLA = "RightLowerArm", RH = "RightHand",
	LUA = "LeftUpperArm", LLA = "LeftLowerArm", LH = "LeftHand",
	RUL = "RightUpperLeg", RLL = "RightLowerLeg", RF = "RightFoot",
	LUL = "LeftUpperLeg", LLL = "LeftLowerLeg", LF = "LeftFoot",
}

-- R15 pose hierarchy (a Pose's children are the parts it drives through joints)
local TREE = {
	HumanoidRootPart = { "LowerTorso" },
	LowerTorso = { "UpperTorso", "LeftUpperLeg", "RightUpperLeg" },
	UpperTorso = { "Head", "LeftUpperArm", "RightUpperArm" },
	LeftUpperArm = { "LeftLowerArm" }, LeftLowerArm = { "LeftHand" },
	RightUpperArm = { "RightLowerArm" }, RightLowerArm = { "RightHand" },
	LeftUpperLeg = { "LeftLowerLeg" }, LeftLowerLeg = { "LeftFoot" },
	RightUpperLeg = { "RightLowerLeg" }, RightLowerLeg = { "RightFoot" },
}

local LOWER_BODY = {
	LowerTorso = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}

local EASING = {
	smooth = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.InOut },
	snap = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.In },
	settle = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.Out },
	linear = { Enum.PoseEasingStyle.Linear, Enum.PoseEasingDirection.In },
	hold = { Enum.PoseEasingStyle.Constant, Enum.PoseEasingDirection.In },
}

local function copy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = v
	end
	return c
end

local function toCFrame(v)
	if not v then
		return CFrame.identity
	end
	return CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0)
		* CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0))
end

----------------------------------------------------------------------
-- Resolve every animation once at require time
----------------------------------------------------------------------
Library.Definitions = {}

for name, raw in pairs(AnimationData) do
	if type(raw) == "table" and raw.keyframes then
		local current = copy(AnimationData.STANCE)
		local frames, markers = {}, {}
		for _, kf in ipairs(raw.keyframes) do
			if kf.reset then
				current = copy(AnimationData.STANCE)
			end
			if kf.p then
				for k, v in pairs(kf.p) do
					current[k] = v
				end
			end
			table.insert(frames, { t = kf.t, ease = kf.e or "smooth", pose = copy(current), markers = kf.m or {} })
			for _, m in ipairs(kf.m or {}) do
				table.insert(markers, { name = m, time = kf.t })
			end
		end
		table.sort(markers, function(a, b)
			return a.time < b.time
		end)
		Library.Definitions[name] = {
			name = name,
			priority = Enum.AnimationPriority[raw.priority or "Action"],
			looped = raw.looped == true,
			upperBody = raw.upperBody == true,
			fadeIn = raw.fadeIn or 0.08,
			fadeOut = raw.fadeOut or 0.2,
			length = frames[#frames].t,
			frames = frames,
			markers = markers,
		}
	end
end

function Library.Get(name)
	return Library.Definitions[name]
end

-- Ordered list of { name, time } for an animation.
function Library.GetMarkers(name)
	local def = Library.Definitions[name]
	return def and def.markers or {}
end

----------------------------------------------------------------------
-- Build a KeyframeSequence (client / Studio only)
----------------------------------------------------------------------
local function buildPose(partName, frame, def)
	local pose = Instance.new("Pose")
	pose.Name = partName
	local short
	for s, full in pairs(SHORT) do
		if full == partName then
			short = s
			break
		end
	end
	pose.CFrame = toCFrame(short and frame.pose[short])
	if partName == "HumanoidRootPart" or (def.upperBody and LOWER_BODY[partName]) then
		pose.Weight = 0
	else
		pose.Weight = 1
	end
	local ease = EASING[frame.ease] or EASING.smooth
	pose.EasingStyle = ease[1]
	pose.EasingDirection = ease[2]
	for _, child in ipairs(TREE[partName] or {}) do
		buildPose(child, frame, def).Parent = pose
	end
	return pose
end

function Library.Build(name)
	local def = Library.Definitions[name]
	assert(def, "Unknown Kapri animation: " .. tostring(name))
	local seq = Instance.new("KeyframeSequence")
	seq.Name = name
	seq.Priority = def.priority
	seq.Loop = def.looped
	for _, frame in ipairs(def.frames) do
		local kf = Instance.new("Keyframe")
		kf.Time = frame.t
		buildPose("HumanoidRootPart", frame, def).Parent = kf
		for _, markerName in ipairs(frame.markers) do
			local marker = Instance.new("KeyframeMarker")
			marker.Name = markerName
			kf:AddMarker(marker)
		end
		kf.Parent = seq
	end
	return seq
end

return Library
]======])
put("game.ReplicatedStorage.Kapri", "AnimationController", "ModuleScript", [======[-- ReplicatedStorage.Kapri.AnimationController (ModuleScript, used by the client)
-- Owns Kapri's AnimationTracks. One "action slot": starting a new attack
-- fades out the previous one, so tracks never fight each other.
-- Knows nothing about damage or hitboxes.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Library = require(script.Parent.AnimationLibrary)

local Controller = {}
Controller.__index = Controller

local registeredIds = {} -- name -> temp id, so we only register once per session

local function resolveId(name)
	local id = Config.AnimationIds[name]
	if id and id ~= "" then
		return id
	end
	if registeredIds[name] then
		return registeredIds[name]
	end
	if not RunService:IsStudio() then
		warn(("[Kapri] No uploaded AnimationId for %s. Set Config.AnimationIds.%s before publishing."):format(name, name))
		return nil
	end
	-- Studio preview: build the KeyframeSequence and register a temporary id.
	local ok, result = pcall(function()
		return KeyframeSequenceProvider:RegisterKeyframeSequence(Library.Build(name))
	end)
	if not ok then
		warn("[Kapri] Could not register animation", name, result)
		return nil
	end
	registeredIds[name] = result
	return result
end

function Controller.new(character)
	local humanoid = character:WaitForChild("Humanoid")
	local animator = humanoid:WaitForChild("Animator")
	local self = setmetatable({
		character = character,
		animator = animator,
		tracks = {},
		current = nil,
		currentName = nil,
	}, Controller)
	-- Preload every track so the first press never stutters.
	for name in pairs(Library.Definitions) do
		self:GetTrack(name)
	end
	return self
end

function Controller:GetTrack(name)
	local track = self.tracks[name]
	if track then
		return track
	end
	local def = Library.Get(name)
	local id = def and resolveId(name)
	if not id then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = id
	track = self.animator:LoadAnimation(animation)
	track.Priority = def.priority
	track.Looped = def.looped
	self.tracks[name] = track
	return track
end

-- Plays an action animation. Returns the track (or nil).
function Controller:Play(name, speed)
	local def = Library.Get(name)
	local track = self:GetTrack(name)
	if not (def and track) then
		return nil
	end
	if self.current and self.current ~= track and self.current.IsPlaying then
		-- blend out the old action over the new one's fade-in
		self.current:Stop(def.fadeIn)
	end
	track:Play(def.fadeIn, 1, speed or 1)
	self.current = track
	self.currentName = name
	return track
end

function Controller:Stop(name)
	local track = self.tracks[name]
	local def = Library.Get(name)
	if track and track.IsPlaying then
		track:Stop(def and def.fadeOut or 0.2)
	end
	if self.current == track then
		self.current, self.currentName = nil, nil
	end
end

function Controller:StopAll(fade)
	for _, track in pairs(self.tracks) do
		if track.IsPlaying then
			track:Stop(fade or 0.15)
		end
	end
	self.current, self.currentName = nil, nil
end

-- Calls fn(markerName) every time a marker fires on this animation.
function Controller:OnMarker(name, markerName, fn)
	local track = self:GetTrack(name)
	if track then
		return track:GetMarkerReachedSignal(markerName):Connect(function()
			fn(markerName)
		end)
	end
end

return Controller
]======])
put("game.ReplicatedStorage.Kapri", "Effects", "ModuleScript", [======[-- ReplicatedStorage.Kapri.Effects (ModuleScript, client)
-- Every visual: distortion blinks, afterimages, telekinetic aura, shockwaves,
-- crush implosions, barrier and explosions. The server tells every client
-- which effect to play; nothing here touches gameplay.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)

local PRIMARY, CORE, DARK = Config.Colors.Primary, Config.Colors.Core, Config.Colors.Dark

local Effects = {}

local folder = workspace:FindFirstChild("KapriFX_Local")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "KapriFX_Local"
	folder.Parent = workspace
end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = folder
	return p
end

local function sphere(pos, size0, size1, color, t, trans0, material, style)
	local p = newPart({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size0,
		CFrame = CFrame.new(pos),
		Color = color,
		Transparency = trans0 or 0.2,
		Material = material or Enum.Material.Neon,
	})
	tween(p, t, { Size = Vector3.one * size1, Transparency = 1 }, style)
	Debris:AddItem(p, t + 0.05)
	return p
end

-- Flat expanding disc (a shockwave). axisCF's UpVector is the disc normal.
local function disc(axisCF, d0, d1, color, t, trans0)
	local p = newPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, d0, d0),
		CFrame = axisCF * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Transparency = trans0 or 0.35,
	})
	tween(p, t, { Size = Vector3.new(0.05, d1, d1), Transparency = 1 })
	Debris:AddItem(p, t + 0.05)
	return p
end

local function burst(pos, count, color, speed, size, lifetime)
	local holder = newPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(pos) })
	local att = Instance.new("Attachment")
	att.Parent = holder
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(CORE, color)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new((speed or 25) * 0.5, speed or 25)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(lifetime or 0.25, (lifetime or 0.25) * 1.8)
	pe.Drag = 6
	pe.Rate = 0
	pe.Parent = att
	pe:Emit(count or 20)
	Debris:AddItem(holder, 1.5)
end

local function flashLight(pos, brightness, range, t)
	local holder = newPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(pos) })
	local light = Instance.new("PointLight")
	light.Color = PRIMARY
	light.Brightness = brightness or 6
	light.Range = range or 14
	light.Parent = holder
	tween(light, t or 0.35, { Brightness = 0 })
	Debris:AddItem(holder, (t or 0.35) + 0.05)
end

----------------------------------------------------------------------
-- Camera shake (only for the local player, scaled by distance)
----------------------------------------------------------------------
local shakeAmount, shakeUntil, shakeDur = 0, 0, 0
RunService:BindToRenderStep("KapriShake", Enum.RenderPriority.Camera.Value + 1, function()
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local now = os.clock()
	if now < shakeUntil then
		local k = (shakeUntil - now) / shakeDur
		local a = shakeAmount * k
		hum.CameraOffset = Vector3.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, (math.random() - 0.5) * a)
	elseif hum.CameraOffset ~= Vector3.zero and shakeAmount > 0 then
		hum.CameraOffset = Vector3.zero
		shakeAmount = 0
	end
end)

function Effects.Shake(pos, intensity, duration)
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local falloff = 1
	if root and pos then
		falloff = math.clamp(1 - (root.Position - pos).Magnitude / 70, 0, 1)
	end
	local a = (intensity or 1) * falloff
	if a <= 0.02 then
		return
	end
	shakeAmount = math.max(shakeAmount, a)
	shakeDur = duration or 0.25
	shakeUntil = os.clock() + shakeDur
end

----------------------------------------------------------------------
-- Teleport
----------------------------------------------------------------------
-- Ghost copy of the character that dissolves where Kapri used to be.
function Effects.Afterimage(character, driftDir)
	if not character then
		return
	end
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 then
			local ok, ghost = pcall(function()
				return d:Clone()
			end)
			if ok and ghost then
				ghost:ClearAllChildren()
				ghost.Anchored = true
				ghost.CanCollide = false
				ghost.CanQuery = false
				ghost.CanTouch = false
				ghost.CastShadow = false
				ghost.Massless = true
				ghost.Material = Enum.Material.ForceField
				ghost.Color = PRIMARY
				ghost.Transparency = 0
				ghost.CFrame = d.CFrame
				ghost.Parent = folder
				local goal = { Transparency = 1 }
				if driftDir then
					goal.CFrame = d.CFrame + driftDir * 1.5
				end
				tween(ghost, 0.4, goal)
				Debris:AddItem(ghost, 0.45)
			end
		end
	end
end

function Effects.Vanish(character, cf)
	local pos = cf.Position
	Effects.Afterimage(character, -cf.LookVector)
	sphere(pos, 3, 9, PRIMARY, 0.28, 0.1, Enum.Material.ForceField)
	sphere(pos, 4, 0.4, CORE, 0.18, 0.2)
	disc(CFrame.new(pos - Vector3.new(0, 2.6, 0)), 2, 10, PRIMARY, 0.3, 0.4)
	burst(pos, 18, PRIMARY, 22, 0.5, 0.2)
	flashLight(pos, 5, 12, 0.25)
end

function Effects.Appear(pos)
	-- space folds inward, then a crack of light
	sphere(pos, 9, 2.5, PRIMARY, 0.14, 0.6, Enum.Material.ForceField, Enum.EasingStyle.Quad)
	sphere(pos, 1, 5.5, CORE, 0.2, 0)
	disc(CFrame.new(pos - Vector3.new(0, 2.6, 0)), 1, 9, PRIMARY, 0.3, 0.3)
	burst(pos, 22, PRIMARY, 30, 0.6, 0.22)
	flashLight(pos, 7, 14, 0.3)
	Effects.Shake(pos, 0.25, 0.12)
end

----------------------------------------------------------------------
-- Hits
----------------------------------------------------------------------
function Effects.Impact(pos, scale)
	scale = scale or 1
	sphere(pos, 1 * scale, 6 * scale, CORE, 0.14, 0)
	sphere(pos, 2 * scale, 9 * scale, PRIMARY, 0.3, 0.3, Enum.Material.ForceField)
	local cam = workspace.CurrentCamera
	local facing = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
	disc(facing * CFrame.Angles(math.rad(90), 0, 0), 1, 8 * scale, PRIMARY, 0.25, 0.25)
	burst(pos, math.floor(16 * scale), PRIMARY, 35 * scale, 0.5, 0.2)
	flashLight(pos, 6 * scale, 12 * scale, 0.2)
	Effects.Shake(pos, 0.45 * scale, 0.18)
end

function Effects.GroundImpact(pos, scale)
	scale = scale or 1
	disc(CFrame.new(pos), 2, 26 * scale, PRIMARY, 0.45, 0.15)
	disc(CFrame.new(pos + Vector3.new(0, 0.2, 0)), 1, 14 * scale, CORE, 0.25, 0)
	sphere(pos, 3, 12 * scale, PRIMARY, 0.35, 0.2, Enum.Material.ForceField)
	burst(pos, math.floor(35 * scale), DARK, 45, 0.9, 0.35)
	burst(pos, math.floor(20 * scale), PRIMARY, 30, 0.6, 0.3)
	flashLight(pos, 9, 24 * scale, 0.45)
	Effects.Shake(pos, 1.1 * scale, 0.35)
end

function Effects.Shockwave(pos, dir)
	local cf = CFrame.lookAt(pos, pos + dir)
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			local c = cf + dir * (2 + i * 3)
			disc(c * CFrame.Angles(math.rad(90), 0, 0), 2 + i, 12 + i * 4, i == 0 and CORE or PRIMARY, 0.3, 0.3 + i * 0.15)
		end)
	end
	burst(pos + dir * 3, 25, PRIMARY, 45, 0.5, 0.25)
	flashLight(pos, 6, 16, 0.3)
	Effects.Shake(pos, 0.5, 0.2)
end

function Effects.Crush(pos)
	-- implosion rings, then a hard flash
	for i = 0, 2 do
		task.delay(i * 0.04, function()
			local p = sphere(pos, 11 - i * 2, 0.5, PRIMARY, 0.18, 0.7, Enum.Material.ForceField, Enum.EasingStyle.Quad)
			p.Transparency = 0.5
		end)
	end
	task.delay(0.16, function()
		sphere(pos, 0.5, 7, CORE, 0.18, 0)
		burst(pos, 40, PRIMARY, 50, 0.6, 0.25)
		flashLight(pos, 10, 18, 0.4)
		Effects.Shake(pos, 1, 0.3)
	end)
end

function Effects.Explosion(pos, radius)
	radius = radius or 16
	sphere(pos, 2, radius * 2, CORE, 0.25, 0)
	sphere(pos, 4, radius * 2.6, PRIMARY, 0.55, 0.1)
	sphere(pos, 6, radius * 3, PRIMARY, 0.7, 0.3, Enum.Material.ForceField)
	disc(CFrame.new(pos), 4, radius * 4, PRIMARY, 0.6, 0.2)
	disc(CFrame.new(pos) * CFrame.Angles(math.rad(70), 0, 0), 4, radius * 3, CORE, 0.45, 0.3)
	burst(pos, 80, PRIMARY, 80, 1.2, 0.5)
	flashLight(pos, 14, radius * 3, 0.8)
	Effects.Shake(pos, 2, 0.6)
end

-- A body coming apart: every piece glows purple, sheds sparks and burns away.
function Effects.Disintegrate(model)
	if not model then
		return
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = PRIMARY
	hl.OutlineColor = CORE
	hl.FillTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	tween(hl, 1.4, { FillTransparency = 1, OutlineTransparency = 1 })
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			burst(d.Position, 10, PRIMARY, 18, 0.5, 0.4)
			local start = os.clock()
			task.spawn(function()
				while d.Parent and os.clock() - start < 1.4 do
					d.LocalTransparencyModifier = (os.clock() - start) / 1.4
					task.wait()
				end
				if d.Parent then
					d.LocalTransparencyModifier = 1
				end
			end)
		elseif d:IsA("Decal") then
			tween(d, 1, { Transparency = 1 })
		end
	end
	Debris:AddItem(hl, 1.5)
end

function Effects.Telegraph(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if root then
		sphere(root.Position, 2, 6, Color3.fromRGB(255, 60, 60), 0.3, 0.3)
	end
end

----------------------------------------------------------------------
-- Telekinesis
----------------------------------------------------------------------
local auras = {}
function Effects.Aura(character, duration)
	local hand = character and character:FindFirstChild("RightHand")
	if not hand then
		return
	end
	if auras[character] then
		auras[character]:Destroy()
	end
	local att = Instance.new("Attachment")
	att.Name = "KapriAura"
	att.Parent = hand
	auras[character] = att
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(CORE, PRIMARY)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.25, 0.45)
	pe.Rate = 60
	pe.Parent = att
	local light = Instance.new("PointLight")
	light.Color = PRIMARY
	light.Brightness = 3
	light.Range = 8
	light.Parent = att
	task.delay(duration or 1, function()
		if att.Parent then
			pe.Enabled = false
			tween(light, 0.25, { Brightness = 0 })
			Debris:AddItem(att, 0.5)
		end
		if auras[character] == att then
			auras[character] = nil
		end
	end)
end

local holds = {}
function Effects.TKHold(model, duration)
	if not model then
		return
	end
	Effects.TKEnd(model)
	local hl = Instance.new("Highlight")
	hl.Name = "KapriTK"
	hl.FillColor = PRIMARY
	hl.OutlineColor = CORE
	hl.FillTransparency = 0.6
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local root = model:FindFirstChild("HumanoidRootPart")
	local pe
	if root then
		pe = Instance.new("ParticleEmitter")
		pe.Name = "KapriTKParticles"
		pe.Color = ColorSequence.new(PRIMARY, DARK)
		pe.LightEmission = 0.8
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 45
		pe.Parent = root
		sphere(root.Position, 7, 3, PRIMARY, 0.25, 0.6, Enum.Material.ForceField)
	end
	holds[model] = { hl, pe }
	if duration then
		task.delay(duration, function()
			if holds[model] and holds[model][1] == hl then
				Effects.TKEnd(model)
			end
		end)
	end
end

function Effects.TKEnd(model)
	local h = holds[model]
	if not h then
		return
	end
	holds[model] = nil
	local hl, pe = h[1], h[2]
	if hl and hl.Parent then
		tween(hl, 0.2, { FillTransparency = 1, OutlineTransparency = 1 })
		Debris:AddItem(hl, 0.25)
	end
	if pe and pe.Parent then
		pe.Enabled = false
		Debris:AddItem(pe, 0.7)
	end
end

local barriers = {}
function Effects.Barrier(character, on)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if on then
		if barriers[character] or not root then
			return
		end
		local shell = newPart({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 2,
			CFrame = root.CFrame,
			Color = PRIMARY,
			Transparency = 0.15,
			Material = Enum.Material.ForceField,
			Anchored = false,
			Massless = true,
		})
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = shell
		weld.Part1 = root
		weld.Parent = shell
		barriers[character] = shell
		tween(shell, 0.18, { Size = Vector3.one * 10 }, Enum.EasingStyle.Back)
		flashLight(root.Position, 5, 14, 0.4)
		task.spawn(function()
			local up = true
			while barriers[character] == shell and shell.Parent do
				tween(shell, 0.6, { Transparency = up and 0.35 or 0.15 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				up = not up
				task.wait(0.6)
			end
		end)
	else
		local shell = barriers[character]
		barriers[character] = nil
		if shell then
			tween(shell, 0.2, { Size = Vector3.one * 13, Transparency = 1 })
			Debris:AddItem(shell, 0.25)
		end
	end
end

function Effects.BarrierBlock(pos)
	sphere(pos, 1, 4, CORE, 0.15, 0)
	burst(pos, 14, PRIMARY, 25, 0.4, 0.2)
	Effects.Shake(pos, 0.3, 0.12)
end

return Effects
]======])
put("game.ServerScriptService", "KapriServer", "Script", [======[-- ServerScriptService.KapriServer (Script)
-- Receives ability requests, checks cooldowns, runs the ability, and
-- broadcasts effects. Child modules: Abilities, Blink, HitService, Telekinesis.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KapriShared = ReplicatedStorage:WaitForChild("Kapri")
local Config = require(KapriShared.Config)
local Remotes = KapriShared:WaitForChild("Remotes")
local AbilityRemote = Remotes:WaitForChild("Ability")
local EffectRemote = Remotes:WaitForChild("Effect")

local HitService = require(script.HitService)
local Blink = require(script.Blink)
local Abilities = require(script.Abilities)
local PowerAura = require(script.PowerAura)

local function fireEffect(kind, ...)
	EffectRemote:FireAllClients(kind, ...)
end
Blink.init(fireEffect)
Abilities.init(fireEffect)

----------------------------------------------------------------------
-- Per-player state
----------------------------------------------------------------------
local states = {} -- player -> { busy, cooldowns = {}, barrierToken }

local function getState(player)
	local s = states[player]
	if not s then
		s = { busy = false, cooldowns = {} }
		states[player] = s
	end
	return s
end
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

local function makeContext(player, aim, target)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and humanoid.Health > 0) then
		return nil
	end
	return {
		player = player,
		character = character,
		root = root,
		humanoid = humanoid,
		aim = aim,
		target = target,
		playAnim = function(name)
			EffectRemote:FireClient(player, "PlayAnim", name)
		end,
	}
end

-- Validates the client's target and falls back to the best nearby one.
local function chooseTarget(ctx, requested, range)
	local origin = ctx.root.Position
	if typeof(requested) == "Instance" and requested:IsA("Model") and requested ~= ctx.character
		and HitService.isAlive(requested)
		and (HitService.getRoot(requested).Position - origin).Magnitude <= range + 4 then
		return requested
	end
	local candidates = HitService.queryRadius(origin, range, { ctx.character })
	if #candidates == 0 then
		return nil
	end
	if ctx.aim then
		table.sort(candidates, function(a, b)
			return (HitService.getRoot(a).Position - ctx.aim).Magnitude < (HitService.getRoot(b).Position - ctx.aim).Magnitude
		end)
	end
	return candidates[1]
end

local function setCasting(ctx, on)
	ctx.humanoid.WalkSpeed = on and Config.CastWalkSpeed or Config.NormalWalkSpeed
	ctx.humanoid.AutoRotate = not on
end

local function run(player, abilityName, fn, ctx, state)
	state.busy = true
	setCasting(ctx, true)
	local ok, result = pcall(fn, ctx)
	if not ok then
		warn("[Kapri] ability", abilityName, "errored:", result)
	end
	if ctx.character.Parent then
		Blink.show(ctx.character)
		setCasting(ctx, false)
	end
	state.busy = false
	if ok and result == false then
		-- nothing to hit: refund most of the cooldown and tell the client
		state.cooldowns[abilityName] = os.clock() + 0.3
		EffectRemote:FireClient(player, "Rejected", abilityName)
	end
end

----------------------------------------------------------------------
-- Barrier (hold ability)
----------------------------------------------------------------------
local function setBarrier(player, on)
	local state = getState(player)
	local character = player.Character
	if not character then
		return
	end
	local cfg = Config.Abilities.TKBarrier
	if on then
		if state.busy or os.clock() < (state.cooldowns.TKBarrier or 0) or character:GetAttribute("KapriBarrier") then
			EffectRemote:FireClient(player, "Rejected", "TKBarrier")
			return
		end
		character:SetAttribute("KapriBarrier", true)
		fireEffect("Barrier", character, true)
		PowerAura.gain(character, "TKBarrier")
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = Config.CastWalkSpeed
		end
		local token = {}
		state.barrierToken = token
		task.delay(cfg.maxDuration, function()
			if state.barrierToken == token then
				setBarrier(player, false)
				EffectRemote:FireClient(player, "Rejected", "TKBarrier") -- forces the hold anim to stop
			end
		end)
	elseif character:GetAttribute("KapriBarrier") then
		state.barrierToken = nil
		character:SetAttribute("KapriBarrier", nil)
		fireEffect("Barrier", character, false)
		state.cooldowns.TKBarrier = os.clock() + cfg.cooldown
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum and not state.busy then
			hum.WalkSpeed = Config.NormalWalkSpeed
		end
	end
end

----------------------------------------------------------------------
-- Defense hooks (HitService asks these before applying damage)
----------------------------------------------------------------------
table.insert(HitService.DefenseHandlers, function(defender, attacker)
	if defender:GetAttribute("KapriBarrier") then
		local dr, ar = HitService.getRoot(defender), HitService.getRoot(attacker)
		if dr and ar then
			local dir = (ar.Position - dr.Position) * Vector3.new(1, 0, 1)
			fireEffect("BarrierBlock", dr.Position + (dir.Magnitude > 0 and dir.Unit * 5 or Vector3.zero))
			if attacker ~= defender then
				HitService.knockback(attacker, (dir.Magnitude > 0 and dir.Unit or Vector3.zAxis) * 60 + Vector3.new(0, 20, 0), 0.8)
			end
		end
		return true
	end
	return false
end)

----------------------------------------------------------------------
-- Requests from clients
----------------------------------------------------------------------
AbilityRemote.OnServerEvent:Connect(function(player, abilityName, aim, target, extra)
	if type(abilityName) ~= "string" then
		return
	end
	if abilityName == "TKBarrier" then
		setBarrier(player, extra == true)
		return
	end
	local cfg = Config.Abilities[abilityName]
	local fn = Abilities[abilityName]
	if not (cfg and type(fn) == "function") then
		return
	end
	local state = getState(player)
	local now = os.clock()
	if state.busy or now < (state.cooldowns[abilityName] or 0) then
		EffectRemote:FireClient(player, "Rejected", abilityName)
		return
	end
	if typeof(aim) ~= "Vector3" then
		aim = nil
	end
	local ctx = makeContext(player, aim, nil)
	if not ctx or ctx.character:GetAttribute("KapriBarrier") then
		EffectRemote:FireClient(player, "Rejected", abilityName)
		return
	end
	if typeof(extra) == "Vector3" and extra.Magnitude > 0 then
		ctx.dir = extra.Unit
	end
	if cfg.range and cfg.range > 0 then
		ctx.target = chooseTarget(ctx, target, cfg.range)
	end
	state.cooldowns[abilityName] = now + cfg.cooldown
	PowerAura.gain(ctx.character, abilityName)
	task.spawn(run, player, abilityName, fn, ctx, state)
end)
]======])
put("game.ServerScriptService.KapriServer", "HitService", "ModuleScript", [======[-- ServerScriptService.KapriServer.HitService (ModuleScript)
-- Hit detection and damage ONLY. No animation code lives here.
-- Abilities ask "who is in this area?" and "deal this damage";
-- defenses (like the barrier) plug in through DefenseHandlers.

local HitService = {}

-- function(defenderModel, attackerModel, info) -> true to cancel the hit
HitService.DefenseHandlers = {}

function HitService.getHumanoid(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

function HitService.getRoot(model)
	return model and model:FindFirstChild("HumanoidRootPart")
end

function HitService.isAlive(model)
	local hum = HitService.getHumanoid(model)
	return hum ~= nil and hum.Health > 0 and HitService.getRoot(model) ~= nil
end

local function modelFromPart(part)
	local model = part:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	return model
end

-- Every living character model within radius of pos.
function HitService.queryRadius(pos, radius, exclude)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude or {}
	local found, list = {}, {}
	for _, part in ipairs(workspace:GetPartBoundsInRadius(pos, radius, params)) do
		local model = modelFromPart(part)
		if model and not found[model] and HitService.isAlive(model) then
			found[model] = true
			table.insert(list, model)
		end
	end
	table.sort(list, function(a, b)
		return (HitService.getRoot(a).Position - pos).Magnitude < (HitService.getRoot(b).Position - pos).Magnitude
	end)
	return list
end

-- Living models inside a cone in front of origin.
function HitService.queryCone(origin, dir, range, halfAngleDeg, exclude)
	local out = {}
	local cosLimit = math.cos(math.rad(halfAngleDeg))
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	flatDir = flatDir.Magnitude > 0 and flatDir.Unit or Vector3.zAxis
	for _, model in ipairs(HitService.queryRadius(origin, range, exclude)) do
		local offset = HitService.getRoot(model).Position - origin
		local flat = Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude < 2 or flat.Unit:Dot(flatDir) >= cosLimit then
			table.insert(out, model)
		end
	end
	return out
end

-- Deals damage. info = { knockback = Vector3?, ragdoll = seconds?, kind = string? }
-- Returns true if the hit landed (not blocked).
function HitService.damage(attacker, target, amount, info)
	info = info or {}
	if not HitService.isAlive(target) then
		return false
	end
	for _, handler in ipairs(HitService.DefenseHandlers) do
		local ok, cancelled = pcall(handler, target, attacker, info)
		if ok and cancelled then
			return false
		elseif not ok then
			warn("[Kapri] defense handler error:", cancelled)
		end
	end
	local hum = HitService.getHumanoid(target)
	hum:TakeDamage(amount)
	if info.knockback then
		HitService.knockback(target, info.knockback, info.ragdoll or 0.6)
	end
	return true
end

-- Throws a body. Ragdoll = how long it stays limp (PlatformStand).
function HitService.knockback(target, velocity, ragdoll)
	local hum = HitService.getHumanoid(target)
	local root = HitService.getRoot(target)
	if not (hum and root) then
		return
	end
	hum.PlatformStand = true
	root.AssemblyLinearVelocity = velocity
	root.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
	local token = (target:GetAttribute("KapriRagdollToken") or 0) + 1
	target:SetAttribute("KapriRagdollToken", token)
	task.delay(ragdoll or 0.6, function()
		if target.Parent and target:GetAttribute("KapriRagdollToken") == token and not target:GetAttribute("KapriHeld") then
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

return HitService
]======])
put("game.ServerScriptService.KapriServer", "Telekinesis", "ModuleScript", [======[-- ServerScriptService.KapriServer.Telekinesis (ModuleScript)
-- Physical control of bodies: suspend, move, release, throw.
-- Uses AlignPosition so held targets drift and settle instead of snapping.

local HitService = require(script.Parent.HitService)

local Telekinesis = {}

local Hold = {}
Hold.__index = Hold

-- Suspends model at position. Returns a Hold handle (or nil).
function Telekinesis.hold(model, position, responsiveness)
	local root = HitService.getRoot(model)
	local hum = HitService.getHumanoid(model)
	if not (root and hum) then
		return nil
	end
	Telekinesis.releaseAll(model) -- one hold per body
	hum.PlatformStand = true
	model:SetAttribute("KapriHeld", true)
	pcall(function()
		root:SetNetworkOwner(nil) -- server simulates the body while Kapri holds it
	end)

	local att = Instance.new("Attachment")
	att.Name = "KapriTKAttachment"
	att.Parent = root

	local align = Instance.new("AlignPosition")
	align.Name = "KapriTKAlign"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Position = position
	align.MaxForce = 1e7
	align.MaxVelocity = math.huge
	align.Responsiveness = responsiveness or 30
	align.Parent = root

	local spin = Instance.new("AngularVelocity")
	spin.Name = "KapriTKSpin"
	spin.Attachment0 = att
	spin.MaxTorque = 4e4
	spin.AngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2
	spin.RelativeTo = Enum.ActuatorRelativeTo.World
	spin.Parent = root

	return setmetatable({ model = model, root = root, hum = hum, att = att, align = align, spin = spin, alive = true }, Hold)
end

function Hold:moveTo(position, responsiveness)
	if self.alive and self.align.Parent then
		self.align.Position = position
		if responsiveness then
			self.align.Responsiveness = responsiveness
		end
	end
end

function Hold:position()
	return self.root.Position
end

-- Lets go. Optional velocity throws the body; ragdoll = seconds limp afterwards.
function Hold:release(velocity, ragdoll)
	if not self.alive then
		return
	end
	self.alive = false
	self.att:Destroy()
	self.align:Destroy()
	self.spin:Destroy()
	self.model:SetAttribute("KapriHeld", nil)
	if self.model.Parent then
		HitService.knockback(self.model, velocity or Vector3.zero, ragdoll or 0.5)
		-- keep the server simulating the flight; handing ownership back mid-air
		-- makes the new owner restart the body from a standstill
		local root = self.root
		task.delay(ragdoll or 0.5, function()
			if root.Parent and not root:FindFirstChild("KapriTKAlign") then
				pcall(function()
					root:SetNetworkOwnershipAuto()
				end)
			end
		end)
	end
end

function Telekinesis.releaseAll(model)
	local root = HitService.getRoot(model)
	if not root then
		return
	end
	for _, name in ipairs({ "KapriTKAttachment", "KapriTKAlign", "KapriTKSpin" }) do
		local obj = root:FindFirstChild(name)
		if obj then
			obj:Destroy()
		end
	end
	model:SetAttribute("KapriHeld", nil)
end

return Telekinesis
]======])
put("game.ServerScriptService.KapriServer", "Blink", "ModuleScript", [======[-- ServerScriptService.KapriServer.Blink (ModuleScript)
-- Kapri's teleport movement: safe destinations, vanish/appear, hiding the
-- body for long blinks and short midair hovers.

local Blink = {}

local Effects -- set by init: function(kind, ...) broadcasts an effect

function Blink.init(fireEffect)
	Effects = fireEffect
end

local function rayParams(character)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { character }
	for _, name in ipairs({ "KapriFX", "KapriFX_Local", "KapriDebris" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	params.FilterDescendantsInstances = ignore
	return params
end

-- Height of HumanoidRootPart's centre above the floor when standing.
function Blink.rootHeight(character)
	local hum = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	return (hum and hum.HipHeight or 2) + (root and root.Size.Y / 2 or 1)
end

-- Snaps a point onto the ground below it (if there is ground nearby).
function Blink.toGround(character, pos)
	local hit = workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), rayParams(character))
	if hit then
		return Vector3.new(pos.X, hit.Position.Y + Blink.rootHeight(character), pos.Z)
	end
	return pos
end

-- Stops the teleport short of walls.
function Blink.clampPath(character, from, to)
	local dir = to - from
	if dir.Magnitude < 0.1 then
		return to
	end
	-- only walls stop a blink; Kapri passes straight through bodies
	local params = rayParams(character)
	for _ = 1, 8 do
		local hit = workspace:Raycast(from, dir, params)
		if not hit then
			return to
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			params:AddToFilter(model)
		else
			return hit.Position - dir.Unit * 2
		end
	end
	return to
end

-- CFrame standing at pos and facing lookAt (flattened).
function Blink.facing(pos, lookAt)
	local flat = Vector3.new(lookAt.X, pos.Y, lookAt.Z)
	if (flat - pos).Magnitude < 0.05 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, flat)
end

local hidden = {}

function Blink.hide(character)
	if hidden[character] then
		return
	end
	local saved = {}
	for _, d in ipairs(character:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name ~= "HumanoidRootPart" then
			saved[d] = d.Transparency
			d.Transparency = 1
		end
	end
	hidden[character] = saved
end

function Blink.show(character)
	local saved = hidden[character]
	if not saved then
		return
	end
	hidden[character] = nil
	for obj, t in pairs(saved) do
		if obj.Parent then
			obj.Transparency = t
		end
	end
end

function Blink.vanish(character, hide)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	Effects("Vanish", character, root.CFrame)
	if hide then
		Blink.hide(character)
	end
end

function Blink.appear(character, cf)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	character:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	Blink.show(character)
	Effects("Appear", cf.Position)
end

-- Vanish + appear in one call (for single blinks with no pause).
function Blink.to(character, cf)
	Blink.vanish(character, false)
	Blink.appear(character, cf)
end

-- Keeps Kapri floating at pos for a moment (midair strikes).
function Blink.hover(character, pos, duration, responsiveness)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "KapriHover"
	att.Parent = root
	local align = Instance.new("AlignPosition")
	align.Name = "KapriHover"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Position = pos
	align.MaxForce = 1e6
	align.Responsiveness = responsiveness or 60
	align.Parent = root
	task.delay(duration, function()
		att:Destroy()
		align:Destroy()
	end)
	return align
end

return Blink
]======])
put("game.ServerScriptService.KapriServer", "Abilities", "ModuleScript", [======[-- ServerScriptService.KapriServer.Abilities (ModuleScript)
-- What each ability DOES, step by step, timed off the animation's markers.
-- Movement goes through Blink, bodies through Telekinesis, damage through HitService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KapriShared = ReplicatedStorage:WaitForChild("Kapri")
local Config = require(KapriShared.Config)
local Library = require(KapriShared.AnimationLibrary)

local HitService = require(script.Parent.HitService)
local Telekinesis = require(script.Parent.Telekinesis)
local Blink = require(script.Parent.Blink)

local DMG = Config.Damage

local Abilities = {}
local fx -- function(kind, ...)

function Abilities.init(fireEffect)
	fx = fireEffect
end

----------------------------------------------------------------------
-- Timeline: waits on the same marker times the client animation uses
----------------------------------------------------------------------
local Timeline = {}
Timeline.__index = Timeline

function Timeline.new(animName)
	return setmetatable({ anim = animName, markers = Library.GetMarkers(animName), index = 0, start = os.clock() }, Timeline)
end

-- Yields until the next marker called `name`. Returns false if there is none.
function Timeline:wait(name)
	for i = self.index + 1, #self.markers do
		local m = self.markers[i]
		if m.name == name then
			self.index = i
			local dt = self.start + m.time - os.clock()
			if dt > 0 then
				task.wait(dt)
			end
			return true
		end
	end
	warn(("[Kapri] marker '%s' not found in %s"):format(name, self.anim))
	return false
end

function Timeline:finish()
	local def = Library.Get(self.anim)
	local dt = self.start + (def and def.length or 0) - os.clock()
	if dt > 0 then
		task.wait(dt)
	end
end
Abilities.Timeline = Timeline

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

local function rootOf(model)
	return HitService.getRoot(model)
end

-- Turn Kapri to face a point without moving him.
local function face(ctx, point)
	local pos = ctx.root.Position
	ctx.character:PivotTo(Blink.facing(pos, point))
end

local function hit(ctx, target, amount, knockback, ragdoll, scale)
	if HitService.damage(ctx.character, target, amount, { knockback = knockback, ragdoll = ragdoll }) then
		local r = rootOf(target)
		if r then
			fx("Impact", r.Position, scale or 1)
		end
		return true
	end
	return false
end

local function groundBelow(ctx, pos)
	return Blink.toGround(ctx.character, pos) - Vector3.new(0, Blink.rootHeight(ctx.character), 0)
end

local function requireTarget(ctx)
	if ctx.target and HitService.isAlive(ctx.target) then
		face(ctx, rootOf(ctx.target).Position)
		return ctx.target
	end
	return nil
end

----------------------------------------------------------------------
-- TELEPORTATION
----------------------------------------------------------------------
Abilities.TeleportDash = function(ctx)
	local tl = Timeline.new("TeleportDash")
	local dir = flat(ctx.root.CFrame.LookVector) -- always the way Kapri faces
	tl:wait("Vanish")
	-- a different distance every time, but never a short hop
	local cfg = Config.Abilities.TeleportDash
	local distance = cfg.minDistance + math.random() * (cfg.maxDistance - cfg.minDistance)
	local from = ctx.root.Position
	local to = Blink.clampPath(ctx.character, from, from + dir * distance)
	to = Blink.toGround(ctx.character, to)
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	Blink.appear(ctx.character, Blink.facing(to, to + dir))
	-- no tl:finish(): the recovery is just animation, so the next dash can start now
end

Abilities.AirTeleport = function(ctx)
	local tl = Timeline.new("AirTeleport")
	local dir = flat(ctx.root.CFrame.LookVector)
	tl:wait("Vanish")
	local from = ctx.root.Position
	local to = Blink.clampPath(ctx.character, from, from + dir * Config.Abilities.AirTeleport.range + Vector3.new(0, 6, 0))
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	Blink.appear(ctx.character, Blink.facing(to, to + dir))
	Blink.hover(ctx.character, to, 0.3) -- brief hang time to keep an air combo going
end

Abilities.BehindTeleport = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("BehindTeleport")
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tr = rootOf(target)
	if not tr then
		return
	end
	local behind = Blink.toGround(ctx.character, tr.Position + flat(tr.CFrame.LookVector) * -3.2)
	Blink.appear(ctx.character, Blink.facing(behind, tr.Position))
	tl:wait("Hit")
	tr = rootOf(target)
	if tr and (tr.Position - ctx.root.Position).Magnitude < 9 then
		hit(ctx, target, DMG.BehindStrike, flat(ctx.root.CFrame.LookVector) * 70 + Vector3.new(0, 25, 0), 0.8)
	end
	tl:finish()
end

Abilities.TeleportStrike = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TeleportStrike")
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tr = rootOf(target)
	if not tr then
		return
	end
	local fromDir = flat(tr.Position - ctx.root.Position)
	local spot = Blink.toGround(ctx.character, tr.Position - fromDir * 3)
	Blink.appear(ctx.character, Blink.facing(spot, tr.Position))
	tl:wait("Hit")
	hit(ctx, target, DMG.TeleportStrike, fromDir * 90 + Vector3.new(0, 20, 0), 0.9, 1.3)
	tl:finish()
end

Abilities.RapidTeleportCombo = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("RapidTeleportCombo")
	local tr = rootOf(target)
	local center = tr.Position + Vector3.new(0, 1, 0)
	local hold = Telekinesis.hold(target, center, 40) -- pinned in place by the pressure
	fx("TKHold", target, 1.6)
	local baseDir = flat(tr.Position - ctx.root.Position)
	local angles = { 0, 100, 200, 280, 40 }
	for _, a in ipairs(angles) do
		tl:wait("Vanish")
		Blink.vanish(ctx.character)
		tl:wait("Appear")
		local dir = (CFrame.Angles(0, math.rad(a), 0) * baseDir)
		local spot = Blink.toGround(ctx.character, center - dir * 3.2)
		Blink.appear(ctx.character, Blink.facing(spot, center))
		tl:wait("Hit")
		hit(ctx, target, DMG.RapidHit, nil, nil, 0.8)
		if hold then
			hold:moveTo(center + dir * 0.6)
		end
	end
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local above = center + Vector3.new(0, 5, 0) - baseDir * 1.5
	Blink.appear(ctx.character, Blink.facing(above, center))
	Blink.hover(ctx.character, above, 0.12)
	tl:wait("Final")
	if hold then
		hold:release(Vector3.new(0, -120, 0), 1.2)
	end
	fx("TKEnd", target)
	if hit(ctx, target, DMG.RapidFinal, nil, nil, 1.4) then
		fx("GroundImpact", groundBelow(ctx, center), 0.8)
	end
	tl:finish()
end

Abilities.TeleportExecution = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TeleportExecution")
	local tr = rootOf(target)
	local hold = Telekinesis.hold(target, tr.Position, 25) -- frozen in fear
	fx("TKHold", target, 1.4)
	tl:wait("Vanish")
	Blink.vanish(ctx.character, true) -- body hidden during the pause
	tl:wait("Appear")
	tr = rootOf(target)
	if not tr then
		Blink.show(ctx.character)
		return
	end
	local above = tr.Position + Vector3.new(0, 6, 0) + flat(tr.CFrame.LookVector) * -2.5
	Blink.appear(ctx.character, Blink.facing(above, tr.Position))
	Blink.hover(ctx.character, above, 0.14)
	tl:wait("Final")
	if hold then
		hold:release(Vector3.new(0, -160, 0) + flat(tr.Position - above) * 20, 1.6)
	end
	fx("TKEnd", target)
	if hit(ctx, target, DMG.Execution, nil, nil, 1.8) then
		task.delay(0.1, function()
			fx("GroundImpact", groundBelow(ctx, tr.Position), 1.4)
		end)
	end
	tl:finish()
end

-- Shatters a body: joints come apart, limbs fly, everything burns away purple.
local function obliterate(model, center)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") or d:IsA("BallSocketConstraint") or d:IsA("Weld") then
			d:Destroy()
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = true
			local out = d.Position - center
			out = out.Magnitude > 0.1 and out.Unit or Vector3.new(math.random() - 0.5, 1, math.random() - 0.5).Unit
			d.AssemblyLinearVelocity = out * (60 + math.random() * 50) + Vector3.new(0, 25, 0)
			d.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(-20, 20), math.random(-20, 20))
		end
	end
	fx("Disintegrate", model)
end

Abilities.VoidRend = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local cfg = Config.Abilities.VoidRend
	local tl = Timeline.new("VoidRend")
	local look = flat(ctx.root.CFrame.LookVector)

	-- 1. teleport the enemy right in front of Kapri
	tl:wait("Pull")
	local tr = rootOf(target)
	fx("Vanish", target, tr.CFrame)
	local front = Blink.toGround(target, ctx.root.Position + look * 3.2)
	target:PivotTo(Blink.facing(front, ctx.root.Position))
	fx("Appear", front)
	local hold = Telekinesis.hold(target, front, 60)
	fx("TKHold", target)

	-- 2. one punch, one purple detonation, straight up
	tl:wait("Hit")
	tr = rootOf(target)
	local impactPos = tr.Position
	fx("Explosion", impactPos, 9)
	HitService.damage(ctx.character, target, DMG.VoidPunch)
	local sky = impactPos + Vector3.new(0, cfg.launchHeight, 0) + look * 4
	if hold then
		hold:moveTo(sky, 14)
	end
	fx("TKEnd", target)

	-- 3. blink into the sky and wait above them
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local perch = sky + Vector3.new(0, 5, 0) - look * 6
	Blink.appear(ctx.character, Blink.facing(perch, sky))
	local def = Library.Get("VoidRend")
	Blink.hover(ctx.character, perch, def.length - 0.9 - 0.4, 40)

	-- 4. the catch
	tl:wait("Grab")
	fx("TKHold", target)
	fx("Aura", ctx.character, 1.2)
	local squeezing = true
	task.spawn(function()
		local k = 0
		while squeezing and hold and hold.alive do
			k += 1
			hold:moveTo(sky + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * math.min(k * 0.1, 1.4), 60)
			task.wait(0.05)
		end
	end)

	-- 5. crush
	tl:wait("Destroy")
	squeezing = false
	tr = rootOf(target)
	local center = tr and tr.Position or sky
	fx("Crush", center)
	task.wait(0.16)
	fx("Explosion", center, 12)
	if hold then
		hold:release(Vector3.zero, 3)
	end
	fx("TKEnd", target)
	if HitService.damage(ctx.character, target, DMG.VoidDestroy) then
		obliterate(target, center)
	end
	tl:finish()
end

----------------------------------------------------------------------
-- TELEKINESIS
----------------------------------------------------------------------
local function liftTarget(ctx, target, height, responsiveness)
	local tr = rootOf(target)
	local hold = Telekinesis.hold(target, tr.Position + Vector3.new(0, height, 0), responsiveness or 18)
	fx("TKHold", target)
	fx("Aura", ctx.character, 2)
	return hold
end

Abilities.TKGrab = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TKGrab")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 7)
	tl:wait("Release")
	if hold then
		hold:release(Vector3.new(0, -30, 0), 0.8)
	end
	fx("TKEnd", target)
	HitService.damage(ctx.character, target, DMG.GrabDrop)
	tl:finish()
end

Abilities.TKSlam = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TKSlam")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 9, 22)
	tl:wait("Slam")
	local pos = rootOf(target).Position
	if hold then
		hold:release(Vector3.new(0, -190, 0), 1.3)
	end
	fx("TKEnd", target)
	task.wait(0.12)
	if HitService.damage(ctx.character, target, DMG.Slam) then
		fx("GroundImpact", groundBelow(ctx, pos), 1.1)
	end
	tl:finish()
end

Abilities.TKThrow = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local cfg = Config.Abilities.TKThrow
	local tl = Timeline.new("TKThrow")
	tl:wait("Lift")
	-- rip them off the ground and hang them high before the throw
	local hold = liftTarget(ctx, target, cfg.liftHeight, 26)
	tl:wait("Throw")
	local look, right = flat(ctx.root.CFrame.LookVector), flat(ctx.root.CFrame.RightVector)
	local dir = (look * 0.6 + right).Unit
	if hold then
		hold:release(dir * cfg.throwSpeed + Vector3.new(0, cfg.throwLift, 0), 3)
	end
	fx("TKEnd", target)
	fx("Shockwave", rootOf(target).Position, dir)
	fx("Impact", rootOf(target).Position, 1.2)
	HitService.damage(ctx.character, target, DMG.Throw)
	tl:finish()
end

Abilities.ObjectBarrage = function(ctx)
	local tl = Timeline.new("ObjectBarrage")
	local debrisFolder = workspace:FindFirstChild("KapriDebris") or Instance.new("Folder")
	debrisFolder.Name = "KapriDebris"
	debrisFolder.Parent = workspace
	local base = ctx.root.Position
	tl:wait("Lift")
	fx("Aura", ctx.character, 1)
	-- Kapri rises off the ground with the debris and stays up until the volley is gone
	local def = Library.Get("ObjectBarrage")
	local floatPos = base + Vector3.new(0, Config.Abilities.ObjectBarrage.floatHeight, 0)
	Blink.hover(ctx.character, floatPos, def.length - 0.5 + 0.35, 10) -- slow, weightless rise
	fx("Shockwave", base - Vector3.new(0, 2.5, 0), Vector3.new(0, 1, 0))
	local rocks = {}
	for i = 1, 5 do
		local angle = (i / 5) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * 5, 0, math.sin(angle) * 5)
		local ground = groundBelow(ctx, base + offset)
		local rock = Instance.new("Part")
		rock.Name = "KapriRock"
		rock.Size = Vector3.new(1.6, 1.3, 1.8) * (0.8 + math.random() * 0.7)
		rock.Material = Enum.Material.Slate
		rock.Color = Color3.fromRGB(80, 74, 92)
		rock.CFrame = CFrame.new(ground) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		rock.CanCollide = false
		rock.Parent = debrisFolder
		rock:SetNetworkOwner(nil)
		local att = Instance.new("Attachment")
		att.Parent = rock
		local align = Instance.new("AlignPosition")
		align.Mode = Enum.PositionAlignmentMode.OneAttachment
		align.Attachment0 = att
		align.MaxForce = 1e6
		align.Responsiveness = 14
		align.Position = ground + Vector3.new(0, 5 + math.random() * 2, 0)
		align.Parent = rock
		fx("GroundImpact", ground, 0.25)
		table.insert(rocks, { part = rock, align = align, angle = angle })
	end
	-- orbit until launch
	local orbiting = true
	task.spawn(function()
		while orbiting do
			local t = os.clock() * 1.6
			for _, r in ipairs(rocks) do
				local a = r.angle + t
				r.align.Position = ctx.root.Position + Vector3.new(math.cos(a) * 4.5, 3.5 + math.sin(a * 2) * 0.6, math.sin(a) * 4.5)
			end
			task.wait()
		end
	end)
	tl:wait("Launch")
	orbiting = false
	local look = flat(ctx.root.CFrame.LookVector)
	for i, r in ipairs(rocks) do
		local aimPoint
		if ctx.target and HitService.isAlive(ctx.target) then
			aimPoint = rootOf(ctx.target).Position
		else
			aimPoint = ctx.aim or (ctx.root.Position + look * 60)
		end
		local part = r.part
		r.align:Destroy()
		part.CanCollide = true
		local dir = (aimPoint - part.Position).Unit
		part.AssemblyLinearVelocity = dir * 160
		local hitOnce = false
		part.Touched:Connect(function(other)
			if hitOnce or other:IsDescendantOf(ctx.character) then
				return
			end
			local model = other:FindFirstAncestorOfClass("Model")
			if model and HitService.isAlive(model) then
				hitOnce = true
				if HitService.damage(ctx.character, model, DMG.Rock, { knockback = dir * 50 + Vector3.new(0, 15, 0), ragdoll = 0.5 }) then
					fx("Impact", part.Position, 0.8)
				end
			end
		end)
		game:GetService("Debris"):AddItem(part, 4)
		task.wait(0.05 * (i % 2))
	end
	tl:finish()
end

Abilities.ForcePush = function(ctx)
	local tl = Timeline.new("ForcePush")
	tl:wait("Push")
	local look = flat(ctx.root.CFrame.LookVector)
	fx("Shockwave", ctx.root.Position + look * 2, look)
	for _, model in ipairs(HitService.queryCone(ctx.root.Position, look, Config.Abilities.ForcePush.range, 45, { ctx.character })) do
		HitService.damage(ctx.character, model, DMG.Push, { knockback = look * 110 + Vector3.new(0, 28, 0), ragdoll = 1 })
	end
	tl:finish()
end

Abilities.ForceCrush = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("ForceCrush")
	tl:wait("Lift")
	local center = rootOf(target).Position + Vector3.new(0, 5, 0)
	local hold = liftTarget(ctx, target, 5, 25)
	-- the body shudders as the grip tightens
	local shaking = true
	task.spawn(function()
		local k = 0
		while shaking and hold and hold.alive do
			k += 1
			hold:moveTo(center + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * math.min(k * 0.08, 1), 60)
			task.wait(0.05)
		end
	end)
	tl:wait("Crush")
	shaking = false
	fx("Crush", rootOf(target).Position)
	task.wait(0.16)
	HitService.damage(ctx.character, target, DMG.Crush)
	if hold then
		hold:release(Vector3.new(0, -20, 0), 1.2)
	end
	fx("TKEnd", target)
	tl:finish()
end

Abilities.FloatingCombo = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("FloatingCombo")
	tl:wait("Lift")
	-- drag them in front of Kapri, chest height
	local look = flat(ctx.root.CFrame.LookVector)
	local spot = ctx.root.Position + look * 4 + Vector3.new(0, 1.5, 0)
	local hold = Telekinesis.hold(target, spot, 20)
	fx("TKHold", target)
	fx("Aura", ctx.character, 1.2)
	local pushes = { look * 0.8, look * 0.6 + Vector3.new(0, 0.6, 0), Vector3.new(0, 3, 0) }
	for i = 1, 3 do
		tl:wait("Hit")
		hit(ctx, target, DMG.FloatHit, nil, nil, 0.9)
		spot += pushes[i]
		if hold then
			hold:moveTo(spot, 45)
		end
	end
	tl:wait("Launch")
	if hold then
		hold:release(look * 130 + Vector3.new(0, 20, 0), 1.4)
	end
	fx("TKEnd", target)
	hit(ctx, target, DMG.FloatLaunch, nil, nil, 1.3)
	fx("Shockwave", ctx.root.Position + look * 3, look)
	tl:finish()
end

----------------------------------------------------------------------
-- COMBINED
----------------------------------------------------------------------
Abilities.GravityDrop = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("GravityDrop")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 10, 16)
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tp = rootOf(target).Position
	local above = tp + Vector3.new(0, 5, 0) + flat(tp - ctx.root.Position) * -1.5
	Blink.appear(ctx.character, Blink.facing(above, tp))
	Blink.hover(ctx.character, above, 0.18)
	tl:wait("Slam")
	if hold then
		hold:release(Vector3.new(0, -210, 0), 1.6)
	end
	fx("TKEnd", target)
	task.wait(0.12)
	if HitService.damage(ctx.character, target, DMG.GravityDrop) then
		fx("GroundImpact", groundBelow(ctx, tp), 1.5)
	end
	tl:finish()
end

Abilities.SkywardAmbush = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("SkywardAmbush")
	local look = flat(ctx.root.CFrame.LookVector)
	tl:wait("Launch")
	local hold = liftTarget(ctx, target, 13, 35)
	fx("Shockwave", rootOf(target).Position, Vector3.new(0, 1, 0))
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tp = rootOf(target).Position
	local spot = tp + look * 3.5
	Blink.appear(ctx.character, Blink.facing(spot, tp))
	Blink.hover(ctx.character, spot, 0.35)
	tl:wait("Hit")
	if hold then
		hold:release(-look * 120 + Vector3.new(0, -35, 0), 1.4)
	end
	fx("TKEnd", target)
	hit(ctx, target, DMG.SkywardKick, nil, nil, 1.5)
	tl:finish()
end

Abilities.PhantomOrbit = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("PhantomOrbit")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 4.5, 20)
	local center = rootOf(target).Position + Vector3.new(0, 4.5, 0)
	local baseDir = flat(center - ctx.root.Position)
	for _, a in ipairs({ 90, 180, 270, 360 }) do
		tl:wait("Vanish")
		Blink.vanish(ctx.character)
		tl:wait("Appear")
		local dir = CFrame.Angles(0, math.rad(a), 0) * baseDir
		local spot = Blink.toGround(ctx.character, center - dir * 6.5)
		Blink.appear(ctx.character, Blink.facing(spot, center))
		tl:wait("Hit")
		hit(ctx, target, DMG.OrbitHit, nil, nil, 0.8)
		if hold then
			hold:moveTo(center + dir * 0.8, 50)
		end
	end
	tl:wait("Crush")
	fx("Crush", rootOf(target).Position)
	task.wait(0.16)
	HitService.damage(ctx.character, target, DMG.OrbitCrush)
	if hold then
		hold:release(Vector3.new(0, -60, 0), 1.2)
	end
	fx("TKEnd", target)
	tl:finish()
end

Abilities.ReversePull = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("ReversePull")
	local look = flat(ctx.root.CFrame.LookVector)
	tl:wait("Pull")
	local hold = Telekinesis.hold(target, ctx.root.Position + look * 3.5 + Vector3.new(0, 0.5, 0), 55)
	fx("TKHold", target)
	fx("Aura", ctx.character, 0.6)
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tp = rootOf(target).Position
	local spot = Blink.toGround(ctx.character, tp + look * 3.2)
	Blink.appear(ctx.character, Blink.facing(spot, tp))
	tl:wait("Launch")
	if hold then
		hold:release(-look * 150 + Vector3.new(0, 35, 0), 1.5)
	end
	fx("TKEnd", target)
	hit(ctx, target, DMG.ReverseLaunch, nil, nil, 1.4)
	fx("Shockwave", spot - look * 2, -look)
	tl:finish()
end

Abilities.Singularity = function(ctx)
	local tl = Timeline.new("Singularity")
	local origin = ctx.root.Position
	tl:wait("Lift")
	local victims = HitService.queryRadius(origin, Config.Abilities.Singularity.range, { ctx.character })
	while #victims > 5 do
		table.remove(victims)
	end
	if #victims == 0 then
		fx("Shockwave", origin, Vector3.new(0, 1, 0))
		tl:finish()
		return
	end
	local holds = {}
	for i, model in ipairs(victims) do
		local a = (i / #victims) * math.pi * 2
		local spot = origin + Vector3.new(math.cos(a) * 9, 7, math.sin(a) * 9)
		holds[model] = Telekinesis.hold(model, spot, 12)
		fx("TKHold", model)
	end
	fx("Aura", ctx.character, 2.5)
	for i = 1, 3 do
		local model = victims[((i - 1) % #victims) + 1]
		tl:wait("Vanish")
		Blink.vanish(ctx.character)
		tl:wait("Appear")
		local tr = rootOf(model)
		if tr then
			local dir = flat(tr.Position - origin)
			local spot = tr.Position + dir * 3
			Blink.appear(ctx.character, Blink.facing(spot, tr.Position))
			Blink.hover(ctx.character, spot, 0.22)
		end
		tl:wait("Hit")
		hit(ctx, model, DMG.SingularityHit, nil, nil, 0.9)
	end
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local core = origin + Vector3.new(0, 7, 0)
	Blink.appear(ctx.character, CFrame.new(core) * (ctx.root.CFrame - ctx.root.Position))
	Blink.hover(ctx.character, core, 0.75)
	-- pull every body in toward him before the burst
	for _, model in ipairs(victims) do
		local hold = holds[model]
		local tr = rootOf(model)
		if hold and tr then
			hold:moveTo(core + flat(tr.Position - core) * 4.5, 10)
		end
	end
	tl:wait("Explode")
	fx("Explosion", core, 14)
	for _, model in ipairs(victims) do
		local hold = holds[model]
		local tr = rootOf(model)
		local dir = tr and flat(tr.Position - core) or Vector3.zAxis
		if hold then
			hold:release(dir * 140 + Vector3.new(0, 45, 0), 1.8)
		end
		fx("TKEnd", model)
		HitService.damage(ctx.character, model, DMG.SingularityBoom)
	end
	tl:finish()
end

return Abilities
]======])
put("game.ServerScriptService.KapriServer", "PowerAura", "ModuleScript", [======[-- ServerScriptService.KapriServer.PowerAura (ModuleScript)
-- Kapri's power builds every time he uses an ability and slowly fades when
-- he stops. The more power, the brighter his purple aura and the darker and
-- stronger his glowing eyes. Built on the server so every player sees it.
-- Power is stored as the character attribute "KapriPower" (0 to 1).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Kapri"):WaitForChild("Config"))
local P = Config.Power
local C = Config.Colors

local PowerAura = {}

local rigs = {} -- character -> { parts..., lastCast }

local function lerpColor(a, b, t)
	return a:Lerp(b, math.clamp(t, 0, 1))
end

local function newEmitter(parent, name)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Color = ColorSequence.new(C.Primary, C.Dark)
	pe.LightEmission = 0.9
	pe.LightInfluence = 0
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.3, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Speed = NumberRange.new(1, 3)
	pe.Acceleration = Vector3.new(0, 6, 0) -- wisps rise off his body like flame
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Rate = 0
	pe.Parent = parent
	return pe
end

local function makeEye(head, side)
	local eye = Instance.new("Part")
	eye.Name = "KapriEye" .. side
	eye.Shape = Enum.PartType.Ball
	eye.Material = Enum.Material.Neon
	eye.Size = Vector3.new(0.17, 0.11, 0.06) * (head.Size.X / 1.2)
	eye.Color = P.EyeColorLow
	eye.Transparency = 1
	eye.CanCollide = false
	eye.CanQuery = false
	eye.CanTouch = false
	eye.CastShadow = false
	eye.Massless = true
	local x = (side == "L" and -0.2 or 0.2) * (head.Size.X / 1.2)
	eye.CFrame = head.CFrame * CFrame.new(x, 0.1 * (head.Size.Y / 1.2), -head.Size.Z / 2 + 0.03)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = eye
	weld.Part1 = head
	weld.Parent = eye
	local light = Instance.new("PointLight")
	light.Color = P.EyeColorHigh
	light.Range = 3
	light.Brightness = 0
	light.Parent = eye
	eye.Parent = head.Parent
	return eye, light
end

function PowerAura.setup(character)
	if rigs[character] then
		return
	end
	local torso = character:WaitForChild("UpperTorso", 5)
	local head = character:WaitForChild("Head", 5)
	if not (torso and head) then
		return
	end
	local rig = { emitters = {}, lastCast = 0 }
	-- aura wisps on the torso and every limb
	for _, name in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg" }) do
		local part = character:FindFirstChild(name)
		if part then
			local att = Instance.new("Attachment")
			att.Name = "KapriAuraAttachment"
			att.Parent = part
			table.insert(rig.emitters, newEmitter(att, "KapriAura"))
		end
	end
	rig.light = Instance.new("PointLight")
	rig.light.Name = "KapriAuraLight"
	rig.light.Color = C.Primary
	rig.light.Range = 14
	rig.light.Brightness = 0
	rig.light.Parent = torso
	rig.highlight = Instance.new("Highlight")
	rig.highlight.Name = "KapriAuraHighlight"
	rig.highlight.FillColor = C.Dark
	rig.highlight.OutlineColor = C.Primary
	rig.highlight.FillTransparency = 1
	rig.highlight.OutlineTransparency = 1
	rig.highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	rig.highlight.Parent = character
	rig.eyeL, rig.eyeLightL = makeEye(head, "L")
	rig.eyeR, rig.eyeLightR = makeEye(head, "R")
	rigs[character] = rig
	character:SetAttribute("KapriPower", 0)
	character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			rigs[character] = nil
		end
	end)
end

-- Call whenever Kapri uses an ability.
function PowerAura.gain(character, abilityName)
	local rig = rigs[character]
	if not rig then
		return
	end
	local amount = P.Gain[abilityName] or P.Gain.Default
	character:SetAttribute("KapriPower", math.min(1, (character:GetAttribute("KapriPower") or 0) + amount))
	rig.lastCast = os.clock()
end

local function apply(character, rig, p)
	-- aura grows smoothly; it only really ignites past ~20% power
	local aura = math.clamp((p - 0.05) / 0.95, 0, 1)
	for _, pe in ipairs(rig.emitters) do
		pe.Rate = aura * P.MaxAuraRate
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 + aura * 0.8), NumberSequenceKeypoint.new(1, 0) })
		pe.Color = ColorSequence.new(lerpColor(C.Primary, C.Core, aura * 0.3), lerpColor(C.Primary, C.Dark, aura))
	end
	rig.light.Brightness = aura * 4
	rig.light.Range = 8 + aura * 12
	rig.highlight.OutlineTransparency = 1 - math.clamp((p - 0.4) / 0.6, 0, 1) * 0.7
	rig.highlight.FillTransparency = 1 - math.clamp((p - 0.6) / 0.4, 0, 1) * 0.35
	-- eyes: faint violet at first, deep dark purple and blazing when maxed
	local eyes = math.clamp(p / 0.6, 0, 1)
	local eyeColor = lerpColor(P.EyeColorLow, P.EyeColorHigh, p)
	for _, eye in ipairs({ rig.eyeL, rig.eyeR }) do
		eye.Transparency = 1 - eyes
		eye.Color = eyeColor
	end
	for _, light in ipairs({ rig.eyeLightL, rig.eyeLightR }) do
		light.Brightness = eyes * 3
		light.Color = eyeColor
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	local step = acc
	acc = 0
	local now = os.clock()
	for character, rig in pairs(rigs) do
		local p = character:GetAttribute("KapriPower") or 0
		if p > 0 and now - rig.lastCast > P.DecayDelay then
			p = math.max(0, p - P.DecayPerSecond * step)
			character:SetAttribute("KapriPower", p)
		end
		apply(character, rig, p)
	end
end)

local function hook(player)
	player.CharacterAdded:Connect(PowerAura.setup)
	if player.Character then
		task.spawn(PowerAura.setup, player.Character)
	end
end
Players.PlayerAdded:Connect(hook)
for _, player in ipairs(Players:GetPlayers()) do
	hook(player)
end

return PowerAura
]======])
put("game.ServerScriptService", "KapriTrainingDummies", "Script", [======[-- ServerScriptService.KapriTrainingDummies (Script)
-- Test targets for Kapri. Three still dummies plus one "Sparring Dummy"
-- that walks up and punches, so you can test Barrier (B).
-- Delete this script when you have real enemies.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local HitService = require(ServerScriptService:WaitForChild("KapriServer"):WaitForChild("HitService"))
local EffectRemote = game:GetService("ReplicatedStorage"):WaitForChild("Kapri"):WaitForChild("Remotes"):WaitForChild("Effect")

local folder = workspace:FindFirstChild("KapriEnemies") or Instance.new("Folder")
folder.Name = "KapriEnemies"
folder.Parent = workspace

local SPOTS = {
	{ name = "Dummy A", pos = Vector3.new(-12, 5, -30), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Dummy B", pos = Vector3.new(0, 5, -36), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Dummy C", pos = Vector3.new(12, 5, -30), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Sparring Dummy", pos = Vector3.new(0, 5, -18), color = Color3.fromRGB(170, 60, 60), sparring = true },
}

local function makeDummy(spot)
	local desc = Instance.new("HumanoidDescription")
	for _, prop in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do
		desc[prop] = spot.color
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn("[Kapri] couldn't build dummy:", model)
		return nil
	end
	model.Name = spot.name
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = 400
	hum.Health = 400
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
	model:PivotTo(CFrame.lookAt(spot.pos, Vector3.new(0, spot.pos.Y, 0)))
	model.Parent = folder
	return model
end

local function sparringBrain(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	hum.WalkSpeed = 10
	while model.Parent and hum.Health > 0 do
		task.wait(0.25)
		if hum.PlatformStand or model:GetAttribute("KapriHeld") then
			continue
		end
		-- nearest player
		local best, bestDist
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			if HitService.isAlive(char) then
				local d = (HitService.getRoot(char).Position - root.Position).Magnitude
				if d < 40 and (not bestDist or d < bestDist) then
					best, bestDist = char, d
				end
			end
		end
		if best then
			local target = HitService.getRoot(best).Position
			if bestDist > 5 then
				hum:MoveTo(target)
			else
				hum:MoveTo(root.Position)
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(target.X, root.Position.Y, target.Z))
				EffectRemote:FireAllClients("Telegraph", model) -- red flash: a punch is coming
				task.wait(0.45)
				if HitService.isAlive(best) and not hum.PlatformStand and (HitService.getRoot(best).Position - root.Position).Magnitude < 7 then
					local dir = (HitService.getRoot(best).Position - root.Position) * Vector3.new(1, 0, 1)
					HitService.damage(model, best, 6, { kind = "Punch" })
					if dir.Magnitude > 0 then
						EffectRemote:FireAllClients("Impact", HitService.getRoot(best).Position, 0.5)
					end
				end
				task.wait(1.6)
			end
		end
	end
end

local function spawnLoop(spot)
	while true do
		local model = makeDummy(spot)
		if not model then
			return
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if spot.sparring then
			task.spawn(sparringBrain, model)
		end
		hum.Died:Wait()
		task.wait(3)
		model:Destroy()
	end
end

for _, spot in ipairs(SPOTS) do
	task.spawn(spawnLoop, spot)
end
]======])
put("game.StarterPlayer.StarterPlayerScripts", "KapriClient", "LocalScript", [======[-- StarterPlayer.StarterPlayerScripts.KapriClient (LocalScript)
-- Input -> animation (instantly, for responsiveness) -> request to server.
-- Also plays every effect the server broadcasts, and shows a keybind HUD.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kapri = ReplicatedStorage:WaitForChild("Kapri")
local Config = require(Kapri:WaitForChild("Config"))
local Library = require(Kapri:WaitForChild("AnimationLibrary"))
local AnimationController = require(Kapri:WaitForChild("AnimationController"))
local Effects = require(Kapri:WaitForChild("Effects"))
local Remotes = Kapri:WaitForChild("Remotes")
local AbilityRemote = Remotes:WaitForChild("Ability")
local EffectRemote = Remotes:WaitForChild("Effect")

local player = Players.LocalPlayer
local controller, character, humanoid
local busyUntil = 0
local cooldowns = {}
local barrierOn = false

----------------------------------------------------------------------
-- Character
----------------------------------------------------------------------
local function onCharacter(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	controller = AnimationController.new(char)
	busyUntil, barrierOn = 0, false
end
if player.Character then
	task.spawn(onCharacter, player.Character)
end
player.CharacterAdded:Connect(onCharacter)

----------------------------------------------------------------------
-- Aim: what's under the mouse
----------------------------------------------------------------------
local function aimInfo()
	local cam = workspace.CurrentCamera
	local m = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, workspace:FindFirstChild("KapriFX_Local") }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	local pos = hit and hit.Position or (ray.Origin + ray.Direction * 500)
	local target
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			target = model
		end
	end
	return pos, target
end

local function moveDirection()
	if humanoid.MoveDirection.Magnitude > 0.1 then
		return humanoid.MoveDirection
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z)
end

----------------------------------------------------------------------
-- Casting
----------------------------------------------------------------------
local function cast(abilityName)
	if not (controller and humanoid and humanoid.Health > 0) or barrierOn then
		return
	end
	if abilityName == "TeleportDash" and humanoid.FloorMaterial == Enum.Material.Air then
		abilityName = "AirTeleport"
	end
	local cfg = Config.Abilities[abilityName]
	local now = os.clock()
	if not cfg or now < busyUntil or now < (cooldowns[abilityName] or 0) then
		return
	end
	local def = Library.Get(cfg.anim)
	local aim, target = aimInfo()
	cooldowns[abilityName] = now + cfg.cooldown
	busyUntil = now + (cfg.lockTime or (def and def.length) or 0.5)
	controller:Play(cfg.anim)
	AbilityRemote:FireServer(abilityName, aim, target, moveDirection())
end

local function setBarrier(on)
	if not (controller and humanoid and humanoid.Health > 0) then
		return
	end
	if on then
		local now = os.clock()
		if barrierOn or now < busyUntil or now < (cooldowns.TKBarrier or 0) then
			return
		end
		barrierOn = true
		controller:Play("BarrierHold")
		AbilityRemote:FireServer("TKBarrier", nil, nil, true)
	elseif barrierOn then
		barrierOn = false
		controller:Stop("BarrierHold")
		cooldowns.TKBarrier = os.clock() + Config.Abilities.TKBarrier.cooldown
		AbilityRemote:FireServer("TKBarrier", nil, nil, false)
	end
end

----------------------------------------------------------------------
-- Server -> client
----------------------------------------------------------------------
EffectRemote.OnClientEvent:Connect(function(kind, ...)
	if kind == "PlayAnim" then
		local name = ...
		if controller then
			controller:Play(name)
			local def = Library.Get(name)
			busyUntil = os.clock() + (def and def.length or 0.5)
		end
	elseif kind == "Rejected" then
		local abilityName = ...
		local cfg = Config.Abilities[abilityName]
		if cfg and controller then
			controller:Stop(cfg.anim)
		end
		if abilityName == "TKBarrier" then
			barrierOn = false
		else
			cooldowns[abilityName] = os.clock() + 0.3
			busyUntil = 0
		end
	else
		local fn = Effects[kind]
		if fn then
			fn(...)
		end
	end
end)

----------------------------------------------------------------------
-- Input (Input Action System, with a UserInputService fallback)
----------------------------------------------------------------------
local bindings = {} -- { abilityName, keyCode }
for name, cfg in pairs(Config.Abilities) do
	if cfg.key then
		table.insert(bindings, { name = name, key = cfg.key, hold = cfg.hold })
	end
end

local function onPressed(b)
	if b.hold then
		setBarrier(true)
	else
		cast(b.name)
	end
end
local function onReleased(b)
	if b.hold then
		setBarrier(false)
	end
end

local usedInputActions = pcall(function()
	local context = Instance.new("InputContext")
	context.Name = "KapriCombat"
	for _, b in ipairs(bindings) do
		local action = Instance.new("InputAction")
		action.Name = b.name
		local binding = Instance.new("InputBinding")
		binding.KeyCode = b.key
		binding.Parent = action
		action.Pressed:Connect(function()
			onPressed(b)
		end)
		action.Released:Connect(function()
			onReleased(b)
		end)
		action.Parent = context
	end
	context.Parent = script
end)

if not usedInputActions then
	local byKey = {}
	for _, b in ipairs(bindings) do
		byKey[b.key] = b
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		local b = byKey[input.KeyCode]
		if b and not processed then
			onPressed(b)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local b = byKey[input.KeyCode]
		if b then
			onReleased(b)
		end
	end)
end

----------------------------------------------------------------------
-- Keybind HUD (handy while testing; delete when you have real UI)
----------------------------------------------------------------------
local ORDER = {
	{ "Teleport", { "TeleportDash", "BehindTeleport", "TeleportStrike", "RapidTeleportCombo", "TeleportExecution", "VoidRend" } },
	{ "Telekinesis", { "TKGrab", "TKSlam", "TKThrow", "ObjectBarrage", "ForcePush", "ForceCrush", "FloatingCombo", "TKBarrier" } },
	{ "Combined", { "GravityDrop", "SkywardAmbush", "PhantomOrbit", "ReversePull", "Singularity" } },
}
local function keyText(key)
	local names = { One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6" }
	return names[key.Name] or key.Name
end

local gui = Instance.new("ScreenGui")
gui.Name = "KapriHUD"
gui.ResetOnSpawn = false
local frame = Instance.new("Frame")
frame.BackgroundColor3 = Color3.fromRGB(15, 8, 30)
frame.BackgroundTransparency = 0.35
frame.Position = UDim2.fromOffset(12, 140)
frame.Size = UDim2.fromOffset(210, 0)
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.Parent = gui
Instance.new("UICorner").Parent = frame
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 10), UDim.new(0, 10)
pad.Parent = frame
local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 2)
list.Parent = frame

local labels = {}
local order = 0
local function addLabel(text, color, bold)
	order += 1
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, bold and 20 or 16)
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = bold and 14 or 12
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Text = text
	l.LayoutOrder = order
	l.Parent = frame
	return l
end
addLabel("KAPRI", Config.Colors.Primary, true)
for _, group in ipairs(ORDER) do
	addLabel(group[1], Config.Colors.Core, true)
	for _, name in ipairs(group[2]) do
		local cfg = Config.Abilities[name]
		local suffix = name == "TeleportDash" and " (spam it)" or (cfg.hold and " (hold)" or "")
		labels[name] = addLabel(("[%s] %s%s"):format(keyText(cfg.key), name, suffix), Color3.new(1, 1, 1))
	end
end
addLabel("Aim with the mouse cursor", Color3.fromRGB(170, 160, 200))
gui.Parent = player:WaitForChild("PlayerGui")

task.spawn(function()
	while true do
		local now = os.clock()
		for name, l in pairs(labels) do
			local ready = now >= (cooldowns[name] or 0)
			l.TextColor3 = ready and Color3.new(1, 1, 1) or Color3.fromRGB(110, 100, 130)
		end
		task.wait(0.1)
	end
end)
]======])

-- Uploadable KeyframeSequences (right-click > Save to Roblox to get real ids)
local store = ensure(game:GetService("ServerStorage"), "KapriAnimations", "Folder")
store:ClearAllChildren()
local Library = require(kapri.AnimationLibrary)
for name in pairs(Library.Definitions) do Library.Build(name).Parent = store end
print("[Kapri] installed. Press Play to test.")
