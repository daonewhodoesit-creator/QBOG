-- ReplicatedStorage.Quaternity.Styles.Khalil (ModuleScript)
-- Lives in the air: the longest air combo, and a heavy that sends everyone
-- around him up with it. Perfect block: absorbs the hit and heals.
return {
	Guard = 60,
	Block = { Pose = "KhalilGuard" },
	PerfectBlock = "Absorb",
	Light = {
		{ Damage = 4, Hits = { 0.12 }, Length = 0.33, Range = 8, Stun = 0.55, Step = { 30, 0.12 }, Swings = { { "SweepWind", "Sweep" } } },
		{ Damage = 4, Hits = { 0.12 }, Length = 0.33, Range = 8, Stun = 0.55, Step = { 30, 0.12 }, Swings = { { "FlickWindL", "FlickL" } } },
		{ Damage = 5, Hits = { 0.14 }, Length = 0.38, Range = 8, Stun = 0.65, Step = { 35, 0.12 }, Swings = { { "LiftWind", "KneeR" } } },
		{ Damage = 6, Hits = { 0.18 }, Length = 0.62, Range = 9, Stun = 0.8, Push = 55, Lift = 28, KnockDown = true, Heavy = true, Swings = { { "PalmsWind", "Palms" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.16 }, Length = 0.42, Range = 8, Stun = 1.2, Launch = true, Step = { 30, 0.1 }, Swings = { { "LiftWind", "Lift" } } },
	Air = {
		{ Damage = 3, Hits = { 0.11 }, Length = 0.29, Range = 9, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Swings = { { "FlickWindR", "FlickR" } } },
		{ Damage = 3, Hits = { 0.11 }, Length = 0.29, Range = 9, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Swings = { { "FlickWindL", "FlickL" } } },
		{ Damage = 3, Hits = { 0.12 }, Length = 0.3, Range = 9, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Swings = { { "KickWindR", "KickR" } } },
		{ Damage = 3, Hits = { 0.12 }, Length = 0.3, Range = 9, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Swings = { { "LiftWind", "KneeR" } } },
		{ Damage = 8, Hits = { 0.2 }, Length = 0.6, Range = 10, Stun = 1, Slam = true, KnockDown = true, Heavy = true, Swings = { { "PulseWind", "PressDown" } } },
	},
	-- Soul pulse: a sphere that lifts everyone near him, ready for an air combo
	Heavy = { Damage = 9, Hits = { 0.36 }, Length = 0.62, Radius = 12, Stun = 1.2, Launch = true, Heavy = true, GuardDamage = 2, Cooldown = 4.5,
		Burst = "sphere", Swings = { { "PulseWind", "Pulse" } } },
}
