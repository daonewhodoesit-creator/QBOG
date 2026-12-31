-- ReplicatedStorage.Quaternity.Poses (ModuleScript)
-- Hand-made R15 poses. The client blends between them (AnimationController), so
-- nothing has to be uploaded to Roblox and they work in the published game.
--
-- Joint = { pitch, yaw, roll, offsetX, offsetY, offsetZ } in degrees and studs.
--   Arms : +pitch raises forward; right arm +roll swings out to the side.
--   Elbow: +pitch bends.  Knee: -pitch bends.  Legs: +pitch lifts forward.
--   Torso: -pitch leans forward, +yaw turns left.  LT offsetY lowers the hips.
-- A turned torso needs the punching arm's roll to match, or the hit points sideways.

local Poses = {}

local MIRROR = { RUA = "LUA", RLA = "LLA", RH = "LH", RUL = "LUL", RLL = "LLL", RF = "LF" }
for right, left in pairs(table.clone(MIRROR)) do
	MIRROR[left] = right
end

-- The same pose performed with the other side of the body
local function mirror(pose)
	local out = {}
	for joint, v in pairs(pose) do
		out[MIRROR[joint] or joint] = { v[1], -v[2], -v[3], -(v[4] or 0), v[5] or 0, v[6] or 0 }
	end
	return out
end

local function with(base, changes)
	local out = table.clone(base)
	for joint, v in pairs(changes) do
		out[joint] = v
	end
	return out
end

local LUNGE = { LUL = { 50, 0, 0 }, LLL = { -45, 0, 0 }, LF = { -5, 0, 0 }, RUL = { -28, 0, 4 }, RLL = { -22, 0, 0 }, RF = { 25, 0, 0 } }
local CROUCH = { RUL = { 45, 0, 6 }, RLL = { -75, 0, 0 }, RF = { 28, 0, 0 }, LUL = { 40, 0, -6 }, LLL = { -70, 0, 0 }, LF = { 28, 0, 0 } }
local HANG = { RUL = { 50, 0, 6 }, RLL = { -80, 0, 0 }, RF = { 20, 0, 0 }, LUL = { 10, 0, -6 }, LLL = { -30, 0, 0 }, LF = { 30, 0, 0 } }

-- Fists ---------------------------------------------------------------
Poses.PunchWindR = { LT = { 0, -10, 0 }, UT = { -4, -32, 0 }, H = { 0, 30, 0 }, RUA = { -30, 0, 22 }, RLA = { 115, 0, 0 }, LUA = { 62, 0, -10 }, LLA = { 92, 0, 0 } }
Poses.PunchR = with(LUNGE, { LT = { -6, 14, 0, 0, -0.3, 0 }, UT = { -14, 28, 0 }, H = { 0, -26, 0 }, RUA = { 102, 0, 26 }, RLA = { 3, 0, 0 }, LUA = { -20, 0, -20 }, LLA = { 90, 0, 0 } })
Poses.PunchWindL, Poses.PunchL = mirror(Poses.PunchWindR), mirror(Poses.PunchR)
Poses.HookWindR = { UT = { -4, -45, 0 }, H = { 0, 35, 0 }, RUA = { 40, 0, 75 }, RLA = { 80, 0, 0 }, LUA = { 60, 0, -10 }, LLA = { 90, 0, 0 } }
Poses.HookR = with(LUNGE, { LT = { -4, 20, 0, 0, -0.3, 0 }, UT = { -12, 42, 0 }, H = { 0, -30, 0 }, RUA = { 92, 0, -20 }, RLA = { 60, 0, 0 }, LUA = { -20, 0, -25 }, LLA = { 80, 0, 0 } })
Poses.UppercutWind = with(CROUCH, { LT = { 0, -15, 0, 0, -0.9, 0 }, UT = { -26, -32, 0 }, H = { 18, 25, 0 }, RUA = { -25, 0, 18 }, RLA = { 85, 0, 0 }, LUA = { 50, 0, -12 }, LLA = { 90, 0, 0 } })
Poses.Uppercut = { LT = { 6, 20, 0, 0, 0.2, 0 }, UT = { 14, 28, 0 }, H = { 18, -20, 0 }, RUA = { 168, 0, 6 }, RLA = { 28, 0, 0 }, LUA = { -30, 0, -22 }, LLA = { 60, 0, 0 }, RUL = { 5, 0, 3 }, RLL = { -5, 0, 0 }, RF = { -25, 0, 0 }, LUL = { 45, 0, -3 }, LLL = { -75, 0, 0 }, LF = { -10, 0, 0 } }

