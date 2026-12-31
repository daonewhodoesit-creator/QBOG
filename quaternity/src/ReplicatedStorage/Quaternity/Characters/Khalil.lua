-- ReplicatedStorage.Quaternity.Characters.Khalil (ModuleScript)
return {
	Order = 3,
	DisplayName = "KHALIL",
	Title = "Soul Manipulation",
	Description = "Feels every soul around him. Rules the air and grows stronger on the energy he takes.",
	Powers = { "Flight", "Soul taking" },
	AuraColor = Color3.fromRGB(130, 235, 140), -- light green
	GlowColor = Color3.fromRGB(215, 255, 215),
	Ratings = { Speed = 3, Power = 3, Control = 4, Air = 5 },

	-- From the book cover: round afro, rust-brown tee, dark grey pants. The youngest
	Outfit = {
		Skin = Color3.fromRGB(112, 70, 48),
		Height = 0.95,
		Head = 140619296759570,
		Hair = 84550084520428,
		Shirt = { Id = 9112474888, Type = "TShirt", Tint = Color3.fromRGB(165, 80, 45) },
		Pants = { Id = 77213819228565 },
	},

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
