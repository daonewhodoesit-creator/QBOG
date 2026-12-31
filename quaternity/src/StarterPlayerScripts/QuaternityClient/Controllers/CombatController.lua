-- StarterPlayerScripts.QuaternityClient.Controllers.CombatController (ModuleScript)
-- The local player's fighting, plus everything they see and hear when anyone
-- fights. Attacks start here immediately so they feel instant; the server works
-- out separately whether they were allowed and who they hit (CombatService).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Quaternity = ReplicatedStorage:WaitForChild("Quaternity")
local Blink = require(Quaternity:WaitForChild("Blink"))
local CONFIG = require(Quaternity:WaitForChild("CombatConfig"))
local Characters = require(Quaternity:WaitForChild("Characters"))
local Network = require(Quaternity:WaitForChild("Network"))
local Push = require(Quaternity:WaitForChild("Push"))
local Signal = require(Quaternity:WaitForChild("Signal"))
local Styles = require(Quaternity:WaitForChild("Styles"))
local CombatEffects = require(script.Parent.Parent.Effects.CombatEffects)
local Sounds = require(script.Parent.Parent.Effects.Sounds)
local AnimationController = require(script.Parent.AnimationController)
local CameraController = require(script.Parent.CameraController)
local InputController = require(script.Parent.InputController)
local MovementController = require(script.Parent.MovementController)

local CombatController = {
	HitLanded = Signal.new(), -- (damage) the local player hit someone
}

local LOCK_RANGE = 10 -- extra studs beyond a move's reach that it will turn towards someone
local LOCK_CONE = 0.35 -- how far off your aim a target can be (dot product)
local GUARD_RANGE = 22 -- raising your guard turns you to the nearest fighter within this
local FALL_TIME = 0.25 -- slammed bodies are seen hitting the ground this long after the hit
local STOP_DISTANCE = 4 -- lunges end this far from the target
local ATTACK_SPEED = 0.3 -- share of walking speed while attacking
local JUMP_MEMORY = 0.25 -- holding jump counts for a launcher this long after the last jump signal

local player = Players.LocalPlayer
local combatAction

local body = nil -- the local fighter; replaced on every spawn
local held = { Light = false, Block = false }
local queued = nil -- { kind, untilTime }
local lastJumpSignal = -1
local looks = {} -- model -> { trails, shield }, for every fighter

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function isActive()
	return body ~= nil and body.humanoid.Health > 0 and body.root.Parent ~= nil and player:GetAttribute("SpawnState") == "Alive"
end

local function isStunned()
	return body.model:GetAttribute("Stunned") == true
end

local function colorsOf(model)
	local def = Characters.get(model:GetAttribute("Style"))
	if def then
		return def.AuraColor, def.GlowColor
	end
	return Color3.new(1, 1, 1), Color3.new(1, 1, 1)
end

----------------------------------------------------------------------
-- Aiming
----------------------------------------------------------------------
-- Where the player means to attack: the way they're steering, or where they look
local function aimDirection()
	local direction = flat(body.humanoid.MoveDirection)
	if direction.Magnitude < 0.1 then
		direction = flat(workspace.CurrentCamera.CFrame.LookVector)
	end
	return direction.Magnitude > 0.01 and direction.Unit or flat(body.root.CFrame.LookVector)
end

-- cone: how far off the aim they can be, as a dot product (-1 = any direction)
local function findTarget(aim, range, cone)
	-- Stay on whoever the combo is on: teleporting behind them puts them behind the camera's aim
	local current = body.target
	if current and current.Parent and current.Parent:GetAttribute("Stunned")
		and (current.Position - body.root.Position).Magnitude <= range then
		return current
	end
	local best, bestScore
	for _, model in ipairs(CollectionService:GetTagged("Fighter")) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if model ~= body.model and root and humanoid and humanoid.Health > 0 then
			local offset = root.Position - body.root.Position
			local distance = offset.Magnitude
			local facing = distance > 0.5 and flat(offset).Unit:Dot(aim) or 1
			if distance <= range and (facing >= cone or distance < 4) then
				local score = distance - facing * 6
				if not best or score < bestScore then
					best, bestScore = root, score
				end
			end
		end
	end
	return best
