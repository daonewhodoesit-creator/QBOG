-- ServerScriptService.KapriServer.PowerAura (ModuleScript)
-- Kapri's power builds every time he uses an ability and slowly fades when
-- he stops. It's stored as the character attribute "KapriPower" (0 to 1);
-- every client draws the aura from it (ReplicatedStorage.Kapri.PowerAuraFX).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Kapri"):WaitForChild("Config"))
local P = Config.Power

local PowerAura = {}

local lastCast = {} -- character -> os.clock()

function PowerAura.setup(character)
	character:SetAttribute("KapriPower", 0)
	lastCast[character] = 0
	character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			lastCast[character] = nil
		end
	end)
end

-- Call whenever Kapri uses an ability.
function PowerAura.gain(character, abilityName)
	if not lastCast[character] then
		return
	end
	local amount = P.Gain[abilityName] or P.Gain.Default
	character:SetAttribute("KapriPower", math.min(1, (character:GetAttribute("KapriPower") or 0) + amount))
	lastCast[character] = os.clock()
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	local step = acc
	acc = 0
	local now = os.clock()
	for character, t in pairs(lastCast) do
		local p = character:GetAttribute("KapriPower") or 0
		if p > 0 and now - t > P.DecayDelay then
			character:SetAttribute("KapriPower", math.max(0, p - P.DecayPerSecond * step))
		end
	end
end)

local function hook(player)
	player.CharacterAdded:Connect(PowerAura.setup)
	if player.Character then
		PowerAura.setup(player.Character)
	end
end
Players.PlayerAdded:Connect(hook)
for _, player in ipairs(Players:GetPlayers()) do
	hook(player)
end

return PowerAura
