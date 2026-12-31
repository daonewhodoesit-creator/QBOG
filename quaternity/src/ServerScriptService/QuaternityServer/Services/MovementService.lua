-- ServerScriptService.QuaternityServer.Services.MovementService (ModuleScript)
-- Movement runs on the player's own device so it feels instant. This service
-- approves dashes, shows them to other players, and checks that nobody travels
-- further than their character could.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Quaternity = ReplicatedStorage.Quaternity
local GameConfig = require(Quaternity.GameConfig)
local Characters = require(Quaternity.Characters)
local Network = require(Quaternity.Network)
local Signal = require(Quaternity.Signal)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local SessionService = require(script.Parent.SessionService)

local MOVE = GameConfig.Movement
local CHECK = GameConfig.AntiCheat
local BODY_BOX = Vector3.new(6, 9, 6)

local MovementService = {
	Dashed = Signal.new(), -- (session) an approved dash
}
local limiters = { Dash = RateLimiter.new(), AirJump = RateLimiter.new(), Land = RateLimiter.new() }
local moveEffect

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

----------------------------------------------------------------------
-- Travel budget
----------------------------------------------------------------------
-- Begin checking a freshly spawned character.
function MovementService.track(session, def, root)
	local stats = def.Movement
	local speed = stats.SprintSpeed * CHECK.SpeedTolerance
	session.motion = {
		root = root,
		speed = speed,
		maxBudget = speed * CHECK.BurstSeconds,
		budget = speed * CHECK.BurstSeconds,
		maxRise = stats.JumpHeight * (1 + stats.AirJumps) + CHECK.RiseSlack,
		lastCFrame = root.CFrame,
		extraRise = 0,
		groundCFrame = root.CFrame,
		lastTime = os.clock(),
		resumeAt = 0,
	}
end

function MovementService.untrack(session)
	session.motion = nil
end

-- Let a player travel extra studs: dashes, lunges and knockback.
function MovementService.allow(session, studs)
	if session.motion then
		session.motion.budget += studs
	end
end

-- Let a player rise above their normal jump until they next touch the ground.
function MovementService.allowRise(session, studs)
	if session.motion then
		session.motion.extraRise += studs
	end
end

-- Move a player somewhere on purpose.
function MovementService.teleport(session, cframe)
	local motion = session.motion
	if motion then
		motion.root.CFrame = cframe
		motion.lastCFrame = cframe
		motion.resumeAt = os.clock() + CHECK.CorrectionGrace
	end
end

-- Is anything solid touching or just below the character? Covers floors, ladders and walls.
local function isSupported(character, position)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.MaxParts = 1
	return #workspace:GetPartBoundsInBox(CFrame.new(position), BODY_BOX, params) > 0
end

local function pullBack(session, motion, cframe, now)
	motion.root.CFrame = cframe
	motion.root.AssemblyLinearVelocity = Vector3.zero
	motion.lastCFrame = cframe
	motion.budget = motion.maxBudget * 0.5
	motion.resumeAt = now + CHECK.CorrectionGrace
	motion.corrections = (motion.corrections or 0) + 1
	if motion.corrections % 10 == 1 then
		warn(("[Quaternity] %s moved too far, corrected %d time(s)"):format(session.player.Name, motion.corrections))
	end
end

local function check(session, now)
	local motion = session.motion
	if now < motion.resumeAt then
		return
	end
	local cframe = motion.root.CFrame
	local moved = flat(cframe.Position - motion.lastCFrame.Position).Magnitude
	local refill = motion.speed * (now - motion.lastTime)
	motion.lastTime = now
	-- A dash may push the budget over its cap; refilling alone may not.
	motion.budget = math.max(motion.budget, math.min(motion.maxBudget, motion.budget + refill)) - moved

	if motion.budget < 0 then
		pullBack(session, motion, motion.lastCFrame, now)
		return
	end
	if isSupported(motion.root.Parent, cframe.Position) then
		motion.groundCFrame = cframe
		motion.extraRise = 0
	elseif cframe.Y - motion.groundCFrame.Y > motion.maxRise + motion.extraRise then
		pullBack(session, motion, motion.groundCFrame, now)
		return
	end
	motion.lastCFrame = cframe
end

----------------------------------------------------------------------
-- Requests
----------------------------------------------------------------------
local function broadcast(sender, kind, origin)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= sender then
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - origin).Magnitude <= MOVE.EffectRange then
				moveEffect:FireClient(other, kind, sender)
			end
		end
	end
end

local function onMoveAction(player, kind)
	local limiter = type(kind) == "string" and limiters[kind]
	local session = SessionService.get(player)
	if not (limiter and session and session.state == "Alive" and session.motion) then
		return
	end
	-- Set by CombatService while stunned or mid-attack; the slack allows for network jitter
	if kind ~= "Land" and os.clock() < (session.lockedUntil or 0) - 0.15 then
		return
	end
	local stats = Characters.get(session.characterId).Movement
	local interval = MOVE.MinActionInterval[kind] or stats.DashCooldown * CHECK.DashCooldownTolerance
	if not limiter:try(player, interval) then
		return -- no travel allowance, so a forced dash gets pulled back
	end
	if kind == "Dash" then
		MovementService.allow(session, stats.DashSpeed * stats.DashTime * CHECK.DashTolerance)
		MovementService.Dashed:Fire(session)
	end
	broadcast(player, kind, session.motion.root.Position)
end

function MovementService.start()
	moveEffect = Network.get("MoveEffect")
	Network.get("MoveAction").OnServerEvent:Connect(onMoveAction)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < CHECK.SampleInterval then
			return
		end
		elapsed = 0
		local now = os.clock()
		for _, session in pairs(SessionService.all()) do
			if session.motion and session.motion.root.Parent then
				check(session, now)
			end
		end
	end)
end

return MovementService
