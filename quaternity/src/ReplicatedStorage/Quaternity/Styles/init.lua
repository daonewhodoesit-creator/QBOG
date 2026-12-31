-- ReplicatedStorage.Quaternity.Styles (ModuleScript)
-- Fighting styles, one child ModuleScript per character. The server reads the
-- numbers, the client reads the poses, and both use the same timing.
--
-- Style = { Guard, Block = { Pose, AllAround }, PerfectBlock, Light = {moves}, Launcher, Air = {moves}, Heavy }
--
-- Move fields:
--   Damage      one number, or a list with one per hit
--   Hits        seconds after pressing when each hit lands      Length  seconds before the next action
--   Swings      one { windup pose, strike pose } per hit
--   Range/Width box in front of the attacker, in studs.  Radius: a sphere around them instead
--   Stun        how long a hit leaves the victim helpless
--   Step        { speed, time } lunge      Passes  the lunge goes through the target
--   Seek        aims at someone up to this many studs away. They still get hit if they were moved off line
--   Blink       reappear next to that target: 0 = this side, 180 = behind. Only 0 if they aren't stunned
--   Circle      flies around to this side (degrees) of a pulled-out soul
--   Heavy       breaks through armour, hits harder on screen
--   GuardDamage multiplier against a block      GuardBreak  goes straight through one
--   Armor       light hits don't interrupt this move        Cooldown  seconds (heavies)
--   Missiles    throws this many homing shots at Speed instead of hitting directly
--   Fx          "Telekinesis", "Speed", "Soul" or "Claw": the look of the hits
--   Release     extra damage at full kinetic charge, which this hit uses up. Every hit adds charge
--   Quake       lifts and slams everything within Radius: effects for hits 1 and 2
--   Burst       effect drawn on the last hit: "ring" or "ground"
--
-- What a hit does to the victim. On the move itself these are for the last hit;
-- On = { [hit number] = {...} } sets them for an earlier one (default: held still).
--   Push, Lift  knocked away and up, studs/s, for PushTime seconds. Far: watch where they land
--          KnockDown  they get wake-up protection
--   Hold        { height, seconds } lifted and held in the air
--   Launch      thrown up, and the attacker goes with them
--   Suspend     both stay in the air             Slam    driven into the ground (Follow: attacker too)
--   Run         the attacker carries them off to another part of the map
--   Pin         pressed flat against the ground for a moment
--   Bounce      flung away at this speed into a force field that throws them back
--   Soul        their soul is pulled up out of the body; the attacker flies up after it
--   Warp        { right, up, forward } attacker and victim teleport there together, Gap studs apart
--   Drain       the attacker heals this much

local Poses = require(script.Parent.Poses)

local Styles = {}
local byId, moves = {}, {}

local DEFAULTS = { Range = 7, Width = 6, Stun = 0.5, Push = 8, Lift = 0, GuardDamage = 1 }
local PINNED = { Hold = { 0, 0.3 } }
local FX = { Telekinesis = true, Speed = true, Soul = true, Claw = true }
local PERFECT_BLOCKS = { Freeze = true, Slip = true, Absorb = true, Repel = true }

local function addMove(styleId, key, move)
	move.Id = styleId .. "/" .. key
	for field, value in pairs(DEFAULTS) do
		if move[field] == nil then
			move[field] = value
		end
	end
	move.Damages = type(move.Damage) == "table" and move.Damage or table.create(#move.Hits, move.Damage)
	assert(move.Missiles or #move.Damages == #move.Hits, move.Id .. " needs one damage per hit")
	assert(FX[move.Fx], move.Id .. " has no Fx")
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

-- What hit number index does to the victim
function Styles.effect(move, index)
	if index >= #move.Damages then
		return move
	end
	return move.On and move.On[index] or PINNED
end

-- When missile number i reaches a target this far away
function Styles.missileTime(move, i, distance)
	return 0.12 + i * 0.05 + distance / move.Speed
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
