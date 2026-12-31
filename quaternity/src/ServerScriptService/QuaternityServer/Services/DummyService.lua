-- ServerScriptService.QuaternityServer.Services.DummyService (ModuleScript)
-- Training dummies in the middle of the plaza: one stands still, one always
-- blocks, and one fights back. They use the same combat rules as players.

local Players = game:GetService("Players")

local CombatService = require(script.Parent.CombatService)

local DummyService = {}

local RESPAWN_TIME = 3
local LEASH = 24 -- the sparring dummy ignores anyone further than this from its spot
local DUMMIES = {
	{ name = "Training Dummy", style = "Khalil", position = Vector3.new(-10, 5, 0), health = 200, color = Color3.fromRGB(150, 150, 165) },
	{ name = "Blocking Dummy", style = "Jeremiah", position = Vector3.new(0, 5, 0), health = 200, color = Color3.fromRGB(90, 120, 190), blocks = true },
	{ name = "Sparring Dummy", style = "Amani", position = Vector3.new(10, 5, 0), health = 200, color = Color3.fromRGB(190, 80, 70), fights = true },
}

local function build(spec)
	local description = Instance.new("HumanoidDescription")
	for _, limb in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do
		description[limb] = spec.color
	end
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	model.Name = spec.name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.MaxHealth = spec.health
	humanoid.Health = spec.health
	humanoid.WalkSpeed = 12
	humanoid.BreakJointsOnDeath = true
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) -- the poses show knockdowns
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	model:PivotTo(CFrame.new(spec.position))
	model.Parent = workspace
	model.HumanoidRootPart:SetNetworkOwner(nil) -- the server moves it, never a nearby player
	return model, humanoid
end

local function nearestPlayer(position)
	local best, bestDistance
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and player:GetAttribute("SpawnState") == "Alive" then
			local distance = (root.Position - position).Magnitude
			if not best or distance < bestDistance then
				best, bestDistance = root, distance
			end
		end
	end
	return best, bestDistance
end

local function face(root, target)
	local goal = Vector3.new(target.X, root.Position.Y, target.Z)
	if (goal - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, goal)
	end
end

local function think(spec, fighter)
	local root, humanoid = fighter.root, fighter.humanoid
	if fighter.stunnedUntil > os.clock() then
		return
	end
	if spec.blocks then
		local target = nearestPlayer(root.Position)
		if target then
			face(root, target.Position)
		end
		CombatService.setBlocking(fighter, true)
	elseif spec.fights then
		local target = nearestPlayer(spec.position)
		if target and (target.Position - spec.position).Magnitude < LEASH then
			if (target.Position - root.Position).Magnitude > 6 then
				humanoid:MoveTo(target.Position)
			else
				face(root, target.Position)
				CombatService.attack(fighter, "Light", false, false)
				if fighter.chainIndex >= 3 then
					fighter.restUntil = os.clock() + 1.4 -- an opening to hit back
				end
			end
		elseif (root.Position - spec.position).Magnitude > 3 then
			humanoid:MoveTo(spec.position)
		end
	end
end

local function run(spec)
	while true do
		local ok, model, humanoid = pcall(build, spec)
		if not ok then
			warn("[Quaternity] could not build " .. spec.name .. ": " .. tostring(model))
			task.wait(10)
			continue
		end
		local fighter = CombatService.register(model, spec.style, nil)
		while humanoid.Health > 0 and model.Parent do
			if os.clock() >= (fighter.restUntil or 0) then
				think(spec, fighter)
			end
			task.wait(0.15)
		end
		CombatService.unregister(model)
		task.wait(RESPAWN_TIME)
		model:Destroy()
	end
end

function DummyService.start()
	for _, spec in ipairs(DUMMIES) do
		task.spawn(run, spec)
	end
end

return DummyService
