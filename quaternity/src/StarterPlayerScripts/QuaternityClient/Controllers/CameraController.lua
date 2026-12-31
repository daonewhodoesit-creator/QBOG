-- StarterPlayerScripts.QuaternityClient.Controllers.CameraController (ModuleScript)
-- Circles the plaza in the menu. In play, Roblox's own camera runs and this
-- adds screen shake and a wider view at speed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("GameConfig"))
local Settings = require(script.Parent.Parent.Settings)
local MovementController = require(script.Parent.MovementController)

local WORLD = GameConfig.World
local BASE_FOV = 70
local MAX_EXTRA_FOV = 18

local CameraController = {}
local player = Players.LocalPlayer
local shakeAmount = 0
local hasSpawned = false

-- strength 0-1. Stronger shakes replace weaker ones instead of stacking.
function CameraController.shake(strength)
	if Settings.get("ScreenShake") then
		shakeAmount = math.max(shakeAmount, strength)
	end
end

local function menuCamera(camera)
	local angle = os.clock() * WORLD.MenuSpeed
	local offset = Vector3.new(math.cos(angle) * WORLD.MenuRadius, WORLD.MenuHeight, math.sin(angle) * WORLD.MenuRadius)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = BASE_FOV
	camera.CFrame = CFrame.lookAt(WORLD.MenuFocus + offset, WORLD.MenuFocus)
end

local function playCamera(camera, dt)
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local fov = BASE_FOV
	if root and Settings.get("SpeedCamera") then
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		fov += math.clamp((speed - 20) * 0.4, 0, MAX_EXTRA_FOV)
	end
	camera.FieldOfView += (fov - camera.FieldOfView) * math.min(1, dt * 8)

	if shakeAmount > 0.01 then
		local t = os.clock() * 28
		local s = shakeAmount * shakeAmount
		camera.CFrame *= CFrame.new(math.noise(t, 0) * s * 1.6, math.noise(0, t) * s * 1.6, 0)
			* CFrame.Angles(0, 0, math.noise(t, t) * s * 0.06)
		shakeAmount = math.max(0, shakeAmount - dt * 2.5)
	end
end

-- Every spawn starts with the camera behind the character
local function onCharacter(character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local camera = workspace.CurrentCamera
	if root and camera then
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * 12 + Vector3.new(0, 5, 0), root.Position)
	end
end

function CameraController.start()
	player.CharacterAdded:Connect(onCharacter)
	-- Just after Roblox's camera script, so the shake is added on top of it
	RunService:BindToRenderStep("QuaternityCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		-- Respawning also leaves the player without a character for a moment
		hasSpawned = hasSpawned or player.Character ~= nil
		if hasSpawned then
			playCamera(camera, dt)
		else
			menuCamera(camera)
		end
	end)
	MovementController.Moved:Connect(function(kind, strength)
		if kind == "Land" then
			CameraController.shake(strength)
		end
	end)
end

return CameraController
