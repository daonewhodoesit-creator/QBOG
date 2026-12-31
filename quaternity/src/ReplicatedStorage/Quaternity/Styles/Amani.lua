-- ReplicatedStorage.Quaternity.Styles.Amani (ModuleScript)
-- Six very fast, light hits that chase the victim. Weak guard.
-- Perfect block: he slips behind the attacker.
return {
	Guard = 40,
	Block = { Pose = "AmaniGuard" },
	PerfectBlock = "Slip",
	Light = {
		{ Damage = 2.5, Hits = { 0.07 }, Length = 0.2, Stun = 0.42, Push = 10, Step = { 60, 0.12 }, Swings = { { "PunchWindR", "PunchR" } } },
		{ Damage = 2.5, Hits = { 0.07 }, Length = 0.2, Stun = 0.42, Push = 10, Step = { 60, 0.12 }, Swings = { { "PunchWindL", "PunchL" } } },
		{ Damage = 2.5, Hits = { 0.07 }, Length = 0.2, Stun = 0.42, Push = 10, Step = { 60, 0.12 }, Swings = { { "PunchWindR", "PunchR" } } },
		{ Damage = 2.5, Hits = { 0.07 }, Length = 0.2, Stun = 0.42, Push = 10, Step = { 60, 0.12 }, Swings = { { "PunchWindL", "PunchL" } } },
		{ Damage = 3, Hits = { 0.08 }, Length = 0.24, Stun = 0.5, Push = 10, Step = { 60, 0.12 }, Swings = { { "HookWindR", "HookR" } } },
		{ Damage = 6, Hits = { 0.14 }, Length = 0.55, Range = 8, Stun = 0.7, Push = 65, Lift = 16, KnockDown = true, Heavy = true, Step = { 60, 0.14 },
			Swings = { { "KickWindR", "KickR" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.12 }, Length = 0.38, Stun = 1.1, Launch = true, Step = { 60, 0.1 }, Swings = { { "UppercutWind", "Uppercut" } } },
	Air = {
		{ Damage = 2, Hits = { 0.07 }, Length = 0.19, Stun = 0.6, Suspend = true, Step = { 50, 0.1 }, Swings = { { "PunchWindR", "PunchR" } } },
		{ Damage = 2, Hits = { 0.07 }, Length = 0.19, Stun = 0.6, Suspend = true, Step = { 50, 0.1 }, Swings = { { "PunchWindL", "PunchL" } } },
		{ Damage = 2, Hits = { 0.07 }, Length = 0.19, Stun = 0.6, Suspend = true, Step = { 50, 0.1 }, Swings = { { "HookWindR", "HookR" } } },
		{ Damage = 6, Hits = { 0.16 }, Length = 0.5, Stun = 0.9, Slam = true, KnockDown = true, Heavy = true, Step = { 50, 0.1 }, Swings = { { "AxeWind", "Axe" } } },
	},
	-- Rush: crosses 28 studs and hits three times on the way
	Heavy = { Damage = 4, Hits = { 0.16, 0.24, 0.34 }, Length = 0.6, Range = 9, Width = 8, Stun = 0.6, Push = 45, Lift = 6, Heavy = true, GuardDamage = 1.5,
		Cooldown = 3, Step = { 100, 0.28 }, Passes = true, Burst = "ring",
		Swings = { { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "HookWindR", "HookR" } } },
}
