-- ReplicatedStorage.Quaternity.Blink (ModuleScript)
-- Works out where someone reappears when they teleport or streak around a target.
-- The client uses it for the local player, the server for dummies and perfect blocks.

local Blink = {}

local DISTANCE = 4

-- direction: flat unit vector from the target towards the arrival point.
-- Returns a CFrame facing the target, or nil if a wall is in the way.
function Blink.place(root, target, direction, height)
	local from = target.Position
	local to = from + direction * DISTANCE
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent, target.Parent }
	params.RespectCanCollide = true
	if workspace:Raycast(from, to - from, params) then
		return nil
	end
	to = Vector3.new(to.X, height or to.Y, to.Z)
	return CFrame.lookAt(to, to - direction)
end

-- angle: 0 lands on the side you came from, 180 on the far side.
function Blink.around(root, target, angle, inAir)
	local offset = (root.Position - target.Position) * Vector3.new(1, 0, 1)
	local direction = offset.Magnitude > 0.1 and offset.Unit or -target.CFrame.LookVector
	direction = CFrame.Angles(0, math.rad(angle), 0) * direction
	-- On the ground, stay on your feet even if the target is held in the air
	local keepHeight = not inAir and math.abs(root.Position.Y - target.Position.Y) < 10
	return Blink.place(root, target, direction, keepHeight and root.Position.Y or nil)
end

return Blink
