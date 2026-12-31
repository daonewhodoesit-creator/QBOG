-- StarterPlayerScripts.QuaternityClient.Effects.CombatEffects (ModuleScript)
-- Everything you see when fighters clash: sparks, crackling bolts, shockwaves,
-- shields, blinks and damage numbers. All built from Roblox's own parts.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CONFIG = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("CombatConfig"))
local Settings = require(script.Parent.Parent.Settings)

local CombatEffects = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)
local random = Random.new()

local folder

local function scene()
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "QuaternityEffects"
		folder.Parent = workspace
	end
	return folder
end

local function newPart(name, cframe, size)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size or Vector3.one
	part.CFrame = cframe
	return part
end

local function tween(instance, time, goal, style)
	TweenService:Create(instance, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function removeAfter(instance, seconds)
	task.delay(seconds, function()
		instance:Destroy()
	end)
end

local function low()
	return Settings.get("LowEffects")
end

----------------------------------------------------------------------
-- Building blocks
----------------------------------------------------------------------
local function sparks(position, color, count, speed, size)
	local host = newPart("Sparks", CFrame.new(position))
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SPARK
	emitter.Color = ColorSequence.new(WHITE, color)
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.15, 0.4)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 5
	emitter.Size = NumberSequence.new(size, 0)
	emitter.LightEmission = 1
	emitter.Parent = host
	host.Parent = scene()
	emitter:Emit(math.ceil(count * (low() and 0.4 or 1)))
	removeAfter(host, 0.6)
end

-- One jagged line from a to b that fades out
local function bolt(a, b, color, width)
	local host = newPart("Bolt", CFrame.new(a))
	local segments = 4
	local jitter = (b - a).Magnitude * 0.14
	local previous
	for i = 0, segments do
		local point = Instance.new("Attachment")
		local offset = (b - a) * (i / segments)
		if i > 0 and i < segments then
			offset += random:NextUnitVector() * jitter
		end
		point.Position = offset
		point.Parent = host
		if previous then
			local beam = Instance.new("Beam")
			beam.Attachment0 = previous
			beam.Attachment1 = point
			beam.Color = ColorSequence.new(color)
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Width0 = width * (1 - (i - 1) / segments * 0.8)
			beam.Width1 = width * (1 - i / segments * 0.8)
			beam.Transparency = NumberSequence.new(0.1)
			beam.Parent = host
			tween(beam, 0.16, { Width0 = 0, Width1 = 0 })
		end
		previous = point
	end
	host.Parent = scene()
	removeAfter(host, 0.2)
end

local function crackle(position, color, count, length)
	if low() then
		count = math.ceil(count / 3)
	end
	for _ = 1, count do
		bolt(position, position + random:NextUnitVector() * length * random:NextNumber(0.6, 1.1), color, 0.22)
	end
end

