-- ServerScriptService.QuaternityServer.Hitbox (ModuleScript)
-- Decides who an attack reaches, using only positions the server knows.
-- A short position history lets hits check where a victim was on the
-- attacker's screen, so fast targets can still be hit on slower connections.

local Hitbox = {}

local HISTORY_SECONDS = 0.5
local BODY_RADIUS = 1.5
local HEIGHT = 7

-- Call every frame for every fighter.
function Hitbox.record(fighter, now)
	local history = fighter.history
	table.insert(history, { time = now, position = fighter.root.Position })
	while history[1].time < now - HISTORY_SECONDS do
		table.remove(history, 1)
	end
end

function Hitbox.positionAt(fighter, time)
	local history = fighter.history
	for i = #history, 1, -1 do
		local sample = history[i]
		if sample.time <= time then
			local later = history[i + 1]
			if not later then
				return fighter.root.Position
			end
			return sample.position:Lerp(later.position, (time - sample.time) / (later.time - sample.time))
		end
	end
	return history[1] and history[1].position or fighter.root.Position
end

local function reaches(move, origin, position)
	if move.Radius then
		return (position - origin.Position).Magnitude <= move.Radius + BODY_RADIUS
	end
	local offset = origin:PointToObjectSpace(position) -- -Z is forward
	return math.abs(offset.X) <= move.Width / 2 + BODY_RADIUS
		and math.abs(offset.Y) <= HEIGHT
		and -offset.Z <= move.Range + BODY_RADIUS
		and -offset.Z >= -BODY_RADIUS
end

-- Is there a clear line between two points, ignoring every fighter?
function Hitbox.isClear(from, to, fighters)
	local models = {}
	for model in pairs(fighters) do
		table.insert(models, model)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = models
	params.RespectCanCollide = true
	return workspace:Raycast(from, to - from, params) == nil
end

-- fighters: { [model] = fighter }. Returns the fighters this move touches.
function Hitbox.find(attacker, move, fighters, time)
	local origin = attacker.root.CFrame
	local found = {}
	for _, victim in pairs(fighters) do
		if victim ~= attacker and victim.humanoid.Health > 0 then
			local position = Hitbox.positionAt(victim, time)
			if reaches(move, origin, position) and Hitbox.isClear(origin.Position, position, fighters) then
				table.insert(found, victim)
			end
		end
	end
	return found
end

return Hitbox
