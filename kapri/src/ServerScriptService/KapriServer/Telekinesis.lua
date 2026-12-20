-- ServerScriptService.KapriServer.Telekinesis (ModuleScript)
-- Physical control of bodies: suspend, move, release, throw.
-- Uses AlignPosition so held targets drift and settle instead of snapping.

local HitService = require(script.Parent.HitService)

local Telekinesis = {}

local Hold = {}
Hold.__index = Hold

-- Suspends model at position. Returns a Hold handle (or nil).
function Telekinesis.hold(model, position, responsiveness)
	local root = HitService.getRoot(model)
	local hum = HitService.getHumanoid(model)
	if not (root and hum) then
		return nil
	end
	Telekinesis.releaseAll(model) -- one hold per body
	hum.PlatformStand = true
	model:SetAttribute("KapriHeld", true)
	pcall(function()
		root:SetNetworkOwner(nil) -- server simulates the body while Kapri holds it
	end)

	local att = Instance.new("Attachment")
	att.Name = "KapriTKAttachment"
	att.Parent = root

	local align = Instance.new("AlignPosition")
	align.Name = "KapriTKAlign"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Position = position
	align.MaxForce = 1e7
	align.MaxVelocity = math.huge
	align.Responsiveness = responsiveness or 30
	align.Parent = root

	local spin = Instance.new("AngularVelocity")
	spin.Name = "KapriTKSpin"
	spin.Attachment0 = att
	spin.MaxTorque = 4e4
	spin.AngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2
	spin.RelativeTo = Enum.ActuatorRelativeTo.World
	spin.Parent = root

	return setmetatable({ model = model, root = root, hum = hum, att = att, align = align, spin = spin, alive = true }, Hold)
end

function Hold:moveTo(position, responsiveness)
	if self.alive and self.align.Parent then
		self.align.Position = position
		if responsiveness then
			self.align.Responsiveness = responsiveness
		end
	end
end

-- Stops the tumble and turns the body to face `point` (e.g. held up by the throat).
function Hold:face(point)
	if not (self.alive and self.att.Parent) then
		return
	end
	self.spin.MaxTorque = 0
	local orient = self.root:FindFirstChild("KapriTKOrient")
	if not orient then
		orient = Instance.new("AlignOrientation")
		orient.Name = "KapriTKOrient"
		orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
		orient.Attachment0 = self.att
		orient.MaxTorque = 1e6
		orient.Responsiveness = 25
		orient.Parent = self.root
		self.orient = orient
	end
	local pos = self.root.Position
	orient.CFrame = CFrame.lookAt(pos, Vector3.new(point.X, pos.Y, point.Z))
end

function Hold:position()
	return self.root.Position
end

-- Lets go. Optional velocity throws the body; ragdoll = seconds limp afterwards.
function Hold:release(velocity, ragdoll)
	if not self.alive then
		return
	end
	self.alive = false
	self.att:Destroy()
	self.align:Destroy()
	self.spin:Destroy()
	if self.orient then
		self.orient:Destroy()
	end
	self.model:SetAttribute("KapriHeld", nil)
	if self.model.Parent then
		HitService.knockback(self.model, velocity or Vector3.zero, ragdoll or 0.5)
		-- keep the server simulating the flight; handing ownership back mid-air
		-- makes the new owner restart the body from a standstill
		local root = self.root
		task.delay(ragdoll or 0.5, function()
			if root.Parent and not root:FindFirstChild("KapriTKAlign") then
				pcall(function()
					root:SetNetworkOwnershipAuto()
				end)
			end
		end)
	end
end

function Telekinesis.releaseAll(model)
	local root = HitService.getRoot(model)
	if not root then
		return
	end
	for _, name in ipairs({ "KapriTKAttachment", "KapriTKAlign", "KapriTKSpin", "KapriTKOrient" }) do
		local obj = root:FindFirstChild(name)
		if obj then
			obj:Destroy()
		end
	end
	model:SetAttribute("KapriHeld", nil)
end

return Telekinesis