-- A flat ring that grows: two curved beams, each half a circle
-- follow: a part to stay centred on. from: starting radius, so a ring can also close in.
local function ring(cframe, color, radius, time, width, follow, from)
	local host = newPart("Ring", cframe)
	host.Parent = scene()
	local right, left = Instance.new("Attachment"), Instance.new("Attachment")
	right.Parent, left.Parent = host, host
	local beams = {}
	for side = -1, 1, 2 do
		local beam = Instance.new("Beam")
		beam.Attachment0 = right
		beam.Attachment1 = left
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = 24
		beam.Parent = host
		beams[side] = beam
	end
	task.spawn(function()
		local began = os.clock()
		while true do
			local t = math.min(1, (os.clock() - began) / time)
			local start = from or 0
			local r = math.max(0.1, start + (radius - start) * (1 - (1 - t) ^ 3))
			if follow then
				if not follow.Parent then
					break
				end
				host.CFrame = CFrame.new(follow.Position) * cframe * CFrame.Angles(0, t * 4, 0)
			end
			for side, beam in pairs(beams) do
				-- Beams leave along each attachment's X axis; both point the same way to make a half circle
				beam.CurveSize0 = side * r * 4 / 3
				beam.CurveSize1 = -side * r * 4 / 3
				beam.Width0 = width * (1 - t)
				beam.Width1 = width * (1 - t)
			end
			right.CFrame = CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
			left.CFrame = CFrame.new(-r, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
			if t >= 1 then
				break
			end
			task.wait()
		end
		host:Destroy()
	end)
end

local function ball(position, color, radius, time, material)
	local part = newPart("Ball", CFrame.new(position), Vector3.one)
	part.Shape = Enum.PartType.Ball
	part.Material = material or Enum.Material.Neon
	part.Color = color
	part.Transparency = 0.45
	part.Parent = scene()
	tween(part, time, { Size = Vector3.one * radius * 2, Transparency = 1 }, Enum.EasingStyle.Cubic)
	removeAfter(part, time + 0.05)
end

local function flash(model, color, strength)
	if not Settings.get("Flashes") then
		return
	end
	local highlight = model:FindFirstChild("HitFlash")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "HitFlash"
		highlight.OutlineTransparency = 1
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end
	highlight.FillColor = color
	highlight.FillTransparency = strength
	tween(highlight, 0.18, { FillTransparency = 1 })
end

function CombatEffects.number(position, text, color, size)
	local host = newPart("Number", CFrame.new(position + Vector3.new(random:NextNumber(-1.5, 1.5), 2.5, 0)))
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 50)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 150
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextSize = size
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	host.Parent = scene()
	tween(gui, 0.7, { StudsOffset = Vector3.new(0, 2.5, 0) })
	task.delay(0.4, function()
		tween(label, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
	removeAfter(host, 0.75)
end

----------------------------------------------------------------------
-- Results of a hit
----------------------------------------------------------------------
-- color/glow belong to whoever landed it
function CombatEffects.hit(model, position, color, glow, heavy)
	flash(model, WHITE, heavy and 0.1 or 0.45)
	sparks(position, color, heavy and 26 or 12, heavy and 55 or 34, heavy and 1.3 or 0.8)
	crackle(position, glow, heavy and 7 or 3, heavy and 6 or 3)
	if heavy then
		ring(CFrame.new(position) * CFrame.Angles(random:NextNumber(-0.4, 0.4), 0, random:NextNumber(-0.4, 0.4)), glow, 7, 0.28, 0.6)
	end
end

function CombatEffects.block(position, color)
	sparks(position, color, 8, 22, 0.6)
	ring(CFrame.new(position) * CFrame.Angles(math.pi / 2, 0, 0), color, 2.6, 0.16, 0.3)
end

function CombatEffects.perfect(model, position, color, glow)
	flash(model, glow, 0)
	sparks(position, color, 30, 60, 1.1)
	crackle(position, glow, 8, 8)
	ring(CFrame.new(position), WHITE, 9, 0.35, 0.8)
	ring(CFrame.new(position) * CFrame.Angles(math.pi / 2, 0, 0), glow, 6, 0.3, 0.5)
end

function CombatEffects.guardBreak(model, position, color)
	flash(model, WHITE, 0.1)
	sparks(position, color, 34, 60, 1.3)
	crackle(position, color, 6, 7)
	ball(position, color, 5, 0.3)
end

-- A swing that draws its own shape when it lands. kind: "ring" or "ground"
function CombatEffects.burst(kind, root, move, color, glow)
	if kind == "ring" then
		local cframe = root.CFrame * CFrame.new(0, 0.5, -3) * CFrame.Angles(math.pi / 2, 0, 0)
		ring(cframe, glow, 5, 0.3, 0.7)
		if not low() then
			ring(cframe * CFrame.new(0, 3, 0), color, 7.5, 0.38, 0.5)
		end
	elseif kind == "ground" then
		local centre = root.Position + root.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0)
		ring(CFrame.new(centre), glow, move.Range + 2, 0.4, 1)
		sparks(centre, color, 24, 45, 1.4)
		for i = 1, low() and 3 or 8 do
			local angle = i / 8 * math.pi * 2 + random:NextNumber(-0.3, 0.3)
			bolt(centre, centre + Vector3.new(math.cos(angle), 0.08, math.sin(angle)) * random:NextNumber(6, 11), glow, 0.4)
		end
	end
end

function CombatEffects.blink(position, color, glow)
	ball(position, color, 4, 0.22)
	crackle(position, glow, 6, 6)
end

----------------------------------------------------------------------
-- Each character's own look
----------------------------------------------------------------------
-- Glowing things wash out towards white, so start from a stronger shade
local function deep(color)
	local h, sat, v = color:ToHSV()
	return Color3.fromHSV(h, math.min(1, sat * 1.4 + 0.05), v * 0.8)
end

-- A see-through copy of someone's body. drift: where it slides to while it fades.
local function ghost(model, color, time, cframe, drift)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local copy = Instance.new("Folder")
	copy.Name = "Ghost"
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part ~= root and part.Transparency < 1 then
			local clone = part:Clone()
			clone:ClearAllChildren()
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanQuery = false
			clone.CanTouch = false
			clone.CastShadow = false
			clone.Material = Enum.Material.Neon
			clone.Color = color
			clone.Transparency = 0.45
			clone.CFrame = cframe * root.CFrame:ToObjectSpace(part.CFrame)
			clone.Parent = copy
			tween(clone, time, { Transparency = 1, CFrame = drift and clone.CFrame + drift or clone.CFrame })
		end
	end
	copy.Parent = scene()
	removeAfter(copy, time + 0.05)
end

-- Amani: a copy left where he just was
function CombatEffects.afterimage(model, color, time, cframe)
	if not low() then
		ghost(model, color, time, cframe)
	end
end

function CombatEffects.streak(from, to, glow)
	for i = 1, low() and 1 or 3 do
		local offset = Vector3.new(0, i * 1.2 - 2.4, 0)
		bolt(from + offset, to + offset, glow, 0.35)
	end
end

-- Amani: a wave of pressure through the target, in the direction of the hit
function CombatEffects.kinetic(position, direction, color, glow, charge)
	local along = direction.Magnitude > 0.1 and CFrame.lookAt(position, position + direction) or CFrame.new(position)
	along *= CFrame.Angles(math.pi / 2, 0, 0)
	ring(along, glow, 2.5 + charge * 3, 0.22, 0.5 + charge * 0.4)
	if not low() then
		ring(along * CFrame.new(0, -2.5, 0), color, 4 + charge * 4, 0.28, 0.4)
	end
end

-- Everything he stored, let go at once
function CombatEffects.release(position, direction, color, glow, charge)
	local strong = deep(color)
	ball(position, strong, 4 + charge * 4, 0.3, Enum.Material.Neon)
	crackle(position, glow, 5 + math.floor(charge * 8), 6 + charge * 8)
	local along = direction.Magnitude > 0.1 and CFrame.lookAt(position, position + direction) or CFrame.new(position)
	along *= CFrame.Angles(math.pi / 2, 0, 0)
	for i = 0, low() and 0 or 2 do
		ring(along * CFrame.new(0, -i * 5, 0), i == 1 and glow or strong, (6 + charge * 9) * (1 - i * 0.2), 0.35 + i * 0.08, 1.2)
	end
	ring(CFrame.new(position - Vector3.new(0, 2.5, 0)), glow, 8 + charge * 14, 0.5, 1.2)
end

-- The charge itself: his whole body lights up as it builds
function CombatEffects.addEnergy(model, color, glow)
	local light = Instance.new("Highlight")
	light.Name = "KineticEnergy"
	light.Adornee = model
	light.DepthMode = Enum.HighlightDepthMode.Occluded
	light.FillColor = color
	light.OutlineColor = glow
	light.FillTransparency = 1
	light.OutlineTransparency = 1
	light.Parent = scene()
	return {
		set = function(charge)
			tween(light, 0.12, { FillTransparency = 1 - charge * 0.45, OutlineTransparency = 1 - charge * 0.8 })
		end,
		remove = function()
			light:Destroy()
		end,
	}
end

-- A run across the map: copies of him strung out along the way, and a wake behind
function CombatEffects.run(model, from, to, color, glow)
	local facing = CFrame.lookAt(from, to)
	local count = low() and 0 or 5
	for i = 0, count - 1 do
		task.delay(i * 0.05, ghost, model, color, 0.35, facing + (to - from) * (i / count))
	end
	CombatEffects.streak(from, to, glow)
	local along = facing * CFrame.Angles(math.pi / 2, 0, 0)
	ring(along, glow, 6, 0.3, 0.9)
	task.delay(0.3, function()
		ring(along + (to - from), glow, 7, 0.3, 0.9)
		sparks(to - Vector3.new(0, 2.5, 0), color, 16, 40, 1)
	end)
end

-- Kapri: a trail behind someone he has thrown
function CombatEffects.thrown(root, color)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 1.2, 0), Vector3.new(0, -1.2, 0)
	a.Parent, b.Parent = root, root
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(deep(color))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 0.5
	trail.Lifetime = 0.5
	trail.FaceCamera = true
	trail.Parent = root
	for _, instance in ipairs({ trail, a, b }) do
		removeAfter(instance, 1.8)
	end