-- Kicks ---------------------------------------------------------------
Poses.KickWindR = { LT = { 0, -25, 0 }, UT = { 0, -20, 0 }, H = { 0, 35, 0 }, RUA = { 30, 0, 45 }, RLA = { 50, 0, 0 }, LUA = { 55, 0, -20 }, LLA = { 80, 0, 0 }, RUL = { 55, 0, 25 }, RLL = { -110, 0, 0 }, LUL = { 5, 0, 0 }, LLL = { -15, 0, 0 } }
Poses.KickR = { LT = { 14, 55, 0 }, UT = { 8, -25, 0 }, H = { -5, -30, 0 }, RUA = { -35, 0, 40 }, RLA = { 25, 0, 0 }, LUA = { 45, 0, -45 }, LLA = { 60, 0, 0 }, RUL = { 92, 0, 32 }, RLL = { -4, 0, 0 }, RF = { -30, 0, 0 }, LUL = { -8, 0, 0 }, LLL = { -12, 0, 0 } }
Poses.KneeR = { LT = { -6, 0, 0, 0, 0.3, 0 }, UT = { -22, 0, 0 }, RUL = { 105, 0, 0 }, RLL = { -118, 0, 0 }, RF = { 20, 0, 0 }, LUL = { -12, 0, 0 }, LLL = { -10, 0, 0 }, LUA = { 60, 0, -20 }, LLA = { 60, 0, 0 }, RUA = { 60, 0, 20 }, RLA = { 60, 0, 0 } }
Poses.AxeWind = { LT = { 12, 0, 0 }, UT = { 12, 0, 0 }, RUA = { 20, 0, 60 }, LUA = { 20, 0, -60 }, RUL = { 165, 0, 0 }, RLL = { -10, 0, 0 }, LUL = { -5, 0, 0 }, LLL = { -25, 0, 0 } }
Poses.Axe = { LT = { -22, 0, 0 }, UT = { -28, 0, 0 }, H = { 15, 0, 0 }, RUA = { -30, 0, 45 }, LUA = { -30, 0, -45 }, RUL = { 35, 0, 0 }, RLL = { 0, 0, 0 }, RF = { -35, 0, 0 }, LUL = { 30, 0, 0 }, LLL = { -80, 0, 0 } }

-- Kapri: small, exact gestures ----------------------------------------
Poses.FlickWindR = { UT = { 0, -14, 0 }, H = { 0, 14, 0 }, RUA = { 55, 0, -22 }, RLA = { 105, 0, 0 }, RH = { -20, 0, 0 } }
Poses.FlickR = { UT = { -4, 18, 0 }, H = { -4, -16, 0 }, RUA = { 98, 0, 18 }, RLA = { 4, 0, 0 }, RH = { 55, 0, 0 } }
Poses.FlickWindL, Poses.FlickL = mirror(Poses.FlickWindR), mirror(Poses.FlickR)
Poses.SweepWind = { UT = { 0, 25, 0 }, H = { 0, -20, 0 }, RUA = { 88, 0, -45 }, RLA = { 45, 0, 0 }, RH = { 0, 0, 0 } }
Poses.Sweep = { UT = { 2, -28, 0 }, H = { -4, 24, 0 }, RUA = { 92, 0, 62 }, RLA = { 4, 0, 0 }, RH = { 30, 0, 0 } }
Poses.LiftWind = { UT = { -8, 0, 0 }, H = { -8, 0, 0 }, RUA = { 35, 0, 8 }, RLA = { 25, 0, 0 }, RH = { -40, 0, 0 } }
Poses.Lift = { UT = { 8, 10, 0 }, H = { 14, -8, 0 }, RUA = { 158, 0, 10 }, RLA = { 14, 0, 0 }, RH = { -30, 0, 0 } }
Poses.PressDown = { UT = { -16, 6, 0 }, H = { -22, 0, 0 }, RUA = { 48, 0, 8 }, RLA = { 4, 0, 0 }, RH = { 60, 0, 0 } }
Poses.PalmsWind = { LT = { 0, 0, 0, 0, -0.2, 0 }, UT = { 8, 0, 0 }, RUA = { 50, 0, -12 }, RLA = { 120, 0, 0 }, RH = { 20, 0, 0 }, LUA = { 50, 0, 12 }, LLA = { 120, 0, 0 }, LH = { 20, 0, 0 } }
Poses.Palms = with(LUNGE, { LT = { -6, 0, 0, 0, -0.35, 0 }, UT = { -20, 0, 0 }, H = { 8, 0, 0 }, RUA = { 106, 0, -6 }, RLA = { 0, 0, 0 }, RH = { 55, 0, 0 }, LUA = { 106, 0, 6 }, LLA = { 0, 0, 0 }, LH = { 55, 0, 0 } })

