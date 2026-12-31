-- StarterPlayerScripts.QuaternityClient.Effects.Sounds (ModuleScript)
-- Combat sounds built from the ones that ship with Roblox, pitched and layered.
-- To use your own, replace an id in SOUNDS; nothing else has to change.


local Sounds = {}

local BUILT_IN = "rbxasset://sounds/"
-- name -> layers of { file or asset id, volume, speed }
local SOUNDS = {
	Swing = { { BUILT_IN .. "swoosh.wav", 0.35, 1.5 } },
	HeavySwing = { { BUILT_IN .. "swordlunge.wav", 0.4, 0.75 } },
	Hit = { { BUILT_IN .. "hit.wav", 0.5, 1.25 } },
	HeavyHit = { { BUILT_IN .. "hit.wav", 0.7, 0.8 }, { BUILT_IN .. "bass.wav", 0.5, 1.2 } },
	Block = { { BUILT_IN .. "collide.wav", 0.5, 1.5 } },
	Perfect = { { BUILT_IN .. "unsheath.wav", 0.6, 1.6 }, { BUILT_IN .. "electronicpingshort.wav", 0.35, 1.3 } },
	GuardBreak = { { BUILT_IN .. "glassbreak.wav", 0.6, 0.9 }, { BUILT_IN .. "bass.wav", 0.4, 1 } },
	Dodge = { { BUILT_IN .. "swoosh.wav", 0.3, 2 } },
	Blink = { { BUILT_IN .. "swordslash.wav", 0.3, 1.8 } },
	Quake = { { BUILT_IN .. "impact_explosion_03.mp3", 0.9, 0.6 }, { BUILT_IN .. "bass.wav", 0.8, 0.6 } },
	Burst = { { BUILT_IN .. "impact_explosion_03.mp3", 0.4, 1.3 } },
}

local host
local lastPlayed = {}

function Sounds.play(name, position)
	-- One hit on several people shouldn't be several times as loud
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < 0.03 then
		return
	end
	lastPlayed[name] = now
	if not host then
		host = Instance.new("Part")
		host.Name = "QuaternitySounds"
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.Transparency = 1
		host.Size = Vector3.one
		host.Parent = workspace
	end
	local point = Instance.new("Attachment")
	point.Position = position -- the host stays at the origin, so this is a world position
	point.Parent = host
	for _, layer in ipairs(SOUNDS[name]) do
		local sound = Instance.new("Sound")
		sound.SoundId = layer[1]
		sound.Volume = layer[2]
		sound.PlaybackSpeed = layer[3] * (0.94 + math.random() * 0.12)
		sound.RollOffMinDistance = 12
		sound.RollOffMaxDistance = 160
		sound.Parent = point
		sound:Play()
	end
	task.delay(3, function()
		point:Destroy()
	end)
end

return Sounds
