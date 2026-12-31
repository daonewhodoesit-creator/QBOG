-- ReplicatedStorage.Quaternity.Characters.Kapri (ModuleScript)
return {
	Order = 1,
	DisplayName = "KAPRI",
	Title = "Spatial Manipulation",
	Description = "Barely moves, and everything around him obeys. Controls where every fight happens.",
	Powers = { "Teleportation", "Telekinesis" },
	AuraColor = Color3.fromRGB(118, 52, 214), -- deep purple
	GlowColor = Color3.fromRGB(190, 150, 255),
	Ratings = { Speed = 3, Power = 3, Control = 5, Air = 3 }, -- out of 5, shown on the select screen

	-- From the book cover: brown skin, shoulder-length locs, charcoal tee, cream sweatpants
	Outfit = {
		Skin = Color3.fromRGB(141, 92, 62),
		Height = 1,
		Head = 122477598414075,
		Hair = 101855779402429,
		HairOffset = Vector3.new(0, 0.16, 0.3), -- up and back, off his face
		Shirt = { Id = 80799301666486, Type = "Shirt" },
		Pants = { Id = 108472550347919, Tint = Color3.fromRGB(245, 236, 220) },
	},

	MaxHealth = 100,
	Movement = {
		-- Short, sharp repositioning: the quickest dash in the game to start and stop.
		WalkSpeed = 16,
		SprintSpeed = 27,
		Acceleration = 90,
		JumpHeight = 7.5,
		AirJumps = 1,
		DashSpeed = 150,
		DashTime = 0.13,
		DashCooldown = 0.9,
		AirDashes = 1,
	},
}
