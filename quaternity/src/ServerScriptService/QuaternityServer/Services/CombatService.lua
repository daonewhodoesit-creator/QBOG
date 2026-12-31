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
local Blink = require(Quaternity.Blink)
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
local RUN_TIME = 0.3 -- Amani crosses the plaza in this long
local MAX_RUN = 110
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
		charge = 0, -- kinetic energy stored by landing hits
		chargedUntil = 0,
		visited = {}, -- places this combo has already been carried to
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

local function moveTo(fighter, cframe)
	if not cframe then
		return -- a wall is in the way
	end
	if fighter.session then
		MovementService.teleport(fighter.session, cframe)
	else
		fighter.root.CFrame = cframe
	end
end

local function moveBehind(fighter, target)
	local look = flat(target.root.CFrame.LookVector)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
	moveTo(fighter, Blink.place(fighter.root, target.root, -look))
	broadcast(target.root.Position, nil, "Blink", fighter.model)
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

-- A pulled-out soul goes back when its body is let go
local function setSoul(fighter, puller)
	if fighter.soulOut ~= puller then
		fighter.soulOut = puller
		fighter.model:SetAttribute("SoulOut", puller)
	end
end

local function ignoreFighters()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore = {}
	for model in pairs(fighters) do
		table.insert(ignore, model)
	end
	params.FilterDescendantsInstances = ignore
	return params
end

-- Both of them vanish and reappear together, stopping short of walls.
local function warp(attacker, victim, spec)
	local x, y, z = spec.Warp[1], spec.Warp[2], spec.Warp[3]
	local facing = CFrame.lookAt(Vector3.zero, directionBetween(attacker, victim))
	local fromAttacker, fromVictim = attacker.root.Position, victim.root.Position
	local travel = facing:VectorToWorldSpace(Vector3.new(x, y, -z))
	local params = ignoreFighters()
	local wall = workspace:Raycast(fromVictim, travel, params)
	if wall then
		travel = travel.Unit * math.max(0, (wall.Position - fromVictim).Magnitude - 4)
	end
	local to = fromVictim + travel
	local gap = facing.LookVector * -(spec.Gap or 4)
	if workspace:Raycast(to, gap, params) then
		gap = -gap -- no room on this side of them
	end
	moveTo(victim, CFrame.lookAt(to, to + gap))
	moveTo(attacker, CFrame.lookAt(to + gap, to))
	attacker.holdStamp = nil
	push(victim, Vector3.zero, CONFIG.SuspendTime + 0.2, true)
	push(attacker, Vector3.zero, CONFIG.SuspendTime + 0.2, true)
	broadcast(to, nil, "Warp", attacker.model, { fromAttacker, fromVictim }, { to + gap, to })
end

-- How much of a long throw to use (0-1) so that nobody is thrown off the edge of the map
local function safeThrow(from, direction, distance)
	local params = ignoreFighters()
	local down = Vector3.new(0, -300, 0)
	if workspace:Raycast(from, down, params) then
		for _, share in ipairs({ 1, 0.75, 0.5, 0.25 }) do
			if workspace:Raycast(from + direction * distance * share, down, params) then
				return share
			end
		end
	end
	return 1
end

-- Is there room for two people to run along this line?
local function isWide(from, travel, params)
	local side = travel.Unit:Cross(Vector3.yAxis) * 2.5
	for i = -1, 1 do
		if workspace:Raycast(from + side * i, travel, params) then
			return false
		end
	end
	return true
end

