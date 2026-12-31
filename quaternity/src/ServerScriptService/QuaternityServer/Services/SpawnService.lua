-- ServerScriptService.QuaternityServer.Services.SpawnService (ModuleScript)
-- Loads characters, applies their stats, and respawns them after death.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Quaternity = ReplicatedStorage.Quaternity
local GameConfig = require(Quaternity.GameConfig)
local Characters = require(Quaternity.Characters)
local SessionService = require(script.Parent.SessionService)
local CombatService = require(script.Parent.CombatService)
local MovementService = require(script.Parent.MovementService)
local WorldService = require(script.Parent.WorldService)

local SpawnService = {}

-- Optional looks: put a HumanoidDescription named after a character in
-- ServerStorage.QuaternityOutfits to dress them. Without one, players keep
-- their own Roblox avatar.
local function getOutfit(characterId)
	local folder = ServerStorage:FindFirstChild("QuaternityOutfits")
	local outfit = folder and folder:FindFirstChild(characterId)
	return outfit and outfit:IsA("HumanoidDescription") and outfit or nil
end

local function loadCharacter(player, characterId)
	local outfit = getOutfit(characterId)
	for attempt = 1, GameConfig.Spawn.LoadAttempts do
		local ok, err = pcall(function()
			if outfit then
				player:LoadCharacterWithHumanoidDescriptionAsync(outfit)
			else
				player:LoadCharacterAsync()
			end
		end)
		if player.Parent ~= Players then
			return nil -- left while loading
		end
		if ok and player.Character then
			return player.Character
		end
		warn(("[Quaternity] spawn attempt %d for %s failed: %s"):format(attempt, player.Name, tostring(err)))
		task.wait(attempt)
	end
	return nil
end

local function onDied(session, character)
	-- Replacing a character also destroys the old one; only a live one can die.
	if session.state ~= "Alive" or session.player.Character ~= character then
		return
	end
	MovementService.untrack(session)
	CombatService.unregister(character)
	SessionService.setState(session, "Dead")
	session.player:SetAttribute("RespawnAt", workspace:GetServerTimeNow() + GameConfig.Spawn.RespawnDelay)
	task.delay(GameConfig.Spawn.RespawnDelay, function()
		-- The player may have switched character (and so respawned) or left.
		if session.state == "Dead" and session.player.Character == character and SessionService.get(session.player) then
			SpawnService.spawn(session)
		end
	end)
end

-- Spawns the session's chosen character. Yields. Returns true on success.
function SpawnService.spawn(session)
	local player = session.player
	local def = Characters.get(session.characterId)
	if not def or session.state == "Spawning" then
		return false
	end
	SessionService.setState(session, "Spawning")
	MovementService.untrack(session)
	if player.Character then
		CombatService.unregister(player.Character)
	end
	player.RespawnLocation = WorldService.pickSpawn()

	local character = loadCharacter(player, def.Id)
	if not SessionService.get(player) then
		return false
	end
	local humanoid = character and character:WaitForChild("Humanoid", 10)
	local root = character and character:WaitForChild("HumanoidRootPart", 10)
	if not (humanoid and root) then
		SessionService.setState(session, "Menu")
		return false
	end

	humanoid.MaxHealth = def.MaxHealth
	humanoid.Health = def.MaxHealth
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = def.Movement.JumpHeight
	humanoid.WalkSpeed = def.Movement.WalkSpeed

	player.ReplicationFocus = nil -- stream the map around the character again
	SessionService.setState(session, "Alive")
	MovementService.track(session, def, root)
	CombatService.register(character, def.Id, session)

	humanoid.Died:Once(function()
		onDied(session, character)
	end)
	root.Destroying:Once(function() -- fell out of the world
		onDied(session, character)
	end)
	return true
end

return SpawnService
