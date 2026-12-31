-- ReplicatedStorage.Quaternity.Styles.Kapri (ModuleScript)
-- Fights from a distance without stepping forward. His last hit teleports him
-- behind the victim. Perfect block: freezes the attacker in midair.
return {
	Guard = 55,
	Block = { Pose = "KapriGuard" },
	PerfectBlock = "Freeze",
	Light = {
		{ Damage = 4, Hits = { 0.13 }, Length = 0.36, Range = 12, Stun = 0.6, Push = 4, Swings = { { "FlickWindR", "FlickR" } } },
		{ Damage = 4, Hits = { 0.13 }, Length = 0.36, Range = 12, Stun = 0.6, Push = 4, Swings = { { "FlickWindL", "FlickL" } } },
		{ Damage = 4, Hits = { 0.15 }, Length = 0.4, Range = 12, Width = 10, Stun = 0.7, Push = 4, Swings = { { "SweepWind", "Sweep" } } },
		{ Damage = 7, Hits = { 0.18 }, Length = 0.7, Range = 13, Stun = 0.9, Push = 0, Blink = true, KnockDown = true, Swings = { { "LiftWind", "PressDown" } } },
	},
	Launcher = { Damage = 6, Hits = { 0.18 }, Length = 0.45, Range = 13, Stun = 1.1, Launch = true, Swings = { { "LiftWind", "Lift" } } },
	Air = {
		{ Damage = 3, Hits = { 0.12 }, Length = 0.32, Range = 12, Stun = 0.7, Suspend = true, Swings = { { "FlickWindR", "FlickR" } } },
		{ Damage = 3, Hits = { 0.12 }, Length = 0.32, Range = 12, Stun = 0.7, Suspend = true, Swings = { { "FlickWindL", "FlickL" } } },
		{ Damage = 8, Hits = { 0.2 }, Length = 0.6, Range = 13, Stun = 1, Slam = true, KnockDown = true, Heavy = true, Swings = { { "Lift", "PressDown" } } },
	},
	-- Force palm: the longest reach and the biggest knockback of any heavy
	Heavy = { Damage = 12, Hits = { 0.32 }, Length = 0.8, Range = 20, Width = 9, Stun = 0.9, Push = 95, Lift = 22, KnockDown = true, Heavy = true,
		GuardDamage = 2, Cooldown = 3.5, Burst = "ring", Swings = { { "PalmsWind", "Palms" } } },
}