end

-- Kapri's heavy: slabs of the ground and every loose object around him rise, crash down
-- and stay pressed there, trembling. Map objects are only moved on this device and always
-- end up exactly where they were.
local lifted = {} -- objects already in the air, so two quakes don't fight over them

-- crash: seconds until it all comes down.
function CombatEffects.quake(root, move, crash, color, glow, isGoing)
	local centre = root.Position
	local radius = move.Radius
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local ignore = CollectionService:GetTagged("Fighter")
	for _, prop in ipairs(CollectionService:GetTagged("Liftable")) do
		table.insert(ignore, prop)
	end
	params.FilterDescendantsInstances = ignore

	local pieces = {} -- { part, resting CFrame, height, spin, is a map object, could collide }
	local rubble = Instance.new("Folder")
	rubble.Name = "Rubble"
	rubble.Parent = scene()
	for i = 1, low() and 6 or 18 do
		local angle = i * 2.4 -- spreads them evenly without lining up
		local out = radius * math.sqrt(i / 18) * 0.95 + 2
		local from = centre + Vector3.new(math.cos(angle) * out, 2, math.sin(angle) * out)
		local ground = workspace:Raycast(from, Vector3.new(0, -14, 0), params)
		if ground then
			local size = Vector3.new(random:NextNumber(2, 4.5), random:NextNumber(0.8, 1.8), random:NextNumber(2, 4.5))
			local rest = CFrame.new(ground.Position - Vector3.new(0, size.Y * 0.35, 0)) * CFrame.Angles(0, angle, 0)
			local slab = newPart("Slab", rest, size)
			slab.Transparency = 0
			slab.Material = ground.Material
			slab.Color = ground.Instance.Color:Lerp(Color3.new(), 0.15)
			slab.Parent = rubble
			table.insert(pieces, { slab, rest, random:NextNumber(7, 15), random:NextNumber(-1.2, 1.2), false })
		end
	end
	for _, prop in ipairs(CollectionService:GetTagged("Liftable")) do
		if prop:IsA("BasePart") and not lifted[prop] and (prop.Position - centre).Magnitude <= radius + 4 then
			lifted[prop] = true
			table.insert(pieces, { prop, prop.CFrame, random:NextNumber(9, 16), random:NextNumber(-1.5, 1.5), true, prop.CanCollide })
			prop.CanCollide = false
		end
	end

	local lift, slam = move.Hits[1] - 0.2, crash
	local finish = move.Length + 0.3
	task.spawn(function()
		local began = os.clock()
		local fell, cancelledAt
		local height = 0 -- 0 on the ground, 1 all the way up
		while true do
			local t = os.clock() - began
			if t < slam and not cancelledAt and not isGoing() then
				cancelledAt = t -- interrupted: everything just drops
			end
			if t >= (cancelledAt and cancelledAt + 0.4 or finish) then
				break
			end
			if cancelledAt then
				height = math.max(0, height - 0.12)
			elseif t < slam - 0.08 then
				local up = math.clamp((t - lift) / 0.35, 0, 1)
				height = 1 - (1 - up) ^ 3
			else
				height = math.max(0, 1 - (t - slam + 0.08) / 0.08)
			end
			if t >= slam and not fell and not cancelledAt then
				fell = true
				local floor = centre - Vector3.new(0, 2.6, 0)
				ring(CFrame.new(floor), glow, radius, 0.45, 2)
				ring(CFrame.new(floor), deep(color), radius * 0.7, 0.6, 1.5)
				for i = 1, low() and 5 or 14 do
					local angle = i / 14 * math.pi * 2 + random:NextNumber(-0.2, 0.2)
					local direction = Vector3.new(math.cos(angle), 0.02, math.sin(angle))
					bolt(floor + direction * 3, floor + direction * radius * random:NextNumber(0.6, 1), i % 2 == 0 and glow or deep(color), 0.7)
				end
			end
			local tremble = fell and 0.14 * math.max(0, 1 - (t - slam) / (finish - slam)) or 0
			for _, piece in ipairs(pieces) do
				local sway = math.sin(t * 6 + piece[3]) * 0.4 * height
				local shake = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(0, 1), random:NextNumber(-1, 1)) * tremble
				piece[1].CFrame = CFrame.new(Vector3.new(0, piece[3] * height + sway, 0) + shake) * piece[2]
					* CFrame.Angles(piece[4] * height, 0, piece[4] * height * 0.6)
			end
			task.wait()
		end
		for _, piece in ipairs(pieces) do
			if piece[5] then
				piece[1].CFrame = piece[2]
				piece[1].CanCollide = piece[6]
				lifted[piece[1]] = nil
			else
				tween(piece[1], 0.6, { Transparency = 1 })
			end
		end
		removeAfter(rubble, 0.7)
	end)
