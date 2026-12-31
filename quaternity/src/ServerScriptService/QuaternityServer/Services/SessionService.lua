-- ServerScriptService.QuaternityServer.Services.SessionService (ModuleScript)
-- One session table per player in the server. Other services keep their
-- per-player data here. State and character choice are copied to attributes on
-- the Player, which replicate to clients and cannot be changed by them.
--
-- States: Menu -> Spawning -> Alive -> Dead -> Spawning -> Alive ...

local Players = game:GetService("Players")

local SessionService = {}
local sessions = {}

local function onPlayerAdded(player)
	if sessions[player] then
		return
	end
	sessions[player] = { player = player, state = "Menu", characterId = nil }
	player:SetAttribute("SpawnState", "Menu")
end

function SessionService.get(player)
	return sessions[player]
end

function SessionService.all()
	return sessions
end

function SessionService.setState(session, state)
	session.state = state
	session.player:SetAttribute("SpawnState", state)
end

function SessionService.setCharacter(session, characterId)
	session.characterId = characterId
	session.player:SetAttribute("CharacterId", characterId)
end

function SessionService.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
end

return SessionService
