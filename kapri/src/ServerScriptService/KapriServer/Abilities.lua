-- ServerScriptService.KapriServer.Abilities (ModuleScript)
-- What each ability DOES, step by step, timed off the animation's markers.
-- Movement goes through Blink, bodies through Telekinesis, damage through HitService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KapriShared = ReplicatedStorage:WaitForChild("Kapri")
local Config = require(KapriShared.Config)
local Library = require(KapriShared.AnimationLibrary)

local HitService = require(script.Parent.HitService)
local Telekinesis = require(script.Parent.Telekinesis)
local Blink = require(script.Parent.Blink)

local DMG = Config.Damage

local Abilities = {}
local fx -- function(kind, ...)

function Abilities.init(fireEffect)
	fx = fireEffect
end

----------------------------------------------------------------------
-- Timeline: waits on the same marker times the client animation uses
----------------------------------------------------------------------
local Timeline = {}
Timeline.__index = Timeline

function Timeline.new(animName)
	return setmetatable({ anim = animName, markers = Library.GetMarkers(animName), index = 0, start = os.clock() }, Timeline)
end

-- Yields until the next marker called `name`. Returns false if there is none.
function Timeline:wait(name)
	for i = self.index + 1, #self.markers do
		local m = self.markers[i]
		if m.name == name then
			self.index = i
			local dt = self.start + m.time - os.clock()
			if dt > 0 then
				task.wait(dt)
			end
			return true
		end
	end
	warn(("[Kapri] marker '%s' not found in %s"):format(name, self.anim))
	return false
end

function Timeline:finish()
	local def = Library.Get(self.anim)
	local dt = self.start + (def and def.length or 0) - os.clock()
	if dt > 0 then
		task.wait(dt)
	end
end
Abilities.Timeline = Timeline

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

local function rootOf(model)
	return HitService.getRoot(model)
end

-- Turn Kapri to face a point without moving him.
local function face(ctx, point)
	local pos = ctx.root.Position
	ctx.character:PivotTo(Blink.facing(pos, point))
end

local function hit(ctx, target, amount, knockback, ragdoll, scale)
	if HitService.damage(ctx.character, target, amount, { knockback = knockback, ragdoll = ragdoll }) then
		local r = rootOf(target)
		if r then
			fx("Impact", r.Position, scale or 1)
		end
		return true
	end
	return false
end

local function groundBelow(ctx, pos)
	return Blink.toGround(ctx.character, pos) - Vector3.new(0, Blink.rootHeight(ctx.character), 0)
end

local function requireTarget(ctx)
	if ctx.target and HitService.isAlive(ctx.target) then
		face(ctx, rootOf(ctx.target).Position)
		return ctx.target
	end
	return nil
end

----------------------------------------------------------------------
-- TELEPORTATION
----------------------------------------------------------------------
Abilities.TeleportDash = function(ctx)
	local tl = Timeline.new("TeleportDash")
	local dir = flat(ctx.root.CFrame.LookVector) -- always the way Kapri faces
	tl:wait("Vanish")
	-- a different distance every time, but never a short hop
	local cfg = Config.Abilities.TeleportDash
	local distance = cfg.minDistance + math.random() * (cfg.maxDistance - cfg.minDistance)
	local from = ctx.root.Position
	local to = Blink.clampPath(ctx.character, from, from + dir * distance)
	to = Blink.toGround(ctx.character, to)
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	Blink.appear(ctx.character, Blink.facing(to, to + dir))
	-- no tl:finish(): the recovery is just animation, so the next dash can start now
end

Abilities.AirTeleport = function(ctx)
	local tl = Timeline.new("AirTeleport")
	local dir = flat(ctx.root.CFrame.LookVector)
	tl:wait("Vanish")
	local from = ctx.root.Position
	local to = Blink.clampPath(ctx.character, from, from + dir * Config.Abilities.AirTeleport.range + Vector3.new(0, 6, 0))
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	Blink.appear(ctx.character, Blink.facing(to, to + dir))
	Blink.hover(ctx.character, to, 0.3) -- brief hang time to keep an air combo going
end

