-- StarterPlayerScripts.QuaternityClient.UI.CharacterSelect (ModuleScript)
-- One card per character in the registry, plus a confirm bar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Characters = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Characters"))
local Theme = require(script.Parent.Theme)

local CharacterSelect = {}

local CARD_WIDTH, CARD_HEIGHT, CARD_GAP = 260, 410, 18
local RATING_ORDER = { "Speed", "Power", "Control", "Air" }

local function ratingRow(parent, def, name, y)
	Theme.text({
		Name = name .. "Label",
		Position = UDim2.fromOffset(20, y),
		Size = UDim2.fromOffset(80, 16),
		TextSize = 14,
		TextColor3 = Theme.Muted,
		Text = name,
		Parent = parent,
	})
	for i = 1, 5 do
		Theme.make("Frame", {
			Name = name .. i,
			Position = UDim2.fromOffset(100 + (i - 1) * 28, y + 5),
			Size = UDim2.fromOffset(24, 6),
			BackgroundColor3 = i <= def.Ratings[name] and def.GlowColor or Theme.Raised,
			Parent = parent,
		})
	end
end

local function buildCard(def, index, onPick)
	local card = Theme.make("TextButton", {
		Name = def.Id,
		Position = UDim2.fromOffset((index - 1) * (CARD_WIDTH + CARD_GAP), 0),
		Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT),
		BackgroundColor3 = Theme.Panel,
		AutoButtonColor = false,
		Text = "",
	}, { Theme.corner(8) })
	card.Activated:Connect(onPick)

	-- Aura-coloured header with the character's initial
	Theme.make("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 150),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = card,
	}, {
		Theme.corner(8),
		Theme.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(def.AuraColor, Theme.Panel) }),
	})
	Theme.text({
		Name = "Initial",
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(120, 110),
		Font = Theme.Display,
		TextSize = 116,
		TextTransparency = 0.15,
		Text = def.DisplayName:sub(1, 1),
		Parent = card,
	})
	Theme.text({
		Name = "Title",
		Position = UDim2.fromOffset(20, 138),
		Size = UDim2.fromOffset(CARD_WIDTH - 40, 30),
		Font = Theme.Display,
		TextSize = 27,
		Text = def.DisplayName,
		Parent = card,
	})
	Theme.text({
		Name = "Subtitle",
		Position = UDim2.fromOffset(20, 170),
		Size = UDim2.fromOffset(CARD_WIDTH - 40, 20),
		Font = Theme.Bold,
		TextSize = 15,
		TextColor3 = def.GlowColor,
		Text = def.Title,
		Parent = card,
	})
	Theme.text({
		Name = "Powers",
		Position = UDim2.fromOffset(20, 204),
		Size = UDim2.fromOffset(CARD_WIDTH - 40, 62),
		TextSize = 15,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.2,
		Text = table.concat(def.Powers, "\n"),
		Parent = card,
	})
	for i, name in ipairs(RATING_ORDER) do
		ratingRow(card, def, name, 280 + (i - 1) * 28)
	end

	local stroke = Theme.make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = def.GlowColor,
		Thickness = 3,
		Transparency = 1,
		Parent = card,
	})
	return card, stroke
end

-- actions: { confirm = function(id) -> ok, message; close = function }
function CharacterSelect.new(actions)
	local player = Players.LocalPlayer
	local list = Characters.list()
	local gui = Theme.screen("CharacterSelect", 20)
	Theme.make("Frame", {
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.12,
		Active = true, -- clicks don't fall through to the game
		Parent = gui,
	})

	local width = #list * CARD_WIDTH + (#list - 1) * CARD_GAP
	local content = Theme.fit(Theme.make("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, 600),
		BackgroundTransparency = 1,
		Parent = gui,
	}))
	Theme.text({
		Name = "Heading",
		Size = UDim2.fromOffset(700, 44),
		Font = Theme.Display,
		TextSize = 36,
		Text = "CHOOSE YOUR FIGHTER",
		Parent = content,
	})
	Theme.button({
		Name = "Back",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(width, 0),
		Size = UDim2.fromOffset(120, 44),
		TextSize = 16,
		Text = "BACK",
		Parent = content,
	}, actions.close)

	local cards = Theme.make("Frame", {
		Name = "Cards",
		Position = UDim2.fromOffset(0, 74),
		Size = UDim2.fromOffset(width, CARD_HEIGHT),
		BackgroundTransparency = 1,
		Parent = content,
	})
	local description = Theme.text({
		Name = "Description",
		Position = UDim2.fromOffset(0, 510),
		Size = UDim2.fromOffset(width - 340, 72),
		TextSize = 18,
		TextWrapped = true,
		Text = "",
		Parent = content,
	})

	local strokes = {}
	local selected = nil
	local busy = false
	local confirm

	local function choose(def)
		if busy then
			return
		end
		selected = def
		for id, stroke in pairs(strokes) do
			local on = id == def.Id
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = on and 0 or 1 }):Play()
		end
		local current = player:GetAttribute("CharacterId") == def.Id
		description.Text = def.Description
		description.TextColor3 = Theme.Text
		confirm.BackgroundColor3 = def.AuraColor
		confirm.Text = current and "PLAYING NOW" or "FIGHT AS " .. def.DisplayName
	end

	confirm = Theme.button({
		Name = "Confirm",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(width, 514),
		Size = UDim2.fromOffset(310, 64),
		TextSize = 21,
		TextStrokeTransparency = 0.6, -- keeps white text readable on the light auras
		Text = "",
		Parent = content,
	}, function()
		if busy or not selected then
			return
		end
		busy = true
		confirm.Text = "SPAWNING..."
		local ok, message = actions.confirm(selected.Id)
		busy = false
		choose(selected)
		if not ok then
			description.Text = message
			description.TextColor3 = Theme.Danger
		end
	end)

	local firstButton
	for i, def in ipairs(list) do
		local card, stroke = buildCard(def, i, function()
			choose(def)
		end)
		card.Parent = cards
		strokes[def.Id] = stroke
		firstButton = firstButton or card
	end

	return {
		gui = gui,
		firstButton = firstButton,
		-- Called each time the screen opens
		refresh = function()
			choose(Characters.get(player:GetAttribute("CharacterId")) or list[1])
		end,
	}
end

return CharacterSelect
