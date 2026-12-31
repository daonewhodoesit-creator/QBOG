-- StarterPlayerScripts.QuaternityClient.Controllers.EffectsController (ModuleScript)
-- Draws every fighter's and gem's lightning aura, speed trails and movement bursts.
-- Only built-in Roblox particle textures are used, so nothing needs uploading.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Quaternity = ReplicatedStorage:WaitForChild("Quaternity")
local Characters = require(Quaternity:WaitForChild("Characters"))
local Network = require(Quaternity:WaitForChild("Network"))
local Settings = require(script.Parent.Parent.Settings)
local EnergyAura = require(script.Parent.Parent.Effects.EnergyAura)
local MovementController = require(script.Parent.MovementController)

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local BURSTS = {
	Dash = { spark = 18, smoke = 6 },
	AirJump = { spark = 12, smoke = 4 },
	Land = { spark = 10, smoke = 16 },
}

local EffectsController = {}
local rigs = {} -- player -> { root, def, trail, spark, smoke }
local auras = {} -- part -> EnergyAura

local function attachment(root, name, y)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = Vector3.new(0, y, 0)
	a.Parent = root
	return a
end

local function emitter(parent, texture, def, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(def.GlowColor, def.AuraColor)
	e.Rate = 0
	for key, value in pairs(props) do
		e[key] = value
	end
	e.Parent = parent
	return e
end

local function buildRig(player, character)
	rigs[player] = nil
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local def = Characters.get(player:GetAttribute("CharacterId"))
	if not (root and def) or player.Character ~= character then
		return
	end

	auras[root] = EnergyAura.new(root, def.AuraColor, def.GlowColor, EnergyAura.FIGHTER)

	local light = Instance.new("PointLight")
	light.Name = "AuraLight"
	light.Color = def.AuraColor
	light.Range = 8
	light.Brightness = 0.35
	light.Parent = root

	local trail = Instance.new("Trail")
	trail.Name = "SpeedTrail"
	trail.Attachment0 = attachment(root, "TrailTop", 1.6)
	trail.Attachment1 = attachment(root, "TrailBottom", -2.2)
	trail.Color = ColorSequence.new(def.GlowColor, def.AuraColor)
	trail.Transparency = NumberSequence.new(0.6, 1)
	trail.WidthScale = NumberSequence.new(1, 0.15)
	trail.Lifetime = 0.28
	trail.LightEmission = 0.8
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = root

	local feet = attachment(root, "BurstPoint", -2)
	rigs[player] = {
		root = root,
		def = def,
		trail = trail,
		spark = emitter(feet, SPARK, def, {
			Lifetime = NumberRange.new(0.25, 0.5),
			Speed = NumberRange.new(14, 26),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 4,
			Size = NumberSequence.new(0.7, 0),
			LightEmission = 1,
		}),
		smoke = emitter(feet, SMOKE, def, {
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(8, 16),
			SpreadAngle = Vector2.new(80, 80),
			Drag = 5,
			Size = NumberSequence.new(1.5, 4),
			Transparency = NumberSequence.new(0.6, 1),
		}),
	}
end

-- kind: "Dash", "AirJump" or "Land"
function EffectsController.burst(player, kind)
	local rig, counts = rigs[player], BURSTS[kind]
	if rig and counts and rig.root.Parent then
		local scale = Settings.get("LowEffects") and 0.35 or 1
		rig.spark:Emit(math.ceil(counts.spark * scale))
		rig.smoke:Emit(math.ceil(counts.smoke * scale))
	end
end

local function updateAuras(dt)
	local low, calm = Settings.get("LowEffects"), not Settings.get("Flashes")
	for part, aura in pairs(auras) do
		if part.Parent then
			aura:update(dt, low, calm)
		else
			auras[part] = nil
		end
	end
end

-- Shrine gems carry a "Gem" tag and a CharacterId (WorldService sets them)
local function watchGem(gem)
	local def = Characters.get(gem:GetAttribute("CharacterId"))
	if def and not auras[gem] then
		auras[gem] = EnergyAura.new(gem, def.AuraColor, def.GlowColor, EnergyAura.GEM)
	end
end

local function updateTrails()
	for player, rig in pairs(rigs) do
		if rig.root.Parent then
			local v = rig.root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			rig.trail.Enabled = speed > rig.def.Movement.WalkSpeed + 6
		else
			rigs[player] = nil
		end
	end
end

local function watchPlayer(player)
	player.CharacterAdded:Connect(function(character)
		buildRig(player, character)
	end)
	if player.Character then
		task.spawn(buildRig, player, player.Character)
	end
end

function EffectsController.start()
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player)
		rigs[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end

	CollectionService:GetInstanceAddedSignal("Gem"):Connect(watchGem)
	for _, gem in ipairs(CollectionService:GetTagged("Gem")) do
		watchGem(gem)
	end

	RunService.Heartbeat:Connect(function(dt)
		updateTrails()
		updateAuras(dt)
	end)
	MovementController.Moved:Connect(function(kind)
		EffectsController.burst(Players.LocalPlayer, kind)
	end)
	Network.get("MoveEffect").OnClientEvent:Connect(function(kind, player)
		EffectsController.burst(player, kind)
	end)
end

return EffectsController
