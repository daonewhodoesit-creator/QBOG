-- ServerScriptService.QuaternityServer (Script)
-- Starts every server service. Order matters: init() runs top to bottom, then
-- start() runs top to bottom once every service is ready.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Players pick a character before they spawn, so SpawnService does the spawning.
Players.CharacterAutoLoads = false

local Quaternity = ReplicatedStorage:WaitForChild("Quaternity")
require(Quaternity.Network).createRemotes()

local START_ORDER = { "WorldService", "SessionService", "MovementService", "CombatService", "SpawnService", "CharacterService", "DummyService" }

local services = {}
for _, name in ipairs(START_ORDER) do
	table.insert(services, require(script.Services[name]))
end
for _, service in ipairs(services) do
	if service.init then
		service.init()
	end
end
for _, service in ipairs(services) do
	if service.start then
		service.start()
	end
end
print("[Quaternity] server ready")
