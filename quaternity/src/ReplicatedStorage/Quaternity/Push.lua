-- ReplicatedStorage.Quaternity.Push (ModuleScript)
-- Moves a body at an exact velocity for a moment. Used for dashes, lunges,
-- knockback and holding fighters in the air. Run it on whoever owns the body's
-- physics: the player's own client, or the server for dummies.

local Push = {}

local FORCE = 1e6 -- far more than a character weighs, so the speed is exact

-- controlHeight = false leaves gravity alone, so the body follows slopes.
function Push.apply(root, name, velocity, duration, controlHeight)
	local old = root:FindFirstChild("Push")
	if old then
		old:Destroy()
	end
	local attachment = root:FindFirstChild("PushAttachment")
	if not attachment then
		attachment = Instance.new("Attachment")
		attachment.Name = "PushAttachment"
		attachment.Parent = root
	end
	local push = Instance.new("LinearVelocity")
	push.Name = "Push"
	push:SetAttribute("Kind", name)
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VectorVelocity = velocity
	push.ForceLimitsEnabled = true
	push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	push.MaxAxesForce = Vector3.new(FORCE, controlHeight and FORCE or 0, FORCE)
	push.Parent = root
	task.delay(duration, function()
		if name ~= "Dash" and push.Parent then -- MovementController ends its own dashes
			local v = root.AssemblyLinearVelocity -- slide to a stop instead of flying on
			root.AssemblyLinearVelocity = Vector3.new(v.X * 0.35, v.Y, v.Z * 0.35)
		end
		push:Destroy()
	end)
	return push
end

return Push