-- Amani carries someone to the nearest part of the map this combo hasn't been to yet:
-- the middle of the plaza, or in front of one of the gems.
local function run(attacker, victim)
	if attacker.followed then -- anyone else caught by the same grab comes along
		push(victim, attacker.runVelocity, RUN_TIME, true)
		return
	end
	attacker.followed = true
	local from = attacker.root.Position
	local params = ignoreFighters()
	local spots = { Vector3.zero }
	for _, gem in ipairs(CollectionService:GetTagged("Gem")) do
		local spot = flat(gem.Position)
		table.insert(spots, spot - spot.Unit * math.min(26, spot.Magnitude))
	end
	local best, bestDistance
	for _, spot in ipairs(spots) do
		local offset = flat(spot - from)
		local distance = offset.Magnitude
		if distance > 30 and not attacker.visited[spot] and (not best or distance < bestDistance)
			and isWide(from, offset, params) then
			best, bestDistance = spot, distance
		end
	end
	local travel
	if best then
		attacker.visited[best] = true
		travel = flat(best - from)
		travel = travel.Unit * math.min(travel.Magnitude, MAX_RUN)
	else
		-- Boxed in or off the plaza: as far as there is floor and nothing in the way
		local ahead = flat(attacker.root.CFrame.LookVector).Unit
		local wall = workspace:Raycast(from, ahead * 60, params)
		local clear = wall and math.max(1, (wall.Position - from).Magnitude - 6) or 60
		travel = ahead * clear * safeThrow(from, ahead, clear)
	end
	local direction = travel.Unit
	local velocity = travel / RUN_TIME
	attacker.runVelocity = velocity
	attacker.holdStamp = nil
	moveTo(victim, CFrame.lookAt(from + direction * 3.5, from))
	push(victim, velocity, RUN_TIME, true)
	push(attacker, velocity, RUN_TIME, true)
	broadcast(from, nil, "Run", attacker.model, victim.model, from, from + travel)
end

local function setCharge(fighter, charge)
	fighter.charge = charge
	fighter.model:SetAttribute("Charge", fighter.style.Kinetic and math.min(1, charge / fighter.style.Kinetic) or nil)
end

-- What one hit does to where people are. spec comes from Styles.effect.
local function knockBack(attacker, victim, spec, direction)
	victim.holdStamp = nil
	if spec.Launch then
		local up = Vector3.new(0, CONFIG.LaunchSpeed, 0)
		pushThenHold(victim, up, CONFIG.LaunchTime, CONFIG.SuspendTime)
		if not attacker.followed then -- once, however many people it lifts
			attacker.followed = true
			pushThenHold(attacker, up, CONFIG.LaunchTime, CONFIG.SuspendTime)
		end
	elseif spec.Warp then
		if attacker.followed then -- he can only take one person with him
			push(victim, Vector3.zero, CONFIG.SuspendTime, true)
		else
			attacker.followed = true
			warp(attacker, victim, spec)
		end
	elseif spec.Soul then
		push(victim, Vector3.zero, 1, true)
		if not attacker.followed then
			attacker.followed = true
			pushThenHold(attacker, Vector3.new(0, CONFIG.SoulHeight / 0.2, 0), 0.2, CONFIG.SuspendTime)
		end
	elseif spec.Hold then
		if attacker.chainInAir then
			attacker.holdStamp = nil
			push(attacker, Vector3.zero, math.max(spec.Hold[2], CONFIG.SuspendTime), true)
		end
		local height, time = spec.Hold[1], spec.Hold[2]
		if height > 0 then
			pushThenHold(victim, Vector3.new(0, height / 0.12, 0), 0.12, time)
		else
			push(victim, Vector3.zero, time, true)
		end
	elseif spec.Run then
		run(attacker, victim)
	elseif spec.Pin then
		push(victim, Vector3.new(0, -70, 0), 0.3, true)
	elseif spec.Bounce then
		-- Flung away, into a force field that throws them straight back
		local stamp = {}
		victim.holdStamp = stamp
		push(victim, direction * spec.Bounce, 0.13, true)
		task.delay(0.13, function()
			if victim.holdStamp == stamp and isActive(victim) then
				broadcast(victim.root.Position, nil, "Field", attacker.model, victim.root.Position + direction * 2, direction)
				push(victim, direction * -spec.Bounce * 0.65, 0.15, true)
			end
		end)
	elseif spec.Slam then
		push(victim, direction * (spec.Push or 0) + Vector3.new(0, -120, 0), 0.3, true)
		if spec.Follow then
			attacker.holdStamp = nil
			push(attacker, Vector3.new(0, -105, 0), 0.3, true)
		end
	elseif spec.Suspend then
		attacker.holdStamp = nil
		push(victim, victim.soulOut and Vector3.zero or direction * 3, CONFIG.SuspendTime, true)
		push(attacker, direction * 3, CONFIG.SuspendTime, true)
	elseif (spec.Push or 0) > 0 or (spec.Lift or 0) > 0 then
		local lift = spec.Lift or 0
		local time = spec.PushTime or spec.KnockDown and 0.28 or 0.12
		local speed = spec.Push
		if spec.Far then
			speed *= safeThrow(victim.root.Position, direction, speed * (time + 0.35))
		end
		push(victim, direction * speed + Vector3.new(0, lift, 0), time, lift > 0)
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