Abilities.BehindTeleport = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("BehindTeleport")
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tr = rootOf(target)
	if not tr then
		return
	end
	local behind = Blink.toGround(ctx.character, tr.Position + flat(tr.CFrame.LookVector) * -3.2)
	Blink.appear(ctx.character, Blink.facing(behind, tr.Position))
	tl:wait("Hit")
	tr = rootOf(target)
	if tr and (tr.Position - ctx.root.Position).Magnitude < 9 then
		hit(ctx, target, DMG.BehindStrike, flat(ctx.root.CFrame.LookVector) * 70 + Vector3.new(0, 25, 0), 0.8)
	end
	tl:finish()
end

Abilities.TeleportStrike = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TeleportStrike")
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tr = rootOf(target)
	if not tr then
		return
	end
	local fromDir = flat(tr.Position - ctx.root.Position)
	local spot = Blink.toGround(ctx.character, tr.Position - fromDir * 3)
	Blink.appear(ctx.character, Blink.facing(spot, tr.Position))
	tl:wait("Hit")
	hit(ctx, target, DMG.TeleportStrike, fromDir * 90 + Vector3.new(0, 20, 0), 0.9, 1.3)
	tl:finish()
end

Abilities.RapidTeleportCombo = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("RapidTeleportCombo")
	local tr = rootOf(target)
	local center = tr.Position + Vector3.new(0, 1, 0)
	local hold = Telekinesis.hold(target, center, 40) -- pinned in place by the pressure
	fx("TKHold", target, 1.6)
	local baseDir = flat(tr.Position - ctx.root.Position)
	local angles = { 0, 100, 200, 280, 40 }
	for _, a in ipairs(angles) do
		tl:wait("Vanish")
		Blink.vanish(ctx.character)
		tl:wait("Appear")
		local dir = (CFrame.Angles(0, math.rad(a), 0) * baseDir)
		local spot = Blink.toGround(ctx.character, center - dir * 3.2)
		Blink.appear(ctx.character, Blink.facing(spot, center))
		tl:wait("Hit")
		hit(ctx, target, DMG.RapidHit, nil, nil, 0.8)
		if hold then
			hold:moveTo(center + dir * 0.6)
		end
	end
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local above = center + Vector3.new(0, 5, 0) - baseDir * 1.5
	Blink.appear(ctx.character, Blink.facing(above, center))
	Blink.hover(ctx.character, above, 0.12)
	tl:wait("Final")
	if hold then
		hold:release(Vector3.new(0, -120, 0), 1.2)
	end
	fx("TKEnd", target)
	if hit(ctx, target, DMG.RapidFinal, nil, nil, 1.4) then
		fx("GroundImpact", groundBelow(ctx, center), 0.8)
	end
	tl:finish()
end

Abilities.TeleportExecution = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TeleportExecution")
	local tr = rootOf(target)
	local hold = Telekinesis.hold(target, tr.Position, 25) -- frozen in fear
	fx("TKHold", target, 1.4)
	tl:wait("Vanish")
	Blink.vanish(ctx.character, true) -- body hidden during the pause
	tl:wait("Appear")
	tr = rootOf(target)
	if not tr then
		Blink.show(ctx.character)
		return
	end
	local above = tr.Position + Vector3.new(0, 6, 0) + flat(tr.CFrame.LookVector) * -2.5
	Blink.appear(ctx.character, Blink.facing(above, tr.Position))
	Blink.hover(ctx.character, above, 0.14)
	tl:wait("Final")
	if hold then
		hold:release(Vector3.new(0, -160, 0) + flat(tr.Position - above) * 20, 1.6)
	end
	fx("TKEnd", target)
	if hit(ctx, target, DMG.Execution, nil, nil, 1.8) then
		task.delay(0.1, function()
			fx("GroundImpact", groundBelow(ctx, tr.Position), 1.4)
		end)
	end
	tl:finish()
end

-- Shatters a body: joints come apart, limbs fly, everything burns away purple.
local function obliterate(model, center)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") or d:IsA("BallSocketConstraint") or d:IsA("Weld") then
			d:Destroy()
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = true
			local out = d.Position - center
			out = out.Magnitude > 0.1 and out.Unit or Vector3.new(math.random() - 0.5, 1, math.random() - 0.5).Unit
			d.AssemblyLinearVelocity = out * (60 + math.random() * 50) + Vector3.new(0, 25, 0)
			d.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(-20, 20), math.random(-20, 20))
		end
	end
	fx("Disintegrate", model)
