-- ReplicatedStorage.Kapri.AnimationData (ModuleScript)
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

-- PHANTOM EXECUTION (X): five blinks from five angles while the enemy is pinned,
-- then Kapri steps back, raises one hand, vanishes completely and drops out of the sky.
-- Once they're in the ground he rises, forms a black hole and dives down with it.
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
	-- s == 1.1: calm step back, one hand rises
	table.insert(kfs, { t = 1.1, e = "settle", p = join(STANCE, { UT = { 4, 0, 0 }, H = { -20, 0, 0 }, RUA = { 60, 0, 10 }, RLA = { 40, 0, 0 } }) })
	table.insert(kfs, { t = 1.35, e = "snap", p = { RUA = { 165, 0, 5 }, RLA = { 10, 0, 0 }, RH = { 0, 0, 0 } } })
	table.insert(kfs, { t = 1.42, e = "hold", m = { "Vanish" }, p = VANISH })
	-- (body hidden by the server during the pause)
	table.insert(kfs, { t = 1.95, e = "snap", m = { "Appear" }, p = join(TUCK, {
		LT = { 0, 0, 0 }, UT = { 12, 0, 0 }, H = { 10, 0, 0 },
		RUA = { 170, 0, 8 }, RLA = { 15, 0, 0 }, LUA = { 170, 0, -8 }, LLA = { 15, 0, 0 },
	}) })
	table.insert(kfs, { t = 2.07, e = "settle", m = { "Final" }, p = join(DEEP, {
		LT = { -15, 0, 0, 0, -1.0, 0 }, UT = { -40, 0, 0 }, H = { 20, 0, 0 },
		RUA = { 50, 0, 15 }, RLA = { 0, 0, 0 }, LUA = { 50, 0, -15 }, LLA = { 0, 0, 0 },
	}) })
	table.insert(kfs, { t = 2.3, e = "linear", p = { UT = { -36, 0, 0 }, H = { 10, 0, 0 } } })
	-- he leaves them in the crater and reappears high above, a black hole forming over his hands
	table.insert(kfs, { t = 2.4, e = "linear", m = { "Vanish" }, p = VANISH })
	table.insert(kfs, { t = 2.5, e = "settle", m = { "Appear" }, p = join(FLOAT, {
		LT = { 0, 0, 0, 0, 0, 0 }, UT = { 8, 0, 0 }, H = { -30, 0, 0 },
		RUA = { 160, 0, 18 }, RLA = { 35, 0, 0 }, RH = { 0, 0, 0 }, LUA = { 160, 0, -18 }, LLA = { 35, 0, 0 }, LH = { 0, 0, 0 },
	}) })
	table.insert(kfs, { t = 2.75, e = "linear", m = { "Charge" }, p = { UT = { 12, 0, 0 }, RUA = { 166, 0, 12 }, LUA = { 166, 0, -12 }, RLA = { 25, 0, 0 }, LLA = { 25, 0, 0 } } })
	table.insert(kfs, { t = 3.0, e = "snap", p = { UT = { 14, 0, 0 }, H = { -38, 0, 0 }, RUA = { 170, 0, 8 }, LUA = { 170, 0, -8 } } })
	-- the dive: everything goes down with the black hole leading
	table.insert(kfs, { t = 3.1, e = "linear", m = { "Descend" }, p = join(TUCK, {
		LT = { -20, 0, 0, 0, 0, 0 }, UT = { -30, 0, 0 }, H = { 15, 0, 0 },
		RUA = { 120, 0, 10 }, RLA = { 10, 0, 0 }, LUA = { 120, 0, -10 }, LLA = { 10, 0, 0 },
	}) })
	table.insert(kfs, { t = 3.3, e = "settle", m = { "Collapse" }, p = join(DEEP, {
		LT = { -15, 0, 0, 0, -1.1, 0 }, UT = { -45, 0, 0 }, H = { 25, 0, 0 },
		RUA = { 55, 0, 20 }, RLA = { 0, 0, 0 }, RH = { 40, 0, 0 }, LUA = { 55, 0, -20 }, LLA = { 0, 0, 0 }, LH = { 40, 0, 0 },
	}) })
	table.insert(kfs, { t = 3.65, p = { UT = { -38, 0, 0 }, H = { 15, 0, 0 } } })
	table.insert(kfs, { t = 4.2, reset = true, m = { "End" } })
	Data.PhantomExecution = { priority = "Action2", fadeIn = 0.05, fadeOut = 0.35, keyframes = kfs }