-- index: which of the move's hits this is
local function resolveHit(attacker, victim, move, index)
	local now = os.clock()
	local power = move.Damages[index]
	local spec = Styles.effect(move, index)
	if spec.Release and attacker.style.Kinetic then
		power += spec.Release * math.min(1, attacker.charge / attacker.style.Kinetic)
	end
	local function report(result, damage)
		broadcast(victim.root.Position, nil, "Hit", attacker.model, victim.model, move.Id, result, damage or 0, index)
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
			setGuard(victim, victim.guard - power * move.GuardDamage)
		end
		if victim.guard > 0 and not move.GuardBreak then
			local chip = math.min(power * CONFIG.BlockChip, victim.humanoid.Health - 1) -- blocking never kills you
			victim.humanoid:TakeDamage(math.max(0, chip))
			report("Blocked", chip)
			return
		end
		setGuard(victim, victim.style.Guard)
		stun(victim, CONFIG.GuardBreakStun)
		victim.humanoid:TakeDamage(power)
		report("GuardBreak", power)
		return
	end

	local armored = now < victim.armorUntil and not move.Heavy
	victim.humanoid:TakeDamage(power)
	if spec.Drain then
		attacker.humanoid.Health = math.min(attacker.humanoid.MaxHealth, attacker.humanoid.Health + spec.Drain)
	end
	report("Hit", power)
	if attacker.style.Kinetic then
		setCharge(attacker, spec.Release and 0 or attacker.charge + 1)
		attacker.chargedUntil = now + CONFIG.ChargeTime
	end
	if armored then
		return
	end
	victim.comboHits = now - victim.stunnedAt > CONFIG.ComboGap and 1 or victim.comboHits + 1
	stun(victim, move.Stun)
	if spec.Soul then
		setSoul(victim, attacker.style.Id)
	elseif not (spec.Suspend or spec.Hold) then
		setSoul(victim, nil)
	end
	knockBack(attacker, victim, spec, directionBetween(attacker, victim))
	if spec.KnockDown or victim.comboHits >= (attacker.style.ComboLimit or CONFIG.MaxComboHits) then
		setSoul(victim, nil)
		victim.comboHits = 0
		victim.protectedUntil = now + CONFIG.WakeUpProtection
	end
end

----------------------------------------------------------------------
-- Attacking
----------------------------------------------------------------------
-- The client says who it is aiming at; this decides whether that is possible.
-- Dummies have no client, so they aim at whoever is closest.
local function checkTarget(fighter, move, claimed)
	if not move.Seek then
		return nil
	end
	local reach = move.Seek + CONFIG.TargetSlack
	local best, bestDistance
	for model, other in pairs(fighters) do
		if other ~= fighter and isActive(other) and (model == claimed or claimed == nil and not fighter.session) then
			local distance = (other.root.Position - fighter.root.Position).Magnitude
			if distance <= reach and (not best or distance < bestDistance)
				and Hitbox.isClear(fighter.root.Position, other.root.Position, fighters) then
				best, bestDistance = other, distance
			end
		end
	end
	return best, bestDistance
end

local function blinkTo(fighter, move, target, distance)
	if fighter.session then
		-- Their own client moves them; give it exactly enough allowance to get there
		MovementService.allow(fighter.session, distance + 12)
		MovementService.allowRise(fighter.session, math.max(0, target.root.Position.Y - fighter.root.Position.Y) + 6)
		return
	end
	local action = fighter.action
	task.delay(CONFIG.BlinkTime, function()
		if fighter.action == action and isActive(fighter) and isActive(target) then
			local angle = target.stunnedUntil > os.clock() and move.Blink or 0
			moveTo(fighter, Blink.around(fighter.root, target.root, angle, fighter.chainInAir))
		end
	end)
end