end

Abilities.VoidRend = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local cfg = Config.Abilities.VoidRend
	local tl = Timeline.new("VoidRend")
	local look = flat(ctx.root.CFrame.LookVector)

	-- 1. teleport the enemy right in front of Kapri
	tl:wait("Pull")
	local tr = rootOf(target)
	fx("Vanish", target, tr.CFrame)
	local front = Blink.toGround(target, ctx.root.Position + look * 3.2)
	target:PivotTo(Blink.facing(front, ctx.root.Position))
	fx("Appear", front)
	local hold = Telekinesis.hold(target, front, 60)
	fx("TKHold", target)

	-- 2. one punch, one purple detonation, straight up
	tl:wait("Hit")
	tr = rootOf(target)
	local impactPos = tr.Position
	fx("Explosion", impactPos, 9)
	HitService.damage(ctx.character, target, DMG.VoidPunch)
	local sky = impactPos + Vector3.new(0, cfg.launchHeight, 0) + look * 4
	if hold then
		hold:moveTo(sky, 14)
	end
	fx("TKEnd", target)

	-- 3. blink into the sky and wait above them
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local perch = sky + Vector3.new(0, 5, 0) - look * 6
	Blink.appear(ctx.character, Blink.facing(perch, sky))
	local def = Library.Get("VoidRend")
	Blink.hover(ctx.character, perch, def.length - 0.9 - 0.4, 40)

	-- 4. the catch
	tl:wait("Grab")
	fx("TKHold", target)
	fx("Aura", ctx.character, 1.2)
	local squeezing = true
	task.spawn(function()
		local k = 0
		while squeezing and hold and hold.alive do
			k += 1
			hold:moveTo(sky + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * math.min(k * 0.1, 1.4), 60)
			task.wait(0.05)
		end
	end)

	-- 5. crush
	tl:wait("Destroy")
	squeezing = false
	tr = rootOf(target)
	local center = tr and tr.Position or sky
	fx("Crush", center)
	task.wait(0.16)
	fx("Explosion", center, 12)
	if hold then
		hold:release(Vector3.zero, 3)
	end
	fx("TKEnd", target)
	if HitService.damage(ctx.character, target, DMG.VoidDestroy) then
		obliterate(target, center)
	end
	tl:finish()
end

----------------------------------------------------------------------
-- TELEKINESIS
----------------------------------------------------------------------
local function liftTarget(ctx, target, height, responsiveness)
	local tr = rootOf(target)
	local hold = Telekinesis.hold(target, tr.Position + Vector3.new(0, height, 0), responsiveness or 18)
	fx("TKHold", target)
	fx("Aura", ctx.character, 2)
	return hold
end

Abilities.TKGrab = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TKGrab")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 7)
	tl:wait("Release")
	if hold then
		hold:release(Vector3.new(0, -30, 0), 0.8)
	end
	fx("TKEnd", target)
	HitService.damage(ctx.character, target, DMG.GrabDrop)
	tl:finish()
end

Abilities.TKSlam = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("TKSlam")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 9, 22)
	tl:wait("Slam")
	local pos = rootOf(target).Position
	if hold then
		hold:release(Vector3.new(0, -190, 0), 1.3)
	end
	fx("TKEnd", target)
	task.wait(0.12)
	if HitService.damage(ctx.character, target, DMG.Slam) then
		fx("GroundImpact", groundBelow(ctx, pos), 1.1)
	end
	tl:finish()
end

Abilities.TKThrow = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local cfg = Config.Abilities.TKThrow
	local tl = Timeline.new("TKThrow")
	tl:wait("Lift")
	-- rip them off the ground and hang them high before the throw
	local hold = liftTarget(ctx, target, cfg.liftHeight, 26)
	tl:wait("Throw")
	local look, right = flat(ctx.root.CFrame.LookVector), flat(ctx.root.CFrame.RightVector)
	local dir = (look * 0.6 + right).Unit
	if hold then
		hold:release(dir * cfg.throwSpeed + Vector3.new(0, cfg.throwLift, 0), 3)
	end
	fx("TKEnd", target)
	fx("Shockwave", rootOf(target).Position, dir)
	fx("Impact", rootOf(target).Position, 1.2)
	HitService.damage(ctx.character, target, DMG.Throw)
	tl:finish()