end

-- Khalil: a soul torn out of its body. It hangs above the body, tied to it by a thread
-- of light, takes the hits, and goes back in when finish is called.
function CombatEffects.addSoul(model, color)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	color = deep(color):Lerp(color, 0.4)
	local holder = Instance.new("Folder")
	holder.Name = "Soul"
	local parts = {} -- { clone, where it sits relative to the root }
	local function copy(part)
		local clone = part:Clone()
		clone:ClearAllChildren()
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanQuery = false
		clone.CanTouch = false
		clone.CastShadow = false
		clone.Material = Enum.Material.Neon
		clone.Color = color
		clone.Transparency = 0.5
		clone.Parent = holder
		table.insert(parts, { clone, root.CFrame:ToObjectSpace(part.CFrame) })
		return clone
	end
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and child ~= root and child.Transparency < 1 then
			copy(child)
		elseif child:IsA("Accessory") and child.AccessoryType == Enum.AccessoryType.Hair then
			local handle = child:FindFirstChild("Handle")
			if handle then
				copy(handle)
			end
		end
	end
	if #parts == 0 then
		return nil
	end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	local anchor = newPart("SoulThread", root.CFrame, Vector3.one * 0.2)
	anchor.Transparency = 1
	a.Parent, b.Parent = anchor, anchor
	local thread = Instance.new("Beam")
	thread.Attachment0, thread.Attachment1 = a, b
	thread.Color = ColorSequence.new(color)
	thread.Transparency = NumberSequence.new(0.2, 0.5)
	thread.LightEmission = 0.5
	thread.FaceCamera = true
	thread.Width0, thread.Width1 = 0.7, 0.25
	thread.Parent = anchor
	anchor.Parent = holder
	holder.Parent = scene()

	local soul = {}
	local height, recoil, spin = 0, Vector3.zero, 0
	local finishing, slammed = false, false

	function soul.hit(direction, heavy)
		recoil += direction * (heavy and 3 or 1.6)
		spin = (spin >= 0 and -1 or 1) * (heavy and 0.9 or 0.5)
	end
	function soul.finish(slam)
		finishing = true
		slammed = slammed or slam
	end
	function soul.position()
		return root.Position + Vector3.new(0, height, 0) + recoil
	end

	task.spawn(function()
		local last = os.clock()
		while root.Parent and holder.Parent do
			local now = os.clock()
			local dt = now - last
			last = now
			local speed = slammed and 28 or finishing and 9 or 14
			height += ((finishing and 0 or CONFIG.SoulHeight) - height) * (1 - math.exp(-dt * speed))
			recoil *= math.exp(-dt * 7)
			spin *= math.exp(-dt * 6)
			if finishing and height < 0.6 then
				break
			end
			local sway = math.sin(now * 5) * 0.06
			local upright = CFrame.new(soul.position()) * root.CFrame.Rotation * CFrame.Angles(0.15 + math.abs(spin), sway + spin, sway)
			for _, entry in ipairs(parts) do
				entry[1].CFrame = upright * entry[2]
			end
			a.WorldPosition = root.Position
			b.WorldPosition = upright.Position
			task.wait()
		end
		if slammed and root.Parent then
			ball(root.Position, color, 6, 0.3, Enum.Material.Neon)
			crackle(root.Position, color, 8, 6)
		end
		holder:Destroy()
	end)
	return soul
