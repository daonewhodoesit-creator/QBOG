-- ServerScriptService.QuaternityServer.WorldBuilder (ModuleScript)
-- Builds the starter plaza: spawn pads, a shrine for each character and a small
-- movement course. Phase 5 replaces it with the real Central City.
-- The installer runs this once in Studio, so you can edit the result by hand.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Characters = require(ReplicatedStorage:WaitForChild("Quaternity").Characters)

local WorldBuilder = {}

local FLOOR = Color3.fromRGB(84, 84, 100)
local STONE = Color3.fromRGB(112, 112, 130)
local LINE = Color3.fromRGB(205, 205, 220)

local function part(parent, name, size, cframe, color, material, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.Slate
	p.Parent = parent
	return p
end

-- Loose things to throw around. Anything tagged "Liftable" goes up in Kapri's heavy.
function WorldBuilder.addProps(world)
	local props = Instance.new("Folder")
	props.Name = "Props"
	local roll = 0
	local function between(low, high) -- scattered, but the same plaza every time
		roll += 1
		return low + (high - low) * (math.sin(roll * 12.9898) * 43758.5453 % 1)
	end
	for i = 1, 24 do
		-- Four groups, clear of the spawn pads and of the ways between the shrines
		local angle = (i % 4) * math.pi / 2 + between(-0.35, 0.35)
		local radius = i % 8 < 4 and between(15, 20) or between(46, 56)
		local at = CFrame.new(math.cos(angle) * radius, 2, math.sin(angle) * radius) * CFrame.Angles(0, between(0, 6), 0)
		local prop
		if i % 3 == 0 then
			local size = between(2, 3)
			prop = part(props, "Crate", Vector3.one * size, at * CFrame.new(0, size / 2, 0), Color3.fromRGB(128, 94, 62), Enum.Material.WoodPlanks)
		elseif i % 3 == 1 then
			local size = Vector3.new(between(2, 4), between(1.4, 2.4), between(2, 3.4))
			prop = part(props, "Rock", size, at * CFrame.new(0, size.Y / 2 - 0.3, 0) * CFrame.Angles(0.12, 0, 0.1), STONE)
		else
			prop = part(props, "Barrel", Vector3.new(3, 2, 2), at * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
				Color3.fromRGB(92, 98, 112), Enum.Material.Metal)
			prop.Shape = Enum.PartType.Cylinder
		end
		prop:AddTag("Liftable")
	end
	props.Parent = world
end

function WorldBuilder.build()
	local world = Instance.new("Model")
	world.Name = "QuaternityWorld"

	-- Floor: its top surface is at Y = 2, clear of a default Baseplate at Y = 0
	part(world, "Floor", Vector3.new(360, 2, 360), CFrame.new(0, 1, 0), FLOOR)

	local spawns = Instance.new("Folder")
	spawns.Name = "SpawnPoints"
	spawns.Parent = world
	for i = 0, 7 do
		local spin = CFrame.Angles(0, i * math.pi / 4, 0)
		local pad = part(spawns, "Spawn" .. i + 1, Vector3.new(7, 0.4, 7), spin * CFrame.new(0, 2.2, 26), -- faces the centre
			STONE, Enum.Material.Metal, "SpawnLocation")
		pad.Neutral = true
		pad.Duration = 3 -- spawn protection, in seconds
	end

	-- One shrine per character in the plaza's corners
	for i, def in ipairs(Characters.list()) do
		local base = CFrame.Angles(0, (i - 0.5) * math.pi / 2, 0) * CFrame.new(0, 2, -78)
		local glow = def.AuraColor:Lerp(Color3.new(), 0.35) -- neon brightens and shifts colours
		local shrine = Instance.new("Model")
		shrine.Name = def.Id .. "Shrine"
		shrine.Parent = world
		part(shrine, "Step", Vector3.new(30, 1.5, 22), base * CFrame.new(0, 0.75, 0), STONE)
		part(shrine, "Dais", Vector3.new(22, 1.5, 15), base * CFrame.new(0, 2.25, 0), STONE)
		for side = -1, 1, 2 do
			part(shrine, "Pillar", Vector3.new(3, 30, 3), base * CFrame.new(side * 10, 16.5, 0), STONE)
			part(shrine, "Inlay", Vector3.new(0.6, 26, 0.3), base * CFrame.new(side * 10, 16.5, 1.6), glow, Enum.Material.Neon)
		end
		part(shrine, "Lintel", Vector3.new(28, 3, 4), base * CFrame.new(0, 33, 0), STONE)
		local core = part(shrine, "Core", Vector3.new(5, 5, 5), base * CFrame.new(0, 14, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)),
			glow, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = def.AuraColor
		light.Range = 45
		light.Brightness = 2
		light.Parent = core
	end

	-- Sprint lane along +X, marked every 20 studs so speeds are easy to compare
	local course = Instance.new("Model")
	course.Name = "MovementCourse"
	course.Parent = world
	for x = -160, 160, 20 do
		part(course, "LaneMark", Vector3.new(0.6, 0.1, 18), CFrame.new(x, 2.05, 160), LINE, Enum.Material.SmoothPlastic)
	end
	-- Rising steps: each is higher than one jump, so they need a double jump
	for i = 1, 6 do
		part(course, "JumpStep", Vector3.new(16, 2, 16), CFrame.new(-150 + i * 26, 2 + i * 10, -150), STONE)
	end
	-- Gaps: need a dash
	for i = 1, 4 do
		part(course, "DashPlatform", Vector3.new(14, 2, 14), CFrame.new(6 + i * 36, 62, -150), STONE)
	end

	WorldBuilder.addProps(world)
	world.Parent = workspace
	return world
end

return WorldBuilder
