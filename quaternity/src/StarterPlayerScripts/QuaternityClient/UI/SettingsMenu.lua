-- StarterPlayerScripts.QuaternityClient.UI.SettingsMenu (ModuleScript)
-- One on/off row per entry in Settings.OPTIONS.

local Settings = require(script.Parent.Parent.Settings)
local Theme = require(script.Parent.Theme)

local SettingsMenu = {}

local ON = Color3.fromRGB(70, 160, 110)
local ROW_HEIGHT = 72

-- actions: { close = function }
function SettingsMenu.new(actions)
	local gui = Theme.screen("SettingsMenu", 30)
	Theme.make("Frame", {
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.35,
		Active = true,
		Parent = gui,
	})
	local panel = Theme.fit(Theme.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(560, 100 + #Settings.OPTIONS * ROW_HEIGHT),
		BackgroundColor3 = Theme.Panel,
		Parent = gui,
	}, { Theme.corner(10) }))
	Theme.text({
		Name = "Heading",
		Position = UDim2.fromOffset(28, 22),
		Size = UDim2.fromOffset(300, 40),
		Font = Theme.Display,
		TextSize = 28,
		Text = "SETTINGS",
		Parent = panel,
	})
	Theme.button({
		Name = "Close",
		Position = UDim2.fromOffset(432, 22),
		Size = UDim2.fromOffset(100, 40),
		TextSize = 16,
		Text = "DONE",
		Parent = panel,
	}, actions.close)

	local firstButton
	for i, option in ipairs(Settings.OPTIONS) do
		local y = 86 + (i - 1) * ROW_HEIGHT
		Theme.text({
			Name = option.key .. "Label",
			Position = UDim2.fromOffset(28, y),
			Size = UDim2.fromOffset(380, 24),
			Font = Theme.Bold,
			TextSize = 18,
			Text = option.label,
			Parent = panel,
		})
		Theme.text({
			Name = option.key .. "Hint",
			Position = UDim2.fromOffset(28, y + 24),
			Size = UDim2.fromOffset(380, 20),
			TextSize = 14,
			TextColor3 = Theme.Muted,
			Text = option.hint,
			Parent = panel,
		})
		local toggle
		local function paint()
			local on = Settings.get(option.key)
			toggle.Text = on and "ON" or "OFF"
			toggle.BackgroundColor3 = on and ON or Theme.Raised
		end
		toggle = Theme.button({
			Name = option.key,
			Position = UDim2.fromOffset(432, y + 2),
			Size = UDim2.fromOffset(100, 40),
			TextSize = 16,
			Parent = panel,
		}, function()
			Settings.set(option.key, not Settings.get(option.key))
			paint()
		end)
		paint()
		firstButton = firstButton or toggle
	end
	return { gui = gui, firstButton = firstButton }
end

return SettingsMenu
