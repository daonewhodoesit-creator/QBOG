-- StarterPlayerScripts.QuaternityClient.UI.HUD (ModuleScript)
-- In-game display: health, dash charge, menu buttons, respawn timer, and
-- touch buttons on phones and tablets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Characters = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Characters"))
local Theme = require(script.Parent.Theme)
local InputController = require(script.Parent.Parent.Controllers.InputController)
local MovementController = require(script.Parent.Parent.Controllers.MovementController)

local HUD = {}

local BAR_WIDTH = 440
local MIN_SCALE = 0.78

local function buildTouchButtons(gui)
	-- Placed around Roblox's own jump button, which sits in the bottom right corner
	local holder = Theme.make("Frame", {
		Name = "TouchButtons",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(300, 230),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local function round(name, label, x, y)
		local button = Theme.make("TextButton", {
			Name = name,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(68, 68),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.35,
			Font = Theme.Bold,
			TextSize = 14,
			TextColor3 = Theme.Text,
			Text = label,
			Parent = holder,
		}, { Theme.corner(34), Theme.make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Muted, Thickness = 1.5,
		}) })
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				InputController.press(name)
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				InputController.release(name)
			end
		end)
	end
	round("Dash", "DASH", 110, 140)
	round("Sprint", "SPRINT", 130, 58)

	local function update()
		holder.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		-- Roblox's jump button is bigger, and further in, on tablets
		local view = workspace.CurrentCamera.ViewportSize
		local tablet = math.min(view.X, view.Y) > 500
		holder.Position = UDim2.new(1, tablet and -80 or 0, 1, 0)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
end

function HUD.new()
	local player = Players.LocalPlayer
	local gui = Theme.screen("HUD", 5)

	-- Bottom centre: name, health, dash
	local vitals = Theme.fit(Theme.make("Frame", {
		Name = "Vitals",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(BAR_WIDTH, 74),
		BackgroundTransparency = 1,
		Parent = gui,
	}), MIN_SCALE)
	local nameLabel = Theme.text({
		Name = "CharacterName",
		Size = UDim2.fromOffset(240, 26),
		Font = Theme.Display,
		TextSize = 22,
		TextStrokeTransparency = 0.5,
		Text = "",
		Parent = vitals,
	})
	local healthText = Theme.text({
		Name = "HealthText",
		Position = UDim2.fromOffset(BAR_WIDTH - 160, 0),
		Size = UDim2.fromOffset(160, 26),
		Font = Theme.Bold,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeTransparency = 0.5,
		Text = "",
		Parent = vitals,
	})
	local function bar(name, y, height)
		local back = Theme.make("Frame", {
			Name = name,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(BAR_WIDTH, height),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.25,
			Parent = vitals,
		}, { Theme.corner(4) })
		return Theme.make("Frame", {
			Name = "Fill",
			Size = UDim2.fromScale(1, 1),
			Parent = back,
		}, { Theme.corner(4) })
	end
	local healthFill = bar("Health", 30, 22)
	local dashFill = bar("Dash", 58, 7)

	-- Top right: menus
	local menus = Theme.fit(Theme.make("Frame", {
		Name = "Menus",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 64),
		Size = UDim2.fromOffset(170, 92),
		BackgroundTransparency = 1,
		Parent = gui,
	}), MIN_SCALE)
	for i, entry in ipairs({ { "Characters", "CHARACTERS", "M" }, { "Settings", "SETTINGS", "N" } }) do
		Theme.button({
			Name = entry[1],
			Position = UDim2.fromOffset(0, (i - 1) * 48),
			Size = UDim2.fromOffset(170, 42),
			BackgroundTransparency = 0.2,
			TextSize = 14,
			Text = UserInputService.KeyboardEnabled and ("%s  [%s]"):format(entry[2], entry[3]) or entry[2],
			Parent = menus,
		}, function()
			InputController.press(entry[1])
		end)
	end

	if UserInputService.KeyboardEnabled then
		Theme.fit(Theme.text({
			Name = "Controls",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 20, 1, -20),
			Size = UDim2.fromOffset(260, 66),
			TextSize = 14,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			TextStrokeTransparency = 0.6,
			LineHeight = 1.25,
			Text = "Shift: sprint\nQ: dash (also in the air)\nSpace twice: double jump",
			Parent = gui,
		}))
	end
	buildTouchButtons(gui)

	-- Respawn timer
	local death = Theme.make("Frame", {
		Name = "Death",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.45,
		Visible = false,
		Parent = gui,
	})
	local deathText = Theme.fit(Theme.text({
		Name = "Text",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(700, 60),
		Font = Theme.Display,
		TextSize = 40,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		Parent = death,
	}))

	local function onCharacterChanged()
		local def = Characters.get(player:GetAttribute("CharacterId"))
		if def then
			nameLabel.Text = def.DisplayName
			nameLabel.TextColor3 = def.GlowColor
			healthFill.BackgroundColor3 = def.AuraColor
			dashFill.BackgroundColor3 = def.GlowColor
		end
	end
	player:GetAttributeChangedSignal("CharacterId"):Connect(onCharacterChanged)
	onCharacterChanged()

	local shownHealth = 1
	RunService.RenderStepped:Connect(function(dt)
		if not gui.Enabled then
			return
		end
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local health = humanoid and humanoid.Health or 0
		local maxHealth = humanoid and humanoid.MaxHealth or 100
		shownHealth += (math.clamp(health / maxHealth, 0, 1) - shownHealth) * math.min(1, dt * 12)
		healthFill.Size = UDim2.fromScale(shownHealth, 1)
		healthText.Text = ("%d / %d"):format(math.ceil(health), maxHealth)
		local charge = MovementController.dashCharge()
		dashFill.Size = UDim2.fromScale(charge, 1)
		dashFill.BackgroundTransparency = charge >= 1 and 0 or 0.5

		death.Visible = player:GetAttribute("SpawnState") == "Dead"
		if death.Visible then
			local left = (player:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
			deathText.Text = ("RESPAWNING IN %d"):format(math.max(0, math.ceil(left)))
		end
	end)

	return { gui = gui }
end

return HUD