end

local function turnTo(direction)
	if direction.Magnitude > 0.1 then
		body.root.CFrame = CFrame.lookAt(body.root.Position, body.root.Position + direction)
	end
end

-- Where to hit someone: Khalil fights the soul, not the body it came out of
local function hitPoint(root)
	if root.Parent and root.Parent:GetAttribute("SoulOut") then
		return root.Position + Vector3.new(0, CONFIG.SoulHeight, 0)
	end
	return root.Position
end

----------------------------------------------------------------------
-- Attacking
----------------------------------------------------------------------
local function wantsLauncher()
	return os.clock() - lastJumpSignal < JUMP_MEMORY
		or UserInputService:IsKeyDown(Enum.KeyCode.Space)
		or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonA)
end

local function lunge(move, target, inAir)
	local speed, time = move.Step[1], move.Step[2]
	local direction = flat(body.root.CFrame.LookVector)
	if target and move.Circle and target.Parent:GetAttribute("SoulOut") then
		-- Fly around the soul to a new side and face it from there
		local point = hitPoint(target)
		local side = flat(body.root.Position - point)
		side = side.Magnitude > 0.1 and side.Unit or -direction
		side = CFrame.Angles(0, math.rad(move.Circle), 0) * side
		direction = point + side * STOP_DISTANCE - body.root.Position
		speed = math.min(speed, direction.Magnitude / time)
		turnTo(-side)
	elseif target then
		local offset = hitPoint(target) - body.root.Position
		if not inAir then
			offset = flat(offset)
		end
		if not move.Passes then
			time = math.min(time, math.max(0, offset.Magnitude - STOP_DISTANCE) / speed)
		end
		if offset.Magnitude > 0.5 then
			direction = offset
		end
	end
	if time > 0.015 and direction.Magnitude > 0.01 then
		Push.apply(body.root, "Lunge", direction.Unit * speed, time, inAir)
	end
end

-- Teleport (Kapri) or streak (Amani): show it leaving one place and arriving at another
local function showBlink(model, move, from, to)
	local color, glow = colorsOf(model)
	if move.Fx == "Speed" then
		CombatEffects.afterimage(model, color, 0.3, from)
		CombatEffects.streak(from.Position, to.Position, glow)
		Sounds.play("Dodge", to.Position)
	else
		CombatEffects.blink(from.Position, color, glow)
		CombatEffects.blink(to.Position, color, glow)
		Sounds.play("Blink", to.Position)
	end
end

