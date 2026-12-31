-- StarterPlayerScripts.QuaternityClient.Controllers.MovementController (ModuleScript)
-- Sprinting, air jumps, dashes and landings for the local player. Everything
-- happens here immediately; the server checks it afterwards (MovementService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Quaternity = ReplicatedStorage:WaitForChild("Quaternity")
local GameConfig = require(Quaternity:WaitForChild("GameConfig"))
local Characters = require(Quaternity:WaitForChild("Characters"))
local Network = require(Quaternity:WaitForChild("Network"))
local Signal = require(Quaternity:WaitForChild("Signal"))
local Settings = require(script.Parent.Parent.Settings)
local InputController = require(script.Parent.InputController)

local MOVE = GameConfig.Movement
local DASH_FORCE = 1e6 -- far more than a character's weight, so the dash speed is exact

local MovementController = {
	Moved = Signal.new(), -- (kind, strength 0-1): "Dash", "AirJump", "Land"
}

local player = Players.LocalPlayer
local moveAction

-- Everything about the current body; replaced on every spawn
local body = nil
local sprinting = false
local lastJumpRequest = 0

local function isAlive()
	return body ~= nil and body.humanoid.Health > 0 and body.root.Parent ~= nil
end

local function isAirborne()
	return body.humanoid.FloorMaterial == Enum.Material.Air
end

local function act(kind, strength)
	moveAction:FireServer(kind)
	MovementController.Moved:Fire(kind, strength or 1)
end

----------------------------------------------------------------------
-- Dash
----------------------------------------------------------------------
local function dashDirection()
	local direction = body.humanoid.MoveDirection
	if direction.Magnitude < 0.1 then
		direction = body.root.CFrame.LookVector
	end
	direction = Vector3.new(direction.X, 0, direction.Z)
	return direction.Magnitude > 0.01 and direction.Unit or Vector3.zAxis
end

local function dash()
	if not isAlive() or player:GetAttribute("SpawnState") ~= "Alive" then
		return
	end
	local stats = body.stats
	local now = os.clock()
	local airborne = isAirborne()
	if now < body.dashReadyAt or (airborne and body.airDashes <= 0) then
		return
	end
	if airborne then
		body.airDashes -= 1
	end
	body.dashReadyAt = now + stats.DashCooldown

	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "Dash"
	velocity.Attachment0 = body.attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VectorVelocity = dashDirection() * stats.DashSpeed
	velocity.ForceLimitsEnabled = true
	velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	-- Air dashes hold their height; ground dashes leave gravity alone so they follow slopes
	velocity.MaxAxesForce = Vector3.new(DASH_FORCE, airborne and DASH_FORCE or 0, DASH_FORCE)
	velocity.Parent = body.root

	local current = body
	task.delay(stats.DashTime, function()
		velocity:Destroy()
		if body == current and isAlive() then
			-- Come out of the dash at running speed instead of sliding on
			local v = current.root.AssemblyLinearVelocity
			local horizontal = Vector3.new(v.X, 0, v.Z)
			if horizontal.Magnitude > stats.SprintSpeed then
				horizontal = horizontal.Unit * stats.SprintSpeed
			end
			current.root.AssemblyLinearVelocity = horizontal + Vector3.new(0, v.Y, 0)
		end
	end)
	act("Dash")
end

----------------------------------------------------------------------
-- Air jump
----------------------------------------------------------------------
local function onJumpRequest()
	-- JumpRequest can repeat while the button is held; only a fresh press counts
	local now = os.clock()
	local fresh = now - lastJumpRequest > MOVE.JumpRepeatGap
	lastJumpRequest = now
	if not fresh or not isAlive() or not isAirborne() or body.airJumps <= 0 then
		return
	end
	body.airJumps -= 1
	body.fallSpeed = 0
	local v = body.root.AssemblyLinearVelocity
	local up = math.sqrt(2 * workspace.Gravity * body.stats.JumpHeight)
	body.root.AssemblyLinearVelocity = Vector3.new(v.X, up, v.Z)
	act("AirJump")
end

----------------------------------------------------------------------
-- Every frame: sprint speed and landings
----------------------------------------------------------------------
local function step(dt)
	if not isAlive() then
		return
	end
	local stats, humanoid = body.stats, body.humanoid

	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local target = (sprinting and moving) and stats.SprintSpeed or stats.WalkSpeed
	if body.speed < target then
		body.speed = math.min(target, body.speed + stats.Acceleration * dt)
	elseif body.speed > target then
		body.speed = math.max(target, body.speed - MOVE.Deceleration * dt)
	end
	if math.abs(humanoid.WalkSpeed - body.speed) > 0.01 then
		humanoid.WalkSpeed = body.speed
	end

	if isAirborne() then
		body.airborne = true
		body.fallSpeed = math.max(body.fallSpeed, -body.root.AssemblyLinearVelocity.Y)
	else
		if body.airborne and body.fallSpeed >= MOVE.HardLandingSpeed then
			act("Land", math.clamp(body.fallSpeed / (MOVE.HardLandingSpeed * 2), 0.4, 1))
		end
		body.airborne = false
		body.fallSpeed = 0
		body.airJumps = stats.AirJumps
		body.airDashes = stats.AirDashes
	end
end

----------------------------------------------------------------------
-- For the HUD
----------------------------------------------------------------------
-- 0 = just dashed, 1 = ready
function MovementController.dashCharge()
	if not body then
		return 1
	end
	return 1 - math.clamp((body.dashReadyAt - os.clock()) / body.stats.DashCooldown, 0, 1)
end

function MovementController.isSprinting()
	return sprinting
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local function onCharacter(character)
	body = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local def = Characters.get(player:GetAttribute("CharacterId"))
	if not (humanoid and root and def) or player.Character ~= character then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "DashAttachment"
	attachment.Parent = root
	body = {
		humanoid = humanoid,
		root = root,
		attachment = attachment,
		stats = def.Movement,
		speed = def.Movement.WalkSpeed,
		airJumps = def.Movement.AirJumps,
		airDashes = def.Movement.AirDashes,
		dashReadyAt = 0,
		airborne = false,
		fallSpeed = 0,
	}
end

function MovementController.start()
	moveAction = Network.get("MoveAction")

	InputController.Pressed:Connect(function(action)
		if action == "Dash" then
			dash()
		elseif action == "Sprint" then
			sprinting = not (Settings.get("ToggleSprint") and sprinting)
		end
	end)
	InputController.Released:Connect(function(action)
		if action == "Sprint" and not Settings.get("ToggleSprint") then
			sprinting = false
		end
	end)
	UserInputService.JumpRequest:Connect(onJumpRequest)
	RunService.Heartbeat:Connect(step)

	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return MovementController
