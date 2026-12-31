-- ReplicatedStorage.Quaternity.Styles (ModuleScript)
-- Fighting styles, one child ModuleScript per character. The server reads the
-- numbers, the client reads the poses, and both use the same timing.
--
-- Style = { Guard, Block = { Pose, AllAround }, PerfectBlock, Light = {moves}, Launcher, Air = {moves}, Heavy }
-- Move fields (all optional except Damage, Hits, Length and Swings):
--   Damage      per hit            Hits      seconds after pressing when each hit lands
--   Length      seconds before the next action
--   Range/Width box in front of the attacker, in studs.  Radius: a sphere around them instead
--   Stun        how long a hit leaves the victim helpless
--   Push, Lift  knockback away and up, in studs/s
--   Step        { speed, time } lunge     Swings  one { windup pose, strike pose } per hit
--   Heavy       breaks through armour, hits harder on screen
--   GuardDamage multiplier against a block      GuardBreak  goes straight through one
--   Armor       light hits don't interrupt this move
--   Launch      throws the victim up and carries the attacker after them
--   Suspend     holds both in the air    Slam  drives the victim into the ground
--   KnockDown   the victim gets wake-up protection   Blink  attacker reappears behind the victim
--   Cooldown    seconds (heavies)        Burst  effect drawn when it lands: "ring", "sphere" or "ground"

local Poses = require(script.Parent.Poses)

local Styles = {}
local byId, moves = {}, {}

local DEFAULTS = { Range = 7, Width = 6, Stun = 0.5, Push = 8, Lift = 0, GuardDamage = 1 }
local PERFECT_BLOCKS = { Freeze = true, Slip = true, Absorb = true, Repel = true }

local function addMove(styleId, key, move)
	move.Id = styleId .. "/" .. key
	for field, value in pairs(DEFAULTS) do
		if move[field] == nil then
			move[field] = value
		end
	end
	assert(#move.Swings == #move.Hits, move.Id .. " needs one swing per hit")
	assert(move.Hits[#move.Hits] < move.Length, move.Id .. " ends before its last hit")
	for _, swing in ipairs(move.Swings) do
		assert(Poses[swing[1]] and Poses[swing[2]], move.Id .. " uses an unknown pose")
	end
	moves[move.Id] = move
end

for _, module in ipairs(script:GetChildren()) do
	local style = require(module)
	style.Id = module.Name
	assert(Poses[style.Block.Pose], style.Id .. " has no block pose")
	assert(PERFECT_BLOCKS[style.PerfectBlock], style.Id .. " has no perfect block")
	for i, move in ipairs(style.Light) do
		addMove(style.Id, "Light" .. i, move)
	end
	for i, move in ipairs(style.Air) do
		addMove(style.Id, "Air" .. i, move)
	end
	addMove(style.Id, "Launcher", style.Launcher)
	addMove(style.Id, "Heavy", style.Heavy)
	byId[style.Id] = style
end

function Styles.get(id)
	return byId[id]
end

function Styles.move(moveId)
	return moves[moveId]
end

-- Which light attack comes next. index is the last one used (0 = none).
-- Returns move, new index. Server and client both call this, so they agree.
function Styles.nextLight(style, index, inAir, launch)
	local chain = inAir and style.Air or style.Light
	index = index < #chain and index + 1 or 1
	if not inAir and launch and index == #chain then
		return style.Launcher, index
	end
	return chain[index], index
end

return Styles
