-- ReplicatedStorage.Kapri.Effects (ModuleScript, client)
-- Every visual: distortion blinks, afterimages, telekinetic aura, shockwaves,
-- crush implosions, barrier and explosions. The server tells every client
-- which effect to play; nothing here touches gameplay.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)

local PRIMARY, CORE, DARK = Config.Colors.Primary, Config.Colors.Core, Config.Colors.Dark

local Effects = {}

local folder = workspace:FindFirstChild("KapriFX_Local")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "KapriFX_Local"
	folder.Parent = workspace
end

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = folder
	return p
end

local function sphere(pos, size0, size1, color, t, trans0, material, style)
	local p = newPart({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size0,
		CFrame = CFrame.new(pos),
		Color = color,
		Transparency = trans0 or 0.2,
		Material = material or Enum.Material.Neon,
	})
	tween(p, t, { Size = Vector3.one * size1, Transparency = 1 }, style)
	Debris:AddItem(p, t + 0.05)
	return p
end

-- Flat expanding disc (a shockwave). axisCF's UpVector is the disc normal.
local function disc(axisCF, d0, d1, color, t, trans0)
	local p = newPart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.15, d0, d0),
		CFrame = axisCF * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Transparency = trans0 or 0.35,
	})
	tween(p, t, { Size = Vector3.new(0.05, d1, d1), Transparency = 1 })
	Debris:AddItem(p, t + 0.05)
	return p
end

local function burst(pos, count, color, speed, size, lifetime)
	local holder = newPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(pos) })
	local att = Instance.new("Attachment")
	att.Parent = holder
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(CORE, color)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new((speed or 25) * 0.5, speed or 25)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(lifetime or 0.25, (lifetime or 0.25) * 1.8)
	pe.Drag = 6
	pe.Rate = 0
	pe.Parent = att
	pe:Emit(count or 20)
	Debris:AddItem(holder, 1.5)
end

local function flashLight(pos, brightness, range, t)
	local holder = newPart({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(pos) })
	local light = Instance.new("PointLight")
	light.Color = PRIMARY
	light.Brightness = brightness or 6
	light.Range = range or 14
	light.Parent = holder
	tween(light, t or 0.35, { Brightness = 0 })
	Debris:AddItem(holder, (t or 0.35) + 0.05)
end

----------------------------------------------------------------------
-- Camera shake (only for the local player, scaled by distance)
----------------------------------------------------------------------
local shakeAmount, shakeUntil, shakeDur = 0, 0, 0
RunService:BindToRenderStep("KapriShake", Enum.RenderPriority.Camera.Value + 1, function()
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local now = os.clock()
	if now < shakeUntil then
		local k = (shakeUntil - now) / shakeDur
		local a = shakeAmount * k
		hum.CameraOffset = Vector3.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, (math.random() - 0.5) * a)
	elseif hum.CameraOffset ~= Vector3.zero and shakeAmount > 0 then
		hum.CameraOffset = Vector3.zero
		shakeAmount = 0
	end
end)

function Effects.Shake(pos, intensity, duration)
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local falloff = 1
	if root and pos then
		falloff = math.clamp(1 - (root.Position - pos).Magnitude / 70, 0, 1)
	end
	local a = (intensity or 1) * falloff
	if a <= 0.02 then
		return
	end
	shakeAmount = math.max(shakeAmount, a)
	shakeDur = duration or 0.25
	shakeUntil = os.clock() + shakeDur
end

----------------------------------------------------------------------
-- Teleport
----------------------------------------------------------------------
-- Ghost copy of the character that dissolves where Kapri used to be.
function Effects.Afterimage(character, driftDir)
	if not character then
		return
	end
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 then
			local ok, ghost = pcall(function()
				return d:Clone()
			end)
			if ok and ghost then
				ghost:ClearAllChildren()
				ghost.Anchored = true
				ghost.CanCollide = false
				ghost.CanQuery = false
				ghost.CanTouch = false
				ghost.CastShadow = false
				ghost.Massless = true
				ghost.Material = Enum.Material.ForceField
				ghost.Color = PRIMARY
				ghost.Transparency = 0
				ghost.CFrame = d.CFrame
				ghost.Parent = folder
				local goal = { Transparency = 1 }
				if driftDir then
					goal.CFrame = d.CFrame + driftDir * 1.5
				end
				tween(ghost, 0.4, goal)
				Debris:AddItem(ghost, 0.45)
			end
		end
	end
end

