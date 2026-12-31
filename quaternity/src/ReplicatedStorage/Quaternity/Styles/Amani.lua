-- ReplicatedStorage.Quaternity.Styles.Amani (ModuleScript)
-- A speed blitz. Every punch comes from a different blind spot, then a barrage too
-- fast to count, then he grabs you and drags you along the ground at full speed.
-- Perfect block: he slips behind the attacker.
local function blitz(angle, wind, strike)
	return { Damage = 2, Hits = { 0.09 }, Length = 0.21, Seek = 20, Blink = angle, Stun = 0.5, Push = 2, Fx = "Speed", Swings = { { wind, strike } } }
end
local function airBlitz(angle, wind, strike)
	return { Damage = 2, Hits = { 0.09 }, Length = 0.2, Seek = 20, Blink = angle, Stun = 0.65, Suspend = true, Fx = "Speed", Swings = { { wind, strike } } }
end

return {
	Guard = 40,
	Block = { Pose = "AmaniGuard" },
	PerfectBlock = "Slip",
	Light = {
		blitz(0, "PunchWindR", "PunchR"),
		blitz(100, "PunchWindL", "PunchL"),
		blitz(180, "HookWindR", "HookR"),
		blitz(-100, "KneeR", "KneeR"),
		-- Barrage
		{ Damage = 1, Hits = { 0.08, 0.14, 0.2, 0.26, 0.32 }, Length = 0.42, Seek = 10, Blink = 0, Stun = 0.6, Push = 2, Fx = "Speed",
			Swings = { { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "PunchWindR", "PunchR" } } },
		-- Grabs them and runs
		{ Damage = { 1, 1, 1, 4 }, Hits = { 0.1, 0.22, 0.34, 0.46 }, Length = 0.75, Seek = 10, Stun = 0.7, Push = 70, Lift = 14, KnockDown = true, Heavy = true, Fx = "Speed",
			Step = { 60, 0.08 }, On = { { Carry = { 90, 0.36 } }, {}, {} },
			Swings = { { "Drag", "Drag" }, { "Drag", "Drag" }, { "Drag", "Drag" }, { "ThrowWind", "Throw" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.12 }, Length = 0.38, Seek = 10, Blink = 0, Stun = 1.1, Launch = true, Fx = "Speed", Swings = { { "UppercutWind", "Uppercut" } } },
	Air = {
		airBlitz(0, "PunchWindR", "PunchR"),
		airBlitz(120, "PunchWindL", "PunchL"),
		airBlitz(-120, "HookWindR", "HookR"),
		airBlitz(180, "KickWindR", "KickR"),
		{ Damage = 5, Hits = { 0.16 }, Length = 0.5, Seek = 14, Blink = 0, Stun = 0.9, Slam = true, Push = 0, KnockDown = true, Heavy = true, Fx = "Speed", Swings = { { "AxeWind", "Axe" } } },
	},
	-- Rush: straight through them, hitting three times on the way
	Heavy = { Damage = 4, Hits = { 0.16, 0.24, 0.34 }, Length = 0.6, Range = 9, Width = 8, Seek = 24, Stun = 0.7, Push = 45, Lift = 10, KnockDown = true, Heavy = true,
		GuardDamage = 1.5, Cooldown = 3, Step = { 100, 0.28 }, Passes = true, Fx = "Speed", Burst = "ring",
		Swings = { { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "HookWindR", "HookR" } } },
}
