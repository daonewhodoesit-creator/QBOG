-- ReplicatedStorage.Quaternity.Characters.Khalil (ModuleScript)
return {
	Order = 3,
	DisplayName = "KHALIL",
	Title = "Soul Manipulation",
	Description = "Rules the air and feeds on the souls of whoever he hits. Stronger the longer he lasts.",
	Powers = { "Flight", "Soul taking" },
	AuraColor = Color3.fromRGB(130, 235, 140), -- light green
	GlowColor = Color3.fromRGB(215, 255, 215),
	Ratings = { Speed = 3, Power = 3, Control = 4, Air = 5 },

	MaxHealth = 95,
	Movement = {
		-- The highest jumps, and an extra one, until flight arrives in Phase 3.
		WalkSpeed = 16,
		SprintSpeed = 28,
		Acceleration = 70,
		JumpHeight = 10,
		AirJumps = 2,
		DashSpeed = 95,
		DashTime = 0.26,
		DashCooldown = 1,
		AirDashes = 2,
	},
}
