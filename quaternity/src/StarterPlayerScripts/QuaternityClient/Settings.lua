-- StarterPlayerScripts.QuaternityClient.Settings (ModuleScript)
-- The player's preferences for this visit. Saving them arrives with DataStores in Phase 6.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Signal = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Signal"))

local Settings = { Changed = Signal.new() } -- Changed(key, value)

-- Shown in the settings menu in this order
Settings.OPTIONS = {
	{ key = "ToggleSprint", label = "Toggle sprint", hint = "Press once to sprint instead of holding",
		default = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled },
	{ key = "ScreenShake", label = "Screen shake", hint = "Camera shake on hits and heavy landings", default = true },
	{ key = "Flashes", label = "Flashes", hint = "Turn off for softer lightning and no hit flashes", default = true },
	{ key = "SpeedCamera", label = "Speed camera", hint = "Widen the view as you move faster", default = true },
	{ key = "LowEffects", label = "Low effects", hint = "Fewer effects, for slower devices", default = false },
}

local values = {}
for _, option in ipairs(Settings.OPTIONS) do
	values[option.key] = option.default
end

function Settings.get(key)
	return values[key]
end

function Settings.set(key, value)
	if values[key] ~= value then
		values[key] = value
		Settings.Changed:Fire(key, value)
	end
end

return Settings
