-- ServerScriptService.QuaternityServer.Services.CharacterService (ModuleScript)
-- Handles "I want to play as X" requests.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quaternity = ReplicatedStorage.Quaternity
local GameConfig = require(Quaternity.GameConfig)
local Characters = require(Quaternity.Characters)
local Network = require(Quaternity.Network)
local RateLimiter = require(script.Parent.Parent.RateLimiter)
local SessionService = require(script.Parent.SessionService)
local SpawnService = require(script.Parent.SpawnService)

local CharacterService = {}
local requests = RateLimiter.new()

local function selectCharacter(player, characterId)
	if not requests:try(player, 0.5) then
		return false, "Too fast, try again."
	end
	local session = SessionService.get(player)
	if not session or type(characterId) ~= "string" or not Characters.get(characterId) then
		return false, "That character doesn't exist."
	end
	if session.state == "Spawning" then
		return false, "Still spawning."
	end
	if session.state ~= "Menu" then
		if session.characterId == characterId then
			return false, "You are already playing this character."
		end
		local wait = GameConfig.Spawn.SwitchCooldown - (os.clock() - session.lastSwitch)
		if wait > 0 then
			return false, ("You can switch again in %d seconds."):format(math.ceil(wait))
		end
	end

	SessionService.setCharacter(session, characterId)
	if not SpawnService.spawn(session) then
		SessionService.setCharacter(session, nil)
		return false, "Spawning failed, please try again."
	end
	session.lastSwitch = os.clock()
	return true
end

function CharacterService.start()
	Network.get("SelectCharacter").OnServerInvoke = selectCharacter
end

return CharacterService
