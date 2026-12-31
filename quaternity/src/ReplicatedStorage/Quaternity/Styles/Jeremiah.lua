-- ReplicatedStorage.Quaternity.Styles.Jeremiah (ModuleScript)
-- Three slow, wide claw swipes that hit everyone in front of him. His heavy
-- can't be flinched and breaks guards. He blocks with a force field that covers
-- every side. Perfect block: the field bursts and throws everyone back.
return {
	Guard = 90,
	Block = { Pose = "JeremiahGuard", AllAround = true },
	PerfectBlock = "Repel",
	Light = {
		{ Damage = 6, Hits = { 0.18 }, Length = 0.46, Range = 8, Width = 11, Stun = 0.7, Push = 14, Step = { 38, 0.14 }, Swings = { { "ClawWindR", "ClawR" } } },
		{ Damage = 6, Hits = { 0.18 }, Length = 0.46, Range = 8, Width = 11, Stun = 0.7, Push = 14, Step = { 38, 0.14 }, Swings = { { "ClawWindL", "ClawL" } } },
		{ Damage = 11, Hits = { 0.26 }, Length = 0.8, Range = 9, Width = 11, Stun = 0.9, Push = 60, Lift = 24, KnockDown = true, Heavy = true, GuardDamage = 1.5,
			Step = { 38, 0.2 }, Burst = "ground", Swings = { { "SmashWind", "Smash" } } },
	},
	Launcher = { Damage = 8, Hits = { 0.22 }, Length = 0.5, Range = 8, Width = 9, Stun = 1.1, Launch = true, Heavy = true, Step = { 38, 0.14 },
		Swings = { { "UppercutWind", "Uppercut" } } },
	Air = {
		{ Damage = 5, Hits = { 0.16 }, Length = 0.4, Range = 8, Width = 9, Stun = 0.8, Suspend = true, Step = { 40, 0.12 }, Swings = { { "ClawWindR", "ClawR" } } },
		{ Damage = 11, Hits = { 0.24 }, Length = 0.7, Range = 8, Width = 9, Stun = 1.1, Slam = true, KnockDown = true, Heavy = true, Swings = { { "SmashWind", "Smash" } } },
	},
	Heavy = { Damage = 17, Hits = { 0.5 }, Length = 0.95, Range = 11, Width = 12, Stun = 1, Push = 70, Lift = 34, KnockDown = true, Heavy = true, Armor = true,
		GuardBreak = true, Cooldown = 5, Step = { 34, 0.4 }, Burst = "ground", Swings = { { "SmashWind", "Smash" } } },
}