end

Abilities.ObjectBarrage = function(ctx)
	local tl = Timeline.new("ObjectBarrage")
	local debrisFolder = workspace:FindFirstChild("KapriDebris") or Instance.new("Folder")
	debrisFolder.Name = "KapriDebris"
	debrisFolder.Parent = workspace
	local base = ctx.root.Position
	tl:wait("Lift")
	fx("Aura", ctx.character, 1)
	-- Kapri rises off the ground with the debris and stays up until the volley is gone
	local def = Library.Get("ObjectBarrage")
	local floatPos = base + Vector3.new(0, Config.Abilities.ObjectBarrage.floatHeight, 0)
	Blink.hover(ctx.character, floatPos, def.length - 0.5 + 0.35, 10) -- slow, weightless rise
	fx("Shockwave", base - Vector3.new(0, 2.5, 0), Vector3.new(0, 1, 0))
	local rocks = {}
	for i = 1, 5 do
		local angle = (i / 5) * math.pi * 2
		local offset = Vector3.new(math.cos(angle) * 5, 0, math.sin(angle) * 5)
		local ground = groundBelow(ctx, base + offset)
		local rock = Instance.new("Part")
		rock.Name = "KapriRock"
		rock.Size = Vector3.new(1.6, 1.3, 1.8) * (0.8 + math.random() * 0.7)
		rock.Material = Enum.Material.Slate
		rock.Color = Color3.fromRGB(80, 74, 92)
		rock.CFrame = CFrame.new(ground) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		rock.CanCollide = false
		rock.Parent = debrisFolder
		rock:SetNetworkOwner(nil)
		local att = Instance.new("Attachment")
		att.Parent = rock
		local align = Instance.new("AlignPosition")
		align.Mode = Enum.PositionAlignmentMode.OneAttachment
		align.Attachment0 = att
		align.MaxForce = 1e6
		align.Responsiveness = 14
		align.Position = ground + Vector3.new(0, 5 + math.random() * 2, 0)
		align.Parent = rock
		fx("GroundImpact", ground, 0.25)
		table.insert(rocks, { part = rock, align = align, angle = angle })
	end
	-- orbit until launch
	local orbiting = true
	task.spawn(function()
		while orbiting do
			local t = os.clock() * 1.6
			for _, r in ipairs(rocks) do
				local a = r.angle + t
				r.align.Position = ctx.root.Position + Vector3.new(math.cos(a) * 4.5, 3.5 + math.sin(a * 2) * 0.6, math.sin(a) * 4.5)
			end
			task.wait()
		end
	end)
	tl:wait("Launch")
	orbiting = false
	local look = flat(ctx.root.CFrame.LookVector)
	for i, r in ipairs(rocks) do
		local aimPoint
		if ctx.target and HitService.isAlive(ctx.target) then
			aimPoint = rootOf(ctx.target).Position
		else
			aimPoint = ctx.aim or (ctx.root.Position + look * 60)
		end
		local part = r.part
		r.align:Destroy()
		part.CanCollide = true
		local dir = (aimPoint - part.Position).Unit
		part.AssemblyLinearVelocity = dir * 160
		local hitOnce = false
		part.Touched:Connect(function(other)
			if hitOnce or other:IsDescendantOf(ctx.character) then
				return
			end
			local model = other:FindFirstAncestorOfClass("Model")
			if model and HitService.isAlive(model) then
				hitOnce = true
				if HitService.damage(ctx.character, model, DMG.Rock, { knockback = dir * 50 + Vector3.new(0, 15, 0), ragdoll = 0.5 }) then
					fx("Impact", part.Position, 0.8)
				end
			end
		end)
		game:GetService("Debris"):AddItem(part, 4)
		task.wait(0.05 * (i % 2))
	end
	tl:finish()
end

Abilities.ForcePush = function(ctx)
	local tl = Timeline.new("ForcePush")
	tl:wait("Push")
	local look = flat(ctx.root.CFrame.LookVector)
	fx("Shockwave", ctx.root.Position + look * 2, look)
	for _, model in ipairs(HitService.queryCone(ctx.root.Position, look, Config.Abilities.ForcePush.range, 45, { ctx.character })) do
		HitService.damage(ctx.character, model, DMG.Push, { knockback = look * 110 + Vector3.new(0, 28, 0), ragdoll = 1 })
	end
	tl:finish()
