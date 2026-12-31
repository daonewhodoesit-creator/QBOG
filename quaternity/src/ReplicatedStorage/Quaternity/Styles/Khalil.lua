-- ReplicatedStorage.Quaternity.Styles.Khalil (ModuleScript)
-- Souls and flight. Hooks and a knee to get close, then he tears your soul out of
-- your body and flies up to fight it. The body stands there empty while the soul is
-- beaten from every side, and he ends it by driving the soul back down into the body.
-- His heavy is the soul bomb that breaks into pieces and hunts people down.
-- Perfect block: absorbs the hit and heals.
local function overpower(circle, wind, strike)
	return { Damage = 2, Hits = { 0.13 }, Length = 0.27, Range = 9, Seek = 14, Circle = circle, Stun = 0.9, Suspend = true, Step = { 60, 0.12 }, Fx = "Soul", Swings = { { wind, strike } } }
end

return {
	Guard = 60,
	Block = { Pose = "KhalilGuard" },
	PerfectBlock = "Absorb",
	Light = {
		{ Damage = 3, Hits = { 0.12 }, Length = 0.32, Range = 8, Seek = 10, Stun = 0.55, Push = 6, Step = { 40, 0.12 }, Fx = "Soul", Swings = { { "HookWindR", "HookR" } } },
		{ Damage = 3, Hits = { 0.12 }, Length = 0.32, Range = 8, Seek = 10, Stun = 0.55, Push = 6, Step = { 40, 0.12 }, Fx = "Soul", Swings = { { "PunchWindL", "PunchL" } } },
		-- Knee to the stomach
		{ Damage = 3, Hits = { 0.14 }, Length = 0.36, Range = 8, Seek = 10, Stun = 0.7, Push = 4, Step = { 40, 0.12 }, Fx = "Soul", Swings = { { "HookWindR", "KneeR" } } },
		-- Tears the soul out and flies up after it; holding the button carries on up there
		{ Damage = 2, Hits = { 0.2 }, Length = 0.52, Range = 9, Seek = 10, Stun = 1.2, Soul = true, Drain = 4, Heavy = true, Fx = "Soul", Swings = { { "Grip", "PullSoul" } } },
	},
	Launcher = { Damage = 5, Hits = { 0.16 }, Length = 0.42, Range = 9, Seek = 10, Stun = 1.2, Launch = true, Fx = "Soul", Swings = { { "LiftWind", "Lift" } } },
	Air = {
		overpower(90, "HookWindR", "HookR"),
		overpower(120, "PunchWindL", "PunchL"),
		overpower(-90, "HookWindR", "KneeR"),
		-- Too many to answer
		{ Damage = 1, Hits = { 0.1, 0.18, 0.26, 0.34, 0.42 }, Length = 0.54, Range = 9, Seek = 14, Circle = 180, Stun = 0.9, Suspend = true, Step = { 70, 0.13 }, Fx = "Soul",
			Swings = { { "PunchWindR", "PunchR" }, { "PunchWindL", "PunchL" }, { "HookWindR", "HookR" }, { "PunchWindL", "PunchL" }, { "PunchWindR", "PunchR" } } },
		-- Both palms: the soul is blasted back down into its body
		{ Damage = 7, Hits = { 0.22 }, Length = 0.65, Range = 10, Seek = 14, Stun = 1.1, Slam = true, Push = 0, KnockDown = true, Heavy = true, Fx = "Soul", Swings = { { "SmashWind", "Smash" } } },
	},
	-- Soul bomb: five pieces, shared between everyone in front of him
	Heavy = { Damage = { 3, 3 }, Hits = { 0.5 }, Length = 0.8, Range = 45, Width = 30, Stun = 0.7, Push = 35, Lift = 14, Heavy = true, GuardDamage = 1.5, Cooldown = 5,
		Missiles = 5, Speed = 75, Fx = "Soul", Swings = { { "BombHold", "Palms" } } },
}
