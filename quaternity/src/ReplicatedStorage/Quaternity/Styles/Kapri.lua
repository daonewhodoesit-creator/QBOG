-- ReplicatedStorage.Quaternity.Styles.Kapri (ModuleScript)
-- Teleportation and telekinesis. Every hit comes from somewhere else: face, back,
-- ribs, legs. Then he takes you with him: both of you vanish and reappear high in the
-- air, where he teleports you around the sky and crushes you without touching you.
-- Then he throws you out of it. His block is one raised hand that stops every side.
-- Perfect block: freezes the attacker in midair.
return {
	Guard = 55,
	Block = { Pose = "KapriGuard", AllAround = true },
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
		-- Throws them out of the sky, into the distance
		{ Damage = 6, Hits = { 0.26 }, Length = 0.75, Range = 14, Seek = 20, Stun = 1.4, Push = 130, Lift = 8, PushTime = 0.4, Far = true, KnockDown = true, Heavy = true, Fx = "Telekinesis",
			Swings = { { "ThrowWind", "Throw" } } },
	},
	-- Everyone and everything around him goes up, comes down, and stays down
	Heavy = { Damage = { 2, 8, 1, 2 }, Hits = { 0.42, 0.95, 1.2, 1.45 }, Length = 1.7, Radius = 28, Stun = 0.8, Pin = true, KnockDown = true, Heavy = true, Quake = true,
		On = { { Hold = { 12, 0.7 } }, { Slam = true }, { Pin = true } }, GuardDamage = 2, Cooldown = 8, Fx = "Telekinesis",
		Swings = { { "LiftWind", "Lift" }, { "Lift", "PressDown" }, { "PressDown", "PressDown" }, { "PressDown", "PressDown" } } },
}