Poses.Crush = { UT = { -6, 12, 0 }, H = { -8, -10, 0 }, RUA = { 78, 0, 6 }, RLA = { 70, 0, 0 }, RH = { -25, 0, 0 } }
Poses.Grip = with(LUNGE, { LT = { -4, 10, 0, 0, -0.2, 0 }, UT = { -10, 16, 0 }, H = { 2, -16, 0 }, RUA = { 108, 0, 10 }, RLA = { 4, 0, 0 }, RH = { -15, 0, 0 }, LUA = { -15, 0, -22 }, LLA = { 45, 0, 0 } })
Poses.ThrowWind = { LT = { 0, -20, 0 }, UT = { 10, -50, 0 }, H = { 0, 40, 0 }, RUA = { 110, 0, 70 }, RLA = { 50, 0, 0 }, LUA = { 60, 0, -20 }, LLA = { 40, 0, 0 } }
Poses.Throw = with(LUNGE, { LT = { -8, 24, 0, 0, -0.4, 0 }, UT = { -24, 45, 0 }, H = { 10, -38, 0 }, RUA = { 75, 0, -30 }, RLA = { 5, 0, 0 }, LUA = { -35, 0, -35 }, LLA = { 30, 0, 0 } })

-- Amani: running with someone in his grip
Poses.Drag = { LT = { -14, 0, 0, 0, -0.3, 0 }, UT = { -26, 14, 0 }, H = { 26, -12, 0 }, RUA = { 100, 0, 8 }, RLA = { 5, 0, 0 }, LUA = { -65, 0, -18 }, LLA = { 30, 0, 0 } }

-- Khalil: open, floating, both arms -----------------------------------
Poses.PulseWind = with(HANG, { LT = { 0, 0, 0, 0, 0.3, 0 }, UT = { -22, 0, 0 }, H = { -22, 0, 0 }, RUA = { 72, 0, -45 }, RLA = { 95, 0, 0 }, LUA = { 72, 0, 45 }, LLA = { 95, 0, 0 } })
Poses.Pulse = with(HANG, { LT = { 6, 0, 0, 0, 0.7, 0 }, UT = { 20, 0, 0 }, H = { 22, 0, 0 }, RUA = { 45, 0, 95 }, RLA = { 6, 0, 0 }, RH = { -30, 0, 0 }, LUA = { 45, 0, -95 }, LLA = { 6, 0, 0 }, LH = { -30, 0, 0 } })

Poses.PullSoul = { UT = { 6, -34, 0 }, H = { -4, 30, 0 }, RUA = { 60, 0, 40 }, RLA = { 105, 0, 0 }, RH = { -20, 0, 0 }, LUA = { 70, 0, -10 }, LLA = { 30, 0, 0 }, LH = { 40, 0, 0 } }
Poses.BombHold = with(HANG, { LT = { 4, 0, 0, 0, 0.4, 0 }, UT = { 12, 0, 0 }, H = { 16, 0, 0 }, RUA = { 165, 0, 28 }, RLA = { 25, 0, 0 }, RH = { -30, 0, 0 }, LUA = { 165, 0, -28 }, LLA = { 25, 0, 0 }, LH = { -30, 0, 0 } })

-- Jeremiah: claws, whole body ------------------------------------------
Poses.ClawWindR = with(CROUCH, { LT = { 0, -18, 0, 0, -0.3, 0 }, UT = { 6, -42, 0 }, H = { 0, 38, 0 }, RUA = { 150, 0, 48 }, RLA = { 55, 0, 0 }, RH = { -35, 0, 0 }, LUA = { 35, 0, -40 }, LLA = { 50, 0, 0 } })
Poses.ClawR = with(LUNGE, { LT = { -12, 26, 0, 0, -0.6, 0 }, UT = { -26, 40, 0 }, H = { 12, -34, 0 }, RUA = { 58, 0, -42 }, RLA = { 14, 0, 0 }, RH = { 25, 0, 0 }, LUA = { -45, 0, -40 }, LLA = { 40, 0, 0 } })
Poses.ClawWindL, Poses.ClawL = mirror(Poses.ClawWindR), mirror(Poses.ClawR)
Poses.SmashWind = { LT = { 10, 0, 0, 0, 0.2, 0 }, UT = { 22, 0, 0 }, H = { 5, 0, 0 }, RUA = { 178, 0, -8 }, RLA = { 45, 0, 0 }, LUA = { 178, 0, 8 }, LLA = { 45, 0, 0 }, RUL = { -15, 0, 5 }, RLL = { -30, 0, 0 }, LUL = { 30, 0, -5 }, LLL = { -50, 0, 0 } }
Poses.Smash = with(CROUCH, { LT = { -16, 0, 0, 0, -1, 0 }, UT = { -42, 0, 0 }, H = { 26, 0, 0 }, RUA = { 60, 0, -10 }, RLA = { 8, 0, 0 }, LUA = { 60, 0, 10 }, LLA = { 8, 0, 0 } })

