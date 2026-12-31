-- A small stand-in for Roblox, used to run the real game scripts outside Studio.
-- Class names, property names and value types are checked against Roblox's API
-- dump (bundled with Lune), so a typo in a property fails the test. Physics,
-- rendering and replication are NOT simulated.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local db = roblox.getReflectionDatabase()

local Mock = { now = 1000, errors = {}, warnings = {} }

----------------------------------------------------------------------
-- Virtual time
----------------------------------------------------------------------
local queue = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		table.insert(Mock.errors, tostring(err) .. "\n" .. debug.traceback(co))
	end
end
local task = {}
function task.spawn(f, ...)
	local co = type(f) == "thread" and f or coroutine.create(f)
	resume(co, ...)
	return co
end
function task.delay(t, f, ...)
	table.insert(queue, { at = Mock.now + (t or 0), co = coroutine.create(f), args = { ... } })
end
function task.defer(f, ...)
	task.delay(0, f, ...)
end
function task.wait(t)
	local start = Mock.now
	table.insert(queue, { at = start + math.max(t or 0, 1 / 60), co = coroutine.running(), args = {} })
	coroutine.yield()
	return Mock.now - start
end
Mock.task = task

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local function event()
	local e = { handlers = {} }
	function e:Connect(f)
		local c = { f = f }
		function c.Disconnect()
			local i = table.find(e.handlers, c)
			if i then
				table.remove(e.handlers, i)
			end
		end
		table.insert(e.handlers, c)
		return c
	end
	function e:Once(f)
		local c
		c = e:Connect(function(...)
			c:Disconnect()
			f(...)
		end)
		return c
	end
	function e:Fire(...)
		for _, c in table.clone(e.handlers) do
			task.spawn(c.f, ...)
		end
	end
	return e
end