local function swing(model, move)
	AnimationController.swing(model, move)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local color, glow = colorsOf(model)
	Sounds.play(move.Heavy and "HeavySwing" or "Swing", root.Position)

	local function at(time, effect)
		task.delay(time, function()
			if root.Parent and AnimationController.currentMove(model) == move then
				effect()
			end
		end)
	end
	if move.Blink and model ~= body.model then
		local from = root.CFrame
		at(CONFIG.BlinkTime + 0.06, function()
			if (root.Position - from.Position).Magnitude > 2 then
				showBlink(model, move, from, root.CFrame)
			end
		end)
	end
	for _, hitTime in ipairs(move.Hits) do
		if move.Fx == "Claw" and not move.Burst then
			at(hitTime - 0.03, function()
				CombatEffects.claws(root, move.Swings[1][2] == "ClawL", color)
			end)
		end
	end
	if move.Quake then
		local crash = move.Hits[2] + FALL_TIME
		CombatEffects.quake(root, move, crash, color, glow, function()
			return AnimationController.currentMove(model) == move
		end)
		at(crash, function()
			Sounds.play("Quake", root.Position)
		end)
		for t = 0, move.Length, 0.1 do -- a rumble on the way up, the crash, then aftershocks
			at(t, function()
				local distance = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
				local strength = t < crash and 0.3 or 1.1 - (t - crash) * 0.6
				CameraController.shake(strength * math.clamp(1.3 - distance / 110, 0, 1))
			end)
		end
	elseif move.Missiles then
		CombatEffects.charge(root, move.Hits[1], color, glow)
	elseif move.Burst then
		at(move.Hits[#move.Hits], function()
			CombatEffects.burst(move.Burst, root, move, color, glow)
			Sounds.play("Burst", root.Position)
		end)
	end
end

local function blinkTo(move, target, inAir)
	local current, started = body, body.busyUntil
	task.delay(CONFIG.BlinkTime, function()
		if body ~= current or body.busyUntil ~= started or isStunned() or not target.Parent then
			return
		end
		-- Blind spots only open up once they're reeling; a raised guard is met head on
		local angle = target.Parent:GetAttribute("Stunned") and move.Blink or 0
		local cframe = Blink.around(body.root, target, angle, inAir)
		if cframe then
			local from = body.root.CFrame
			body.root.CFrame = cframe
			body.root.AssemblyLinearVelocity = Vector3.zero
			showBlink(body.model, move, from, cframe)
		end
	end)
end

local function startMove(kind)
	local now = os.clock()
	local inAir = body.humanoid.FloorMaterial == Enum.Material.Air
	local launch = wantsLauncher()
	local move
	if kind == "Heavy" then
		move = body.style.Heavy
		body.heavyReadyAt = now + move.Cooldown
		body.chainIndex = 0
	else
		if now > body.chainUntil or body.chainInAir ~= inAir then
			body.chainIndex = 0
		end
		move, body.chainIndex = Styles.nextLight(body.style, body.chainIndex, inAir, launch)
		body.chainInAir = inAir
		body.chainUntil = now + move.Length + CONFIG.ComboReset
	end
	body.busyUntil = now + move.Length
	body.blockSent = false
	AnimationController.predictBlock(body.model, false)

	local aim = aimDirection()
	local target = findTarget(aim, math.max(move.Seek or 0, (move.Radius or move.Range) + LOCK_RANGE), LOCK_CONE)
	body.target = target
	-- The server checks for itself whether this target can be reached
	combatAction:FireServer(kind, inAir, launch, target and target.Parent)
	local face = target and flat(target.Position - body.root.Position) or aim
	turnTo(face)
	if move.Step then
		lunge(move, target, inAir)
	end
	swing(body.model, move)
	if move.Blink and target and (target.Position - body.root.Position).Magnitude <= move.Seek then
		blinkTo(move, target, inAir)
	end
end

local function tryAttack(kind)
	if not isActive() or isStunned() or MovementController.isDashing() then
		return false
	end
	local now = os.clock()
	if now < body.busyUntil or (kind == "Heavy" and now < body.heavyReadyAt) then
		return false
	end
	startMove(kind)
	return true
end

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
-- Keeps asking until the server agrees, e.g. when block is held through a stun
local function updateBlock(now, free)
	local want = held.Block and free and not MovementController.isDashing()
	local agreed = body.model:GetAttribute("Blocking") == true
	if want ~= body.blockSent or (want and not agreed and now - body.blockSentAt > 0.4) then
		body.blockSent = want
		body.blockSentAt = now
		body.guardTarget = want and findTarget(flat(body.root.CFrame.LookVector), GUARD_RANGE, -1) or nil
		combatAction:FireServer("Block", want)
		AnimationController.predictBlock(body.model, want)
	end
	-- Keep the guard towards whoever it was raised against; anyone else can still get behind it
	local target = body.guardTarget
	if want and target and target.Parent and (target.Position - body.root.Position).Magnitude < GUARD_RANGE then
		turnTo(flat(target.Position - body.root.Position))
	else
		body.guardTarget = nil
	end
end

local function step()
	if not isActive() then
		MovementController.locked = false
		MovementController.speedScale = 1
		return
	end
	local now = os.clock()
	local stunned = isStunned()
	if stunned then
		body.busyUntil = now
		body.chainIndex = 0
	end

	if queued and now > queued[2] then
		queued = nil
	end
	if queued and tryAttack(queued[1]) then
		queued = nil
	elseif held.Light and not held.Block then
		tryAttack("Light")
	end

	local attacking = now < body.busyUntil
	updateBlock(now, not stunned and not attacking)

	MovementController.locked = stunned or attacking
	MovementController.speedScale = stunned and 0 or attacking and ATTACK_SPEED or body.blockSent and CONFIG.BlockSpeed or 1
	body.humanoid.AutoRotate = not (stunned or attacking or body.guardTarget)
	-- Holding jump means "launcher" during a chain, so it mustn't also jump
	local canJump = not (stunned or body.blockSent or now < body.busyUntil + 0.1)
	if canJump ~= body.canJump then
		body.canJump = canJump
		body.humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, canJump)
	end
