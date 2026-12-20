-- ServerScriptService.KapriServer.Blink (ModuleScript)
-- Kapri's teleport movement: safe destinations, vanish/appear, hiding the
-- body for long blinks and short midair hovers.

local Blink = {}

local Effects -- set by init: function(kind, ...) broadcasts an effect

function Blink.init(fireEffect)
	Effects = fireEffect
end

local function rayParams(character)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { character }
	for _, name in ipairs({ "KapriFX", "KapriFX_Local", "KapriDebris" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	params.FilterDescendantsInstances = ignore
	return params
end

-- Height of HumanoidRootPart's centre above the floor when standing.
function Blink.rootHeight(character)
	local hum = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	return (hum and hum.HipHeight or 2) + (root and root.Size.Y / 2 or 1)
end

-- Snaps a point onto the ground below it (if there is ground nearby).
function Blink.toGround(character, pos)
	local hit = workspace:Raycast(pos + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), rayParams(character))
	if hit then
		return Vector3.new(pos.X, hit.Position.Y + Blink.rootHeight(character), pos.Z)
	end
	return pos
end

-- Stops the teleport short of walls.
function Blink.clampPath(character, from, to)
	local dir = to - from
	if dir.Magnitude < 0.1 then
		return to
	end
	-- only walls stop a blink; Kapri passes straight through bodies
	local params = rayParams(character)
	for _ = 1, 8 do
		local hit = workspace:Raycast(from, dir, params)
		if not hit then
			return to
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			params:AddToFilter(model)
		else
			return hit.Position - dir.Unit * 2
		end
	end
	return to
end

-- CFrame standing at pos and facing lookAt (flattened).
function Blink.facing(pos, lookAt)
	local flat = Vector3.new(lookAt.X, pos.Y, lookAt.Z)
	if (flat - pos).Magnitude < 0.05 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, flat)
end

local hidden = {}

function Blink.hide(character)
	if hidden[character] then
		return
	end
	local saved = {}
	for _, d in ipairs(character:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name ~= "HumanoidRootPart" then
			saved[d] = d.Transparency
			d.Transparency = 1
		end
	end
	hidden[character] = saved
end

function Blink.show(character)
	local saved = hidden[character]
	if not saved then
		return
	end
	hidden[character] = nil
	for obj, t in pairs(saved) do
		if obj.Parent then
			obj.Transparency = t
		end
	end
end

function Blink.vanish(character, hide)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	Effects("Vanish", character, root.CFrame)
	if hide then
		Blink.hide(character)
	end
end

function Blink.appear(character, cf)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	character:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	Blink.show(character)
	Effects("Appear", cf.Position)
end

-- Vanish + appear in one call (for single blinks with no pause).
function Blink.to(character, cf)
	Blink.vanish(character, false)
	Blink.appear(character, cf)
end

-- Keeps Kapri floating at pos for a moment (midair strikes).
function Blink.hover(character, pos, duration, responsiveness)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "KapriHover"
	att.Parent = root
	local align = Instance.new("AlignPosition")
	align.Name = "KapriHover"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Position = pos
	align.MaxForce = 1e6
	align.Responsiveness = responsiveness or 60
	align.Parent = root
	task.delay(duration, function()
		att:Destroy()
		align:Destroy()
	end)
	return align
end

return Blink
