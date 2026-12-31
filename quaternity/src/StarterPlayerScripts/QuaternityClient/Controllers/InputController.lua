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
	Light = { Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonX },
	Heavy = { Enum.KeyCode.R, Enum.KeyCode.ButtonY },
	Block = { Enum.KeyCode.F, Enum.KeyCode.ButtonL1 },
}

local MENU_ACTIONS = { Characters = true, Settings = true } -- these work while a menu is open
local gameplay = true

local actionByKey = {}
for action, keys in pairs(BINDINGS) do
	for _, key in ipairs(keys) do
		actionByKey[key] = action
	end
end

-- UIController turns gameplay actions off while a menu is open.
function InputController.setGameplay(on)
	gameplay = on
	if not on then
		InputController.release("Sprint")
		InputController.release("Light")
		InputController.release("Block")
	end
end

-- On-screen buttons call these two directly.
function InputController.press(action)
	if gameplay or MENU_ACTIONS[action] then
		InputController.Pressed:Fire(action)
	end
end

function InputController.release(action)
	InputController.Released:Fire(action)
end

local function actionOf(input)
	return actionByKey[input.KeyCode] or actionByKey[input.UserInputType]
end

function InputController.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		local action = actionOf(input)
		if action and not processed then
			InputController.press(action)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local action = actionOf(input)
		if action then
			InputController.release(action)
		end
	end)
	-- Alt-tabbing away swallows the key release
	UserInputService.WindowFocusReleased:Connect(function()
		InputController.release("Sprint")
		InputController.release("Light")
		InputController.release("Block")
	end)
end

return InputController