----------------------------------------------------------------------
-- Instances
----------------------------------------------------------------------
local EVENTS = {
	Players = { "PlayerAdded", "PlayerRemoving" },
	Player = { "CharacterAdded", "CharacterRemoving" },
	Humanoid = { "Died" },
	RunService = { "Heartbeat", "RenderStepped", "PreSimulation" },
	UserInputService = { "InputBegan", "InputEnded", "JumpRequest", "WindowFocusReleased" },
	GuiButton = { "Activated" },
	GuiObject = { "InputBegan", "InputEnded" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	UnreliableRemoteEvent = { "OnServerEvent", "OnClientEvent" },
	Instance = { "Destroying", "DescendantAdded" },
}
-- Properties the API dump leaves out because they are never saved to files
local EXTRA = {
	Players = { LocalPlayer = true },
	BasePart = { AssemblyLinearVelocity = true },
	Humanoid = { MoveDirection = true, FloorMaterial = true },
	JointInstance = { Transform = true },
	Motor6D = { Transform = true },
	Camera = { ViewportSize = true },
	RemoteFunction = { OnServerInvoke = true },
	GuiService = { SelectedObject = true },
	ModuleScript = { Path = true },
}
local infoCache = {}
local function info(className)
	if infoCache[className] then
		return infoCache[className]
	end
	local result = { props = {}, events = {}, is = {}, defaults = {} }
	local name = className
	while name do
		local class = db:FindClass(name)
		if not class then
			error("Unknown class " .. name, 0)
		end
		result.is[name] = true
		for prop in class.Properties do
			result.props[prop] = true
		end
		for prop in EXTRA[name] or {} do
			result.props[prop] = true
		end
		for _, e in EVENTS[name] or {} do
			result.events[e] = true
		end
		for prop, value in class.DefaultProperties do
			if result.defaults[prop] == nil then
				result.defaults[prop] = value
			end
		end
		name = class.Superclass
	end
	infoCache[className] = result
	return result
end

local methods = {}
local raw = setmetatable({}, { __mode = "k" })
local meta = {}

local function new(className)
	local self = setmetatable({}, meta)
	raw[self] = {
		class = className, info = info(className), values = { Name = className }, children = {},
		events = {}, attributes = {}, changed = {},
		real = select(2, pcall(roblox.Instance.new, className)),
	}
	return self
end
Mock.new = new

function meta.__index(self, key)
	local r = raw[self]
	if key == "Parent" then
		return r.parent
	elseif key == "ClassName" then
		return r.class
	elseif r.info.events[key] then
		r.events[key] = r.events[key] or event()
		return r.events[key]
	elseif key == "Play" and r.class == "Sound" then
		return function() end
	elseif methods[key] then
		return methods[key]
	elseif r.values[key] ~= nil then
		return r.values[key]
	elseif r.info.props[key] then
		if (r.class == "Part" or r.class == "SpawnLocation") and key == "Position" then
			return r.values.CFrame and r.values.CFrame.Position or roblox.Vector3.zero
		end
		return r.info.defaults[key]
	end
	for _, child in r.children do
		if child.Name == key then
			return child
		end
	end
	error(("%s is not a valid member of %s %q"):format(tostring(key), r.class, r.values.Name), 2)
end

function meta.__newindex(self, key, value)
	local r = raw[self]
	if key == "Parent" then
		if r.destroyed and value then
			error("Parent of a destroyed instance is locked", 2)
		end
		if r.parent then
			local siblings = raw[r.parent].children
			table.remove(siblings, table.find(siblings, self))
		end
		r.parent = value
		if value then
			table.insert(raw[value].children, self)
		end
		return
	end
	if not r.info.props[key] then
		error(("%s is not a valid member of %s %q"):format(tostring(key), r.class, r.values.Name), 2)
	end
	if value ~= nil and not raw[value] and type(value) ~= "function" and type(r.real) == "userdata" then
		local ok, err = pcall(function()
			r.real[key] = value
		end)
		if not ok and not string.find(tostring(err), "not a valid member") and not string.find(tostring(err), "scriptab") then
			error(("%s.%s: %s"):format(r.class, key, tostring(err)), 2)
		end
	end
	if r.values[key] ~= value then
		r.values[key] = value
		if r.changed[key] then
			r.changed[key]:Fire()
		end
	end
end
function meta.__tostring(self)
	return raw[self].values.Name
end

function methods.IsA(self, name)
	return raw[self].info.is[name] == true
end
function methods.GetChildren(self)
	return table.clone(raw[self].children)
end
function methods.FindFirstChild(self, name)
	for _, child in raw[self].children do
		if child.Name == name then
			return child
		end
	end
	return nil
end
function methods.FindFirstChildOfClass(self, name)
	for _, child in raw[self].children do
		if child.ClassName == name then
			return child
		end
	end
	return nil
end
function methods.IsKeyDown(_, code)
	return Mock.keysDown[code.Name] == true
end
Mock.keysDown = {}
function methods.IsGamepadButtonDown()
	return false
end
function methods.GetNetworkPing()
	return Mock.ping or 0
end

function methods.SetStateEnabled() end
function methods.Clone(self)
	local copy = new(raw[self].class)
	for key, value in raw[self].values do
		copy[key] = value
	end
	return copy
end
function methods.ClearAllChildren() end
function methods.RegisterCollisionGroup() end
function methods.CollisionGroupSetCollidable() end
function methods.GetDescendants(self)
	local out = {}
	for _, child in raw[self].children do
		table.insert(out, child)
		for _, deeper in child:GetDescendants() do
			table.insert(out, deeper)
		end
	end
	return out
end
function methods.SetNetworkOwner() end
function methods.TakeDamage(self, amount)
	self.Health = math.max(0, self.Health - amount)
	if self.Health <= 0 and not raw[self].dead then
		raw[self].dead = true
		self.Died:Fire()
	end
end
function methods.MoveTo(self, position)
	Mock.moveTo = { self, position }
end
function methods.PivotTo(self, cframe)
	self.HumanoidRootPart.CFrame = cframe
end
-- Tags
local tags = {}
local function tag(name)
	tags[name] = tags[name] or { list = {}, added = event(), removed = event() }
	return tags[name]
end
function methods.AddTag(self, instance, name)
	if not name then -- Instance:AddTag(name) rather than the service's version
		instance, name = self, instance
	end
	local t = tag(name)
	if not table.find(t.list, instance) then
		table.insert(t.list, instance)
		t.added:Fire(instance)
	end
end
function methods.RemoveTag(_, instance, name)
	local t = tag(name)
	local i = table.find(t.list, instance)
	if i then
		table.remove(t.list, i)
		t.removed:Fire(instance)
	end
end
function methods.GetTagged(_, name)
	local out = {}
	for _, instance in tag(name).list do
		if not raw[instance].destroyed then
			table.insert(out, instance)
		end
	end
	return out
end
function methods.GetInstanceAddedSignal(_, name)
	return tag(name).added
end
function methods.GetInstanceRemovedSignal(_, name)
	return tag(name).removed
end
-- Tests decide where the walls are
Mock.wall = function()
	return nil
end
function methods.Raycast(_, from, direction)
	return Mock.wall(from, direction)
end
function methods.WaitForChild(self, name, timeout)
	local waited = 0
	while not self:FindFirstChild(name) do
		waited += task.wait()
		if waited > (timeout or 30) then
			if not timeout then
				error("Infinite yield on " .. name)
			end
			return nil
		end
	end
	return self:FindFirstChild(name)
end
function methods.Destroy(self)
	if raw[self].destroyed then
		return
	end
	self.Destroying:Fire()
	raw[self].destroyed = true
	for _, child in self:GetChildren() do
		child:Destroy()
	end
	self.Parent = nil
end
function methods.GetAttribute(self, name)
	return raw[self].attributes[name]
end
function methods.SetAttribute(self, name, value)
	if raw[self].attributes[name] ~= value then
		raw[self].attributes[name] = value
		if raw[self].changed["@" .. name] then
			raw[self].changed["@" .. name]:Fire()
		end
	end
end
function methods.GetAttributeChangedSignal(self, name)
	local c = raw[self].changed
	c["@" .. name] = c["@" .. name] or event()
	return c["@" .. name]
end
function methods.GetPropertyChangedSignal(self, name)
	assert(raw[self].info.props[name], "No property " .. name)
	raw[self].changed[name] = raw[self].changed[name] or event()
	return raw[self].changed[name]
end
function methods.GetPlayers(self)
	return self:GetChildren()
end
function methods.Emit(self, count)
	Mock.emitted = (Mock.emitted or 0) + count
end
function methods.IsServer()
	return true
end
function methods.BindToRenderStep(_, _, _, f)
	Mock.renderStep = f
end
function methods.SetCoreGuiEnabled() end
function methods.GetServerTimeNow()
	return Mock.now
end
-- Tests decide what the world looks like
Mock.supported = function()
	return true
end
function methods.GetPartBoundsInBox(_, cframe)
	return Mock.supported(cframe.Position) and { true } or {}
end
function methods.Create(_, instance, _, goal)
	return { Play = function()
		for k, v in goal do
			instance[k] = v
		end
	end }
end
-- Remotes: one client, Mock.localPlayer
Mock.sentToServer = {}
function methods.FireServer(self, ...)
	table.insert(Mock.sentToServer, { ... })
	self.OnServerEvent:Fire(Mock.localPlayer, ...)
end
Mock.sentToClients = {}
function methods.FireClient(self, player, ...)
	table.insert(Mock.sentToClients, { player, ... })
	if player == Mock.localPlayer then
		self.OnClientEvent:Fire(...)
	end
end
function methods.InvokeServer(self, ...)
	return self.OnServerInvoke(Mock.localPlayer, ...)
end

local LIMBS = { "LowerTorso", "UpperTorso", "Head", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm",
	"LeftLowerArm", "LeftHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }
local function newBody(name, cframe)
	local character = new("Model")
	character.Name = name
	local root = new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = cframe
	root.AssemblyLinearVelocity = roblox.Vector3.zero
	root.Parent = character
	for _, limb in LIMBS do
		local part = new("MeshPart")
		part.Name = limb
		part.Parent = character
		local joint = new("Motor6D")
		joint.Transform = roblox.CFrame.new()
		joint.Parent = part
	end
	local humanoid = new("Humanoid")
	humanoid.Health, humanoid.MaxHealth = 100, 100
	humanoid.MoveDirection = roblox.Vector3.zero
	humanoid.FloorMaterial = roblox.Enum.Material.Slate
	humanoid.Parent = character
	return character
end
function methods.CreateHumanoidModelFromDescriptionAsync()
	return newBody("Player", roblox.CFrame.new())
end

Mock.failLoads = 0
function methods.SetAccessories(self, list)
	raw[self].values.accessories = list
end
function methods.LoadCharacterWithHumanoidDescriptionAsync(player, description)
	assert(#raw[description].values.accessories == 2)
	Mock.lastOutfit = description
	player:LoadCharacterAsync()
end
function methods.LoadCharacterAsync(player)
	task.wait(0.1)
	if Mock.failLoads > 0 then
		Mock.failLoads -= 1
		error("simulated load failure")
	end
	if player.Character then
		player.Character:Destroy()
	end
	local character = newBody(player.Name,
		(player.RespawnLocation and player.RespawnLocation.CFrame or roblox.CFrame.new()) * roblox.CFrame.new(0, 3, 0))
	character.Parent = Mock.workspace
	player.Character = character
	player.CharacterAdded:Fire(character)
end

----------------------------------------------------------------------
-- DataModel
----------------------------------------------------------------------
local services = {}
Mock.game = {
	GetService = function(_, name)
		if not services[name] then
			services[name] = new(name)
		end
		return services[name]
	end,
}
local function service(name)
	return Mock.game:GetService(name)
end
Mock.workspace = service("Workspace")
Mock.workspace.Gravity = 196.2
local camera = new("Camera")
camera.ViewportSize = roblox.Vector2.new(1280, 720)
camera.FieldOfView = 70
camera.CFrame = roblox.CFrame.new()
Mock.workspace.CurrentCamera = camera
local uis = service("UserInputService")
uis.KeyboardEnabled = true
uis.PreferredInput = roblox.Enum.PreferredInput.KeyboardAndMouse

function Mock.addPlayer(name)
	local player = new("Player")
	player.Name = name
	local gui = new("PlayerGui")
	gui.Parent = player
	player.Parent = service("Players")
	service("Players").PlayerAdded:Fire(player)
	return player
end
function Mock.removePlayer(player)
	service("Players").PlayerRemoving:Fire(player)
	player.Parent = nil
end

----------------------------------------------------------------------
-- Scripts: load src/ the way Rojo would, and run it
----------------------------------------------------------------------
local function loadFolder(path, name, parent)
	local initClass, initPath = "Folder", nil
	for file, class in { ["init.lua"] = "ModuleScript", ["init.server.lua"] = "Script", ["init.client.lua"] = "LocalScript" } do
		if fs.isFile(path .. "/" .. file) then
			initClass, initPath = class, path .. "/" .. file
		end
	end
	local node = new(initClass)
	node.Name = name
	raw[node].path = initPath
	raw[node].source = initPath and fs.readFile(initPath) -- read now: fs calls yield, which would confuse virtual time
	for _, entry in fs.readDir(path) do
		local full = path .. "/" .. entry
		if fs.isDir(full) then
			loadFolder(full, entry, node)
		elseif not string.match(entry, "^init%.") then
			local module = new("ModuleScript")
			module.Name = string.gsub(entry, "%.lua$", "")
			raw[module].path = full
			raw[module].source = fs.readFile(full)
			module.Parent = node
		end
	end
	node.Parent = parent
	return node
end

local caches = { server = {}, client = {} }
local run
local function requireFor(side)
	return function(module)
		assert(raw[module] and module:IsA("ModuleScript"), "require needs a ModuleScript, got " .. tostring(module))
		local cache = caches[side]
		if cache[module] == "loading" then
			error("Circular require of " .. module.Name)
		end
		if cache[module] == nil then
			cache[module] = "loading"
			local result = run(module, side)
			assert(result ~= nil, module.Name .. " must return a value")
			cache[module] = result
		end
		return cache[module]
	end
end
function run(node, side)
	local env = {
		game = Mock.game, workspace = Mock.workspace, script = node, task = task,
		require = requireFor(side),
		Instance = { new = new },
		Enum = roblox.Enum,
		os = setmetatable({ clock = function()
			return Mock.now
		end }, { __index = os }),
		warn = function(...)
			table.insert(Mock.warnings, table.concat({ ... }, " "))
		end,
		print = function() end,
		TweenInfo = { new = function(...)
			return { ... }
		end },
		OverlapParams = { new = function()
			return {}
		end },
		RaycastParams = { new = function()
			return {}
		end },
		Random = { new = function()
			return {
				NextNumber = function(_, a, b)
					return (a or 0) + ((b or 1) - (a or 0)) * math.random()
				end,
				NextInteger = function(_, a, b)
					return math.random(a, b)
				end,
				NextUnitVector = function()
					return roblox.Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5 + 1e-4).Unit
				end,
			}
		end },
	}
	for _, t in { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "NumberRange", "NumberSequence",
		"NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint" } do
		env[t] = roblox[t]
	end
	local fn = luau.load(raw[node].source, {
		debugName = raw[node].path,
		environment = setmetatable(env, { __index = getfenv() }),
	})
	return fn()
end

function Mock.load()
	local base = "src/"
	loadFolder(base .. "ReplicatedStorage/Quaternity", "Quaternity", service("ReplicatedStorage"))
	Mock.server = loadFolder(base .. "ServerScriptService/QuaternityServer", "QuaternityServer", service("ServerScriptService"))
	Mock.client = loadFolder(base .. "StarterPlayerScripts/QuaternityClient", "QuaternityClient", service("StarterPlayer"))
end
function Mock.start(node, side)
	task.spawn(run, node, side)
end
function Mock.require(side, node)
	return requireFor(side)(node)
end

-- Advance time in 60 Hz frames. onFrame(dt) stands in for physics.
function Mock.step(seconds, onFrame)
	local dt = 1 / 60
	for _ = 1, math.ceil(seconds / dt - 1e-6) do
		Mock.now += dt
		local due = {}
		for i = #queue, 1, -1 do
			if queue[i].at <= Mock.now then
				table.insert(due, 1, table.remove(queue, i))
			end
		end
		for _, item in due do
			resume(item.co, table.unpack(item.args))
		end
		if onFrame then
			onFrame(dt)
		end
		service("RunService").PreSimulation:Fire(dt)
		service("RunService").Heartbeat:Fire(dt)
		service("RunService").RenderStepped:Fire(dt)
		if Mock.renderStep then
			Mock.renderStep(dt)
		end
	end
end

-- For the UI preview tool
function Mock.dump(instance)
	local r = raw[instance]
	local out = { class = r.class, props = {}, children = {} }
	for prop, value in r.values do
		if type(value) == "userdata" or typeof(value) ~= "table" then
			out.props[prop] = tostring(value)
		end
	end
	for i, child in r.children do
		out.children[i] = Mock.dump(child)
	end
	return out
end

return Mock