Poses.GrabLift = with(LUNGE, { LT = { -2, 8, 0, 0, -0.2, 0 }, UT = { 4, 14, 0 }, H = { 14, -12, 0 }, RUA = { 128, 0, 6 }, RLA = { 6, 0, 0 }, LUA = { -20, 0, -45 }, LLA = { 60, 0, 0 } })

-- A body with its soul pulled out
Poses.Limp = { LT = { -6, 0, 0, 0, -0.25, 0 }, UT = { -28, 0, 5 }, H = { -38, 0, 12 }, RUA = { 22, 0, 6 }, RLA = { 8, 0, 0 }, LUA = { 22, 0, -6 }, LLA = { 8, 0, 0 }, RUL = { 16, 0, 4 }, RLL = { -24, 0, 0 }, LUL = { 10, 0, -4 }, LLL = { -18, 0, 0 } }

-- Flat on their back, unable to get up
Poses.Pinned = { LT = { 84, 0, 0, 0, -0.3, 0 }, UT = { 0, 0, 0 }, H = { -10, 0, 0 }, RUA = { 20, 0, 70 }, RLA = { 20, 0, 0 }, LUA = { 20, 0, -70 }, LLA = { 20, 0, 0 }, RUL = { 0, 0, 12 }, RLL = { -8, 0, 0 }, LUL = { 0, 0, -12 }, LLL = { -8, 0, 0 } }

-- Guards ---------------------------------------------------------------
-- One hand out is all he needs
Poses.KapriGuard = { UT = { 0, 22, 0 }, H = { -4, -20, 0 }, RUA = { 96, 0, 16 }, RLA = { 2, 0, 0 }, RH = { 66, 0, 0 }, LUA = { -8, 0, -8 }, LLA = { 12, 0, 0 } }
Poses.AmaniGuard = { LT = { 0, 20, 0, 0, -0.25, 0 }, UT = { -10, 12, 0 }, H = { 4, -28, 0 }, RUA = { 78, 0, -10 }, RLA = { 118, 0, 0 }, LUA = { 88, 0, 4 }, LLA = { 105, 0, 0 } }
Poses.KhalilGuard = { UT = { 4, 0, 0 }, H = { -6, 0, 0 }, RUA = { 82, 0, -26 }, RLA = { 48, 0, 0 }, RH = { 45, 0, 0 }, LUA = { 82, 0, 26 }, LLA = { 48, 0, 0 }, LH = { 45, 0, 0 } }
Poses.JeremiahGuard = { LT = { 0, 0, 0, 0, -0.3, 0 }, UT = { -10, 0, 0 }, H = { 4, 0, 0 }, RUA = { 28, 0, 58 }, RLA = { 62, 0, 0 }, RH = { -20, 0, 0 }, LUA = { 28, 0, -58 }, LLA = { 62, 0, 0 }, LH = { -20, 0, 0 } }

-- Being hit ------------------------------------------------------------
Poses.HurtR = { LT = { 6, 0, 0 }, UT = { 16, 30, 0 }, H = { 14, 28, 0 }, RUA = { 25, 0, 32 }, RLA = { 45, 0, 0 }, LUA = { -20, 0, -34 }, LLA = { 30, 0, 0 } }
Poses.HurtL = mirror(Poses.HurtR)
Poses.Launched = { LT = { 58, 0, 0 }, UT = { 16, 0, 0 }, H = { 20, 0, 0 }, RUA = { 120, 0, 42 }, RLA = { 25, 0, 0 }, LUA = { 105, 0, -48 }, LLA = { 30, 0, 0 }, RUL = { 34, 0, 8 }, RLL = { -45, 0, 0 }, LUL = { 14, 0, -8 }, LLL = { -28, 0, 0 } }
Poses.Broken = with(CROUCH, { LT = { 0, 0, 0, 0, -0.5, 0 }, UT = { -34, 0, 6 }, H = { -26, 0, 0 }, RUA = { 12, 0, 22 }, RLA = { 12, 0, 0 }, LUA = { 8, 0, -22 }, LLA = { 12, 0, 0 } })

return Poses
