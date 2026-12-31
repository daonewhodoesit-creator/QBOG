-- ReplicatedStorage.Quaternity.Styles.Khalil (ModuleScript)
-- Souls and flight. Hooks and a knee to get close, then he pulls your soul half out
-- of your body, takes some of its energy and throws you by the face. His heavy is
-- the soul bomb that breaks into pieces and hunts people down. Longest air combo.
-- Perfect block: absorbs the hit and heals.
return {
	Guard = 60,
	Block = { Pose = "KhalilGuard" },
	PerfectBlock = "Absorb",
	Light = {
		{ Damage = 4, Hits = { 0.12 }, Length = 0.32, Range = 8, Seek = 10, Stun = 0.55, Push = 6, Step = { 40, 0.12 }, Fx = "Soul", Swings = { { "HookWindR", "HookR" } } },
		{ Damage = 4, Hits = { 0.12 }, Length = 0.32, Range = 8, Seek = 10, Stun = 0.55, Push = 6, Step = { 40, 0.12 }, Fx = "Soul", Swings = { { "PunchWindL", "PunchL" } } },
		-- Knee to the stomach
		{ Damage = 4, Hits = { 0.14 }, Length = 0.36, Range = 8, Seek = 10, Stun = 0.7, Push = 4, Step = { 40, 0.12 }, Fx = "Soul", Swings = { { "HookWindR", "KneeR" } } },
		-- Pulls the soul out
		{ Damage = 3, Hits = { 0.2 }, Length = 0.5, Range = 9, Seek = 10, Stun = 0.95, Hold = { 2, 0.7 }, Drain = 4, Fx = "Soul", Swings = { { "Grip", "PullSoul" } } },
		-- Grabs them by the face and throws
		{ Damage = 7, Hits = { 0.22 }, Length = 0.7, Range = 9, Seek = 10, Stun = 0.9, Push = 80, Lift = 20, KnockDown = true, Heavy = true, Fx = "Soul", Swings = { { "ThrowWind", "Throw" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.16 }, Length = 0.42, Range = 9, Seek = 10, Stun = 1.2, Launch = true, Fx = "Soul", Swings = { { "LiftWind", "Lift" } } },
	Air = {
		{ Damage = 3, Hits = { 0.11 }, Length = 0.28, Range = 9, Seek = 12, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Fx = "Soul", Swings = { { "HookWindR", "HookR" } } },
		{ Damage = 3, Hits = { 0.11 }, Length = 0.28, Range = 9, Seek = 12, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Fx = "Soul", Swings = { { "PunchWindL", "PunchL" } } },
		{ Damage = 3, Hits = { 0.12 }, Length = 0.3, Range = 9, Seek = 12, Stun = 0.7, Suspend = true, Step = { 35, 0.1 }, Fx = "Soul", Swings = { { "HookWindR", "KneeR" } } },
		{ Damage = 2, Hits = { 0.18 }, Length = 0.42, Range = 9, Seek = 12, Stun = 0.9, Suspend = true, Drain = 3, Fx = "Soul", Swings = { { "Grip", "PullSoul" } } },
		-- Spirit blast straight down
		{ Damage = 8, Hits = { 0.2 }, Length = 0.6, Range = 10, Seek = 12, Stun = 1, Slam = true, Push = 10, KnockDown = true, Heavy = true, Fx = "Soul", Swings = { { "PulseWind", "Palms" } } },
	},
	-- Soul bomb: five pieces, shared between everyone in front of him
	Heavy = { Damage = { 3, 3 }, Hits = { 0.5 }, Length = 0.8, Range = 45, Width = 30, Stun = 0.7, Push = 35, Lift = 14, Heavy = true, GuardDamage = 1.5, Cooldown = 5,
		Missiles = 5, Speed = 75, Fx = "Soul", Swings = { { "BombHold", "Palms" } } },
}