end

Abilities.ForceCrush = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("ForceCrush")
	tl:wait("Lift")
	local center = rootOf(target).Position + Vector3.new(0, 5, 0)
	local hold = liftTarget(ctx, target, 5, 25)
	-- the body shudders as the grip tightens
	local shaking = true
	task.spawn(function()
		local k = 0
		while shaking and hold and hold.alive do
			k += 1
			hold:moveTo(center + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * math.min(k * 0.08, 1), 60)
			task.wait(0.05)
		end
	end)
	tl:wait("Crush")
	shaking = false
	fx("Crush", rootOf(target).Position)
	task.wait(0.16)
	HitService.damage(ctx.character, target, DMG.Crush)
	if hold then
		hold:release(Vector3.new(0, -20, 0), 1.2)
	end
	fx("TKEnd", target)
	tl:finish()
end

Abilities.FloatingCombo = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("FloatingCombo")
	tl:wait("Lift")
	-- drag them in front of Kapri, chest height
	local look = flat(ctx.root.CFrame.LookVector)
	local spot = ctx.root.Position + look * 4 + Vector3.new(0, 1.5, 0)
	local hold = Telekinesis.hold(target, spot, 20)
	fx("TKHold", target)
	fx("Aura", ctx.character, 1.2)
	local pushes = { look * 0.8, look * 0.6 + Vector3.new(0, 0.6, 0), Vector3.new(0, 3, 0) }
	for i = 1, 3 do
		tl:wait("Hit")
		hit(ctx, target, DMG.FloatHit, nil, nil, 0.9)
		spot += pushes[i]
		if hold then
			hold:moveTo(spot, 45)
		end
	end
	tl:wait("Launch")
	if hold then
		hold:release(look * 130 + Vector3.new(0, 20, 0), 1.4)
	end
	fx("TKEnd", target)
	hit(ctx, target, DMG.FloatLaunch, nil, nil, 1.3)
	fx("Shockwave", ctx.root.Position + look * 3, look)
	tl:finish()
end

----------------------------------------------------------------------
-- COMBINED
----------------------------------------------------------------------
Abilities.GravityDrop = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("GravityDrop")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 10, 16)
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tp = rootOf(target).Position
	local above = tp + Vector3.new(0, 5, 0) + flat(tp - ctx.root.Position) * -1.5
	Blink.appear(ctx.character, Blink.facing(above, tp))
	Blink.hover(ctx.character, above, 0.18)
	tl:wait("Slam")
	if hold then
		hold:release(Vector3.new(0, -210, 0), 1.6)
	end
	fx("TKEnd", target)
	task.wait(0.12)
	if HitService.damage(ctx.character, target, DMG.GravityDrop) then
		fx("GroundImpact", groundBelow(ctx, tp), 1.5)
	end
	tl:finish()
end

Abilities.SkywardAmbush = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("SkywardAmbush")
	local look = flat(ctx.root.CFrame.LookVector)
	tl:wait("Launch")
	local hold = liftTarget(ctx, target, 13, 35)
	fx("Shockwave", rootOf(target).Position, Vector3.new(0, 1, 0))
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tp = rootOf(target).Position
	local spot = tp + look * 3.5
	Blink.appear(ctx.character, Blink.facing(spot, tp))
	Blink.hover(ctx.character, spot, 0.35)
	tl:wait("Hit")
	if hold then
		hold:release(-look * 120 + Vector3.new(0, -35, 0), 1.4)
	end
	fx("TKEnd", target)
	hit(ctx, target, DMG.SkywardKick, nil, nil, 1.5)
	tl:finish()
end

