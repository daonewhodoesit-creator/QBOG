-- ServerScriptService.KapriServer.HitService (ModuleScript)
-- Hit detection and damage ONLY. No animation code lives here.
-- Abilities ask "who is in this area?" and "deal this damage";
-- defenses (barrier, counter) plug in through DefenseHandlers.

local HitService = {}

-- function(defenderModel, attackerModel, info) -> true to cancel the hit
HitService.DefenseHandlers = {}

function HitService.getHumanoid(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

function HitService.getRoot(model)
	return model and model:FindFirstChild("HumanoidRootPart")
end

function HitService.isAlive(model)
	local hum = HitService.getHumanoid(model)
	return hum ~= nil and hum.Health > 0 and HitService.getRoot(model) ~= nil
end

local function modelFromPart(part)
	local model = part:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	return model
end

-- Every living character model within radius of pos.
function HitService.queryRadius(pos, radius, exclude)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude or {}
	local found, list = {}, {}
	for _, part in ipairs(workspace:GetPartBoundsInRadius(pos, radius, params)) do
		local model = modelFromPart(part)
		if model and not found[model] and HitService.isAlive(model) then
			found[model] = true
			table.insert(list, model)
		end
	end
	table.sort(list, function(a, b)
		return (HitService.getRoot(a).Position - pos).Magnitude < (HitService.getRoot(b).Position - pos).Magnitude
	end)
	return list
end

-- Living models inside a cone in front of origin.
function HitService.queryCone(origin, dir, range, halfAngleDeg, exclude)
	local out = {}
	local cosLimit = math.cos(math.rad(halfAngleDeg))
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	flatDir = flatDir.Magnitude > 0 and flatDir.Unit or Vector3.zAxis
	for _, model in ipairs(HitService.queryRadius(origin, range, exclude)) do
		local offset = HitService.getRoot(model).Position - origin
		local flat = Vector3.new(offset.X, 0, offset.Z)
		if flat.Magnitude < 2 or flat.Unit:Dot(flatDir) >= cosLimit then
			table.insert(out, model)
		end
	end
	return out
end

-- Deals damage. info = { knockback = Vector3?, ragdoll = seconds?, kind = string? }
-- Returns true if the hit landed (not blocked or countered).
function HitService.damage(attacker, target, amount, info)
	info = info or {}
	if not HitService.isAlive(target) then
		return false
	end
	for _, handler in ipairs(HitService.DefenseHandlers) do
		local ok, cancelled = pcall(handler, target, attacker, info)
		if ok and cancelled then
			return false
		elseif not ok then
			warn("[Kapri] defense handler error:", cancelled)
		end
	end
	local hum = HitService.getHumanoid(target)
	hum:TakeDamage(amount)
	if info.knockback then
		HitService.knockback(target, info.knockback, info.ragdoll or 0.6)
	end
	return true
end

-- Throws a body. Ragdoll = how long it stays limp (PlatformStand).
function HitService.knockback(target, velocity, ragdoll)
	local hum = HitService.getHumanoid(target)
	local root = HitService.getRoot(target)
	if not (hum and root) then
		return
	end
	hum.PlatformStand = true
	root.AssemblyLinearVelocity = velocity
	root.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
	local token = (target:GetAttribute("KapriRagdollToken") or 0) + 1
	target:SetAttribute("KapriRagdollToken", token)
	task.delay(ragdoll or 0.6, function()
		if target.Parent and target:GetAttribute("KapriRagdollToken") == token and not target:GetAttribute("KapriHeld") then
			hum.PlatformStand = false
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

return HitService
