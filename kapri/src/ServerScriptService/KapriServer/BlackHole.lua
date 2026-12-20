-- ServerScriptService.KapriServer.BlackHole (ModuleScript)
-- A black hole Kapri can hold, grow, move and collapse. Built on the server so
-- every player sees the same one: a pitch-black core, a violet event-horizon
-- shell, two spinning accretion rings and purple matter being sucked inward.

local RunService = game:GetService("RunService")

local BlackHole = {}
BlackHole.__index = BlackHole

local VIOLET = Color3.fromRGB(150, 60, 255)
local DEEP = Color3.fromRGB(70, 0, 140)
local WHITE = Color3.fromRGB(235, 220, 255)

local folder = workspace:FindFirstChild("KapriBlackHoles")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "KapriBlackHoles"
	folder.Parent = workspace
end

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

-- size = diameter of the black core in studs
function BlackHole.new(position, size)
	local self = setmetatable({}, BlackHole)
	self.size = size or 1
	self.position = position
	self.spin = 0
	local model = Instance.new("Model")
	model.Name = "KapriBlackHole"
	self.model = model
	self.core = part({ Name = "Core", Shape = Enum.PartType.Ball, Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic, Reflectance = 0 })
	self.horizon = part({ Name = "Horizon", Shape = Enum.PartType.Ball, Color = DEEP, Material = Enum.Material.ForceField, Transparency = 0 })
	self.haze = part({ Name = "Haze", Shape = Enum.PartType.Ball, Color = Color3.fromRGB(30, 0, 60), Material = Enum.Material.SmoothPlastic, Transparency = 0.55 })
	self.ringA = part({ Name = "RingA", Size = Vector3.one * 0.1, Transparency = 1 })
	self.ringB = part({ Name = "RingB", Size = Vector3.one * 0.1, Transparency = 1 })
	self.beamsA = self:_makeRing(self.ringA, VIOLET, DEEP)
	self.beamsB = self:_makeRing(self.ringB, WHITE, VIOLET)
	for _, p in ipairs({ self.haze, self.ringA, self.ringB, self.horizon, self.core }) do
		p.Parent = model
	end
	-- matter spiralling in
	local pull = Instance.new("ParticleEmitter")
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.Color = ColorSequence.new(VIOLET, DEEP)
	pull.LightEmission = 0.6
	pull.LightInfluence = 0
	pull.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pull.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pull.Speed = NumberRange.new(6, 10)
	pull.Lifetime = NumberRange.new(0.35, 0.5)
	pull.RotSpeed = NumberRange.new(-200, 200)
	pull.Rate = 60
	pull.Parent = self.haze -- emits from the haze sphere's surface, inward
	self.pull = pull
	local light = Instance.new("PointLight")
	light.Color = VIOLET
	light.Brightness = 2
	light.Parent = self.core
	self.light = light
	model.Parent = folder
	self:_layout()
	self.conn = RunService.Heartbeat:Connect(function(dt)
		self.spin += dt * 4
		self:_layout()
	end)
	return self
end

-- A thin glowing ring in the holder part's XZ plane, drawn as two curved
-- Beams (each a Bezier half circle). Returns the parts to resize later.
function BlackHole:_makeRing(holder, c0, c1)
	local ring = { holder = holder, beams = {}, atts = {} }
	for i = 1, 2 do
		local a0 = Instance.new("Attachment")
		local a1 = Instance.new("Attachment")
		a0.Parent, a1.Parent = holder, holder
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.FaceCamera = true
		beam.Segments = 24
		beam.LightEmission = 0.7
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(c0, c1)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
		beam.Parent = holder
		ring.beams[i] = beam
		ring.atts[i] = { a0, a1 }
	end
	return ring
end

local function sizeRing(ring, radius, width)
	-- attachment X axis = ring-local +Z, so the curve bulges sideways in the plane
	local axis = CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.yAxis)
	local k = radius * 4 / 3
	for i, pair in ipairs(ring.atts) do
		pair[1].CFrame = CFrame.new(-radius, 0, 0) * axis
		pair[2].CFrame = CFrame.new(radius, 0, 0) * axis
		local sign = i == 1 and 1 or -1
		ring.beams[i].CurveSize0 = k * sign
		ring.beams[i].CurveSize1 = -k * sign
		ring.beams[i].Width0 = width
		ring.beams[i].Width1 = width
	end
end

function BlackHole:_layout()
	local s = self.size
	local cf = CFrame.new(self.position)
	self.core.Size = Vector3.one * s
	self.core.CFrame = cf
	self.horizon.Size = Vector3.one * s * 1.25
	self.horizon.CFrame = cf
	self.haze.Size = Vector3.one * s * 1.7
	self.haze.CFrame = cf
	-- two tilted accretion rings spinning in opposite directions
	self.ringA.CFrame = cf * CFrame.Angles(math.rad(70), 0, 0) * CFrame.Angles(0, self.spin, 0)
	self.ringB.CFrame = cf * CFrame.Angles(math.rad(-40), 0, math.rad(30)) * CFrame.Angles(0, -self.spin * 1.4, 0)
	if self.ringSize ~= s then
		self.ringSize = s
		sizeRing(self.beamsA, s * 1.15, 0.12 + s * 0.05)
		sizeRing(self.beamsB, s * 0.9, 0.08 + s * 0.03)
	end
	self.light.Range = 6 + s * 3
	self.pull.Speed = NumberRange.new(s * 1.8, s * 2.4)
	self.pull.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + s * 0.1), NumberSequenceKeypoint.new(1, 0) })
end

function BlackHole:setPosition(position)
	self.position = position
	self:_layout()
end

function BlackHole:setSize(size)
	self.size = size
	self:_layout()
end

-- Grow (or shrink) smoothly over t seconds. Non-blocking.
function BlackHole:growTo(size, t)
	local from, start = self.size, os.clock()
	local token = {}
	self.growToken = token
	task.spawn(function()
		while self.growToken == token and self.model.Parent do
			local k = math.clamp((os.clock() - start) / t, 0, 1)
			self.size = from + (size - from) * (1 - (1 - k) ^ 2)
			if k >= 1 then
				break
			end
			task.wait()
		end
	end)
end

-- Implodes into nothing. Returns after `t` seconds; the caller fires the blast.
function BlackHole:collapse(t)
	t = t or 0.15
	self.growToken = nil
	local from, start = self.size, os.clock()
	while os.clock() - start < t do
		self.size = from * (1 - (os.clock() - start) / t) + 0.05
		task.wait()
	end
	self:destroy()
end

function BlackHole:destroy()
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	self.pull.Enabled = false
	self.model:Destroy()
end

return BlackHole
