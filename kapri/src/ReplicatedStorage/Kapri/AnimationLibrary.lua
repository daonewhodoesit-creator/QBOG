-- ReplicatedStorage.Kapri.AnimationLibrary (ModuleScript)
-- Turns AnimationData into:
--   * Definitions (priority, length, markers) that client AND server read,
--     so ability timing always matches the animation.
--   * KeyframeSequences (Build) for Studio preview and for uploading.

local AnimationData = require(script.Parent.AnimationData)

local Library = {}

local SHORT = {
	LT = "LowerTorso", UT = "UpperTorso", H = "Head",
	RUA = "RightUpperArm", RLA = "RightLowerArm", RH = "RightHand",
	LUA = "LeftUpperArm", LLA = "LeftLowerArm", LH = "LeftHand",
	RUL = "RightUpperLeg", RLL = "RightLowerLeg", RF = "RightFoot",
	LUL = "LeftUpperLeg", LLL = "LeftLowerLeg", LF = "LeftFoot",
}

-- R15 pose hierarchy (a Pose's children are the parts it drives through joints)
local TREE = {
	HumanoidRootPart = { "LowerTorso" },
	LowerTorso = { "UpperTorso", "LeftUpperLeg", "RightUpperLeg" },
	UpperTorso = { "Head", "LeftUpperArm", "RightUpperArm" },
	LeftUpperArm = { "LeftLowerArm" }, LeftLowerArm = { "LeftHand" },
	RightUpperArm = { "RightLowerArm" }, RightLowerArm = { "RightHand" },
	LeftUpperLeg = { "LeftLowerLeg" }, LeftLowerLeg = { "LeftFoot" },
	RightUpperLeg = { "RightLowerLeg" }, RightLowerLeg = { "RightFoot" },
}

local LOWER_BODY = {
	LowerTorso = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}

local EASING = {
	smooth = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.InOut },
	snap = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.In },
	settle = { Enum.PoseEasingStyle.CubicV2, Enum.PoseEasingDirection.Out },
	linear = { Enum.PoseEasingStyle.Linear, Enum.PoseEasingDirection.In },
	hold = { Enum.PoseEasingStyle.Constant, Enum.PoseEasingDirection.In },
}

local function copy(t)
	local c = {}
	for k, v in pairs(t) do
		c[k] = v
	end
	return c
end

local function toCFrame(v)
	if not v then
		return CFrame.identity
	end
	return CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0)
		* CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0))
end

----------------------------------------------------------------------
-- Resolve every animation once at require time
----------------------------------------------------------------------
Library.Definitions = {}

for name, raw in pairs(AnimationData) do
	if type(raw) == "table" and raw.keyframes then
		local current = copy(AnimationData.STANCE)
		local frames, markers = {}, {}
		for _, kf in ipairs(raw.keyframes) do
			if kf.reset then
				current = copy(AnimationData.STANCE)
			end
			if kf.p then
				for k, v in pairs(kf.p) do
					current[k] = v
				end
			end
			table.insert(frames, { t = kf.t, ease = kf.e or "smooth", pose = copy(current), markers = kf.m or {} })
			for _, m in ipairs(kf.m or {}) do
				table.insert(markers, { name = m, time = kf.t })
			end
		end
		table.sort(markers, function(a, b)
			return a.time < b.time
		end)
		Library.Definitions[name] = {
			name = name,
			priority = Enum.AnimationPriority[raw.priority or "Action"],
			looped = raw.looped == true,
			upperBody = raw.upperBody == true,
			fadeIn = raw.fadeIn or 0.08,
			fadeOut = raw.fadeOut or 0.2,
			length = frames[#frames].t,
			frames = frames,
			markers = markers,
		}
	end
end

function Library.Get(name)
	return Library.Definitions[name]
end

-- Ordered list of { name, time } for an animation.
function Library.GetMarkers(name)
	local def = Library.Definitions[name]
	return def and def.markers or {}
end

----------------------------------------------------------------------
-- Build a KeyframeSequence (client / Studio only)
----------------------------------------------------------------------
local function buildPose(partName, frame, def)
	local pose = Instance.new("Pose")
	pose.Name = partName
	local short
	for s, full in pairs(SHORT) do
		if full == partName then
			short = s
			break
		end
	end
	pose.CFrame = toCFrame(short and frame.pose[short])
	if partName == "HumanoidRootPart" or (def.upperBody and LOWER_BODY[partName]) then
		pose.Weight = 0
	else
		pose.Weight = 1
	end
	local ease = EASING[frame.ease] or EASING.smooth
	pose.EasingStyle = ease[1]
	pose.EasingDirection = ease[2]
	for _, child in ipairs(TREE[partName] or {}) do
		buildPose(child, frame, def).Parent = pose
	end
	return pose
end

function Library.Build(name)
	local def = Library.Definitions[name]
	assert(def, "Unknown Kapri animation: " .. tostring(name))
	local seq = Instance.new("KeyframeSequence")
	seq.Name = name
	seq.Priority = def.priority
	seq.Loop = def.looped
	for _, frame in ipairs(def.frames) do
		local kf = Instance.new("Keyframe")
		kf.Time = frame.t
		buildPose("HumanoidRootPart", frame, def).Parent = kf
		for _, markerName in ipairs(frame.markers) do
			local marker = Instance.new("KeyframeMarker")
			marker.Name = markerName
			kf:AddMarker(marker)
		end
		kf.Parent = seq
	end
	return seq
end

return Library
