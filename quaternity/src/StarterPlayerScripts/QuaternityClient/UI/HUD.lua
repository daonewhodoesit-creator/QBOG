-- StarterPlayerScripts.QuaternityClient.UI.HUD (ModuleScript)
-- In-game display: health, guard, dash and heavy charge, combo counter, menu buttons, respawn timer, and
-- touch buttons on phones and tablets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Characters = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Characters"))
local Theme = require(script.Parent.Theme)
local CombatController = require(script.Parent.Parent.Controllers.CombatController)
local InputController = require(script.Parent.Parent.Controllers.InputController)
local MovementController = require(script.Parent.Parent.Controllers.MovementController)

local HUD = {}

local BAR_WIDTH = 440
local MIN_SCALE = 0.78
local COMBO_TIME = 1.5 -- seconds without a hit before the counter clears

local function buildTouchButtons(gui, vitals)
	-- Placed around Roblox's own jump button, which sits in the bottom right corner
	local holder = Theme.make("Frame", {
		Name = "TouchButtons",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(300, 230),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	local function round(name, label, x, y, size)
		size = size or 68
		local button = Theme.make("TextButton", {
			Name = name,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.35,
			Font = Theme.Bold,
			TextSize = 14,
			TextColor3 = Theme.Text,
			Text = label,
			Parent = holder,
		}, { Theme.corner(size / 2), Theme.make("UIStroke", {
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
		return button
	end
	round("Dash", "DASH", 110, 140)
	round("Sprint", "SPRINT", 126, 58)
	round("Heavy", "HEAVY", 32, 140)
	round("Block", "BLOCK", 48, 58)
	local attack = round("Light", "ATTACK", 204, 40, 88)

	local function update()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		holder.Visible = touch
		-- The buttons need the bottom of the screen, so the bars move to the top
		vitals.AnchorPoint = Vector2.new(0.5, touch and 0 or 1)
		vitals.Position = touch and UDim2.new(0.5, 0, 0, 10) or UDim2.new(0.5, 0, 1, -24)
		-- Roblox's jump button is bigger, and further in, on tablets
		local view = workspace.CurrentCamera.ViewportSize
		local tablet = math.min(view.X, view.Y) > 500
		holder.Position = UDim2.new(1, tablet and -80 or 0, 1, 0)
		attack.Position = UDim2.fromOffset(204, tablet and -80 or 40)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()
end

function HUD.new()
	local player = Players.LocalPlayer
	local gui = Theme.screen("HUD", 5)

	-- Bottom centre (top on touch screens): name, health, guard, dash, heavy
	local vitals = Theme.fit(Theme.make("Frame", {
		Name = "Vitals",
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
	local function bar(name, x, y, width, height)
		local back = Theme.make("Frame", {
			Name = name,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(width, height),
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
	local HALF = BAR_WIDTH / 2 - 3
	local healthFill = bar("Health", 0, 30, BAR_WIDTH, 22)
	local guardFill = bar("Guard", 0, 56, BAR_WIDTH, 6)
	guardFill.BackgroundColor3 = Theme.Text
	local dashFill = bar("Dash", 0, 67, HALF, 7)
	local heavyFill = bar("Heavy", HALF + 6, 67, HALF, 7)
	local function charge(fill, amount)
		fill.Size = UDim2.fromScale(amount, 1)
		fill.BackgroundTransparency = amount >= 1 and 0 or 0.5
	end

	-- Right side: combo counter
	local combo = Theme.fit(Theme.make("Frame", {
		Name = "Combo",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -40, 0.42, 0),
		Size = UDim2.fromOffset(220, 90),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}), MIN_SCALE)
	local comboCount = Theme.text({
		Name = "Count",
		Size = UDim2.fromOffset(220, 54),
		Font = Theme.Display,
		TextSize = 48,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeTransparency = 0.4,
		Text = "",
		Parent = combo,
	})
	local comboDamage = Theme.text({
		Name = "Damage",
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.fromOffset(220, 24),
		Font = Theme.Bold,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeTransparency = 0.5,
		Text = "",
		Parent = combo,
	})
	local hits, total, lastHit = 0, 0, 0
	CombatController.HitLanded:Connect(function(damage)
		if os.clock() - lastHit > COMBO_TIME then
			hits, total = 0, 0
		end
		hits += 1
		total += damage
		lastHit = os.clock()
		comboCount.Text = hits == 1 and "1 HIT" or ("%d HITS"):format(hits)
		comboDamage.Text = ("%d damage"):format(math.floor(total + 0.5))
	end)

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
			Size = UDim2.fromOffset(330, 150),
			TextSize = 14,
			TextYAlignment = Enum.TextYAlignment.Bottom,
			TextStrokeTransparency = 0.6,
			LineHeight = 1.25,
			Text = "Click: attack (hold for the full combo)\nHold Space on the last hit: launch them up\nR: heavy attack\nF: block (just in time for a perfect block)\nQ: dash, also dodges\nShift: sprint   Space twice: double jump",
			Parent = gui,
		}))
	end
	buildTouchButtons(gui, vitals)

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
			heavyFill.BackgroundColor3 = def.GlowColor
			comboCount.TextColor3 = def.GlowColor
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
		guardFill.Size = UDim2.fromScale(player.Character and player.Character:GetAttribute("Guard") or 1, 1)
		charge(dashFill, MovementController.dashCharge())
		charge(heavyFill, CombatController.heavyCharge())
		combo.Visible = os.clock() - lastHit < COMBO_TIME

		death.Visible = player:GetAttribute("SpawnState") == "Dead"
		if death.Visible then
			local left = (player:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow()
			deathText.Text = ("RESPAWNING IN %d"):format(math.max(0, math.ceil(left)))
		end
	end)

	return { gui = gui }
end

return HUD
