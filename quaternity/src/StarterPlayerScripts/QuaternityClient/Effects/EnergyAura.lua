-- StarterPlayerScripts.QuaternityClient.Effects.EnergyAura (ModuleScript)
-- Lightning that surges up and around something: a fighter or a shrine gem.
-- Each bolt is a chain of Beams (a thin bright core inside a wide soft glow)
-- that jumps to a new jagged shape several times a second. No uploads needed.

local EnergyAura = {}
EnergyAura.__index = EnergyAura

local random = Random.new()

-- shape: { Bolts, Segments, Radius, Bottom, Top, Core, Glow, Range }
--   Core/Glow = line widths, Range = how far away (studs) it is still drawn
EnergyAura.FIGHTER = { Bolts = 5, Segments = 8, Radius = 2.1, Bottom = -2.9, Top = 2.8, Core = 0.09, Glow = 0.32, Range = 120 }
EnergyAura.GEM = { Bolts = 7, Segments = 8, Radius = 5.6, Bottom = -5.5, Top = 5.5, Core = 0.22, Glow = 0.8, Range = 260 }

-- part: what it surrounds. Bolts always rise straight up, even if the part is tilted.
function EnergyAura.new(part, auraColor, glowColor, shape)
	local self = setmetatable({
		part = part,
		shape = shape,
		upright = shape == EnergyAura.GEM and part.CFrame.Rotation:Inverse() or CFrame.new(),
		bolts = {},
		shown = nil,
	}, EnergyAura)

	local folder = Instance.new("Folder")
	folder.Name = "EnergyAura"
	self.folder = folder
	for _ = 1, shape.Bolts do
		local bolt = { points = {}, cores = {}, glows = {}, age = 0, life = 0, on = true }
		for i = 1, shape.Segments + 1 do
			local point = Instance.new("Attachment")
			point.Name = "AuraBolt"
			point.Parent = part
			bolt.points[i] = point
		end
		for i = 1, shape.Segments do
			local function beam(name, color, width, emission)
				local b = Instance.new("Beam")
				b.Name = name
				b.Attachment0 = bolt.points[i]
				b.Attachment1 = bolt.points[i + 1]
				b.Color = ColorSequence.new(color)
				b.LightEmission = emission
				b.LightInfluence = 0
				b.FaceCamera = true
				b.Segments = 1
				b.Width0 = width
				b.Width1 = width
				b.Parent = folder
				return b
			end
			bolt.cores[i] = beam("Core", glowColor:Lerp(auraColor, 0.25), shape.Core, 1)
			bolt.glows[i] = beam("Glow", auraColor, shape.Glow, 0.6)
		end
		table.insert(self.bolts, bolt)
	end
	folder.Parent = part
	return self
end

-- A new jagged path that climbs while it winds part of the way around
local function strike(self, bolt, calm)
	local shape = self.shape
	local height = shape.Top - shape.Bottom
	local from = shape.Bottom + random:NextNumber(0, height * 0.45)
	local to = math.min(shape.Top, from + height * random:NextNumber(0.4, 0.8))
	local angle = random:NextNumber(0, math.pi * 2)
	local turn = random:NextNumber(0.5, 1.2) * math.pi * (random:NextInteger(0, 1) * 2 - 1)
	local strength = random:NextNumber(0.6, 1.25)
	for i, point in ipairs(bolt.points) do
		local t = (i - 1) / shape.Segments
		local a = angle + turn * t + random:NextNumber(-0.22, 0.22)
		local r = shape.Radius * random:NextNumber(0.72, 1.15)
		local y = from + (to - from) * t + random:NextNumber(-0.07, 0.07) * height
		point.Position = self.upright * Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
	end
	for i, core in ipairs(bolt.cores) do
		local glow = bolt.glows[i]
		-- Thin at both ends of the bolt
		local w0 = strength * math.sin(math.pi * math.clamp((i - 1) / shape.Segments, 0.06, 0.94))
		local w1 = strength * math.sin(math.pi * math.clamp(i / shape.Segments, 0.06, 0.94))
		core.Width0, core.Width1 = shape.Core * w0, shape.Core * w1
		glow.Width0, glow.Width1 = shape.Glow * w0, shape.Glow * w1
	end
	bolt.age = 0
	bolt.life = random:NextNumber(0.07, 0.18) * (calm and 4 or 1)
end

-- Call every frame. low: fewer bolts and no glow. calm: no fast flicker.
function EnergyAura:update(dt, low, calm)
	local camera = workspace.CurrentCamera
	local visible = camera ~= nil and (camera.CFrame.Position - self.part.Position).Magnitude < self.shape.Range
	local state = visible and (low and "low" or "full") or "off"
	if state ~= self.shown then
		self.shown = state
		for index, bolt in ipairs(self.bolts) do
			bolt.on = visible and (not low or index <= 2)
			bolt.age, bolt.life = 0, 0
			for i, core in ipairs(bolt.cores) do
				core.Enabled = bolt.on
				bolt.glows[i].Enabled = bolt.on and not low
			end
		end
	end
	if not visible then
		return
	end
	for _, bolt in ipairs(self.bolts) do
		if bolt.on then
			bolt.age += dt
			if bolt.age >= bolt.life then
				strike(self, bolt, calm)
			end
			local fade = (bolt.age / bolt.life) ^ 2
			local core = NumberSequence.new(fade)
			local glow = NumberSequence.new(0.6 + 0.4 * fade)
			for i, beam in ipairs(bolt.cores) do
				beam.Transparency = core
				bolt.glows[i].Transparency = glow
			end
		end
	end
end

return EnergyAura
