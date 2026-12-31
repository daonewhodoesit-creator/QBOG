-- StarterPlayerScripts.QuaternityClient.Controllers.InputController (ModuleScript)
-- Turns keys, gamepad buttons and touch buttons into named actions, so no other
-- script cares which device is used. To add an action, add it to BINDINGS.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Signal = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Signal"))

local InputController = {
	Pressed = Signal.new(), -- (action)
	Released = Signal.new(), -- (action)
}

local BINDINGS = {
	Sprint = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 },
	Dash = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB },
	Characters = { Enum.KeyCode.M, Enum.KeyCode.ButtonSelect },
	Settings = { Enum.KeyCode.N },
}

local actionByKey = {}
for action, keys in pairs(BINDINGS) do
	for _, key in ipairs(keys) do
		actionByKey[key] = action
	end
end

-- On-screen buttons call these two directly.
function InputController.press(action)
	InputController.Pressed:Fire(action)
end

function InputController.release(action)
	InputController.Released:Fire(action)
end

function InputController.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		local action = actionByKey[input.KeyCode]
		if action and not processed then
			InputController.press(action)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local action = actionByKey[input.KeyCode]
		if action then
			InputController.release(action)
		end
	end)
	-- Alt-tabbing away swallows the key release
	UserInputService.WindowFocusReleased:Connect(function()
		InputController.release("Sprint")
	end)
end

return InputController
