-- ReplicatedStorage.Quaternity.Characters.Jeremiah (ModuleScript)
return {
	Order = 4,
	DisplayName = "JEREMIAH",
	Title = "Demonic Abilities",
	Description = "Raw strength at close range, and a demon named Xaroth waiting for permission to take over.",
	Powers = { "Demonic claws", "Flight", "Transformation" },
	AuraColor = Color3.fromRGB(165, 20, 32), -- dark red
	GlowColor = Color3.fromRGB(255, 110, 90),
	Ratings = { Speed = 3, Power = 5, Control = 2, Air = 4 },

	-- From the book cover: cornrows to the back, black tee, dark blue jeans
	Outfit = {
		Skin = Color3.fromRGB(120, 76, 52),
		Height = 1.02,
		Head = 112023004706500,
		Hair = 6983893148,
		Shirt = { Id = 9178097630, Type = "TShirt" },
		Pants = { Id = 84553618120523 },
	},

	MaxHealth = 120,
	Movement = {
		-- A long, heavy lunge with the longest recovery.
		WalkSpeed = 16,
		SprintSpeed = 30,
		Acceleration = 55,
		JumpHeight = 8.5,
		AirJumps = 1,
		DashSpeed = 125,
		DashTime = 0.28,
		DashCooldown = 1.25,
		AirDashes = 1,
	},
}
