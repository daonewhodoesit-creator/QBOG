-- ReplicatedStorage.Quaternity.Network (ModuleScript)
-- The one list of every remote in the game. The server creates them, everyone
-- else asks for them by name. To add a remote, add a line to DEFINITIONS.

local RunService = game:GetService("RunService")

local DEFINITIONS = {
	-- client -> server (characterId: string) returns (ok: boolean, reason: string?)
	SelectCharacter = "RemoteFunction",
	-- client -> server (kind: "Dash" | "AirJump" | "Land")
	MoveAction = "RemoteEvent",
	-- client -> server ("Light" | "Heavy", inAir, launch, target model or nil) or ("Block", on)
	CombatAction = "RemoteEvent",
	-- server -> client ("Swing" | "Hit" | "Push" | "Blink" | "Field" | "Warp" | "Run" | "Missiles"), see CombatController
	CombatEvent = "RemoteEvent",
	-- server -> client (kind, player). Cosmetic only, so it may be dropped under load.
	MoveEffect = "UnreliableRemoteEvent",
}

local Network = {}

function Network.createRemotes()
	assert(RunService:IsServer(), "Network.createRemotes is server only")
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for name, className in pairs(DEFINITIONS) do
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = script.Parent
end

function Network.get(name)
	assert(DEFINITIONS[name], "Unknown remote: " .. tostring(name))
	return script.Parent:WaitForChild("Remotes"):WaitForChild(name)
end

return Network
