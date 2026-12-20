-- StarterPlayer.StarterPlayerScripts.KapriClient (LocalScript)
-- Input -> animation (instantly, for responsiveness) -> request to server.
-- Also plays every effect the server broadcasts, and shows a keybind HUD.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Kapri = ReplicatedStorage:WaitForChild("Kapri")
local Config = require(Kapri:WaitForChild("Config"))
local Library = require(Kapri:WaitForChild("AnimationLibrary"))
local AnimationController = require(Kapri:WaitForChild("AnimationController"))
local Effects = require(Kapri:WaitForChild("Effects"))
require(Kapri:WaitForChild("PowerAuraFX")).start()
local Remotes = Kapri:WaitForChild("Remotes")
local AbilityRemote = Remotes:WaitForChild("Ability")
local EffectRemote = Remotes:WaitForChild("Effect")

local player = Players.LocalPlayer
local controller, character, humanoid
local busyUntil = 0
local cooldowns = {}
local barrierOn = false
local voidOn = false -- holding B

----------------------------------------------------------------------
-- Character
----------------------------------------------------------------------
local function onCharacter(char)
	character = char
	humanoid = char:WaitForChild("Humanoid")
	controller = AnimationController.new(char)
	busyUntil, barrierOn, voidOn = 0, false, false
end
if player.Character then
	task.spawn(onCharacter, player.Character)
end
player.CharacterAdded:Connect(onCharacter)

----------------------------------------------------------------------
-- Aim: what's under the mouse
----------------------------------------------------------------------
local function aimInfo()
	local cam = workspace.CurrentCamera
	local m = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, workspace:FindFirstChild("KapriFX_Local") }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	local pos = hit and hit.Position or (ray.Origin + ray.Direction * 500)
	local target
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			target = model
		end
	end
	return pos, target
end

local function moveDirection()
	if humanoid.MoveDirection.Magnitude > 0.1 then
		return humanoid.MoveDirection
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z)
end

----------------------------------------------------------------------
-- Casting
----------------------------------------------------------------------
local function cast(abilityName)
	if not (controller and humanoid and humanoid.Health > 0) or barrierOn or voidOn then
		return
	end
	if abilityName == "TeleportDash" and humanoid.FloorMaterial == Enum.Material.Air then
		abilityName = "AirTeleport"
	end
	local cfg = Config.Abilities[abilityName]
	local now = os.clock()
	if not cfg or now < busyUntil or now < (cooldowns[abilityName] or 0) then
		return
	end
	local def = Library.Get(cfg.anim)
	local aim, target = aimInfo()
	cooldowns[abilityName] = now + cfg.cooldown
	busyUntil = now + (cfg.lockTime or (def and def.length) or 0.5)
	controller:Play(cfg.anim)
	AbilityRemote:FireServer(abilityName, aim, target, moveDirection())
end

local function setBarrier(on)
	if not (controller and humanoid and humanoid.Health > 0) then
		return
	end
	if on then
		local now = os.clock()
		if barrierOn or now < busyUntil or now < (cooldowns.TKBarrier or 0) then
			return
		end
		barrierOn = true
		controller:Play("BarrierHold")
		AbilityRemote:FireServer("TKBarrier", nil, nil, true)
	elseif barrierOn then
		barrierOn = false
		controller:Stop("BarrierHold")
		cooldowns.TKBarrier = os.clock() + Config.Abilities.TKBarrier.cooldown
		AbilityRemote:FireServer("TKBarrier", nil, nil, false)
	end
end

-- Hold B: a black hole grows over Kapri's head. Let go: it flies at the target.
local function setVoid(on)
	if not (controller and humanoid and humanoid.Health > 0) then
		return
	end
	local cfg = Config.Abilities.VoidCharge
	if on then
		local now = os.clock()
		if voidOn or barrierOn or now < busyUntil or now < (cooldowns.VoidCharge or 0) then
			return
		end
		voidOn = true
		controller:Play(cfg.anim)
		AbilityRemote:FireServer("VoidCharge", nil, nil, "charge")
	elseif voidOn then
		voidOn = false
		controller:Stop(cfg.anim)
		controller:Play(cfg.releaseAnim)
		local def = Library.Get(cfg.releaseAnim)
		cooldowns.VoidCharge = os.clock() + cfg.cooldown
		busyUntil = os.clock() + (def and def.length or 0.7)
		local aim, target = aimInfo()
		AbilityRemote:FireServer("VoidCharge", aim, target, "release")
	end
end

----------------------------------------------------------------------
-- Server -> client
----------------------------------------------------------------------
EffectRemote.OnClientEvent:Connect(function(kind, ...)
	if kind == "PlayAnim" then
		local name = ...
		if controller then
			controller:Play(name)
			local def = Library.Get(name)
			busyUntil = os.clock() + (def and def.length or 0.5)
		end
	elseif kind == "Rejected" then
		local abilityName = ...
		local cfg = Config.Abilities[abilityName]
		if cfg and controller then
			controller:Stop(cfg.anim)
		end
		if abilityName == "TKBarrier" then
			barrierOn = false
		elseif abilityName == "VoidCharge" then
			voidOn = false
		else
			cooldowns[abilityName] = os.clock() + 0.3
			busyUntil = 0
		end
	elseif kind == "VoidAutoRelease" then
		setVoid(false)
	else
		local fn = Effects[kind]
		if fn then
			fn(...)
		end
	end
end)