end

-- Trails and shields for every fighter in view
local function updateLooks()
	for model, look in pairs(looks) do
		local color, glow = colorsOf(model)
		if not look.trails and model:FindFirstChild("RightHand") and model:FindFirstChild("LeftFoot") then
			look.trails = CombatEffects.addTrails(model, color, glow)
		end
		local swinging = AnimationController.currentMove(model) ~= nil
		if look.trails and look.swinging ~= swinging then
			look.swinging = swinging
			for _, trail in ipairs(look.trails) do
				trail.Enabled = swinging
			end
		end
		local charge = model:GetAttribute("Charge") or 0
		if charge ~= look.charge then
			if charge > 0 and not look.energy then
				look.energy = CombatEffects.addEnergy(model, color, glow)
			end
			if look.energy then
				look.energy.set(charge)
			end
			-- Kept for a moment, so the release can be drawn as big as the charge was
			task.delay(charge == 0 and 0.3 or 0, function()
				look.charge = charge
			end)
		end
		local puller = Characters.get(model:GetAttribute("SoulOut"))
		if puller and not look.soul then
			look.soul = CombatEffects.addSoul(model, puller.AuraColor)
		elseif not puller and look.soul then
			look.soul.finish(false)
			look.soul = nil
		end
		local blocking = model:GetAttribute("Blocking") == true
		if body and model == body.model then
			blocking = body.blockSent
		end
		if blocking and not look.shield then
			local style = Styles.get(model:GetAttribute("Style"))
			look.shield = style and CombatEffects.addShield(model, style.Block.AllAround, color)
		elseif not blocking and look.shield then
			look.shield:Destroy()
			look.shield = nil
		end
	end
end

----------------------------------------------------------------------
-- What the server reports
----------------------------------------------------------------------
local onEvent = {}

function onEvent.Swing(model, moveId)
	local move = Styles.move(moveId)
	if model and move then
		swing(model, move)
	end
end

function onEvent.Push(velocity, duration, controlHeight)
	if isActive() then
		Push.apply(body.root, "Knockback", velocity, duration, controlHeight)
	end
end

