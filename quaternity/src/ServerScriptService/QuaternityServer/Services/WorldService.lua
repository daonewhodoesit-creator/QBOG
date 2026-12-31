-- ServerScriptService.QuaternityServer.Services.WorldService (ModuleScript)
-- Owns the map: makes sure one exists and hands out spawn points.

local Players = game:GetService("Players")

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
	for _, point in ipairs(world:WaitForChild("SpawnPoints"):GetChildren()) do
		if point:IsA("SpawnLocation") then
			table.insert(spawnPoints, point)
		end
	end
	assert(#spawnPoints > 0, "QuaternityWorld.SpawnPoints needs at least one SpawnLocation")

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
