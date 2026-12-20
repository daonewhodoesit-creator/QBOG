-- ServerScriptService.KapriServer (Script)
-- Receives ability requests, checks cooldowns, runs the ability, and
-- broadcasts effects. Child modules: Abilities, Blink, BlackHole, HitService, Telekinesis, PowerAura.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KapriShared = ReplicatedStorage:WaitForChild("Kapri")
local Config = require(KapriShared.Config)
local Remotes = KapriShared:WaitForChild("Remotes")
local AbilityRemote = Remotes:WaitForChild("Ability")
local EffectRemote = Remotes:WaitForChild("Effect")

local HitService = require(script.HitService)
local Blink = require(script.Blink)
local Abilities = require(script.Abilities)
local PowerAura = require(script.PowerAura)

local function fireEffect(kind, ...)
	EffectRemote:FireAllClients(kind, ...)
end
Blink.init(fireEffect)
Abilities.init(fireEffect)

----------------------------------------------------------------------
-- Per-player state
----------------------------------------------------------------------
local states = {} -- player -> { busy, cooldowns = {}, barrierToken }

local function getState(player)
	local s = states[player]
	if not s then
		s = { busy = false, cooldowns = {} }
		states[player] = s
	end
	return s
end
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

local function makeContext(player, aim, target)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and humanoid.Health > 0) then
		return nil
	end
	return {
		player = player,
		character = character,
		root = root,
		humanoid = humanoid,
		aim = aim,
		target = target,
		playAnim = function(name)
			EffectRemote:FireClient(player, "PlayAnim", name)
		end,
	}
end

-- Validates the client's target and falls back to the best nearby one.
local function chooseTarget(ctx, requested, range)
	local origin = ctx.root.Position
	if typeof(requested) == "Instance" and requested:IsA("Model") and requested ~= ctx.character
		and HitService.isAlive(requested)
		and (HitService.getRoot(requested).Position - origin).Magnitude <= range + 4 then
		return requested
	end
	local candidates = HitService.queryRadius(origin, range, { ctx.character })
	if #candidates == 0 then
		return nil
	end
	if ctx.aim then
		table.sort(candidates, function(a, b)
			return (HitService.getRoot(a).Position - ctx.aim).Magnitude < (HitService.getRoot(b).Position - ctx.aim).Magnitude
		end)
	end
	return candidates[1]
end

local function setCasting(ctx, on)
	ctx.humanoid.WalkSpeed = on and Config.CastWalkSpeed or Config.NormalWalkSpeed
	ctx.humanoid.AutoRotate = not on
end

local function run(player, abilityName, fn, ctx, state)
	state.busy = true
	setCasting(ctx, true)
	local ok, result = pcall(fn, ctx)
	if not ok then
		warn("[Kapri] ability", abilityName, "errored:", result)
	end
	if ctx.character.Parent then
		Blink.show(ctx.character)
		setCasting(ctx, false)
	end
	state.busy = false
	if ok and result == false then
		-- nothing to hit: refund most of the cooldown and tell the client
		state.cooldowns[abilityName] = os.clock() + 0.3
		EffectRemote:FireClient(player, "Rejected", abilityName)
	end
end

----------------------------------------------------------------------
-- Barrier (hold ability)
----------------------------------------------------------------------
local function setBarrier(player, on)
	local state = getState(player)
	local character = player.Character
	if not character then
		return
	end
	local cfg = Config.Abilities.TKBarrier
	if on then
		if state.busy or os.clock() < (state.cooldowns.TKBarrier or 0) or character:GetAttribute("KapriBarrier") then
			EffectRemote:FireClient(player, "Rejected", "TKBarrier")
			return
		end
		character:SetAttribute("KapriBarrier", true)
		fireEffect("Barrier", character, true)
		PowerAura.gain(character, "TKBarrier")
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = Config.CastWalkSpeed
		end
		local token = {}
		state.barrierToken = token
		task.delay(cfg.maxDuration, function()
			if state.barrierToken == token then
				setBarrier(player, false)
				EffectRemote:FireClient(player, "Rejected", "TKBarrier") -- forces the hold anim to stop
			end
		end)
	elseif character:GetAttribute("KapriBarrier") then
		state.barrierToken = nil
		character:SetAttribute("KapriBarrier", nil)
		fireEffect("Barrier", character, false)
		state.cooldowns.TKBarrier = os.clock() + cfg.cooldown
		local hum = character:FindFirstChildOfClass("Humanoid")
		if hum and not state.busy then
			hum.WalkSpeed = Config.NormalWalkSpeed
		end
	end
