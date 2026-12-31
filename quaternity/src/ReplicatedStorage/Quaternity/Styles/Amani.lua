-- ReplicatedStorage.Quaternity.Styles.Amani (ModuleScript)
-- Kinetic energy. He hits from every blind spot faster than you can turn, then runs you
-- to another part of the map and does it again there. Every hit stores the energy of
-- his movement; the last one gives it all back at once.
-- Perfect block: he slips behind the attacker.
local FAR = 45 -- he can always reach someone he has just dropped off

local function blitz(angle, wind, strike)
	return { Damage = 1, Hits = { 0.07 }, Length = 0.135, Seek = FAR, Blink = angle, Stun = 0.6, Push = 2, Fx = "Speed", Swings = { { wind, strike } } }
end
-- Grabs them and is somewhere else, hitting them all the way there
local function run()
	return { Damage = 0.5, Hits = { 0.09, 0.19, 0.29, 0.4 }, Length = 0.46, Seek = FAR, Blink = 0, Stun = 0.7, Hold = { 0, 0.4 }, Fx = "Speed",
		On = { { Run = true }, {}, {} }, Swings = { { "Drag", "Drag" }, { "Drag", "PunchL" }, { "Drag", "PunchL" }, { "Drag", "PunchL" } } }
end
local function airBlitz(angle, wind, strike)
	return { Damage = 2, Hits = { 0.08 }, Length = 0.15, Seek = 25, Blink = angle, Stun = 0.65, Suspend = true, Fx = "Speed", Swings = { { wind, strike } } }
end

return {
	Guard = 40,
	Block = { Pose = "AmaniGuard" },
	PerfectBlock = "Slip",
	Kinetic = 20, -- hits to a full charge
	ComboLimit = 32, -- many small hits, so the usual limit would cut his combo in half
	Light = {
		blitz(0, "PunchWindR", "PunchR"),
		blitz(100, "PunchWindL", "PunchL"),
		blitz(180, "HookWindR", "HookR"),
		blitz(-100, "KneeR", "KneeR"),
		run(),
		blitz(120, "PunchWindL", "PunchL"),
		blitz(-120, "KickWindR", "KickR"),
		blitz(180, "HookWindR", "HookR"),
		run(),
		blitz(-100, "PunchWindR", "PunchR"),
		blitz(180, "KneeR", "KneeR"),
		blitz(100, "PunchWindL", "PunchL"),
		run(),
		-- Barrage
		{ Damage = 0.5, Hits = { 0.07, 0.12, 0.17, 0.22, 0.27, 0.32 }, Length = 0.38, Seek = FAR, Blink = 0, Stun = 0.7, Push = 2, Fx = "Speed",
			Swings = { { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" } } },
		-- Lets go of everything he has stored
		{ Damage = 3, Hits = { 0.2 }, Length = 0.7, Seek = 12, Stun = 0.9, Push = 90, Lift = 16, KnockDown = true, Heavy = true, Release = 6, Fx = "Speed",
			Swings = { { "PunchWindR", "PunchR" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.12 }, Length = 0.38, Seek = 12, Blink = 0, Stun = 1.1, Launch = true, Fx = "Speed", Swings = { { "UppercutWind", "Uppercut" } } },
	Air = {
		airBlitz(0, "PunchWindR", "PunchR"),
		airBlitz(120, "PunchWindL", "PunchL"),
		airBlitz(-120, "HookWindR", "HookR"),
		airBlitz(180, "KickWindR", "KickR"),
		{ Damage = 5, Hits = { 0.16 }, Length = 0.5, Seek = 14, Blink = 0, Stun = 0.9, Slam = true, Push = 0, KnockDown = true, Heavy = true, Release = 4, Fx = "Speed", Swings = { { "AxeWind", "Axe" } } },
	},
	-- Rush: straight through them, hitting three times on the way
	Heavy = { Damage = 4, Hits = { 0.16, 0.24, 0.34 }, Length = 0.6, Range = 9, Width = 8, Seek = 24, Stun = 0.7, Push = 45, Lift = 10, KnockDown = true, Heavy = true,
		GuardDamage = 1.5, Cooldown = 3, Step = { 100, 0.28 }, Passes = true, Release = 6, Fx = "Speed", Burst = "ring",
		Swings = { { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "HookWindR", "HookR" } } },
}
