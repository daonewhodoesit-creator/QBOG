-- StarterPlayerScripts.QuaternityClient.UI.MainMenu (ModuleScript)
-- Title screen, shown until the player first spawns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Characters = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Characters"))
local Theme = require(script.Parent.Theme)

local MainMenu = {}

-- actions: { play = function, settings = function }
function MainMenu.new(actions)
	local gui = Theme.screen("MainMenu", 10)

	-- Darken the left side so the title reads over the 3D plaza
	Theme.make("Frame", {
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Ink,
		Parent = gui,
	}, {
		Theme.make("UIGradient", { Transparency = NumberSequence.new(0.1, 0.85) }),
	})

	local content = Theme.fit(Theme.make("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.07, 0.5),
		Size = UDim2.fromOffset(640, 400),
		BackgroundTransparency = 1,
		Parent = gui,
	}))

	-- One bar per character, in their aura colours
	for i, def in ipairs(Characters.list()) do
		Theme.make("Frame", {
			Name = def.Id .. "Bar",
			Position = UDim2.fromOffset((i - 1) * 60, 0),
			Size = UDim2.fromOffset(52, 6),
			BackgroundColor3 = def.AuraColor,
			Parent = content,
		})
	end
	Theme.text({
		Name = "Title",
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.fromOffset(640, 90),
		Font = Theme.Display,
		TextSize = 84,
		Text = "QUATERNITY",
		Parent = content,
	})
	Theme.text({
		Name = "Tagline",
		Position = UDim2.fromOffset(2, 120),
		Size = UDim2.fromOffset(640, 28),
		TextSize = 20,
		TextColor3 = Theme.Muted,
		Text = "Four gems. Four brothers. Until we meet again.",
		Parent = content,
	})

	local play = Theme.button({
		Name = "Play",
		Position = UDim2.fromOffset(0, 196),
		Size = UDim2.fromOffset(300, 64),
		TextSize = 26,
		TextColor3 = Theme.Ink,
		BackgroundColor3 = Theme.Text,
		Text = "PLAY",
		Parent = content,
	}, actions.play)
	Theme.button({
		Name = "Settings",
		Position = UDim2.fromOffset(0, 274),
		Size = UDim2.fromOffset(300, 50),
		TextSize = 18,
		Text = "SETTINGS",
		Parent = content,
	}, actions.settings)

	return { gui = gui, firstButton = play }
end

return MainMenu
