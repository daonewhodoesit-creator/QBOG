-- ReplicatedStorage.Kapri.AnimationController (ModuleScript, used by the client)
-- Owns Kapri's AnimationTracks. One "action slot": starting a new attack
-- fades out the previous one, so tracks never fight each other.
-- Knows nothing about damage or hitboxes.

local KeyframeSequenceProvider = game:GetService("KeyframeSequenceProvider")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local Library = require(script.Parent.AnimationLibrary)

local Controller = {}
Controller.__index = Controller

local registeredIds = {} -- name -> temp id, so we only register once per session

local function resolveId(name)
	local id = Config.AnimationIds[name]
	if id and id ~= "" then
		return id
	end
	if registeredIds[name] then
		return registeredIds[name]
	end
	if not RunService:IsStudio() then
		warn(("[Kapri] No uploaded AnimationId for %s. Set Config.AnimationIds.%s before publishing."):format(name, name))
		return nil
	end
	-- Studio preview: build the KeyframeSequence and register a temporary id.
	local ok, result = pcall(function()
		return KeyframeSequenceProvider:RegisterKeyframeSequence(Library.Build(name))
	end)
	if not ok then
		warn("[Kapri] Could not register animation", name, result)
		return nil
	end
	registeredIds[name] = result
	return result
end

function Controller.new(character)
	local humanoid = character:WaitForChild("Humanoid")
	local animator = humanoid:WaitForChild("Animator")
	local self = setmetatable({
		character = character,
		animator = animator,
		tracks = {},
		current = nil,
		currentName = nil,
	}, Controller)
	-- Preload every track so the first press never stutters.
	for name in pairs(Library.Definitions) do
		self:GetTrack(name)
	end
	return self
end

function Controller:GetTrack(name)
	local track = self.tracks[name]
	if track then
		return track
	end
	local def = Library.Get(name)
	local id = def and resolveId(name)
	if not id then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = id
	track = self.animator:LoadAnimation(animation)
	track.Priority = def.priority
	track.Looped = def.looped
	self.tracks[name] = track
	return track
end

-- Plays an action animation. Returns the track (or nil).
function Controller:Play(name, speed)
	local def = Library.Get(name)
	local track = self:GetTrack(name)
	if not (def and track) then
		return nil
	end
	if self.current and self.current ~= track and self.current.IsPlaying then
		-- blend out the old action over the new one's fade-in
		self.current:Stop(def.fadeIn)
	end
	track:Play(def.fadeIn, 1, speed or 1)
	self.current = track
	self.currentName = name
	return track
end

function Controller:Stop(name)
	local track = self.tracks[name]
	local def = Library.Get(name)
	if track and track.IsPlaying then
		track:Stop(def and def.fadeOut or 0.2)
	end
	if self.current == track then
		self.current, self.currentName = nil, nil
	end
end

function Controller:StopAll(fade)
	for _, track in pairs(self.tracks) do
		if track.IsPlaying then
			track:Stop(fade or 0.15)
		end
	end
	self.current, self.currentName = nil, nil
end

-- Calls fn(markerName) every time a marker fires on this animation.
function Controller:OnMarker(name, markerName, fn)
	local track = self:GetTrack(name)
	if track then
		return track:GetMarkerReachedSignal(markerName):Connect(function()
			fn(markerName)
		end)
	end
end

return Controller
