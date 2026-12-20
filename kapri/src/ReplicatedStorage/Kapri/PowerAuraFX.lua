-- ReplicatedStorage.Kapri.PowerAuraFX (ModuleScript, client)
-- Draws Kapri's power aura from the "KapriPower" attribute: dark purple
-- arcs that whip around him like the rings around an energy core, a dark
-- haze on his body, a deep-purple glow, and drifting sparks. Low power = one or
-- two faint arcs; full power = a storm of fast rings and a bright bloom.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local C = Config.Colors
local P = Config.Power

local PowerAuraFX = {}

-- dark purple palette: a thin violet edge on near-black purple
local EDGE = Color3.fromRGB(150, 60, 255)
local DEEP = Color3.fromRGB(75, 0, 150)
local VOID = Color3.fromRGB(25, 0, 55)

local folder = workspace:FindFirstChild("KapriFX_Local")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "KapriFX_Local"
	folder.Parent = workspace
end

local auras = {} -- character -> aura

-- Each arc rides its own tilted orbit, so together they read as spinning rings.
local ORBITS = {
	{ tilt = CFrame.Angles(math.rad(70), 0, math.rad(15)), radius = 2.6, speed = 9, width = 0.35 },
	{ tilt = CFrame.Angles(math.rad(-60), math.rad(40), 0), radius = 2.9, speed = -8, width = 0.3 },
	{ tilt = CFrame.Angles(math.rad(15), 0, math.rad(-10)), radius = 3.3, speed = 7, width = 0.45 },
	{ tilt = CFrame.Angles(math.rad(80), math.rad(-60), 0), radius = 2.4, speed = -11, width = 0.25 },
	{ tilt = CFrame.Angles(math.rad(-25), math.rad(90), math.rad(20)), radius = 3.6, speed = 10, width = 0.5 },
	{ tilt = CFrame.Angles(math.rad(5), 0, math.rad(5)), radius = 4.2, speed = -6.5, width = 0.6 }, -- wide flat ring at full power
}

local function makeArc(index, orbit)
	local holder = Instance.new("Part")
	holder.Name = "KapriAuraArc"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.1
	holder.Parent = folder
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, orbit.width / 2, 0)
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -orbit.width / 2, 0)
	a1.Parent = holder
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightEmission = 0.15 -- low emission keeps the dark purple dark instead of washing to white
	trail.LightInfluence = 0
	trail.Lifetime = 0.28
	trail.MinLength = 0
	-- violet head sinking into near-black purple
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, EDGE),
		ColorSequenceKeypoint.new(0.3, DEEP),
		ColorSequenceKeypoint.new(1, VOID),
	})
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	trail.Enabled = false
	trail.Parent = holder
	return { part = holder, trail = trail, orbit = orbit, angle = index * 1.7, on = false }
end

local function build(character)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if not root then
		return
	end
	local aura = { arcs = {}, root = root }
	for i, orbit in ipairs(ORBITS) do
		aura.arcs[i] = makeArc(i, orbit)
	end
	local att = Instance.new("Attachment")
	att.Name = "KapriAuraCore"
	att.Parent = root
	aura.att = att
	-- dark violet sparks drifting off him
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(EDGE, DEEP)
	sparks.LightEmission = 0.4
	sparks.LightInfluence = 0
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	sparks.Speed = NumberRange.new(2, 6)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Lifetime = NumberRange.new(0.3, 0.7)
	sparks.Drag = 3
	sparks.Rate = 0
	sparks.Parent = att
	aura.sparks = sparks
	-- dark purple haze clinging to his body
	local haze = Instance.new("ParticleEmitter")
	haze.Texture = "rbxasset://textures/particles/smoke_main.dds"
	haze.Color = ColorSequence.new(DEEP, VOID)
	haze.LightEmission = 0
	haze.LightInfluence = 0
	haze.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 3) })
	haze.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	haze.Speed = NumberRange.new(0.5, 1.5)
	haze.SpreadAngle = Vector2.new(180, 180)
	haze.Acceleration = Vector3.new(0, 2, 0)
	haze.Lifetime = NumberRange.new(0.6, 1)
	haze.Rotation = NumberRange.new(0, 360)
	haze.RotSpeed = NumberRange.new(-60, 60)
	haze.Rate = 0
	haze.Parent = att
	aura.haze = haze
	-- dim deep-purple glow on his body
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(110, 20, 220)
	light.Range = 10
	light.Brightness = 0
	light.Parent = att
	aura.light = light
	auras[character] = aura
	character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			for _, arc in ipairs(aura.arcs) do
				arc.part:Destroy()
			end
			auras[character] = nil
		end
	end)
end

RunService.RenderStepped:Connect(function(dt)
	for character, aura in pairs(auras) do
		local p = character:GetAttribute("KapriPower") or 0
		local level = math.clamp((p - 0.05) / 0.95, 0, 1)
		-- arcs switch on one by one as power climbs
		local active = level > 0 and math.ceil(level * #aura.arcs) or 0
		local center = aura.root.Position
		for i, arc in ipairs(aura.arcs) do
			local on = i <= active
			if on ~= arc.on then
				arc.on = on
				arc.trail.Enabled = on
				if not on then
					arc.trail:Clear()
				end
			end
			if on then
				local o = arc.orbit
				arc.angle += o.speed * (0.7 + level * 0.6) * dt
				local local_ = Vector3.new(math.cos(arc.angle) * o.radius, 0, math.sin(arc.angle) * o.radius)
				local tangent = Vector3.new(-math.sin(arc.angle), 0, math.cos(arc.angle)) * math.sign(o.speed)
				local rot = o.tilt
				local pos = center + rot:VectorToWorldSpace(local_)
				local tw = rot:VectorToWorldSpace(tangent)
				local normal = rot:VectorToWorldSpace(Vector3.yAxis)
				arc.part.CFrame = CFrame.lookAt(pos, pos + tw, normal)
				arc.trail.Lifetime = 0.18 + level * 0.2
			end
		end
		aura.sparks.Rate = level * P.MaxSparkRate
		aura.haze.Rate = level * 30
		aura.light.Brightness = level * 1.2
		aura.light.Range = 6 + level * 6
	end
end)

function PowerAuraFX.start()
	local function hook(player)
		player.CharacterAdded:Connect(function(char)
			task.spawn(build, char)
		end)
		if player.Character then
			task.spawn(build, player.Character)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in ipairs(Players:GetPlayers()) do
		hook(player)
	end
end

return PowerAuraFX