function onEvent.Blink(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if root then
		local color, glow = colorsOf(model)
		CombatEffects.blink(root.Position, color, glow)
		Sounds.play("Blink", root.Position)
	end
end

-- A force field appears where someone is about to hit it
function onEvent.Field(attacker, position, direction)
	if attacker then
		local color = colorsOf(attacker)
		CombatEffects.field(position, direction, color)
		Sounds.play("Block", position)
	end
end

-- Amani has run someone across the map
function onEvent.Run(attacker, victim, from, to)
	if attacker and victim then
		local color, glow = colorsOf(attacker)
		if body and attacker == body.model then
			turnTo(flat(to - from))
		end
		CombatEffects.run(attacker, from, to, color, glow)
		Sounds.play("HeavySwing", from)
	end
end

-- Kapri took someone with him: from and to hold { him, them }
function onEvent.Warp(attacker, from, to)
	if attacker then
		local color, glow = colorsOf(attacker)
		for i = 1, 2 do
			CombatEffects.blink(from[i], color, glow)
			CombatEffects.blink(to[i], color, glow)
		end
		CombatEffects.streak(from[2], to[2], color)
		Sounds.play("Blink", to[2])
	end
end

-- victims: who each missile is chasing, nil for ones that hit nobody
function onEvent.Missiles(attacker, moveId, victims)
	local move = Styles.move(moveId)
	local root = attacker and attacker:FindFirstChild("HumanoidRootPart")
	if move and root then
		local color = colorsOf(attacker)
		for i = 1, move.Missiles do
			local target = victims[i] and victims[i]:FindFirstChild("HumanoidRootPart")
			local distance = target and (target.Position - root.Position).Magnitude or move.Range
			CombatEffects.missile(root, target, i, Styles.missileTime(move, i, distance), move.Range, color)
		end
		Sounds.play("Burst", root.Position)
	end
end

function onEvent.Hit(attacker, victim, moveId, result, damage, index)
	local move = Styles.move(moveId)
	local root = victim and victim:FindFirstChild("HumanoidRootPart")
	local attackerRoot = attacker and attacker:FindFirstChild("HumanoidRootPart")
	if not (move and root and attackerRoot) then
		return -- too far away to be loaded on this device
	end
	local mine = body ~= nil and (attacker == body.model or victim == body.model)
	local onMe = body ~= nil and victim == body.model
	local toward = attackerRoot.Position - root.Position
	local point = root.Position + (toward.Magnitude > 0.1 and toward.Unit or Vector3.zero) * 1.2 + Vector3.new(0, 0.8, 0)
	local soul = looks[victim] and looks[victim].soul
	if soul and result == "Hit" then
		point = soul.position()
	end
	local shown = soul and point or root.Position
	local color, glow = colorsOf(attacker)
	local victimColor, victimGlow = colorsOf(victim)

	if result == "Hit" then
		local current = AnimationController.currentMove(victim)
		local armored = current and current.Armor and not move.Heavy
		if not armored then
			local spec = Styles.effect(move, index)
			local lifted = spec.Hold and spec.Hold[1] > 0 or move.On ~= nil or move.Fx == "Telekinesis" and spec.Hold
			local thrown = lifted or spec.Warp or spec.Launch or spec.Suspend or spec.Slam or spec.Bounce or spec.Run or spec.KnockDown
			if spec.Pin then
				AnimationController.react(victim, "Pinned", move.Stun)
			elseif spec.Soul or (soul and not spec.Slam) then
				AnimationController.react(victim, "Limp", move.Stun)
			else
				AnimationController.react(victim, thrown and "Launched" or "Hurt", thrown and move.Stun or math.min(move.Stun, 0.35))
			end
		end
		local spec = Styles.effect(move, index)
		CombatEffects.hit(victim, point, color, glow, move.Heavy and index >= #move.Damages)
		if move.Fx == "Telekinesis" and spec.Hold then
			CombatEffects.telekinesis(root, attackerRoot, color, glow, spec.Hold[2], spec.Hold[1] == 0)
		end
		if spec.Drain then
			CombatEffects.drain(root.Position, attackerRoot.Position, color)
		end
		if soul then
			local away = root.Position + Vector3.new(0, CONFIG.SoulHeight, 0) - attackerRoot.Position
			soul.hit(away.Magnitude > 0.1 and away.Unit or Vector3.yAxis, move.Heavy)
			if spec.Slam then
				soul.finish(true)
			end
		end
		if spec.Slam then
			CombatEffects.slam(root, color, glow)
		elseif spec.Far then
			CombatEffects.thrown(root, color)
			CombatEffects.slam(root, color, glow, 2.5)
		end
		if move.Fx == "Speed" then
			-- Kinetic energy: a pressure wave through whatever he hits, stronger as it builds up
			local charge = attacker:GetAttribute("Charge") or 0
			local push = root.Position - attackerRoot.Position
			if spec.Release then
				CombatEffects.release(root.Position, push, color, glow, looks[attacker] and looks[attacker].charge or charge)
				Sounds.play("Burst", point)
			else
				CombatEffects.kinetic(root.Position, push, color, glow, charge)
			end
		end
		Sounds.play(move.Heavy and "HeavyHit" or "Hit", point)
		if #move.Damages <= 2 then -- a barrage would freeze itself
			AnimationController.hitStop(attacker)
			AnimationController.hitStop(victim)
		end
	elseif result == "Blocked" then
		CombatEffects.block(point, victimGlow)
		Sounds.play("Block", point)
	elseif result == "Perfect" then
		AnimationController.react(attacker, "Broken", CONFIG.PerfectBlockStun)
		CombatEffects.perfect(victim, point, victimColor, victimGlow)
		Sounds.play("Perfect", point)
	elseif result == "GuardBreak" then
		AnimationController.react(victim, "Broken", CONFIG.GuardBreakStun)
		CombatEffects.guardBreak(victim, point, victimGlow)
		Sounds.play("GuardBreak", point)
	elseif result == "Dodged" then
		Sounds.play("Dodge", point)
	end

	if mine then
		if damage >= 1 then
			CombatEffects.number(shown, tostring(math.floor(damage * 10 + 0.5) / 10),
				onMe and Color3.fromRGB(255, 95, 95) or glow, move.Heavy and 34 or 24)
		end
		local words = { Perfect = "PERFECT BLOCK", GuardBreak = "GUARD BREAK", Dodged = "DODGED" }
		if words[result] then
			CombatEffects.number(root.Position + Vector3.new(0, 1.5, 0), words[result], victimGlow, 22)
		end
		if result ~= "Dodged" then
			CameraController.shake((move.Heavy or result == "Perfect" or result == "GuardBreak") and 0.55 or 0.25)
		end
		if not onMe and (result == "Hit" or result == "GuardBreak") then
			CombatController.HitLanded:Fire(damage)
		end
	end
end

----------------------------------------------------------------------
-- For the HUD
----------------------------------------------------------------------
-- 0 = just used, 1 = ready
function CombatController.heavyCharge()
	if not body then
		return 1
	end
	return 1 - math.clamp((body.heavyReadyAt - os.clock()) / body.style.Heavy.Cooldown, 0, 1)
end

----------------------------------------------------------------------
-- Setup
----------------------------------------------------------------------
local function onCharacter(character)
	body = nil
	queued = nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local style = Styles.get(player:GetAttribute("CharacterId"))
	if not (humanoid and root and style) or player.Character ~= character then
		return
	end
	-- Roblox tripping people over would end a combo or a rush; the poses show knockdowns instead
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	body = {
		model = character,
		humanoid = humanoid,
		root = root,
		style = style,
		chainIndex = 0,
		chainUntil = 0,
		chainInAir = false,
		busyUntil = 0,
		heavyReadyAt = 0,
		blockSent = false,
		blockSentAt = 0,
		canJump = true,
	}
end

local function watchFighter(model)
	looks[model] = looks[model] or {}
end

function CombatController.start()
	combatAction = Network.get("CombatAction")
	Network.get("CombatEvent").OnClientEvent:Connect(function(kind, ...)
		if onEvent[kind] then
			onEvent[kind](...)
		end
	end)

	InputController.Pressed:Connect(function(action)
		if action == "Light" or action == "Heavy" then
			if not tryAttack(action) then
				queued = { action, os.clock() + CONFIG.BufferTime }
			end
		end
		if held[action] ~= nil then
			held[action] = true
		end
	end)
	InputController.Released:Connect(function(action)
		if held[action] ~= nil then
			held[action] = false
		end
	end)
	UserInputService.JumpRequest:Connect(function()
		lastJumpSignal = os.clock()
	end)

	CollectionService:GetInstanceAddedSignal("Fighter"):Connect(watchFighter)
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(model)
		local look = looks[model]
		if look and look.shield then
			look.shield:Destroy()
		end
		if look and look.soul then
			look.soul.finish(false)
		end
		if look and look.energy then
			look.energy.remove()
		end
		looks[model] = nil
	end)
	for _, model in ipairs(CollectionService:GetTagged("Fighter")) do
		watchFighter(model)
	end

	RunService.Heartbeat:Connect(function()
		step()
		updateLooks()
	end)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return CombatController
