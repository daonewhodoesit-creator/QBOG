-- ServerScriptService.KapriTrainingDummies (Script)
-- Test targets for Kapri. Three still dummies plus one "Sparring Dummy"
-- that walks up and punches, so you can test Barrier (V).
-- The HUD's "Reset Dummies" button (or P) respawns them all in front of you.
-- Delete this script when you have real enemies.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local HitService = require(ServerScriptService:WaitForChild("KapriServer"):WaitForChild("HitService"))
local Remotes = game:GetService("ReplicatedStorage"):WaitForChild("Kapri"):WaitForChild("Remotes")
local EffectRemote = Remotes:WaitForChild("Effect")
local ResetRemote = Remotes:FindFirstChild("ResetDummies")
if not ResetRemote then
	ResetRemote = Instance.new("RemoteEvent")
	ResetRemote.Name = "ResetDummies"
	ResetRemote.Parent = Remotes
end

local folder = workspace:FindFirstChild("KapriEnemies") or Instance.new("Folder")
folder.Name = "KapriEnemies"
folder.Parent = workspace

-- offset = where the dummy stands relative to the player on a reset (studs; -Z is in front)
local SPOTS = {
	{ name = "Dummy A", pos = Vector3.new(-12, 5, -30), offset = Vector3.new(-10, 0, -16), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Dummy B", pos = Vector3.new(0, 5, -36), offset = Vector3.new(0, 0, -22), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Dummy C", pos = Vector3.new(12, 5, -30), offset = Vector3.new(10, 0, -16), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Sparring Dummy", pos = Vector3.new(0, 5, -18), offset = Vector3.new(0, 0, -10), color = Color3.fromRGB(170, 60, 60), sparring = true },
}

local function makeDummy(spot)
	local desc = Instance.new("HumanoidDescription")
	for _, prop in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do
		desc[prop] = spot.color
	end
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		warn("[Kapri] couldn't build dummy:", model)
		return nil
	end
	model.Name = spot.name
	local hum = model:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth = 400
	hum.Health = 400
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
	model:PivotTo(CFrame.lookAt(spot.pos, Vector3.new(spot.facing.X, spot.pos.Y, spot.facing.Z)))
	model.Parent = folder
	return model
end

local function sparringBrain(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	hum.WalkSpeed = 10
	while model.Parent and hum.Health > 0 do
		task.wait(0.25)
		if hum.PlatformStand or model:GetAttribute("KapriHeld") then
			continue
		end
		-- nearest player
		local best, bestDist
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			if HitService.isAlive(char) then
				local d = (HitService.getRoot(char).Position - root.Position).Magnitude
				if d < 40 and (not bestDist or d < bestDist) then
					best, bestDist = char, d
				end
			end
		end
		if best then
			local target = HitService.getRoot(best).Position
			if bestDist > 5 then
				hum:MoveTo(target)
			else
				hum:MoveTo(root.Position)
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(target.X, root.Position.Y, target.Z))
				EffectRemote:FireAllClients("Telegraph", model) -- red flash: a punch is coming
				task.wait(0.45)
				if HitService.isAlive(best) and not hum.PlatformStand and (HitService.getRoot(best).Position - root.Position).Magnitude < 7 then
					local dir = (HitService.getRoot(best).Position - root.Position) * Vector3.new(1, 0, 1)
					HitService.damage(model, best, 6, { kind = "Punch" })
					if dir.Magnitude > 0 then
						EffectRemote:FireAllClients("Impact", HitService.getRoot(best).Position, 0.5)
					end
				end
				task.wait(1.6)
			end
		end
	end
end

local current = {} -- spot -> its live dummy

local function spawn(spot)
	local old = current[spot]
	current[spot] = nil
	if old then
		old:Destroy()
	end
	local model = makeDummy(spot)
	if not model then
		return
	end
	current[spot] = model
	if spot.sparring then
		task.spawn(sparringBrain, model)
	end
	model:FindFirstChildOfClass("Humanoid").Died:Connect(function()
		task.wait(3)
		if current[spot] == model then -- not already replaced by a reset
			spawn(spot)
		end
	end)
end

for _, spot in ipairs(SPOTS) do
	spot.facing = Vector3.zero
	task.spawn(spawn, spot)
end

-- Reset: every dummy comes back, full health, lined up in front of the player
ResetRemote.OnServerEvent:Connect(function(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 1e-3 and look.Unit or Vector3.new(0, 0, -1)
	local basis = CFrame.lookAt(root.Position, root.Position + look)
	-- stand them on the ground under the player
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, folder }
	for _, spot in ipairs(SPOTS) do
		local p = basis:PointToWorldSpace(spot.offset)
		local ground = workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -200, 0), params)
		spot.pos = (ground and ground.Position or Vector3.new(p.X, root.Position.Y - 3, p.Z)) + Vector3.new(0, 3.5, 0)
		spot.facing = root.Position
		task.spawn(spawn, spot)
	end
end)