----------------------------------------------------------------------
-- Input (Input Action System, with a UserInputService fallback)
----------------------------------------------------------------------
local bindings = {} -- { abilityName, keyCode }
for name, cfg in pairs(Config.Abilities) do
	if cfg.key then
		table.insert(bindings, { name = name, key = cfg.key, hold = cfg.hold })
	end
end

local function onPressed(b)
	if b.name == "TKBarrier" then
		setBarrier(true)
	elseif b.name == "VoidCharge" then
		setVoid(true)
	else
		cast(b.name)
	end
end
local function onReleased(b)
	if b.name == "TKBarrier" then
		setBarrier(false)
	elseif b.name == "VoidCharge" then
		setVoid(false)
	end
end

local usedInputActions = pcall(function()
	local context = Instance.new("InputContext")
	context.Name = "KapriCombat"
	for _, b in ipairs(bindings) do
		local action = Instance.new("InputAction")
		action.Name = b.name
		local binding = Instance.new("InputBinding")
		binding.KeyCode = b.key
		binding.Parent = action
		action.Pressed:Connect(function()
			onPressed(b)
		end)
		action.Released:Connect(function()
			onReleased(b)
		end)
		action.Parent = context
	end
	context.Parent = script
end)

if not usedInputActions then
	local byKey = {}
	for _, b in ipairs(bindings) do
		byKey[b.key] = b
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		local b = byKey[input.KeyCode]
		if b and not processed then
			onPressed(b)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local b = byKey[input.KeyCode]
		if b then
			onReleased(b)
		end
	end)
end

----------------------------------------------------------------------
-- Keybind HUD (handy while testing; delete when you have real UI)
----------------------------------------------------------------------
local ORDER = {
	{ "Teleport", { "TeleportDash", "BehindTeleport", "TeleportStrike", "PhantomExecution", "VoidRend" } },
	{ "Telekinesis", { "TKGrab", "TKSlam", "TKThrow", "ObjectBarrage", "ForcePush", "ForceCrush", "FloatingCombo", "TKBarrier", "VoidCharge" } },
	{ "Combined", { "SkyBreaker", "ReversePull", "Singularity" } },
}
local function keyText(key)
	local names = { One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6" }
	return names[key.Name] or key.Name
end

local gui = Instance.new("ScreenGui")
gui.Name = "KapriHUD"
gui.ResetOnSpawn = false
local frame = Instance.new("Frame")
frame.BackgroundColor3 = Color3.fromRGB(15, 8, 30)
frame.BackgroundTransparency = 0.35
frame.Position = UDim2.fromOffset(12, 140)
frame.Size = UDim2.fromOffset(210, 0)
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.Parent = gui
Instance.new("UICorner").Parent = frame
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 10), UDim.new(0, 10)
pad.Parent = frame
local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 2)
list.Parent = frame

local labels = {}
local order = 0
local function addLabel(text, color, bold)
	order += 1
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, bold and 20 or 16)
	l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
	l.TextSize = bold and 14 or 12
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Text = text
	l.LayoutOrder = order
	l.Parent = frame
	return l
end
addLabel("KAPRI", Config.Colors.Primary, true)
for _, group in ipairs(ORDER) do
	addLabel(group[1], Config.Colors.Core, true)
	for _, name in ipairs(group[2]) do
		local cfg = Config.Abilities[name]
		local suffix = name == "TeleportDash" and " (spam it)" or (cfg.hold and " (hold)" or "")
		labels[name] = addLabel(("[%s] %s%s"):format(keyText(cfg.key), name, suffix), Color3.new(1, 1, 1))
	end
end
addLabel("Aim with the mouse cursor", Color3.fromRGB(170, 160, 200))

-- Reset button (or press P): brings every test dummy back in front of you, full health.
local resetButton = Instance.new("TextButton")
resetButton.Name = "ResetDummies"
resetButton.Size = UDim2.new(1, 0, 0, 26)
resetButton.BackgroundColor3 = Color3.fromRGB(90, 30, 170)
resetButton.TextColor3 = Color3.new(1, 1, 1)
resetButton.Font = Enum.Font.GothamBold
resetButton.TextSize = 13
resetButton.Text = "Reset Dummies [P]"
order += 1
resetButton.LayoutOrder = order
Instance.new("UICorner").Parent = resetButton
resetButton.Parent = frame
local function resetDummies()
	local remote = Remotes:FindFirstChild("ResetDummies")
	if remote then
		remote:FireServer()
	end
end
resetButton.Activated:Connect(resetDummies)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.P then
		resetDummies()
	end
end)
gui.Parent = player:WaitForChild("PlayerGui")

task.spawn(function()
	while true do
		local now = os.clock()
		for name, l in pairs(labels) do
			local ready = now >= (cooldowns[name] or 0)
			l.TextColor3 = ready and Color3.new(1, 1, 1) or Color3.fromRGB(110, 100, 130)
		end
		task.wait(0.1)
	end
end)