Abilities.PhantomOrbit = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("PhantomOrbit")
	tl:wait("Lift")
	local hold = liftTarget(ctx, target, 4.5, 20)
	local center = rootOf(target).Position + Vector3.new(0, 4.5, 0)
	local baseDir = flat(center - ctx.root.Position)
	for _, a in ipairs({ 90, 180, 270, 360 }) do
		tl:wait("Vanish")
		Blink.vanish(ctx.character)
		tl:wait("Appear")
		local dir = CFrame.Angles(0, math.rad(a), 0) * baseDir
		local spot = Blink.toGround(ctx.character, center - dir * 6.5)
		Blink.appear(ctx.character, Blink.facing(spot, center))
		tl:wait("Hit")
		hit(ctx, target, DMG.OrbitHit, nil, nil, 0.8)
		if hold then
			hold:moveTo(center + dir * 0.8, 50)
		end
	end
	tl:wait("Crush")
	fx("Crush", rootOf(target).Position)
	task.wait(0.16)
	HitService.damage(ctx.character, target, DMG.OrbitCrush)
	if hold then
		hold:release(Vector3.new(0, -60, 0), 1.2)
	end
	fx("TKEnd", target)
	tl:finish()
end

Abilities.ReversePull = function(ctx)
	local target = requireTarget(ctx)
	if not target then
		return false
	end
	local tl = Timeline.new("ReversePull")
	local look = flat(ctx.root.CFrame.LookVector)
	tl:wait("Pull")
	local hold = Telekinesis.hold(target, ctx.root.Position + look * 3.5 + Vector3.new(0, 0.5, 0), 55)
	fx("TKHold", target)
	fx("Aura", ctx.character, 0.6)
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local tp = rootOf(target).Position
	local spot = Blink.toGround(ctx.character, tp + look * 3.2)
	Blink.appear(ctx.character, Blink.facing(spot, tp))
	tl:wait("Launch")
	if hold then
		hold:release(-look * 150 + Vector3.new(0, 35, 0), 1.5)
	end
	fx("TKEnd", target)
	hit(ctx, target, DMG.ReverseLaunch, nil, nil, 1.4)
	fx("Shockwave", spot - look * 2, -look)
	tl:finish()
end

Abilities.Singularity = function(ctx)
	local tl = Timeline.new("Singularity")
	local origin = ctx.root.Position
	tl:wait("Lift")
	local victims = HitService.queryRadius(origin, Config.Abilities.Singularity.range, { ctx.character })
	while #victims > 5 do
		table.remove(victims)
	end
	if #victims == 0 then
		fx("Shockwave", origin, Vector3.new(0, 1, 0))
		tl:finish()
		return
	end
	local holds = {}
	for i, model in ipairs(victims) do
		local a = (i / #victims) * math.pi * 2
		local spot = origin + Vector3.new(math.cos(a) * 9, 7, math.sin(a) * 9)
		holds[model] = Telekinesis.hold(model, spot, 12)
		fx("TKHold", model)
	end
	fx("Aura", ctx.character, 2.5)
	for i = 1, 3 do
		local model = victims[((i - 1) % #victims) + 1]
		tl:wait("Vanish")
		Blink.vanish(ctx.character)
		tl:wait("Appear")
		local tr = rootOf(model)
		if tr then
			local dir = flat(tr.Position - origin)
			local spot = tr.Position + dir * 3
			Blink.appear(ctx.character, Blink.facing(spot, tr.Position))
			Blink.hover(ctx.character, spot, 0.22)
		end
		tl:wait("Hit")
		hit(ctx, model, DMG.SingularityHit, nil, nil, 0.9)
	end
	tl:wait("Vanish")
	Blink.vanish(ctx.character)
	tl:wait("Appear")
	local core = origin + Vector3.new(0, 7, 0)
	Blink.appear(ctx.character, CFrame.new(core) * (ctx.root.CFrame - ctx.root.Position))
	Blink.hover(ctx.character, core, 0.75)
	-- pull every body in toward him before the burst
	for _, model in ipairs(victims) do
		local hold = holds[model]
		local tr = rootOf(model)
		if hold and tr then
			hold:moveTo(core + flat(tr.Position - core) * 4.5, 10)
		end
	end
	tl:wait("Explode")
	fx("Explosion", core, 14)
	for _, model in ipairs(victims) do
		local hold = holds[model]
		local tr = rootOf(model)
		local dir = tr and flat(tr.Position - core) or Vector3.zAxis
		if hold then
			hold:release(dir * 140 + Vector3.new(0, 45, 0), 1.8)
		end
		fx("TKEnd", model)
		HitService.damage(ctx.character, model, DMG.SingularityBoom)
	end
	tl:finish()
end

return Abilities
