-- ServerScriptService.KapriServer.PowerAura (ModuleScript)
-- Kapri's power builds every time he uses an ability and slowly fades when
-- he stops. The more power, the brighter his purple aura and the darker and
-- stronger his glowing eyes. Built on the server so every player sees it.
-- Power is stored as the character attribute "KapriPower" (0 to 1).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Kapri"):WaitForChild("Config"))
local P = Config.Power
local C = Config.Colors

local PowerAura = {}

local rigs = {} -- character -> { parts..., lastCast }

local function lerpColor(a, b, t)
	return a:Lerp(b, math.clamp(t, 0, 1))
end

local function newEmitter(parent, name)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Color = ColorSequence.new(C.Primary, C.Dark)
	pe.LightEmission = 0.9
	pe.LightInfluence = 0
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.3, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Speed = NumberRange.new(1, 3)
	pe.Acceleration = Vector3.new(0, 6, 0) -- wisps rise off his body like flame
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Rate = 0
	pe.Parent = parent
	return pe
end

local function makeEye(head, side)
	local eye = Instance.new("Part")
	eye.Name = "KapriEye" .. side
	eye.Shape = Enum.PartType.Ball
	eye.Material = Enum.Material.Neon
	eye.Size = Vector3.new(0.17, 0.11, 0.06) * (head.Size.X / 1.2)
	eye.Color = P.EyeColorLow
	eye.Transparency = 1
	eye.CanCollide = false
	eye.CanQuery = false
	eye.CanTouch = false
	eye.CastShadow = false
	eye.Massless = true
	local x = (side == "L" and -0.2 or 0.2) * (head.Size.X / 1.2)
	eye.CFrame = head.CFrame * CFrame.new(x, 0.1 * (head.Size.Y / 1.2), -head.Size.Z / 2 + 0.03)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = eye
	weld.Part1 = head
	weld.Parent = eye
	local light = Instance.new("PointLight")
	light.Color = P.EyeColorHigh
	light.Range = 3
	light.Brightness = 0
	light.Parent = eye
	eye.Parent = head.Parent
	return eye, light
end

function PowerAura.setup(character)
	if rigs[character] then
		return
	end
	local torso = character:WaitForChild("UpperTorso", 5)
	local head = character:WaitForChild("Head", 5)
	if not (torso and head) then
		return
	end
	local rig = { emitters = {}, lastCast = 0 }
	-- aura wisps on the torso and every limb
	for _, name in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg" }) do
		local part = character:FindFirstChild(name)
		if part then
			local att = Instance.new("Attachment")
			att.Name = "KapriAuraAttachment"
			att.Parent = part
			table.insert(rig.emitters, newEmitter(att, "KapriAura"))
		end
	end
	rig.light = Instance.new("PointLight")
	rig.light.Name = "KapriAuraLight"
	rig.light.Color = C.Primary
	rig.light.Range = 14
	rig.light.Brightness = 0
	rig.light.Parent = torso
	rig.highlight = Instance.new("Highlight")
	rig.highlight.Name = "KapriAuraHighlight"
	rig.highlight.FillColor = C.Dark
	rig.highlight.OutlineColor = C.Primary
	rig.highlight.FillTransparency = 1
	rig.highlight.OutlineTransparency = 1
	rig.highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	rig.highlight.Parent = character
	rig.eyeL, rig.eyeLightL = makeEye(head, "L")
	rig.eyeR, rig.eyeLightR = makeEye(head, "R")
	rigs[character] = rig
	character:SetAttribute("KapriPower", 0)
	character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			rigs[character] = nil
		end
	end)
end

-- Call whenever Kapri uses an ability.
function PowerAura.gain(character, abilityName)
	local rig = rigs[character]
	if not rig then
		return
	end
	local amount = P.Gain[abilityName] or P.Gain.Default
	character:SetAttribute("KapriPower", math.min(1, (character:GetAttribute("KapriPower") or 0) + amount))
	rig.lastCast = os.clock()
end

local function apply(character, rig, p)
	-- aura grows smoothly; it only really ignites past ~20% power
	local aura = math.clamp((p - 0.05) / 0.95, 0, 1)
	for _, pe in ipairs(rig.emitters) do
		pe.Rate = aura * P.MaxAuraRate
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 + aura * 0.8), NumberSequenceKeypoint.new(1, 0) })
		pe.Color = ColorSequence.new(lerpColor(C.Primary, C.Core, aura * 0.3), lerpColor(C.Primary, C.Dark, aura))
	end
	rig.light.Brightness = aura * 4
	rig.light.Range = 8 + aura * 12
	rig.highlight.OutlineTransparency = 1 - math.clamp((p - 0.4) / 0.6, 0, 1) * 0.7
	rig.highlight.FillTransparency = 1 - math.clamp((p - 0.6) / 0.4, 0, 1) * 0.35
	-- eyes: faint violet at first, deep dark purple and blazing when maxed
	local eyes = math.clamp(p / 0.6, 0, 1)
	local eyeColor = lerpColor(P.EyeColorLow, P.EyeColorHigh, p)
	for _, eye in ipairs({ rig.eyeL, rig.eyeR }) do
		eye.Transparency = 1 - eyes
		eye.Color = eyeColor
	end
	for _, light in ipairs({ rig.eyeLightL, rig.eyeLightR }) do
		light.Brightness = eyes * 3
		light.Color = eyeColor
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	local step = acc
	acc = 0
	local now = os.clock()
	for character, rig in pairs(rigs) do
		local p = character:GetAttribute("KapriPower") or 0
		if p > 0 and now - rig.lastCast > P.DecayDelay then
			p = math.max(0, p - P.DecayPerSecond * step)
			character:SetAttribute("KapriPower", p)
		end
		apply(character, rig, p)
	end
end)

local function hook(player)
	player.CharacterAdded:Connect(PowerAura.setup)
	if player.Character then
		task.spawn(PowerAura.setup, player.Character)
	end
end
Players.PlayerAdded:Connect(hook)
for _, player in ipairs(Players:GetPlayers()) do
	hook(player)
end

return PowerAura
