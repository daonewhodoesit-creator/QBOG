-- ServerScriptService.KapriTrainingDummies (Script)
-- Test targets for Kapri. Three still dummies plus one "Sparring Dummy"
-- that walks up and punches, so you can test Counter (F) and Barrier (B).
-- Delete this script when you have real enemies.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local HitService = require(ServerScriptService:WaitForChild("KapriServer"):WaitForChild("HitService"))
local EffectRemote = game:GetService("ReplicatedStorage"):WaitForChild("Kapri"):WaitForChild("Remotes"):WaitForChild("Effect")

local folder = workspace:FindFirstChild("KapriEnemies") or Instance.new("Folder")
folder.Name = "KapriEnemies"
folder.Parent = workspace

local SPOTS = {
	{ name = "Dummy A", pos = Vector3.new(-12, 5, -30), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Dummy B", pos = Vector3.new(0, 5, -36), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Dummy C", pos = Vector3.new(12, 5, -30), color = Color3.fromRGB(120, 120, 130) },
	{ name = "Sparring Dummy", pos = Vector3.new(0, 5, -18), color = Color3.fromRGB(170, 60, 60), sparring = true },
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
	model:PivotTo(CFrame.lookAt(spot.pos, Vector3.new(0, spot.pos.Y, 0)))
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

local function spawnLoop(spot)
	while true do
		local model = makeDummy(spot)
		if not model then
			return
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if spot.sparring then
			task.spawn(sparringBrain, model)
		end
		hum.Died:Wait()
		task.wait(3)
		model:Destroy()
	end
end

for _, spot in ipairs(SPOTS) do
	task.spawn(spawnLoop, spot)
end
