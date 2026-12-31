-- ReplicatedStorage.Quaternity.Characters.Amani (ModuleScript)
return {
	Order = 2,
	DisplayName = "AMANI",
	Title = "Super Speed",
	Description = "Builds momentum until nobody can catch him. Hits first and is gone before the answer.",
	Powers = { "Super speed", "Afterimages" },
	AuraColor = Color3.fromRGB(40, 215, 225), -- aqua blue
	GlowColor = Color3.fromRGB(190, 255, 255),
	Ratings = { Speed = 5, Power = 2, Control = 3, Air = 2 },

	MaxHealth = 90,
	Movement = {
		-- Low acceleration to a very high top speed, so running in a line builds momentum.
		WalkSpeed = 20,
		SprintSpeed = 56,
		Acceleration = 34,
		JumpHeight = 8,
		AirJumps = 1,
		DashSpeed = 140,
		DashTime = 0.2,
		DashCooldown = 0.55,
		AirDashes = 2,
	},
}
