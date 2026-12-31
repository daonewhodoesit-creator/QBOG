-- ReplicatedStorage.Quaternity.Characters (ModuleScript)
-- Registry of playable characters. Each child ModuleScript is one character.
-- The server and client both read it, so stats never have to be sent.

local Characters = {}

local MOVEMENT_FIELDS = {
	"WalkSpeed", "SprintSpeed", "Acceleration", "JumpHeight", "AirJumps",
	"DashSpeed", "DashTime", "DashCooldown", "AirDashes",
}

local byId = {}
local ordered = {}

for _, module in ipairs(script:GetChildren()) do
	if module:IsA("ModuleScript") then
		local def = require(module)
		def.Id = module.Name
		assert(type(def.Order) == "number" and type(def.MaxHealth) == "number", def.Id .. " needs Order and MaxHealth")
		for _, field in ipairs(MOVEMENT_FIELDS) do
			assert(type(def.Movement[field]) == "number", def.Id .. ".Movement is missing " .. field)
		end
		byId[def.Id] = def
		table.insert(ordered, def)
	end
end
table.sort(ordered, function(a, b)
	return a.Order < b.Order
end)

function Characters.get(id)
	return byId[id]
end

function Characters.list()
	return ordered
end

return Characters