end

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
-- SKYBREAKER (C): lift them with telekinesis, blink around them for four strikes,
-- fling them skyward, blink behind for a midair roundhouse, then blink above and
-- spike them into the ground. (Phantom Orbit + Skyward Ambush + Gravity Drop)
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
	-- s == 1.45: straight into the sky fling
	local o = s
	local rest = {
		{ t = 0.14, e = "snap", p = join(CROUCH, { LT = { 0, 0, 0, 0, -0.45, 0 }, UT = { -15, 10, 0 }, RUA = { -20, 0, 15 }, RLA = { 40, 0, 0 }, RH = { -30, 0, 0 }, LUA = { 0, 0, -10 }, LLA = { 20, 0, 0 } }) },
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
		{ t = 0.72, e = "linear", m = { "Vanish" }, p = join(VANISH, { LT = { 0, 0, 0 } }) },
		-- above them now, both hands raised
		{ t = 0.8, e = "snap", m = { "Appear" }, p = join(TUCK, {
			LT = { 0, 0, 0 }, UT = { 14, 0, 0 }, H = { -20, 0, 0 },
			RUA = { 170, 0, 8 }, RLA = { 10, 0, 0 }, LUA = { 170, 0, -8 }, LLA = { 10, 0, 0 },
		}) },
		{ t = 0.94, e = "settle", m = { "Slam" }, p = {
			LT = { -10, 0, 0 }, UT = { -40, 0, 0 }, H = { -10, 0, 0 },
			RUA = { 30, 0, 15 }, RLA = { 0, 0, 0 }, LUA = { 30, 0, -15 }, LLA = { 0, 0, 0 },
			RUL = { -10, 0, 4 }, RLL = { -5, 0, 0 }, LUL = { 20, 0, -4 }, LLL = { -20, 0, 0 },
		} },
		{ t = 1.17, p = { UT = { -20, 0, 0 }, RUA = { 30, 0, 40 }, LUA = { 30, 0, -40 } } },
		{ t = 1.42, e = "settle", p = join(DEEP, { LT = { -8, 0, 0, 0, -0.8, 0 }, UT = { -20, 0, 0 }, H = { 15, 0, 0 } }) },
		{ t = 1.85, reset = true, m = { "End" } },
	}
	for _, kf in ipairs(rest) do
		kf.t += o
		table.insert(kfs, kf)
	end
	Data.SkyBreaker = { priority = "Action2", fadeIn = 0.06, fadeOut = 0.3, keyframes = kfs }
end