end

-- Khalil: energy taken out of someone
function CombatEffects.drain(from, to, color)
	for _ = 1, 3 do
		bolt(from, to, color, 0.5)
	end
end

-- Kapri: rings turn around whoever he is holding, or close in on them when he makes a fist
-- by: whoever is doing it; his power reaches across to them
function CombatEffects.telekinesis(root, by, color, glow, time, crush)
	time = math.min(time, 0.6)
	local from, to = crush and 5.5 or 2, crush and 1.4 or 3.4
	color = deep(color)
	ring(CFrame.Angles(0.35, 0, 0.2), color, to, time, 0.45, root, from)
	ring(CFrame.Angles(-0.9, 0, 0.5), color, to, time, 0.6, root, from)
	if not low() then
		ring(CFrame.Angles(1.2, 0, -0.4), color, to, time, 0.45, root, from)
	end
	if crush then
		crackle(root.Position, glow, 5, 3.5)
		bolt(by.Position, root.Position, color, 0.5)
		bolt(by.Position, root.Position, glow, 0.25)
	end
end

-- Jeremiah: three claw marks across the front of a swipe
function CombatEffects.claws(root, left, color)
	color = deep(color)
	local side = left and -1 or 1
	for i = -1, 1 do
		local a = root.CFrame * Vector3.new(side * 4, 2.6 + i * 0.9, -3.5)
		local b = root.CFrame * Vector3.new(side * -4, -1.4 + i * 0.9, -5)
		bolt(a, b, color, 0.6)
	end
