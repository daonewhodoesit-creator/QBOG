-- ServerScriptService.QuaternityServer.Services.WorldService (ModuleScript)
-- Owns the map: makes sure one exists and hands out spawn points.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Characters = require(ReplicatedStorage.Quaternity.Characters)
local WorldBuilder = require(script.Parent.Parent.WorldBuilder)

local WorldService = {}
local spawnPoints = {}

-- The spawn point furthest from every living player.
function WorldService.pickSpawn()
	local best, bestDistance
	for _, point in ipairs(spawnPoints) do
		local nearest = math.huge
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				nearest = math.min(nearest, (root.Position - point.Position).Magnitude)
			end
		end
		if not best or nearest > bestDistance then
			best, bestDistance = point, nearest
		end
	end
	return best
end

function WorldService.init()
	local world = workspace:FindFirstChild("QuaternityWorld") or WorldBuilder.build()
	if not world:FindFirstChild("Props") then
		WorldBuilder.addProps(world) -- plazas built before props existed
	end
	for _, point in ipairs(world:WaitForChild("SpawnPoints"):GetChildren()) do
		if point:IsA("SpawnLocation") then
			table.insert(spawnPoints, point)
		end
	end
	assert(#spawnPoints > 0, "QuaternityWorld.SpawnPoints needs at least one SpawnLocation")

	-- Clients surround every tagged gem with that character's energy
	for _, def in ipairs(Characters.list()) do
		local shrine = world:FindFirstChild(def.Id .. "Shrine")
		local gem = shrine and shrine:FindFirstChild("Core")
		if gem then
			gem:SetAttribute("CharacterId", def.Id)
			CollectionService:AddTag(gem, "Gem")
		end
	end

	-- Players in the menu have no character, so stream the plaza to them instead.
	local function focusOnPlaza(player)
		player.ReplicationFocus = spawnPoints[1]
	end
	Players.PlayerAdded:Connect(focusOnPlaza)
	for _, player in ipairs(Players:GetPlayers()) do
		focusOnPlaza(player)
	end
end

return WorldService
