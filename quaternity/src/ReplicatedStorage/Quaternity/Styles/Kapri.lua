-- ReplicatedStorage.Quaternity.Styles.Kapri (ModuleScript)
-- Teleportation and telekinesis. He appears in front of you with a kick, is behind
-- you before you turn, then stops touching you at all: frozen in the air, crushed
-- by his closing fist, slammed into the ground.
-- Perfect block: freezes the attacker in midair.
return {
	Guard = 55,
	Block = { Pose = "KapriGuard" },
	PerfectBlock = "Freeze",
	Light = {
		-- Teleport in, kick to the face
		{ Damage = 4, Hits = { 0.16 }, Length = 0.38, Seek = 18, Blink = 0, Stun = 0.65, Push = 3, Fx = "Telekinesis", Swings = { { "KickWindR", "KickR" } } },
		-- Already behind them
		{ Damage = 4, Hits = { 0.16 }, Length = 0.38, Seek = 18, Blink = 180, Stun = 0.7, Push = 3, Fx = "Telekinesis", Swings = { { "HookWindR", "HookR" } } },
		-- Raises a hand: they stop in midair
		{ Damage = 2, Hits = { 0.15 }, Length = 0.36, Range = 14, Seek = 14, Stun = 1, Hold = { 6, 0.8 }, Fx = "Telekinesis", Swings = { { "LiftWind", "KapriGuard" } } },
		-- Closes his fist, twice
		{ Damage = { 2, 3 }, Hits = { 0.12, 0.27 }, Length = 0.42, Range = 14, Seek = 16, Stun = 1, Hold = { 0, 0.7 }, Fx = "Telekinesis",
			Swings = { { "KapriGuard", "Crush" }, { "KapriGuard", "Crush" } } },
		-- Swings the hand down: slammed into the ground
		{ Damage = 7, Hits = { 0.2 }, Length = 0.75, Range = 14, Seek = 16, Stun = 1, Slam = true, Push = 0, KnockDown = true, Heavy = true, Fx = "Telekinesis",
			Swings = { { "Lift", "PressDown" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.18 }, Length = 0.45, Range = 14, Seek = 16, Stun = 1.2, Launch = true, Fx = "Telekinesis", Swings = { { "LiftWind", "Lift" } } },
	Air = {
		{ Damage = 3, Hits = { 0.15 }, Length = 0.34, Seek = 20, Blink = 0, Stun = 0.8, Suspend = true, Fx = "Telekinesis", Swings = { { "KickWindR", "KickR" } } },
		{ Damage = 3, Hits = { 0.15 }, Length = 0.34, Seek = 20, Blink = 180, Stun = 0.8, Suspend = true, Fx = "Telekinesis", Swings = { { "HookWindR", "HookR" } } },
		-- Grabs their head and drives them down with him
		{ Damage = 8, Hits = { 0.2 }, Length = 0.65, Seek = 20, Blink = 180, Stun = 1, Slam = true, Follow = true, Push = 0, KnockDown = true, Heavy = true, Fx = "Telekinesis",
			Swings = { { "Grip", "PressDown" } } },
	},
	-- Freezes them, then hurls them across the map
	Heavy = { Damage = { 3, 10 }, Hits = { 0.28, 0.68 }, Length = 1, Range = 20, Width = 9, Seek = 20, Stun = 0.95, Push = 100, Lift = 12, KnockDown = true, Heavy = true,
		On = { { Hold = { 5, 0.6 } } }, GuardDamage = 2, Cooldown = 4, Fx = "Telekinesis",
		Swings = { { "LiftWind", "Crush" }, { "ThrowWind", "Throw" } } },
}