function Effects.Vanish(character, cf)
	local pos = cf.Position
	Effects.Afterimage(character, -cf.LookVector)
	sphere(pos, 3, 9, PRIMARY, 0.28, 0.1, Enum.Material.ForceField)
	sphere(pos, 4, 0.4, CORE, 0.18, 0.2)
	disc(CFrame.new(pos - Vector3.new(0, 2.6, 0)), 2, 10, PRIMARY, 0.3, 0.4)
	burst(pos, 18, PRIMARY, 22, 0.5, 0.2)
	flashLight(pos, 5, 12, 0.25)
end

function Effects.Appear(pos)
	-- space folds inward, then a crack of light
	sphere(pos, 9, 2.5, PRIMARY, 0.14, 0.6, Enum.Material.ForceField, Enum.EasingStyle.Quad)
	sphere(pos, 1, 5.5, CORE, 0.2, 0)
	disc(CFrame.new(pos - Vector3.new(0, 2.6, 0)), 1, 9, PRIMARY, 0.3, 0.3)
	burst(pos, 22, PRIMARY, 30, 0.6, 0.22)
	flashLight(pos, 7, 14, 0.3)
	Effects.Shake(pos, 0.25, 0.12)
end

----------------------------------------------------------------------
-- Hits
----------------------------------------------------------------------
function Effects.Impact(pos, scale)
	scale = scale or 1
	sphere(pos, 1 * scale, 6 * scale, CORE, 0.14, 0)
	sphere(pos, 2 * scale, 9 * scale, PRIMARY, 0.3, 0.3, Enum.Material.ForceField)
	local cam = workspace.CurrentCamera
	local facing = cam and CFrame.lookAt(pos, cam.CFrame.Position) or CFrame.new(pos)
	disc(facing * CFrame.Angles(math.rad(90), 0, 0), 1, 8 * scale, PRIMARY, 0.25, 0.25)
	burst(pos, math.floor(16 * scale), PRIMARY, 35 * scale, 0.5, 0.2)
	flashLight(pos, 6 * scale, 12 * scale, 0.2)
	Effects.Shake(pos, 0.45 * scale, 0.18)
end

function Effects.GroundImpact(pos, scale)
	scale = scale or 1
	disc(CFrame.new(pos), 2, 26 * scale, PRIMARY, 0.45, 0.15)
	disc(CFrame.new(pos + Vector3.new(0, 0.2, 0)), 1, 14 * scale, CORE, 0.25, 0)
	sphere(pos, 3, 12 * scale, PRIMARY, 0.35, 0.2, Enum.Material.ForceField)
	burst(pos, math.floor(35 * scale), DARK, 45, 0.9, 0.35)
	burst(pos, math.floor(20 * scale), PRIMARY, 30, 0.6, 0.3)
	flashLight(pos, 9, 24 * scale, 0.45)
	Effects.Shake(pos, 1.1 * scale, 0.35)
end

function Effects.Shockwave(pos, dir)
	local cf = CFrame.lookAt(pos, pos + dir)
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			local c = cf + dir * (2 + i * 3)
			disc(c * CFrame.Angles(math.rad(90), 0, 0), 2 + i, 12 + i * 4, i == 0 and CORE or PRIMARY, 0.3, 0.3 + i * 0.15)
		end)
	end
	burst(pos + dir * 3, 25, PRIMARY, 45, 0.5, 0.25)
	flashLight(pos, 6, 16, 0.3)
	Effects.Shake(pos, 0.5, 0.2)
end

function Effects.Crush(pos)
	-- implosion rings, then a hard flash
	for i = 0, 2 do
		task.delay(i * 0.04, function()
			local p = sphere(pos, 11 - i * 2, 0.5, PRIMARY, 0.18, 0.7, Enum.Material.ForceField, Enum.EasingStyle.Quad)
			p.Transparency = 0.5
		end)
	end
	task.delay(0.16, function()
		sphere(pos, 0.5, 7, CORE, 0.18, 0)
		burst(pos, 40, PRIMARY, 50, 0.6, 0.25)
		flashLight(pos, 10, 18, 0.4)
		Effects.Shake(pos, 1, 0.3)
	end)
end

function Effects.Explosion(pos, radius)
	radius = radius or 16
	sphere(pos, 2, radius * 2, CORE, 0.25, 0)
	sphere(pos, 4, radius * 2.6, PRIMARY, 0.55, 0.1)
	sphere(pos, 6, radius * 3, PRIMARY, 0.7, 0.3, Enum.Material.ForceField)
	disc(CFrame.new(pos), 4, radius * 4, PRIMARY, 0.6, 0.2)
	disc(CFrame.new(pos) * CFrame.Angles(math.rad(70), 0, 0), 4, radius * 3, CORE, 0.45, 0.3)
	burst(pos, 80, PRIMARY, 80, 1.2, 0.5)
	flashLight(pos, 14, radius * 3, 0.8)
	Effects.Shake(pos, 2, 0.6)
end