end

function CombatEffects.field(position, direction, color)
	local wall = newPart("Field", CFrame.lookAt(position, position + direction), Vector3.new(11, 11, 0.6))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = wall
	wall.Material = Enum.Material.ForceField
	wall.Color = color
	wall.Transparency = 0
	wall.Parent = scene()
	local upright = wall.CFrame * CFrame.Angles(math.pi / 2, 0, 0)
	ring(upright, deep(color), 5.5, 0.45, 0.9)
	ring(upright, deep(color), 3, 0.35, 0.5)
	tween(wall, 0.45, { Transparency = 1 }, Enum.EasingStyle.Cubic)
	removeAfter(wall, 0.5)
	crackle(position, color, 6, 6)
end

-- Someone hits the floor: cracks, sparks and a ring where they land
-- wait: how long they may take to land
function CombatEffects.slam(root, color, glow, wait)
	task.spawn(function()
		local began = os.clock()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { root.Parent, scene() }
		params.RespectCanCollide = true
		while os.clock() - began < (wait or 0.35) and root.Parent do
			local ground = workspace:Raycast(root.Position, Vector3.new(0, -5, 0), params)
			if ground then
				local at = ground.Position + Vector3.new(0, 0.15, 0)
				ring(CFrame.new(at), glow, 9, 0.4, 1)
				sparks(at, color, 26, 45, 1.3)
				for i = 1, low() and 3 or 7 do
					local angle = i / 7 * math.pi * 2 + random:NextNumber(-0.3, 0.3)
					bolt(at, at + Vector3.new(math.cos(angle), 0.03, math.sin(angle)) * random:NextNumber(5, 9), glow, 0.35)
				end
				return
			end
			task.wait()
		end
	end)
