-- ReplicatedStorage.Quaternity.Styles.Jeremiah (ModuleScript)
-- Demon claws, brute strength and force fields. Two wide claw swipes, a punch that
-- sends you into a force field so you bounce straight back to him, then both fists
-- on the way in. His heavy picks you up and puts you through the floor.
-- He blocks with a field that covers every side; perfect block: it bursts.
return {
	Guard = 90,
	Block = { Pose = "JeremiahGuard", AllAround = true },
	PerfectBlock = "Repel",
	Light = {
		{ Damage = 5, Hits = { 0.17 }, Length = 0.42, Range = 8, Width = 11, Seek = 10, Stun = 0.7, Push = 8, Step = { 42, 0.14 }, Fx = "Claw", Swings = { { "ClawWindR", "ClawR" } } },
		{ Damage = 5, Hits = { 0.17 }, Length = 0.42, Range = 8, Width = 11, Seek = 10, Stun = 0.8, Push = 8, Step = { 42, 0.14 }, Fx = "Claw", Swings = { { "ClawWindL", "ClawL" } } },
		-- Into the force field and back
		{ Damage = 6, Hits = { 0.22 }, Length = 0.6, Range = 8, Width = 8, Seek = 10, Stun = 1.2, Bounce = 100, Heavy = true, Step = { 42, 0.16 }, Fx = "Claw",
			Swings = { { "PunchWindR", "PunchR" } } },
		-- Both fists from above
		{ Damage = 9, Hits = { 0.26 }, Length = 0.8, Range = 10, Width = 11, Seek = 12, Stun = 1, Push = 30, Lift = 10, KnockDown = true, Heavy = true, GuardDamage = 1.5,
			Step = { 40, 0.2 }, Fx = "Claw", Burst = "ground", Swings = { { "SmashWind", "Smash" } } },
	},
	-- Flies up with an uppercut
	Launcher = { Damage = 8, Hits = { 0.22 }, Length = 0.5, Range = 9, Width = 9, Seek = 12, Stun = 1.1, Launch = true, Heavy = true, Step = { 42, 0.14 }, Fx = "Claw",
		Swings = { { "UppercutWind", "Uppercut" } } },
	Air = {
		{ Damage = 5, Hits = { 0.16 }, Length = 0.4, Range = 8, Width = 9, Seek = 10, Stun = 0.8, Suspend = true, Step = { 40, 0.12 }, Fx = "Claw", Swings = { { "ClawWindR", "ClawR" } } },
		{ Damage = 5, Hits = { 0.16 }, Length = 0.4, Range = 8, Width = 9, Seek = 10, Stun = 0.85, Suspend = true, Step = { 40, 0.12 }, Fx = "Claw", Swings = { { "ClawWindL", "ClawL" } } },
		{ Damage = 9, Hits = { 0.24 }, Length = 0.7, Range = 8, Width = 9, Seek = 10, Stun = 1.1, Slam = true, Follow = true, Push = 0, KnockDown = true, Heavy = true, Fx = "Claw",
			Swings = { { "SmashWind", "Smash" } } },
	},
	-- Grabs them, lifts them off their feet, slams them down
	Heavy = { Damage = { 4, 13 }, Hits = { 0.42, 0.85 }, Length = 1.2, Range = 9, Width = 9, Seek = 11, Stun = 1.1, Slam = true, Push = 10, KnockDown = true, Heavy = true, Armor = true,
		GuardBreak = true, On = { { Hold = { 3, 0.6 } } }, Cooldown = 5.5, Step = { 40, 0.34 }, Fx = "Claw", Burst = "ground",
		Swings = { { "ClawWindR", "GrabLift" }, { "SmashWind", "Smash" } } },
}