-- A body coming apart: every piece glows purple, sheds sparks and burns away.
function Effects.Disintegrate(model)
	if not model then
		return
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = PRIMARY
	hl.OutlineColor = CORE
	hl.FillTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	tween(hl, 1.4, { FillTransparency = 1, OutlineTransparency = 1 })
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			burst(d.Position, 10, PRIMARY, 18, 0.5, 0.4)
			local start = os.clock()
			task.spawn(function()
				while d.Parent and os.clock() - start < 1.4 do
					d.LocalTransparencyModifier = (os.clock() - start) / 1.4
					task.wait()
				end
				if d.Parent then
					d.LocalTransparencyModifier = 1
				end
			end)
		elseif d:IsA("Decal") then
			tween(d, 1, { Transparency = 1 })
		end
	end
	Debris:AddItem(hl, 1.5)
end

function Effects.Telegraph(model)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if root then
		sphere(root.Position, 2, 6, Color3.fromRGB(255, 60, 60), 0.3, 0.3)
	end
end

----------------------------------------------------------------------
-- Telekinesis
----------------------------------------------------------------------
local auras = {}
function Effects.Aura(character, duration)
	local hand = character and character:FindFirstChild("RightHand")
	if not hand then
		return
	end
	if auras[character] then
		auras[character]:Destroy()
	end
	local att = Instance.new("Attachment")
	att.Name = "KapriAura"
	att.Parent = hand
	auras[character] = att
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(CORE, PRIMARY)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.25, 0.45)
	pe.Rate = 60
	pe.Parent = att
	local light = Instance.new("PointLight")
	light.Color = PRIMARY
	light.Brightness = 3
	light.Range = 8
	light.Parent = att
	task.delay(duration or 1, function()
		if att.Parent then
			pe.Enabled = false
			tween(light, 0.25, { Brightness = 0 })
			Debris:AddItem(att, 0.5)
		end
		if auras[character] == att then
			auras[character] = nil
		end
	end)
end

local holds = {}
function Effects.TKHold(model, duration)
	if not model then
		return
	end
	Effects.TKEnd(model)
	local hl = Instance.new("Highlight")
	hl.Name = "KapriTK"
	hl.FillColor = PRIMARY
	hl.OutlineColor = CORE
	hl.FillTransparency = 0.6
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	local root = model:FindFirstChild("HumanoidRootPart")
	local pe
	if root then
		pe = Instance.new("ParticleEmitter")
		pe.Name = "KapriTKParticles"
		pe.Color = ColorSequence.new(PRIMARY, DARK)
		pe.LightEmission = 0.8
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 45
		pe.Parent = root
		sphere(root.Position, 7, 3, PRIMARY, 0.25, 0.6, Enum.Material.ForceField)
	end
	holds[model] = { hl, pe }
	if duration then
		task.delay(duration, function()
			if holds[model] and holds[model][1] == hl then
				Effects.TKEnd(model)
			end
		end)
	end
end

function Effects.TKEnd(model)
	local h = holds[model]
	if not h then
		return
	end
	holds[model] = nil
	local hl, pe = h[1], h[2]
	if hl and hl.Parent then
		tween(hl, 0.2, { FillTransparency = 1, OutlineTransparency = 1 })
		Debris:AddItem(hl, 0.25)
	end
	if pe and pe.Parent then
		pe.Enabled = false
		Debris:AddItem(pe, 0.7)
	end
end

local barriers = {}
function Effects.Barrier(character, on)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if on then
		if barriers[character] or not root then
			return
		end
		local shell = newPart({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 2,
			CFrame = root.CFrame,
			Color = PRIMARY,
			Transparency = 0.15,
			Material = Enum.Material.ForceField,
			Anchored = false,
			Massless = true,
		})
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = shell
		weld.Part1 = root
		weld.Parent = shell
		barriers[character] = shell
		tween(shell, 0.18, { Size = Vector3.one * 10 }, Enum.EasingStyle.Back)
		flashLight(root.Position, 5, 14, 0.4)
		task.spawn(function()
			local up = true
			while barriers[character] == shell and shell.Parent do
				tween(shell, 0.6, { Transparency = up and 0.35 or 0.15 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				up = not up
				task.wait(0.6)
			end
		end)
	else
		local shell = barriers[character]
		barriers[character] = nil
		if shell then
			tween(shell, 0.2, { Size = Vector3.one * 13, Transparency = 1 })
			Debris:AddItem(shell, 0.25)
		end
	end
end

function Effects.BarrierBlock(pos)
	sphere(pos, 1, 4, CORE, 0.15, 0)
	burst(pos, 14, PRIMARY, 25, 0.4, 0.2)
	Effects.Shake(pos, 0.3, 0.12)
end

return Effects
