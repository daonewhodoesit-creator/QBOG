-- StarterPlayer.StarterPlayerScripts.QuaternityClient (LocalScript)
-- Starts every client controller, in order.

local START_ORDER = {
	"InputController", "MovementController", "CameraController", "EffectsController",
	"AnimationController", "CombatController", "UIController",
}

local controllers = {}
for _, name in ipairs(START_ORDER) do
	table.insert(controllers, require(script.Controllers:WaitForChild(name)))
end
for _, controller in ipairs(controllers) do
	controller.start()
end
