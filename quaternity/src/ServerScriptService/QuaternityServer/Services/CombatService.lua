-- ServerScriptService.QuaternityServer.Services.CombatService (ModuleScript)
-- Every rule of combat. Clients only ask to attack or block; this decides which
-- move comes out, who it hits, and what happens to them. Players and training
-- dummies are both "fighters" and follow the same rules.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Quaternity = ReplicatedStorage.Quaternity
local CONFIG = require(Quaternity.CombatConfig)
local Network = require(Quaternity.Network)
local Push = require(Quaternity.Push)
local Styles = require(Quaternity.Styles)
local Hitbox = require(script.Parent.Parent.Hitbox)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local MovementService = require(script.Parent.MovementService)
local SessionService = require(script.Parent.SessionService)

local CombatService = {}

local fighters = {} -- model -> fighter
local requests = RateLimiter.new()
local combatEvent

local EARLY = 0.03 -- network jitter can bring a well-timed attack in slightly early
local REPEL_RADIUS = 16
local FREEZE_HEIGHT = 16
local ABSORB_HEAL = 10

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

----------------------------------------------------------------------
-- Fighters
----------------------------------------------------------------------
-- Fighters pass through each other, so rushes and pile-ups don't trip anyone.
local function joinFighterGroup(model)
	local function add(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Fighters"
		end
	end
	for _, part in ipairs(model:GetDescendants()) do
		add(part)
	end
	model.DescendantAdded:Connect(add)
end

-- session is nil for dummies.
function CombatService.register(model, styleId, session)
	local fighter = {
		model = model,
		root = model.HumanoidRootPart,
		humanoid = model:FindFirstChildOfClass("Humanoid"),
		style = Styles.get(styleId),
		session = session,
		history = {},
		guard = Styles.get(styleId).Guard,
		guardRegenAt = 0,
		blocking = false,
		blockStart = 0,
		blockEnd = 0,
		perfectReady = false,
		stunnedUntil = 0,
		stunnedAt = 0, -- when the last stun ran out
		busyUntil = 0,
		armorUntil = 0,
		dodgeUntil = 0,
		protectedUntil = 0,
		comboHits = 0, -- taken in a row without a real chance to act
		heavyReadyAt = 0,
		chainIndex = 0,
		chainUntil = 0,
		chainInAir = false,
		buffered = false,
		action = 0, -- goes up when an attack starts or is interrupted
	}
	fighters[model] = fighter
	joinFighterGroup(model)
	model:SetAttribute("Style", styleId)
	model:SetAttribute("Guard", 1)
	model:SetAttribute("Blocking", false)
	model:SetAttribute("Stunned", false)
	CollectionService:AddTag(model, "Fighter")
	return fighter
end

function CombatService.unregister(model)
	fighters[model] = nil
	CollectionService:RemoveTag(model, "Fighter")
end

local function isActive(fighter)
	return fighters[fighter.model] == fighter and fighter.humanoid.Health > 0 and fighter.root.Parent ~= nil
end

local function broadcast(origin, except, ...)
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if player ~= except and root and (root.Position - origin).Magnitude <= CONFIG.EffectRange then
			combatEvent:FireClient(player, ...)
		end
	end
end

----------------------------------------------------------------------
-- Moving fighters around
----------------------------------------------------------------------
-- Players own their physics, so their own client applies the push.
local function push(fighter, velocity, duration, controlHeight)
	if fighter.session then
		MovementService.allow(fighter.session, flat(velocity).Magnitude * duration * 1.5)
		MovementService.allowRise(fighter.session, math.max(0, velocity.Y) * duration * 1.5)
		combatEvent:FireClient(fighter.session.player, "Push", velocity, duration, controlHeight)
	else
		Push.apply(fighter.root, "Knockback", velocity, duration, controlHeight)
	end
end

-- Up, then held in the air for a moment.
local function pushThenHold(fighter, velocity, duration, holdTime)
	push(fighter, velocity, duration, true)
	local stamp = {}
	fighter.holdStamp = stamp
	task.delay(duration, function()
		if fighter.holdStamp == stamp and isActive(fighter) then
			push(fighter, Vector3.zero, holdTime, true)
		end
	end)
end

local function moveBehind(fighter, target)
	local look = flat(target.root.CFrame.LookVector)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
	local position = target.root.Position - look * 4.5
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { fighter.model, target.model }
	params.RespectCanCollide = true
	if workspace:Raycast(target.root.Position, position - target.root.Position, params) then
		return -- a wall is in the way
	end
	local cframe = CFrame.lookAt(position, position + look)
	if fighter.session then
		MovementService.teleport(fighter.session, cframe)
	else
		fighter.root.CFrame = cframe
	end
	broadcast(position, nil, "Blink", fighter.model)
end

----------------------------------------------------------------------
-- States
----------------------------------------------------------------------
local function setBusy(fighter, untilTime)
	fighter.busyUntil = untilTime
	if fighter.session then
		fighter.session.lockedUntil = math.max(untilTime, fighter.stunnedUntil)
	end
end

local function setGuard(fighter, guard)
	fighter.guard = math.clamp(guard, 0, fighter.style.Guard)
	fighter.model:SetAttribute("Guard", math.floor(fighter.guard / fighter.style.Guard * 50 + 0.5) / 50)
end

function CombatService.setBlocking(fighter, on)
	local now = os.clock()
	if fighter.blocking == on then
		return
	end
	if on then
		if not isActive(fighter) or now < fighter.stunnedUntil or now < fighter.busyUntil - EARLY then
			return
		end
		fighter.blockStart = now
		fighter.perfectReady = now - fighter.blockEnd >= CONFIG.PerfectBlockRest
	else
		fighter.blockEnd = now
	end
	fighter.blocking = on
	fighter.model:SetAttribute("Blocking", on)
end

local function stun(fighter, duration)
	local now = os.clock()
	fighter.action += 1 -- cancels whatever they were doing
	fighter.chainIndex = 0
	fighter.stunnedUntil = math.max(fighter.stunnedUntil, now + duration)
	fighter.stunnedAt = fighter.stunnedUntil
	fighter.armorUntil = 0
	CombatService.setBlocking(fighter, false)
	setBusy(fighter, now)
	fighter.model:SetAttribute("Stunned", true)
end

----------------------------------------------------------------------
-- Landing a hit
----------------------------------------------------------------------
local function directionBetween(attacker, victim)
	local offset = flat(victim.root.Position - attacker.root.Position)
	if offset.Magnitude < 0.5 then
		offset = flat(attacker.root.CFrame.LookVector)
	end
	return offset.Magnitude > 0.01 and offset.Unit or Vector3.zAxis
end

local PERFECT_BLOCK = {
	-- Kapri: held helpless in midair
	Freeze = function(_, attacker)
		stun(attacker, 1.5)
		pushThenHold(attacker, Vector3.new(0, FREEZE_HEIGHT / 0.25, 0), 0.25, 0.9)
	end,
	-- Amani: already behind them
	Slip = function(defender, attacker)
		stun(attacker, CONFIG.PerfectBlockStun)
		moveBehind(defender, attacker)
	end,
	-- Khalil: takes the energy
	Absorb = function(defender, attacker)
		stun(attacker, CONFIG.PerfectBlockStun)
		defender.humanoid.Health = math.min(defender.humanoid.MaxHealth, defender.humanoid.Health + ABSORB_HEAL)
	end,
	-- Jeremiah: the force field bursts
	Repel = function(defender, attacker)
		for _, other in pairs(fighters) do
			local near = (other.root.Position - defender.root.Position).Magnitude <= REPEL_RADIUS
			if other ~= defender and isActive(other) and (near or other == attacker) then
				stun(other, CONFIG.PerfectBlockStun)
				push(other, directionBetween(defender, other) * 70 + Vector3.new(0, 20, 0), 0.25, true)
			end
		end
	end,
}

local function knockBack(attacker, victim, move, direction)
	if move.Launch then
		local up = Vector3.new(0, CONFIG.LaunchSpeed, 0)
		pushThenHold(victim, up, CONFIG.LaunchTime, CONFIG.SuspendTime)
		if not attacker.followed then -- once, however many people it lifts
			attacker.followed = true
			pushThenHold(attacker, up, CONFIG.LaunchTime, CONFIG.SuspendTime)
		end
	elseif move.Slam then
		victim.holdStamp = nil
		push(victim, direction * 20 + Vector3.new(0, -120, 0), 0.3, true)
	elseif move.Suspend then
		victim.holdStamp, attacker.holdStamp = nil, nil
		push(victim, direction * 3, CONFIG.SuspendTime, true)
		push(attacker, direction * 3, CONFIG.SuspendTime, true)
	elseif move.Push > 0 or move.Lift > 0 then
		victim.holdStamp = nil
		push(victim, direction * move.Push + Vector3.new(0, move.Lift, 0), move.KnockDown and 0.28 or 0.12, move.Lift > 0)
	end
end

local function isGuarding(victim, attacker)
	if not victim.blocking then
		return false
	end
	if victim.style.Block.AllAround then
		return true
	end
	return victim.root.CFrame.LookVector:Dot(directionBetween(victim, attacker)) > -0.1
end

local function resolveHit(attacker, victim, move)
	local now = os.clock()
	local function report(result, damage)
		broadcast(victim.root.Position, nil, "Hit", attacker.model, victim.model, move.Id, result, damage or 0)
	end

	if now < victim.dodgeUntil then
		report("Dodged")
		return
	end
	if now < victim.protectedUntil or victim.model:FindFirstChildOfClass("ForceField") then
		return
	end

	if isGuarding(victim, attacker) then
		if victim.perfectReady and now - victim.blockStart <= CONFIG.PerfectBlockWindow then
			report("Perfect")
			PERFECT_BLOCK[victim.style.PerfectBlock](victim, attacker)
			return
		end
		victim.guardRegenAt = now + CONFIG.GuardRegenDelay
		if not move.GuardBreak then
			setGuard(victim, victim.guard - move.Damage * move.GuardDamage)
		end
		if victim.guard > 0 and not move.GuardBreak then
			local chip = math.min(move.Damage * CONFIG.BlockChip, victim.humanoid.Health - 1) -- blocking never kills you
			victim.humanoid:TakeDamage(math.max(0, chip))
			report("Blocked", chip)
			return
		end
		setGuard(victim, victim.style.Guard)
		stun(victim, CONFIG.GuardBreakStun)
		victim.humanoid:TakeDamage(move.Damage)
		report("GuardBreak", move.Damage)
		return
	end

	local armored = now < victim.armorUntil and not move.Heavy
	victim.humanoid:TakeDamage(move.Damage)
	report("Hit", move.Damage)
	if armored then
		return
	end
	victim.comboHits = now - victim.stunnedAt > CONFIG.ComboGap and 1 or victim.comboHits + 1
	stun(victim, move.Stun)
	knockBack(attacker, victim, move, directionBetween(attacker, victim))
	if move.KnockDown or victim.comboHits >= CONFIG.MaxComboHits then
		victim.comboHits = 0
		victim.protectedUntil = now + CONFIG.WakeUpProtection
	end
	if move.Blink then
		moveBehind(attacker, victim)
	end
end

----------------------------------------------------------------------
-- Attacking
----------------------------------------------------------------------
local function startMove(fighter, move)
	local now = os.clock()
	CombatService.setBlocking(fighter, false)
	fighter.action += 1
	fighter.followed = false
	setBusy(fighter, now + move.Length)
	if move.Armor then
		fighter.armorUntil = now + move.Hits[#move.Hits]
	end
	local session = fighter.session
	if session and move.Step then
		MovementService.allow(session, move.Step[1] * move.Step[2] * 1.35)
	end
	broadcast(fighter.root.Position, session and session.player, "Swing", fighter.model, move.Id)

	local action = fighter.action
	for _, hitTime in ipairs(move.Hits) do
		task.delay(hitTime, function()
			if fighter.action ~= action or not isActive(fighter) then
				return -- interrupted
			end
			local rewind = 0
			if session then
				rewind = math.min(session.player:GetNetworkPing(), CONFIG.MaxRewind)
			end
			for _, victim in ipairs(Hitbox.find(fighter, move, fighters, os.clock() - rewind)) do
				resolveHit(fighter, victim, move)
				if fighter.action ~= action then
					return -- a perfect block stopped the rest of the swing
				end
			end
		end)
	end
end

-- kind: "Light" or "Heavy". Returns true if the attack started or was queued.
function CombatService.attack(fighter, kind, inAir, launch)
	local now = os.clock()
	if not isActive(fighter) or now < fighter.stunnedUntil then
		return false
	end
	local wait = fighter.busyUntil - now
	if wait > EARLY then
		if wait > CONFIG.BufferTime or fighter.buffered then
			return false
		end
		fighter.buffered = true
		task.delay(wait, function()
			fighter.buffered = false
			CombatService.attack(fighter, kind, inAir, launch)
		end)
		return true
	end

	if kind == "Heavy" then
		local move = fighter.style.Heavy
		if now < fighter.heavyReadyAt - EARLY * 3 then
			return false
		end
		fighter.heavyReadyAt = now + move.Cooldown
		fighter.chainIndex = 0
		startMove(fighter, move)
		return true
	end

	if now > fighter.chainUntil or fighter.chainInAir ~= inAir then
		fighter.chainIndex = 0
	end
	local move, index = Styles.nextLight(fighter.style, fighter.chainIndex, inAir, launch)
	fighter.chainIndex = index
	fighter.chainInAir = inAir
	fighter.chainUntil = now + move.Length + CONFIG.ComboReset
	startMove(fighter, move)
	return true
end

----------------------------------------------------------------------
-- Every frame
----------------------------------------------------------------------
local function update(dt)
	local now = os.clock()
	for model, fighter in pairs(fighters) do
		if not fighter.root.Parent then
			fighters[model] = nil
			continue
		end
		Hitbox.record(fighter, now)
		if fighter.stunnedUntil > 0 and now >= fighter.stunnedUntil then
			fighter.stunnedUntil = 0
			model:SetAttribute("Stunned", false)
		end
		if fighter.guard < fighter.style.Guard and not fighter.blocking and now >= fighter.guardRegenAt then
			setGuard(fighter, fighter.guard + CONFIG.GuardRegen * dt)
		end
	end
end

local function onRequest(player, action, a, b)
	local session = SessionService.get(player)
	local fighter = player.Character and fighters[player.Character]
	if not fighter or not session or fighter.session ~= session or session.state ~= "Alive" then
		return
	end
	if action == "Block" then
		CombatService.setBlocking(fighter, a == true)
	elseif (action == "Light" or action == "Heavy") and requests:try(player, 0.05) then
		CombatService.attack(fighter, action, a == true, b == true)
	end
end

function CombatService.start()
	PhysicsService:RegisterCollisionGroup("Fighters")
	PhysicsService:CollisionGroupSetCollidable("Fighters", "Fighters", false)
	combatEvent = Network.get("CombatEvent")
	Network.get("CombatAction").OnServerEvent:Connect(onRequest)
	RunService.Heartbeat:Connect(update)
	MovementService.Dashed:Connect(function(session)
		local fighter = session.player.Character and fighters[session.player.Character]
		if fighter then
			CombatService.setBlocking(fighter, false)
			fighter.dodgeUntil = os.clock() + CONFIG.DodgeTime
		end
	end)
end

return CombatService