-- Homing shots: shared out between everyone in front, each one its own hit.
local function throwMissiles(fighter, move, time)
	local victims = Hitbox.find(fighter, move, fighters, time)
	local origin = fighter.root.Position
	table.sort(victims, function(a, b)
		return (a.root.Position - origin).Magnitude < (b.root.Position - origin).Magnitude
	end)
	local count = math.min(#victims, move.Missiles)
	local models = {}
	for i = 1, move.Missiles do
		local victim = count > 0 and victims[(i - 1) % count + 1]
		if victim then
			models[i] = victim.model
			local last = i + count > move.Missiles
			task.delay(Styles.missileTime(move, i, (victim.root.Position - origin).Magnitude), function()
				if isActive(victim) and fighters[fighter.model] == fighter then
					resolveHit(fighter, victim, move, last and #move.Damages or 1)
				end
			end)
		end
	end
	broadcast(origin, nil, "Missiles", fighter.model, move.Id, models)
end

local function startMove(fighter, move, claimed)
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
	local target, distance = checkTarget(fighter, move, claimed)
	if target and move.Blink then
		blinkTo(fighter, move, target, distance)
	end
	broadcast(fighter.root.Position, session and session.player, "Swing", fighter.model, move.Id)

	local action = fighter.action
	for index, hitTime in ipairs(move.Hits) do
		task.delay(hitTime, function()
			if fighter.action ~= action or not isActive(fighter) then
				return -- interrupted
			end
			local rewind = 0
			if session then
				rewind = math.min(session.player:GetNetworkPing(), CONFIG.MaxRewind)
			end
			local time = os.clock() - rewind
			if move.Missiles then
				throwMissiles(fighter, move, time)
				return
			end
			local victims = Hitbox.find(fighter, move, fighters, time)
			-- The checked target is hit even if the blink hasn't reached the server yet
			if target and isActive(target) and not table.find(victims, target)
				and (target.root.Position - fighter.root.Position).Magnitude <= move.Seek + CONFIG.TargetSlack * 2 then
				table.insert(victims, target)
			end
			local first = table.find(victims, target) -- the one he aimed at decides where they go
			if first then
				victims[1], victims[first] = victims[first], victims[1]
			end
			for _, victim in ipairs(victims) do
				resolveHit(fighter, victim, move, index)
				if fighter.action ~= action then
					return -- a perfect block stopped the rest of the swing
				end
			end
		end)
	end
end

-- kind: "Light" or "Heavy". Returns true if the attack started or was queued.
-- target: the model they are aiming at, if any.
function CombatService.attack(fighter, kind, inAir, launch, target)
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
			CombatService.attack(fighter, kind, inAir, launch, target)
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
		fighter.chainInAir = inAir
		startMove(fighter, move, target)
		return true
	end

	if now > fighter.chainUntil or fighter.chainInAir ~= inAir then
		fighter.chainIndex = 0
	end
	local move, index = Styles.nextLight(fighter.style, fighter.chainIndex, inAir, launch)
	fighter.chainIndex = index
	if index == 1 then
		fighter.visited = {}
	end
	fighter.chainInAir = inAir
	fighter.chainUntil = now + move.Length + CONFIG.ComboReset
	startMove(fighter, move, target)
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
			setSoul(fighter, nil)
			model:SetAttribute("Stunned", false)
		end
		if fighter.charge > 0 and now >= fighter.chargedUntil then
			setCharge(fighter, 0)
		end
		if fighter.soulOut and fighter.humanoid.Health <= 0 then
			setSoul(fighter, nil)
		end
		if fighter.guard < fighter.style.Guard and not fighter.blocking and now >= fighter.guardRegenAt then
			setGuard(fighter, fighter.guard + CONFIG.GuardRegen * dt)
		end
	end
end

local function onRequest(player, action, a, b, target)
	local session = SessionService.get(player)
	local fighter = player.Character and fighters[player.Character]
	if not fighter or not session or fighter.session ~= session or session.state ~= "Alive" then
		return
	end
	if action == "Block" then
		CombatService.setBlocking(fighter, a == true)
	elseif (action == "Light" or action == "Heavy") and requests:try(player, 0.05) then
		CombatService.attack(fighter, action, a == true, b == true, target)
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