end

----------------------------------------------------------------------
-- Void Charge (hold B to grow a black hole, release to throw it)
----------------------------------------------------------------------
local function releaseVoid(player, aim, target)
	local state = getState(player)
	local session = state.void
	if not session then
		return
	end
	state.void = nil
	local cfg = Config.Abilities.VoidCharge
	state.cooldowns.VoidCharge = os.clock() + cfg.cooldown
	local ctx = makeContext(player, typeof(aim) == "Vector3" and aim or nil, nil)
	if not ctx then
		session.conn:Disconnect()
		session.hole:destroy()
		state.busy = false
		return
	end
	ctx.target = chooseTarget(ctx, target, cfg.range)
	if ctx.target then
		ctx.root.CFrame = Blink.facing(ctx.root.Position, HitService.getRoot(ctx.target).Position)
	end
	task.spawn(function()
		local ok, err = pcall(Abilities.Void.release, ctx, session)
		if not ok then
			warn("[Kapri] VoidCharge errored:", err)
		end
		if ctx.character.Parent then
			setCasting(ctx, false)
		end
		state.busy = false
	end)
end

local function startVoid(player)
	local state = getState(player)
	local ctx = makeContext(player, nil, nil)
	if not ctx or state.busy or state.void or os.clock() < (state.cooldowns.VoidCharge or 0) or ctx.character:GetAttribute("KapriBarrier") then
		EffectRemote:FireClient(player, "Rejected", "VoidCharge")
		return
	end
	state.busy = true
	ctx.humanoid.WalkSpeed = Config.CastWalkSpeed
	PowerAura.gain(ctx.character, "VoidCharge")
	local session = Abilities.Void.start(ctx)
	state.void = session
	local cfg = Config.Abilities.VoidCharge
	task.delay(cfg.autoRelease, function()
		if state.void == session then
			EffectRemote:FireClient(player, "VoidAutoRelease") -- client lets go with its current aim
			task.wait(1)
			if state.void == session then
				releaseVoid(player, nil, nil)
			end
		end
	end)
end

----------------------------------------------------------------------
-- Defense hooks (HitService asks these before applying damage)
----------------------------------------------------------------------
table.insert(HitService.DefenseHandlers, function(defender, attacker)
	if defender:GetAttribute("KapriBarrier") then
		local dr, ar = HitService.getRoot(defender), HitService.getRoot(attacker)
		if dr and ar then
			local dir = (ar.Position - dr.Position) * Vector3.new(1, 0, 1)
			fireEffect("BarrierBlock", dr.Position + (dir.Magnitude > 0 and dir.Unit * 5 or Vector3.zero))
			if attacker ~= defender then
				HitService.knockback(attacker, (dir.Magnitude > 0 and dir.Unit or Vector3.zAxis) * 60 + Vector3.new(0, 20, 0), 0.8)
			end
		end
		return true
	end
	return false
end)

----------------------------------------------------------------------
-- Requests from clients
----------------------------------------------------------------------
AbilityRemote.OnServerEvent:Connect(function(player, abilityName, aim, target, extra)
	if type(abilityName) ~= "string" then
		return
	end
	if abilityName == "TKBarrier" then
		setBarrier(player, extra == true)
		return
	end
	if abilityName == "VoidCharge" then
		if extra == "charge" then
			startVoid(player)
		elseif extra == "release" then
			releaseVoid(player, aim, target)
		end
		return
	end
	local cfg = Config.Abilities[abilityName]
	local fn = Abilities[abilityName]
	if not (cfg and type(fn) == "function") then
		return
	end
	local state = getState(player)
	local now = os.clock()
	if state.busy or now < (state.cooldowns[abilityName] or 0) then
		EffectRemote:FireClient(player, "Rejected", abilityName)
		return
	end
	if typeof(aim) ~= "Vector3" then
		aim = nil
	end
	local ctx = makeContext(player, aim, nil)
	if not ctx or ctx.character:GetAttribute("KapriBarrier") then
		EffectRemote:FireClient(player, "Rejected", abilityName)
		return
	end
	if typeof(extra) == "Vector3" and extra.Magnitude > 0 then
		ctx.dir = extra.Unit
	end
	if cfg.range and cfg.range > 0 then
		ctx.target = chooseTarget(ctx, target, cfg.range)
	end
	state.cooldowns[abilityName] = now + cfg.cooldown
	PowerAura.gain(ctx.character, abilityName)
	task.spawn(run, player, abilityName, fn, ctx, state)
end)
