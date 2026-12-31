-- ReplicatedStorage.Quaternity.Styles.Kapri (ModuleScript)
-- Teleportation and telekinesis. Every hit comes from somewhere else: face, back,
-- ribs, legs. Then he takes you with him: both of you vanish and reappear high in the
-- air, where he teleports you around the sky and crushes you without touching you.
-- Perfect block: freezes the attacker in midair.
return {
	Guard = 55,
	Block = { Pose = "KapriGuard" },
	PerfectBlock = "Freeze",
	Light = {
		-- Kick to the face, strike to the back, knee to the ribs, sweep at the legs
		{ Damage = 3, Hits = { 0.15 }, Length = 0.33, Seek = 18, Blink = 0, Stun = 0.65, Push = 3, Fx = "Telekinesis", Swings = { { "KickWindR", "KickR" } } },
		{ Damage = 3, Hits = { 0.15 }, Length = 0.31, Seek = 18, Blink = 180, Stun = 0.65, Push = 3, Fx = "Telekinesis", Swings = { { "HookWindR", "HookR" } } },
		{ Damage = 2, Hits = { 0.14 }, Length = 0.29, Seek = 18, Blink = 90, Stun = 0.65, Push = 3, Fx = "Telekinesis", Swings = { { "KneeR", "KneeR" } } },
		{ Damage = 2, Hits = { 0.14 }, Length = 0.29, Seek = 18, Blink = 180, Stun = 0.7, Push = 3, Fx = "Telekinesis", Swings = { { "SweepWind", "Sweep" } } },
		-- Grabs them: both teleport into the sky, and holding the button carries on up there
		{ Damage = 2, Hits = { 0.16 }, Length = 0.45, Seek = 18, Blink = 0, Stun = 1.2, Warp = { 0, 18, 0 }, Fx = "Telekinesis", Swings = { { "Grip", "Grip" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.18 }, Length = 0.45, Range = 14, Seek = 16, Stun = 1.2, Launch = true, Fx = "Telekinesis", Swings = { { "LiftWind", "Lift" } } },
	Air = {
		{ Damage = 2, Hits = { 0.15 }, Length = 0.31, Seek = 20, Blink = 180, Stun = 0.9, Suspend = true, Fx = "Telekinesis", Swings = { { "KickWindR", "KickR" } } },
		-- Teleports them across the sky, then closes his fist: crushed twice from a distance
		{ Damage = { 1, 1, 2 }, Hits = { 0.14, 0.36, 0.54 }, Length = 0.68, Range = 12, Seek = 20, Stun = 1, Hold = { 0, 0.7 }, Fx = "Telekinesis",
			On = { { Warp = { 14, 3, 0 }, Gap = 8 }, { Hold = { 0, 0.5 } } },
			Swings = { { "Grip", "Grip" }, { "KapriGuard", "Crush" }, { "KapriGuard", "Crush" } } },
		{ Damage = 2, Hits = { 0.15 }, Length = 0.31, Seek = 20, Blink = 180, Stun = 0.9, Suspend = true, Fx = "Telekinesis", Swings = { { "HookWindR", "HookR" } } },
		-- He is on their other side now, so this one goes back the way they came
		{ Damage = { 1, 2 }, Hits = { 0.14, 0.36 }, Length = 0.5, Range = 12, Seek = 20, Stun = 1, Hold = { 0, 0.7 }, Fx = "Telekinesis",
			On = { { Warp = { 14, 3, 0 }, Gap = 8 } },
			Swings = { { "Grip", "Grip" }, { "KapriGuard", "Crush" } } },
		-- Swings his hand down: thrown out of the sky
		{ Damage = 6, Hits = { 0.2 }, Length = 0.7, Range = 14, Seek = 20, Stun = 1.1, Slam = true, Push = 0, KnockDown = true, Heavy = true, Fx = "Telekinesis",
			Swings = { { "Lift", "PressDown" } } },
	},
	-- Freezes them, then hurls them across the map
	Heavy = { Damage = { 3, 10 }, Hits = { 0.28, 0.68 }, Length = 1, Range = 20, Width = 9, Seek = 20, Stun = 0.95, Push = 100, Lift = 12, KnockDown = true, Heavy = true,
		On = { { Hold = { 5, 0.6 } } }, GuardDamage = 2, Cooldown = 4, Fx = "Telekinesis",
		Swings = { { "LiftWind", "Crush" }, { "ThrowWind", "Throw" } } },
}
