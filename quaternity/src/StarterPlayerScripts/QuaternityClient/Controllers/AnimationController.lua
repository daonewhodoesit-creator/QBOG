-- StarterPlayerScripts.QuaternityClient.Controllers.AnimationController (ModuleScript)
-- Plays the hand-made poses in Quaternity.Poses on every nearby fighter, on top
-- of Roblox's normal walk and idle animations. It writes each joint after the
-- Animator has run, so no animation has to be uploaded.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Quaternity = ReplicatedStorage:WaitForChild("Quaternity")
local Poses = require(Quaternity:WaitForChild("Poses"))
local Styles = require(Quaternity:WaitForChild("Styles"))

local AnimationController = {}

local RANGE = 160 -- further fighters keep only their normal animations
local HIT_STOP = 0.06
local STRIKE_LEAD = 0.035 -- strikes start this long before the hit lands
local RATE = { Wind = 45, Strike = 60, React = 40, Guard = 22, Release = 12 } -- higher = snappier

-- Pose code -> the body part its joint is stored in
local PARTS = {
	LT = "LowerTorso", UT = "UpperTorso", H = "Head",
	RUA = "RightUpperArm", RLA = "RightLowerArm", RH = "RightHand",
	LUA = "LeftUpperArm", LLA = "LeftLowerArm", LH = "LeftHand",
	RUL = "RightUpperLeg", RLL = "RightLowerLeg", RF = "RightFoot",
	LUL = "LeftUpperLeg", LLL = "LeftLowerLeg", LF = "LeftFoot",
}

-- Poses as joint offsets, worked out once
local frames = {}
for name, pose in pairs(Poses) do
	local out = {}
	for code, v in pairs(pose) do
		out[code] = CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0) * CFrame.Angles(math.rad(v[1]), math.rad(v[2]), math.rad(v[3]))
	end
	frames[name] = out
end

local rigs = {} -- model -> rig

local function findJoints(model)
	local joints = {}
	for code, partName in pairs(PARTS) do
		local part = model:FindFirstChild(partName)
		-- Newer avatars use AnimationConstraints, older ones Motor6Ds; both have Transform
		local joint = part and (part:FindFirstChildOfClass("AnimationConstraint") or part:FindFirstChildOfClass("Motor6D"))
		if joint then
			joints[code] = joint
		end
	end
	return joints
end

local function getRig(model)
	local rig = rigs[model]
	if not rig then
		rig = { root = model:FindFirstChild("HumanoidRootPart"), joints = nil, state = {}, clock = 0, hurtSide = false }
		rigs[model] = rig
	end
	return rig
end

-- keys: { { time, pose name, rate }, ... }. After duration the body goes back to normal.
local function play(model, keys, duration, move)
	local rig = getRig(model)
	rig.track = { keys = keys, duration = duration, move = move }
	rig.clock = 0
end

----------------------------------------------------------------------
-- What other controllers call
----------------------------------------------------------------------
function AnimationController.swing(model, move)
	local keys = {}
	local from = 0
	for i, hitTime in ipairs(move.Hits) do
		table.insert(keys, { from, move.Swings[i][1], RATE.Wind })
		table.insert(keys, { math.max(from + 0.03, hitTime - STRIKE_LEAD), move.Swings[i][2], RATE.Strike })
		from = hitTime + 0.03
	end
	play(model, keys, math.max(move.Hits[#move.Hits] + 0.12, move.Length * 0.85), move)
end

-- kind: "Hurt", "Launched" or "Broken"
function AnimationController.react(model, kind, duration)
	local pose = kind
	if kind == "Hurt" then
		local rig = getRig(model)
		rig.hurtSide = not rig.hurtSide
		pose = rig.hurtSide and "HurtR" or "HurtL"
	end
	play(model, { { 0, pose, RATE.React } }, duration)
end

function AnimationController.cancel(model)
	local rig = rigs[model]
	if rig then
		rig.track = nil
	end
end

-- The move this fighter is in the middle of, if any
function AnimationController.currentMove(model)
	local rig = rigs[model]
	return rig and rig.track and rig.track.move
end

-- A tiny freeze on impact sells the weight of a hit
function AnimationController.hitStop(model)
	getRig(model).frozenUntil = os.clock() + HIT_STOP
end

-- The local player's guard goes up at once instead of waiting for the server
function AnimationController.predictBlock(model, on)
	getRig(model).predictedBlock = on
end

----------------------------------------------------------------------
-- Every frame, after Roblox's Animator
----------------------------------------------------------------------
local function targetPose(model, rig, dt)
	local track = rig.track
	if track then
		if os.clock() >= (rig.frozenUntil or 0) then
			rig.clock += dt
		end
		if rig.clock < track.duration then
			local current = track.keys[1]
			for _, key in ipairs(track.keys) do
				if rig.clock >= key[1] then
					current = key
				end
			end
			return frames[current[2]], current[3]
		end
		rig.track = nil
	end
	local blocking = rig.predictedBlock
	if blocking == nil then
		blocking = model:GetAttribute("Blocking")
	end
	local style = blocking and Styles.get(model:GetAttribute("Style"))
	if style then
		return frames[style.Block.Pose], RATE.Guard
	end
	return nil, RATE.Release
end

local function updateRig(model, rig, dt)
	local pose, rate = targetPose(model, rig, dt)
	if not pose and next(rig.state) == nil then
		return
	end
	rig.joints = rig.joints or findJoints(model)
	local blend = 1 - math.exp(-dt * rate)
	local release = 1 - math.exp(-dt * RATE.Release)
	for code, joint in pairs(rig.joints) do
		local goal = pose and pose[code]
		local state = rig.state[code]
		if goal then
			if state then
				state.frame = state.frame:Lerp(goal, blend)
				state.weight += (1 - state.weight) * blend
			else
				state = { frame = goal, weight = blend }
				rig.state[code] = state
			end
		elseif state then
			state.weight -= state.weight * release
			if state.weight < 0.01 then
				rig.state[code] = nil
				state = nil
			end
		end
		if state then
			joint.Transform = joint.Transform:Lerp(state.frame, state.weight)
		end
	end
end

function AnimationController.start()
	CollectionService:GetInstanceRemovedSignal("Fighter"):Connect(function(model)
		rigs[model] = nil
	end)
	RunService.PreSimulation:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		for _, model in ipairs(CollectionService:GetTagged("Fighter")) do
			local rig = getRig(model)
			rig.root = rig.root or model:FindFirstChild("HumanoidRootPart")
			if rig.root and (rig.root.Position - camera.CFrame.Position).Magnitude < RANGE then
				updateRig(model, rig, dt)
			end
		end
	end)
end

return AnimationController