end

local function orb(name, position, color, size)
	local part = newPart(name, CFrame.new(position), Vector3.one * size)
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = deep(color)
	part.Transparency = 0.15
	part.Parent = scene()
	return part
end

-- The soul bomb growing above Khalil's head
function CombatEffects.charge(root, time, color, glow)
	local bomb = orb("SoulBomb", root.Position + Vector3.new(0, 6, 0), color, 0.5)
	task.spawn(function()
		local began = os.clock()
		while os.clock() - began < time and root.Parent do
			local t = (os.clock() - began) / time
			bomb.Size = Vector3.one * (0.5 + 4.5 * t)
			bomb.CFrame = CFrame.new(root.Position + Vector3.new(0, 5 + t * 1.5, 0))
			if random:NextNumber() < 0.4 then
				crackle(bomb.Position, glow, 1, 2 + 3 * t)
			end
			task.wait()
		end
		bomb:Destroy()
	end)
end

-- One piece of the bomb: swings wide, then homes in
function CombatEffects.missile(root, target, i, time, range, color)
	local from = root.Position + Vector3.new(0, 6, 0)
	local straight = root.Position + root.CFrame.LookVector * range * 0.8
	local spread = root.CFrame.RightVector * (i - 3) * 7 + Vector3.new(0, 5 + i % 2 * 4, 0)
	local part = orb("SoulPiece", from, color, 1.7)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0.6, 0), Vector3.new(0, -0.6, 0)
	a.Parent, b.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(deep(color))
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.LightEmission = 0.4
	trail.Lifetime = 0.25
	trail.FaceCamera = true
	trail.Parent = part
	task.spawn(function()
		local began = os.clock()
		while true do
			local t = math.min(1, (os.clock() - began) / time)
			local goal = target and target.Parent and target.Position or straight
			local middle = (from + goal) / 2 + spread
			part.CFrame = CFrame.new(from:Lerp(middle, t):Lerp(middle:Lerp(goal, t), t))
			if t >= 1 then
				break
			end
			task.wait()
		end
		if not target then
			sparks(part.Position, color, 8, 20, 0.8)
		end
		part.Transparency = 1
		removeAfter(part, 0.3)
	end)
end

----------------------------------------------------------------------
-- Things that stay on while active
----------------------------------------------------------------------
-- Streaks behind both hands (or feet) while attacking
function CombatEffects.addTrails(model, color, glow)
	local trails = {}
	for _, name in ipairs({ "RightHand", "LeftHand", "RightFoot", "LeftFoot" }) do
		local limb = model:FindFirstChild(name)
		if limb then
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Name, b.Name = "SwingTrailA", "SwingTrailB"
			a.Position, b.Position = Vector3.new(0, 0.45, 0), Vector3.new(0, -0.45, 0)
			a.Parent, b.Parent = limb, limb
			local trail = Instance.new("Trail")
			trail.Name = "SwingTrail"
			trail.Attachment0 = a
			trail.Attachment1 = b
			trail.Color = ColorSequence.new(glow, color)
			trail.Transparency = NumberSequence.new(0.25, 1)
			trail.LightEmission = 1
			trail.Lifetime = 0.14
			trail.FaceCamera = true
			trail.Enabled = false
			trail.Parent = limb
			table.insert(trails, trail)
		end
	end
	return trails
end

-- Jeremiah's force field surrounds him; everyone else gets a small shield in front.
function CombatEffects.addShield(model, allAround, color)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local shield = newPart("Shield", root.CFrame, allAround and Vector3.one * 9.5 or Vector3.new(4.6, 5.6, 0.6))
	shield.Shape = Enum.PartType.Ball
	if not allAround then
		shield.Shape = Enum.PartType.Block
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = shield
	end
	shield.Anchored = false
	shield.Massless = true
	shield.Material = Enum.Material.ForceField
	shield.Color = color
	shield.Transparency = 0
	shield.CFrame = root.CFrame * CFrame.new(0, 0, allAround and 0 or -2.4)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = shield
	weld.Parent = shield
	shield.Parent = scene()
	return shield
end

return CombatEffects