-- REVERSE PULL (H): yank them across the field, rise into the air and hold them
-- up by the throat with telekinesis, then slam them into the ground on his right
-- and on his left. It hurts, but it never kills.
do
	local kfs = {
		{ t = 0, reset = true, e = "settle" },
		{ t = 0.12, e = "snap", p = { UT = { 0, 15, 0 }, RUA = { 95, 0, 0 }, RLA = { 0, 0, 0 }, RH = { -20, 0, 0 } } },
		-- yank: whole body leans back into it
		{ t = 0.22, e = "smooth", m = { "Pull" }, p = {
			LT = { 6, 0, 0, 0, -0.25, 0 }, UT = { 10, -35, 0 }, H = { 0, 20, 0 },
			RUA = { 20, 0, 10 }, RLA = { 125, 0, 0 }, RH = { -30, 0, 0 },
			LUL = { 25, 0, -4 }, LLL = { -30, 0, 0 }, RUL = { -5, 0, 2 }, RLL = { -20, 0, 0 },
		} },
		-- rising: arm straightens out at their throat, fingers curled
		{ t = 0.5, e = "smooth", m = { "Rise" }, p = join(FLOAT, {
			LT = { 0, 0, 0, 0, 0, 0 }, UT = { 4, 8, 0 }, H = { -10, -6, 0 },
			RUA = { 112, 0, 8 }, RLA = { 8, 0, 0 }, RH = { -35, 0, 0 },
			LUA = { 5, 0, -18 }, LLA = { 25, 0, 0 },
		}) },
	}
	-- three squeezes, each a little tremor and a tighter grip
	local t = 0.9
	for i = 1, 3 do
		table.insert(kfs, { t = t, e = "snap", m = { "Squeeze" }, p = { RUA = { 116, 0, 6 }, RLA = { 4, 0, 0 }, RH = { -48, 0, 0 }, UT = { 2, 10, 0 }, H = { -14, -8, 0 } } })
		table.insert(kfs, { t = t + 0.18, e = "smooth", p = { RUA = { 110, 0, 9 }, RLA = { 10, 0, 0 }, RH = { -30, 0, 0 }, UT = { 4, 8, 0 }, H = { -10, -6, 0 } } })
		t += 0.4
	end
	-- t == 2.1: hand whips out and down to his right: slam them into the ground there
	table.insert(kfs, { t = 2.1, e = "snap", m = { "SwingRight" }, p = { UT = { -4, 15, 0 }, H = { -5, 10, 0 }, RUA = { 150, 0, -15 }, RLA = { 20, 0, 0 }, RH = { -20, 0, 0 } } })
	table.insert(kfs, { t = 2.25, e = "settle", m = { "SlamRight" }, p = { UT = { -18, -30, 0 }, H = { 20, -30, 0 }, RUA = { 45, 0, 70 }, RLA = { 5, 0, 0 }, RH = { -40, 0, 0 } } })
	-- yank them back up overhead...
	table.insert(kfs, { t = 2.42, e = "snap", m = { "Lift" }, p = { UT = { 4, -10, 0 }, H = { -15, -10, 0 }, RUA = { 160, 0, 25 }, RLA = { 15, 0, 0 }, RH = { -20, 0, 0 } } })
	-- ...and across his body into the ground on his left
	table.insert(kfs, { t = 2.6, e = "settle", m = { "SlamLeft" }, p = { UT = { -18, 32, 0 }, H = { 20, 30, 0 }, RUA = { 70, 0, -45 }, RLA = { 10, 0, 0 }, RH = { -40, 0, 0 } } })
	table.insert(kfs, { t = 2.8, p = { UT = { -12, 26, 0 }, H = { 12, 26, 0 } } })
	t = 3.0
	-- lets them lie there, unbothered
	table.insert(kfs, { t = t, e = "settle", m = { "Release" }, p = { RUA = { 40, 0, 20 }, RLA = { 20, 0, 0 }, RH = { 10, 0, 0 }, UT = { 0, 0, 0 }, H = { 15, 0, 0 } } })
	table.insert(kfs, { t = t + 0.6, reset = true, m = { "End" } })
	Data.ReversePull = { priority = "Action2", fadeIn = 0.06, fadeOut = 0.35, keyframes = kfs }
end

-- VOID CHARGE (hold B): both hands overhead feeding a growing black hole.
Data.VoidCharge = {
	priority = "Action3", fadeIn = 0.15, fadeOut = 0.1, looped = true,
	keyframes = {
		{ t = 0, p = join(STANCE, CROUCH, {
			LT = { 0, 0, 0, 0, -0.35, 0 }, UT = { 10, 0, 0 }, H = { -30, 0, 0 },
			RUA = { 160, 0, 22 }, RLA = { 40, 0, 0 }, RH = { 10, 0, 0 }, LUA = { 160, 0, -22 }, LLA = { 40, 0, 0 }, LH = { 10, 0, 0 },
		}) },
		{ t = 0.4, p = { UT = { 12, 0, 0 }, RUA = { 164, 0, 18 }, LUA = { 164, 0, -18 }, RLA = { 34, 0, 0 }, LLA = { 34, 0, 0 } } },
		{ t = 0.8, p = { UT = { 10, 0, 0 }, RUA = { 160, 0, 22 }, LUA = { 160, 0, -22 }, RLA = { 40, 0, 0 }, LLA = { 40, 0, 0 } } },
	},
}

-- VOID RELEASE (let go of B): hurls the black hole forward.
Data.VoidRelease = {
	priority = "Action4", fadeIn = 0.04, fadeOut = 0.3,
	keyframes = {
		{ t = 0, e = "snap", p = join(STANCE, CROUCH, {
			LT = { 0, 0, 0, 0, -0.35, 0 }, UT = { 14, 0, 0 }, H = { -30, 0, 0 },
			RUA = { 170, 0, 15 }, RLA = { 30, 0, 0 }, LUA = { 170, 0, -15 }, LLA = { 30, 0, 0 },
		}) },
		{ t = 0.14, e = "settle", m = { "Throw" }, p = join(LUNGE_L, {
			LT = { -8, 0, 0, 0, -0.4, 0 }, UT = { -26, 0, 0 }, H = { 10, 0, 0 },
			RUA = { 95, 0, 12 }, RLA = { 0, 0, 0 }, RH = { 50, 0, 0 }, LUA = { 95, 0, -12 }, LLA = { 0, 0, 0 }, LH = { 50, 0, 0 },
		}) },
		{ t = 0.35, p = { UT = { -22, 0, 0 } } },
		{ t = 0.7, reset = true, m = { "End" } },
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
