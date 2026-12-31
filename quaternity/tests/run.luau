-- Runs the real server and client scripts against tests/mock.luau.
-- From the quaternity folder: lune run tests/run
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Mock = require("./mock")
local Vector3, Enum = roblox.Vector3, roblox.Enum

local passed, failed = 0, 0
local function test(name, fn)
	local ok, err = pcall(fn)
	if ok and #Mock.errors > 0 then
		ok, err = false, table.concat(Mock.errors, "\n")
	end
	Mock.errors = {}
	if ok then
		passed += 1
		print("  ok   " .. name)
	else
		failed += 1
		print("  FAIL " .. name .. "\n       " .. tostring(err))
	end
end
local function eq(actual, expected, what)
	if actual ~= expected then
		error(("%s: expected %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
	end
end

local Players = Mock.game:GetService("Players")
local UIS = Mock.game:GetService("UserInputService")

Mock.load()
Mock.start(Mock.server, "server")
local me = Mock.addPlayer("Tester")
local other = Mock.addPlayer("Other")
Mock.localPlayer = me
Players.LocalPlayer = me
Mock.start(Mock.client, "client")
Mock.step(0.5)

for _, e in Mock.errors do
	print("STARTUP ERROR", e)
end
local remotes = Mock.game:GetService("ReplicatedStorage").Quaternity.Remotes
local function pick(player, id)
	local result
	Mock.task.spawn(function()
		result = { remotes.SelectCharacter.OnServerInvoke(player, id) }
	end)
	Mock.step(1)
	return result[1], result[2]
end
local function key(code, down)
	(down and UIS.InputBegan or UIS.InputEnded):Fire({ KeyCode = code }, false)
end
local function root(player)
	return player.Character.HumanoidRootPart
end
local function screen(name)
	return me.PlayerGui[name]
end
local function click(button)
	button.Activated:Fire()
end
-- Run in +X the way Roblox physics would: WalkSpeed, or the dash constraint if present
local function runFrames(seconds)
	local r, h = root(me), me.Character.Humanoid
	h.MoveDirection = Vector3.new(1, 0, 0)
	Mock.step(seconds, function(dt)
		local push = r:FindFirstChild("Push")
		local v = push and push.VectorVelocity or h.MoveDirection * h.WalkSpeed
		r.AssemblyLinearVelocity = v
		r.CFrame += v * dt
	end)
	h.MoveDirection = Vector3.zero
	r.AssemblyLinearVelocity = Vector3.zero
end

test("server and client start without errors", function()
	assert(remotes:FindFirstChild("MoveAction"))
	eq(Players.CharacterAutoLoads, false)
end)
test("plaza is built with 8 spawn pads and 4 shrines", function()
	local world = Mock.workspace.QuaternityWorld
	eq(#world.SpawnPoints:GetChildren(), 8)
	for _, id in { "Kapri", "Amani", "Khalil", "Jeremiah" } do
		assert(world:FindFirstChild(id .. "Shrine"), id)
	end
end)
test("players start in the menu without a character", function()
	eq(me:GetAttribute("SpawnState"), "Menu")
	eq(me.Character, nil)
	eq(screen("MainMenu").Enabled, true)
	eq(screen("HUD").Enabled, false)
	eq(tostring(Mock.workspace.CurrentCamera.CameraType), tostring(Enum.CameraType.Scriptable))
end)
test("bad character requests are refused", function()
	for _, bad in { "Goku", "init", 5, {}, "" } do
		eq((pick(other, bad)), false, tostring(bad))
	end
	eq((pick(other, nil)), false, "nil")
	eq(other:GetAttribute("SpawnState"), "Menu")
end)
test("picking Amani through the real UI spawns Amani", function()
	click(screen("MainMenu").Content.Play)
	eq(screen("CharacterSelect").Enabled, true)
	eq(screen("MainMenu").Enabled, false)
	local content = screen("CharacterSelect").Content
	click(content.Cards.Amani)
	eq(content.Confirm.Text, "FIGHT AS AMANI")
	click(content.Confirm)
	Mock.step(1)
	eq(me:GetAttribute("SpawnState"), "Alive")
	eq(me:GetAttribute("CharacterId"), "Amani")
	eq(me.Character.Humanoid.MaxHealth, 90)
	eq(Mock.lastOutfit.HairAccessory, "133633767344128", "dressed as Amani")
	eq(me.Character.Humanoid.JumpHeight, 8)
	eq(screen("CharacterSelect").Enabled, false)
	eq(screen("HUD").Enabled, true)
	eq(screen("HUD").Vitals.HealthText.Text, "90 / 90")
	eq(tostring(Mock.workspace.CurrentCamera.CameraType), tostring(Enum.CameraType.Custom))
	eq(#root(me).EnergyAura:GetChildren(), 80, "aura beams")
	eq(#Mock.workspace.QuaternityWorld.JeremiahShrine.Core.EnergyAura:GetChildren(), 112, "gem beams")
end)
test("two players do not share a spawn pad", function()
	eq((pick(other, "Kapri")), true)
	assert((root(me).Position - root(other).Position).Magnitude > 20)
end)
test("sprinting builds up speed and stays under the server's limit", function()
	local start = root(me).Position.X
	key(Enum.KeyCode.LeftShift, true)
	runFrames(0.5)
	local mid = me.Character.Humanoid.WalkSpeed
	assert(mid > 30 and mid < 45, "ramping, got " .. mid)
	runFrames(3)
	assert(math.abs(me.Character.Humanoid.WalkSpeed - 56) < 0.1)
	assert(root(me).Position.X - start > 150)
	eq(#Mock.warnings, 0, "corrections: " .. table.concat(Mock.warnings, "; "))
	key(Enum.KeyCode.LeftShift, false)
	Mock.step(1)
	assert(math.abs(me.Character.Humanoid.WalkSpeed - 20) < 0.1)
end)
test("every character can sprint and spam dash at full speed without correction", function()
	for _, id in { "Kapri", "Khalil", "Jeremiah", "Amani" } do
		Mock.step(6)
		local ok, message = pick(me, id)
		assert(ok, message)
		key(Enum.KeyCode.LeftShift, true)
		for _ = 1, 240 do
			key(Enum.KeyCode.Q, true)
			runFrames(1 / 60)
		end
		key(Enum.KeyCode.LeftShift, false)
		eq(#Mock.warnings, 0, id .. " corrections")
	end
end)
test("dash respects its cooldown on both sides", function()
	-- Respawn next to the other player, so they are in range to see the dash
	Mock.step(6)
	pick(me, "Kapri")
	Mock.step(6)
	pick(me, "Amani")
	Mock.sentToServer, Mock.sentToClients = {}, {}
	key(Enum.KeyCode.Q, true)
	key(Enum.KeyCode.Q, true)
	eq(#Mock.sentToServer, 1, "client sends")
	remotes.MoveAction.OnServerEvent:Fire(me, "Dash")
	eq(#Mock.sentToClients, 1, "server broadcasts")
	eq(Mock.sentToClients[1][1], other)
	Mock.step(1)
	assert(not root(me):FindFirstChild("Push"), "dash force left behind")
end)
test("junk movement requests are ignored", function()
	Mock.sentToClients = {}
	for _, bad in { "Fly", 1, {}, true } do
		remotes.MoveAction.OnServerEvent:Fire(me, bad)
	end
	remotes.MoveAction.OnServerEvent:Fire(me)
	eq(#Mock.sentToClients, 0)
end)
test("air jump works once per airtime for Amani and refills on landing", function()
	local h = me.Character.Humanoid
	local function sends()
		Mock.sentToServer = {}
		for _ = 1, 3 do
			UIS.JumpRequest:Fire()
			UIS.JumpRequest:Fire() -- repeats while held
			Mock.step(0.2)
		end
		return #Mock.sentToServer
	end
	eq(sends(), 0, "on the ground")
	h.FloorMaterial = Enum.Material.Air
	eq(sends(), 1, "in the air")
	assert(root(me).AssemblyLinearVelocity.Y > 50)
	h.FloorMaterial = Enum.Material.Slate
	Mock.step(0.1)
	h.FloorMaterial = Enum.Material.Air
	eq(sends(), 1, "after landing")
	root(me).AssemblyLinearVelocity = Vector3.new(0, -100, 0)
	Mock.step(0.1)
	h.FloorMaterial = Enum.Material.Slate
	Mock.sentToServer = {}
	Mock.step(0.1)
	eq(Mock.sentToServer[1] and Mock.sentToServer[1][1], "Land")
	root(me).AssemblyLinearVelocity = Vector3.zero
end)
test("teleport and speed exploits are pulled back", function()
	Mock.warnings = {}
	Mock.step(2)
	local before = root(me).Position
	root(me).CFrame += Vector3.new(500, 0, 0)
	Mock.step(0.5)
	assert((root(me).Position - before).Magnitude < 1, "teleport was allowed")
	Mock.step(2)
	before = root(me).Position
	Mock.step(4, function(dt)
		root(me).CFrame += Vector3.new(200, 0, 0) * dt
	end)
	local average = (root(me).Position - before).Magnitude / 4
	assert(average < 56 * 1.6, "speed hack averaged " .. average)
end)
test("hovering up out of jump range is pulled back to the ground", function()
	Mock.step(3)
	Mock.supported = function(p)
		return p.Y < 12
	end
	local top = 0
	Mock.step(3, function(dt)
		root(me).CFrame += Vector3.new(0, 40, 0) * dt
		top = math.max(top, root(me).Position.Y)
	end)
	assert(top < 60, "reached " .. top)
	Mock.supported = function()
		return true
	end
end)
test("switching: same character and quick switches are refused", function()
	Mock.step(6)
	eq((pick(me, "Amani")), false, "same")
	eq((pick(me, "Kapri")), true, "switch")
	eq((pick(me, "Khalil")), false, "too soon")
	eq(me:GetAttribute("CharacterId"), "Kapri")
	eq(me.Character.Humanoid.MaxHealth, 100)
end)
test("death shows the timer, then respawns the same character once", function()
	local loads = 0
	me.CharacterAdded:Connect(function()
		loads += 1
	end)
	me.Character.Humanoid.Health = 0
	me.Character.Humanoid.Died:Fire()
	Mock.step(0.2)
	eq(me:GetAttribute("SpawnState"), "Dead")
	eq(screen("HUD").Death.Visible, true)
	eq(screen("HUD").Death.Text.Text, "RESPAWNING IN 3")
	Mock.step(4)
	eq(me:GetAttribute("SpawnState"), "Alive")
	eq(loads, 1)
	eq(screen("MainMenu").Enabled, false)
	eq(screen("HUD").Death.Visible, false)
end)
test("falling out of the world respawns", function()
	root(me):Destroy()
	Mock.step(0.1)
	eq(me:GetAttribute("SpawnState"), "Dead")
	Mock.step(4)
	eq(me:GetAttribute("SpawnState"), "Alive")
end)
test("switching while dead does not double-spawn", function()
	Mock.step(6)
	local loads = 0
	me.CharacterAdded:Connect(function()
		loads += 1
	end)
	me.Character.Humanoid.Died:Fire()
	Mock.step(1)
	eq((pick(me, "Khalil")), true)
	Mock.step(5)
	eq(loads, 1)
	eq(me:GetAttribute("CharacterId"), "Khalil")
end)
test("a failed load is retried, then returns the player to the menu", function()
	local third = Mock.addPlayer("Third")
	Mock.failLoads = 1
	local ok
	Mock.task.spawn(function()
		ok = remotes.SelectCharacter.OnServerInvoke(third, "Khalil")
	end)
	Mock.step(4)
	eq(ok, true)
	local fourth = Mock.addPlayer("Fourth")
	Mock.failLoads = 3
	Mock.task.spawn(function()
		ok = remotes.SelectCharacter.OnServerInvoke(fourth, "Khalil")
	end)
	Mock.step(10)
	eq(ok, false)
	eq(fourth:GetAttribute("SpawnState"), "Menu")
	eq(fourth:GetAttribute("CharacterId"), nil)
	Mock.removePlayer(third)
	Mock.removePlayer(fourth)
end)
test("leaving while spawning or dead is safe", function()
	local leaver = Mock.addPlayer("Leaver")
	Mock.task.spawn(remotes.SelectCharacter.OnServerInvoke, leaver, "Kapri")
	Mock.removePlayer(leaver)
	Mock.step(3)
	other.Character.Humanoid.Died:Fire()
	Mock.removePlayer(other)
	Mock.step(5)
end)
test("settings toggle and apply", function()
	local settings = Mock.require("client", Mock.client.Settings)
	click(screen("HUD").Menus.Settings)
	eq(screen("SettingsMenu").Enabled, true)
	click(screen("SettingsMenu").Panel.LowEffects)
	eq(settings.get("LowEffects"), true)
	Mock.workspace.CurrentCamera.CFrame = root(me).CFrame
	Mock.step(0.1)
	local lit = 0
	for _, beam in root(me).EnergyAura:GetChildren() do
		lit += beam.Enabled and 1 or 0
	end
	eq(lit, 16, "low effects draws 2 bolts and no glow")
	click(screen("SettingsMenu").Panel.ToggleSprint)
	click(screen("SettingsMenu").Panel.Close)
	eq(screen("HUD").Enabled, true)
	local movement = Mock.require("client", Mock.client.Controllers.MovementController)
	key(Enum.KeyCode.LeftShift, true)
	key(Enum.KeyCode.LeftShift, false)
	eq(movement.isSprinting(), true)
	key(Enum.KeyCode.LeftShift, true)
	eq(movement.isSprinting(), false)
end)

----------------------------------------------------------------------
-- Combat. Two fighters on open ground, driven through the server's own rules.
----------------------------------------------------------------------
local combat = Mock.require("server", Mock.server.Services.CombatService)
local styles = Mock.require("server", Mock.game:GetService("ReplicatedStorage").Quaternity.Styles)
local CFrame = roblox.CFrame
local function fighter(style, position, facing)
	local model = Players:CreateHumanoidModelFromDescriptionAsync()
	model.Name = style
	model:PivotTo(CFrame.lookAt(position, position + facing))
	model.Parent = Mock.workspace
	local f = combat.register(model, style, nil)
	f.humanoid.Health, f.humanoid.MaxHealth = 200, 200
	return f
end
-- a faces b from 5 studs away, far from the plaza
local function duel(styleA, styleB, fn)
	local a = fighter(styleA, Vector3.new(500, 5, 0), Vector3.new(0, 0, -1))
	local b = fighter(styleB, Vector3.new(500, 5, -5), Vector3.new(0, 0, 1))
	Mock.step(0.1)
	local ok, err = pcall(fn, a, b)
	for _, f in { a, b } do
		combat.unregister(f.model)
		f.model:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end
local function lost(f)
	return math.floor((200 - f.humanoid.Health) * 100 + 0.5) / 100
end
local function swing(f, kind, inAir, launch)
	local ok = combat.attack(f, kind or "Light", inAir or false, launch or false)
	Mock.step(0.02)
	return ok
end
local function total(move)
	local sum = 0
	for _, damage in move.Damages do
		sum += damage
	end
	-- Amani's last ground hit comes at full charge
	if move.Id == "Amani/Light15" then
		sum += move.Release
	end
	return sum
end
local IDS = { "Kapri", "Amani", "Khalil", "Jeremiah" }

test("each full light chain lands every hit and stuns throughout", function()
	for _, id in IDS do
		duel(id, "Khalil", function(a, b)
			local expected = 0
			for i, move in styles.get(id).Light do
				assert(swing(a), id .. " attack " .. i .. " refused")
				Mock.step(move.Length - 0.02)
				expected += total(move)
				-- Knockback isn't simulated, but blinks are
				a.root.CFrame = CFrame.lookAt(Vector3.new(500, 5, 0), Vector3.new(500, 5, -5))
				if i < #styles.get(id).Light then
					eq(b.model:GetAttribute("Stunned"), true, id .. " combo dropped after hit " .. i)
				end
			end
			eq(lost(b), expected, id)
		end)
	end
end)
test("attack spam is refused, and one early press is buffered", function()
	duel("Jeremiah", "Khalil", function(a, b)
		eq(swing(a), true)
		eq(swing(a), false, "far too early")
		Mock.step(0.25)
		eq(swing(a), true, "buffered")
		eq(swing(a), false, "second buffer")
		Mock.step(0.45)
		eq(lost(b), 10)
	end)
end)
test("blocking stops damage from the front, not from behind", function()
	duel("Amani", "Khalil", function(a, b)
		combat.setBlocking(b, true)
		Mock.step(0.5)
		swing(a)
		Mock.step(0.3)
		eq(lost(b), 0.1, "chip")
		eq(b.guard, 59)
		b.root.CFrame = CFrame.lookAt(b.root.Position, b.root.Position + Vector3.new(0, 0, -1))
		swing(a)
		Mock.step(0.3)
		eq(lost(b), 1.1, "from behind")
	end)
end)
test("Jeremiah's force field and Kapri's raised hand cover their backs", function()
	for _, id in { "Jeremiah", "Kapri" } do
		duel("Amani", id, function(a, b)
			b.root.CFrame = CFrame.lookAt(b.root.Position, b.root.Position + Vector3.new(0, 0, -1))
			combat.setBlocking(b, true)
			Mock.step(0.5)
			swing(a)
			Mock.step(0.3)
			eq(lost(b), 0.1, id)
		end)
	end
end)
test("each character's perfect block does its own thing", function()
	for _, id in IDS do
		duel("Kapri", id, function(a, b)
			b.humanoid.Health = 150
			swing(a)
			combat.setBlocking(b, true)
			Mock.step(0.2)
			eq(a.model:GetAttribute("Stunned"), true, id .. " attacker stunned")
			eq(b.humanoid.Health, id == "Khalil" and 160 or 150, id .. " health")
			local push = a.root:FindFirstChild("Push")
			if id == "Kapri" then
				assert(push and push.VectorVelocity.Y > 50, "not lifted")
			elseif id == "Amani" then
				assert(b.root.Position.Z > a.root.Position.Z, "not behind the attacker")
			elseif id == "Jeremiah" then
				assert(push and push.VectorVelocity.Z > 60, "not thrown back")
			end
		end)
	end
end)
test("tapping block over and over is not a perfect block", function()
	duel("Kapri", "Khalil", function(a, b)
		combat.setBlocking(b, true)
		Mock.step(0.1)
		combat.setBlocking(b, false)
		swing(a)
		combat.setBlocking(b, true)
		Mock.step(0.2)
		assert(not a.model:GetAttribute("Stunned"))
		eq(lost(b), 0.3)
	end)
end)
test("guards run out, break, and come back", function()
	duel("Amani", "Amani", function(a, b)
		combat.setBlocking(b, true)
		Mock.step(0.5)
		b.guard = 1
		swing(a)
		Mock.step(0.15)
		eq(b.model:GetAttribute("Blocking"), false)
		eq(b.model:GetAttribute("Stunned"), true)
		eq(lost(b), 1)
		b.guard = 10
		Mock.step(3.5)
		assert(b.guard > 30, "regenerated to " .. b.guard)
	end)
	duel("Jeremiah", "Khalil", function(a, b)
		combat.setBlocking(b, true)
		Mock.step(0.5)
		swing(a, "Heavy")
		Mock.step(1)
		eq(lost(b), 17, "Jeremiah's heavy goes through a block")
	end)
end)
test("Jeremiah's heavy can't be flinched by light hits", function()
	duel("Jeremiah", "Amani", function(a, b)
		swing(a, "Heavy")
		swing(b)
		Mock.step(1)
		eq(lost(a), 1)
		eq(lost(b), 17)
	end)
	duel("Kapri", "Amani", function(a, b)
		swing(a, "Heavy")
		swing(b)
		Mock.step(0.6)
		eq(lost(b), 0, "but anyone else's is interrupted")
	end)
end)
test("launcher, air chain and slam connect", function()
	for _, id in IDS do
		duel(id, "Khalil", function(a, b)
			local style = styles.get(id)
			for i = 1, #style.Light - 1 do
				swing(a)
				Mock.step(style.Light[i].Length - 0.02)
			end
			swing(a, "Light", false, true)
			Mock.step(style.Launcher.Hits[1])
			assert(a.root.Push.VectorVelocity.Y > 40 and b.root.Push.VectorVelocity.Y > 40, id .. " launch")
			Mock.step(style.Launcher.Length - style.Launcher.Hits[1])
			for i, move in style.Air do
				eq(b.model:GetAttribute("Stunned"), true, id .. " air hit " .. i .. " too late")
				swing(a, "Light", true)
				Mock.step(move.Length - 0.02)
			end
			assert(b.protectedUntil > 0, id .. " slam gives wake-up protection")
		end)
	end
end)
test("nobody can be held in an endless combo", function()
	for _, id in IDS do
		for _, launch in { false, true } do
			duel(id, "Khalil", function(a, b)
				b.humanoid.Health, b.humanoid.MaxHealth = 9999, 9999
				local before, streak, worst, quiet = 9999, 0, 0, 0
				Mock.step(12, function(dt)
					-- The worst case: always in reach, mixing two air hits back into the ground chain
					a.root.CFrame = CFrame.lookAt(Vector3.new(500, 5, 0), Vector3.new(500, 5, -5))
					combat.attack(a, "Light", launch and a.chainIndex >= #a.style.Light, launch)
					quiet += dt
					if b.humanoid.Health < before then
						before, streak, quiet = b.humanoid.Health, streak + 1, 0
						worst = math.max(worst, streak)
					elseif not b.model:GetAttribute("Stunned") and quiet > 0.3 then
						streak = 0
					end
				end)
				assert(worst <= (styles.get(id).ComboLimit or 16), id .. " landed " .. worst .. " in a row")
			end)
		end
	end
end)
test("walls, distance and death stop hits", function()
	duel("Kapri", "Khalil", function(a, b)
		Mock.wall = function()
			return {}
		end
		swing(a)
		Mock.step(0.4)
		Mock.wall = function()
			return nil
		end
		eq(lost(b), 0, "through a wall")
		b.root.CFrame += Vector3.new(0, 0, -30)
		Mock.step(0.6)
		swing(a)
		Mock.step(0.4)
		eq(lost(b), 0, "out of range")
		a.humanoid.Health = 0
		eq(swing(a), false, "dead men don't swing")
	end)
end)
test("heavies have a cooldown", function()
	duel("Khalil", "Kapri", function(a)
		eq(swing(a, "Heavy"), true)
		Mock.step(1)
		eq(swing(a, "Heavy"), false)
		Mock.step(4)
		eq(swing(a, "Heavy"), true)
	end)
end)
test("the client's chain matches the server's, with no corrections", function()
	local enemy = fighter("Khalil", Vector3.new(500, 5, -5), Vector3.new(0, 0, 1))
	Mock.step(6)
	for _, id in IDS do
		if me:GetAttribute("CharacterId") ~= id then
			Mock.step(6)
			assert(pick(me, id))
		end
		Mock.step(4)
		local mover = Mock.require("server", Mock.server.Services.MovementService)
		local session = Mock.require("server", Mock.server.Services.SessionService).get(me)
		mover.teleport(session, CFrame.lookAt(Vector3.new(500, 5, 0), Vector3.new(500, 5, -5)))
		Mock.workspace.CurrentCamera.CFrame = root(me).CFrame
		enemy.root.CFrame = CFrame.new(500, 5, -5)
		enemy.humanoid.Health = 200
		enemy.protectedUntil = 0
		Mock.warnings, Mock.sentToServer, Mock.sentToClients = {}, {}, {}
		local style, time = styles.get(id), 0
		for i = 1, #style.Light do
			time += style.Light[i].Length
		end
		UIS.InputBegan:Fire({ KeyCode = "Unknown", UserInputType = Enum.UserInputType.MouseButton1 }, false)
		Mock.step(time - 0.05, function(dt)
			for _, r in { root(me), enemy.root } do
				local push = r:FindFirstChild("Push")
				if push then
					r.CFrame += push.VectorVelocity * dt
				end
				if r.Position.Y < 5 then -- the floor
					r.CFrame += Vector3.new(0, 5 - r.Position.Y, 0)
				end
			end
		end)
		UIS.InputEnded:Fire({ KeyCode = "Unknown", UserInputType = Enum.UserInputType.MouseButton1 }, false)
		local lights = 0
		for _, sent in Mock.sentToServer do
			lights += sent[1] == "Light" and 1 or 0
		end
		eq(lights, #style.Light, id .. " attacks sent")
		local damage = 0
		for _, move in style.Light do
			damage += total(move)
		end
		eq(lost(enemy), damage, id .. " damage")
		eq(#Mock.warnings, 0, id .. " corrections")
		Mock.step(2)
	end
	combat.unregister(enemy.model)
	enemy.model:Destroy()
end)
test("Kapri and Amani reappear around a stunned target, but meet a guard head on", function()
	for _, id in { "Kapri", "Amani" } do
		duel(id, "Khalil", function(a, b)
			local lights = styles.get(id).Light
			swing(a)
			Mock.step(lights[1].Length - 0.02)
			assert(a.root.Position.Z > b.root.Position.Z, id .. " arrives in front")
			for i = 2, id == "Kapri" and 2 or 3 do
				swing(a)
				Mock.step(lights[i].Length - 0.02)
			end
			assert(math.abs(a.root.Position.X - 500) > 1 or a.root.Position.Z < b.root.Position.Z, id .. " moves to a blind spot")
			assert(a.root.CFrame.LookVector:Dot((b.root.Position - a.root.Position).Unit) > 0.99, id .. " faces them")
		end)
	end
	duel("Kapri", "Khalil", function(a, b)
		combat.setBlocking(b, true)
		Mock.step(0.5)
		for i = 1, 2 do
			swing(a)
			Mock.step(0.36)
		end
		assert(a.root.Position.Z > b.root.Position.Z)
		eq(lost(b), 0.6, "both blocked")
	end)
end)
test("Jeremiah's force field throws them back to him", function()
	duel("Jeremiah", "Khalil", function(a, b)
		for i = 1, 3 do
			swing(a)
			Mock.step(i < 3 and 0.4 or 0.24)
		end
		assert(b.root.Push.VectorVelocity.Z < -50, "flung away")
		Mock.step(0.12)
		assert(b.root.Push.VectorVelocity.Z > 50, "thrown back")
	end)
end)
test("Khalil's soul bomb is shared out and can be dodged; pulling a soul heals him", function()
	local mover = Mock.require("server", Mock.server.Services.MovementService)
	local session = Mock.require("server", Mock.server.Services.SessionService).get(me)
	mover.teleport(session, CFrame.new(300, 5, 300)) -- out of the way
	duel("Khalil", "Kapri", function(a, b)
		local c = fighter("Kapri", Vector3.new(504, 5, -25), Vector3.new(0, 0, 1))
		Mock.step(0.1)
		swing(a, "Heavy")
		Mock.step(1.5)
		eq(lost(b), 9, "nearest takes three")
		eq(lost(c), 6, "the other takes two")
		Mock.step(4)
		c.dodgeUntil = Mock.now + 3
		swing(a, "Heavy")
		Mock.step(1.5)
		eq(lost(c), 6, "dodged")
		combat.unregister(c.model)
		c.model:Destroy()
	end)
	duel("Khalil", "Kapri", function(a)
		a.humanoid.Health = 100
		for i = 1, 4 do
			swing(a)
			Mock.step(styles.get("Khalil").Light[i].Length - 0.02)
		end
		eq(a.humanoid.Health, 104)
	end)
end)
local function throughAir(id, a, b, check)
	local style = styles.get(id)
	for _, move in style.Light do
		assert(swing(a, "Light", false), id .. " refused")
		Mock.step(move.Length - 0.02)
	end
	check("up")
	for i, move in style.Air do
		assert(swing(a, "Light", true), id .. " air refused")
		Mock.step(move.Length - 0.02)
		check(i)
	end
	local expected = 0
	for _, chain in { style.Light, style.Air } do
		for _, move in chain do
			expected += total(move)
		end
	end
	eq(lost(b), expected, id .. " whole combo")
end
test("Kapri teleports them into the sky with him and fights them there", function()
	duel("Kapri", "Khalil", function(a, b)
		local side
		throughAir("Kapri", a, b, function(stage)
			if stage == "up" then
				eq(b.root.Position.Y, 23)
				eq(a.root.Position.Y, 23)
				side = b.root.Position
			elseif stage == 2 then
				assert((b.root.Position - side).Magnitude > 12, "moved across the sky")
				assert(math.abs((a.root.Position - b.root.Position).Magnitude - 8) < 0.1, "crushed from a distance")
			end
		end)
	end)
	-- Nobody is taken through a wall
	duel("Kapri", "Khalil", function(a, b)
		Mock.wall = function(from, direction)
			return direction.Y > 1 and { Position = Vector3.new(from.X, 15, from.Z) } or nil
		end
		for _, move in styles.get("Kapri").Light do
			swing(a)
			Mock.step(move.Length - 0.02)
		end
		Mock.wall = function()
			return nil
		end
		assert(b.root.Position.Y < 15 and a.root.Position.Y < 15, "went through the roof")
	end)
end)
test("Khalil fights the soul in the air while the body stays put, then it goes back", function()
	duel("Khalil", "Kapri", function(a, b)
		throughAir("Khalil", a, b, function(stage)
			if stage == "up" then
				a.root.CFrame += Vector3.new(0, 9, 0) -- flying isn't simulated
			end
			eq(b.model:GetAttribute("SoulOut"), stage ~= 5 and "Khalil" or nil, "after " .. stage)
		end)
	end)
	duel("Khalil", "Kapri", function(a, b)
		for _, move in styles.get("Khalil").Light do
			swing(a)
			Mock.step(move.Length - 0.02)
		end
		eq(b.model:GetAttribute("SoulOut"), "Khalil")
		Mock.step(1.5)
		eq(b.model:GetAttribute("SoulOut"), nil, "goes back when he stops")
	end)
end)
test("Amani carries them to a different part of the map each time, storing energy as he goes", function()
	duel("Amani", "Khalil", function(a, b)
		a.root.CFrame, b.root.CFrame = CFrame.new(0, 5, 3), CFrame.new(0, 5, 0)
		local stops, charge = {}, 0
		for i, move in styles.get("Amani").Light do
			assert(combat.attack(a, "Light", false, false, b.model))
			Mock.step(move.Length - 0.02, function(dt)
				for _, r in { a.root, b.root } do
					local push = r:FindFirstChild("Push")
					if push then
						r.CFrame += push.VectorVelocity * Vector3.new(1, 0, 1) * dt
					end
				end
			end)
			if move.On then
				assert((a.root.Position - b.root.Position).Magnitude < 8, "carried along")
				for _, stop in stops do
					assert((b.root.Position - stop).Magnitude > 30, "a new place each time")
				end
				table.insert(stops, b.root.Position)
			end
			if i == 14 then
				eq(a.model:GetAttribute("Charge"), 1)
			end
		end
		eq(#stops, 3)
		eq(a.model:GetAttribute("Charge"), 0, "released")
		eq(lost(b), 28)
	end)
end)
test("Kapri's heavy lifts, slams and pins everyone around him, however they stand", function()
	duel("Kapri", "Khalil", function(a, b)
		local behind = fighter("Amani", Vector3.new(500, 5, 24), Vector3.new(0, 0, 1))
		local far = fighter("Amani", Vector3.new(500, 5, 45), Vector3.new(0, 0, 1))
		Mock.step(0.1)
		swing(a, "Heavy")
		Mock.step(0.45)
		for _, victim in { b, behind } do
			assert(victim.root.Push.VectorVelocity.Y > 50, "lifted")
		end
		Mock.step(0.52)
		for _, victim in { b, behind } do
			assert(victim.root.Push.VectorVelocity.Y < -100, "slammed")
		end
		Mock.step(0.25)
		assert(b.root.Push.VectorVelocity.Y < -50 and b.model:GetAttribute("Stunned"), "held down")
		Mock.step(0.5)
		eq(lost(b), 13)
		eq(lost(behind), 13)
		eq(lost(far), 0)
		for _, extra in { behind, far } do
			combat.unregister(extra.model)
			extra.model:Destroy()
		end
	end)
end)
test("Kapri's throw goes far, but never off the map", function()
	for _, edge in { false, true } do
		duel("Kapri", "Khalil", function(a, b)
			for _, move in styles.get("Kapri").Air do
				if move.Far then
					Mock.wall = function(from, direction)
						return direction.Y < -100 and (not edge or math.abs(from.Z) < 40) and { Position = from } or nil
					end
				end
				swing(a, "Light", true)
				Mock.step(move.Length - 0.4)
				if not move.Far then
					Mock.step(0.38)
				end
			end
			Mock.wall = function()
				return nil
			end
			local speed = (b.root.Push.VectorVelocity * Vector3.new(1, 0, 1)).Magnitude
			assert(edge and speed < 100 or not edge and speed > 120, "thrown at " .. speed)
		end)
	end
end)
test("a claimed target out of reach is not hit", function()
	local far = fighter("Khalil", root(me).Position + Vector3.new(0, 0, 60), Vector3.new(0, 0, 1))
	Mock.step(4)
	remotes.CombatAction.OnServerEvent:Fire(me, "Light", false, false, far.model)
	remotes.CombatAction.OnServerEvent:Fire(me, "Light", false, false, "nonsense")
	Mock.step(1)
	eq(lost(far), 0)
	combat.unregister(far.model)
	far.model:Destroy()
end)
test("junk combat requests are ignored", function()
	Mock.sentToClients = {}
	local remote = remotes.CombatAction.OnServerEvent
	for _, bad in { "Nuke", 1, {}, true } do
		remote:Fire(me, bad, bad, bad)
	end
	remote:Fire(me)
	remote:Fire(me, "Block", "yes")
	eq(me.Character:GetAttribute("Blocking"), false)
	eq(#Mock.sentToClients, 0)
end)
test("block, menus and dash work together on the client", function()
	Mock.step(1)
	key(Enum.KeyCode.F, true)
	Mock.step(0.1)
	eq(me.Character:GetAttribute("Blocking"), true)
	assert(Mock.workspace.QuaternityEffects:FindFirstChild("Shield"), "shield missing")
	key(Enum.KeyCode.F, false)
	Mock.step(1)
	local enemy = fighter("Khalil", root(me).Position - root(me).CFrame.LookVector * 5, Vector3.new(0, 0, 1))
	key(Enum.KeyCode.F, true)
	Mock.step(0.1)
	local toward = (enemy.root.Position - root(me).Position).Unit
	assert(root(me).CFrame.LookVector:Dot(toward) > 0.99, "guard turns to the attacker")
	combat.unregister(enemy.model)
	enemy.model:Destroy()
	key(Enum.KeyCode.Q, true)
	Mock.step(0.05)
	eq(me.Character:GetAttribute("Blocking"), false, "dashing drops the block")
	Mock.step(1.5)
	eq(me.Character:GetAttribute("Blocking"), true, "and it comes back while held")
	key(Enum.KeyCode.N, true)
	Mock.step(0.1)
	eq(me.Character:GetAttribute("Blocking"), false, "opening a menu lets go")
	Mock.sentToServer = {}
	key(Enum.KeyCode.R, true)
	Mock.step(0.1)
	eq(#Mock.sentToServer, 0, "no attacks from a menu")
	key(Enum.KeyCode.N, true)
	key(Enum.KeyCode.F, false)
end)
test("dummies exist, take damage and come back", function()
	local dummy = Mock.workspace:FindFirstChild("Training Dummy")
	assert(dummy and Mock.workspace:FindFirstChild("Blocking Dummy") and Mock.workspace:FindFirstChild("Sparring Dummy"))
	dummy.Humanoid:TakeDamage(500)
	Mock.step(4)
	local again = Mock.workspace:FindFirstChild("Training Dummy")
	assert(again and again ~= dummy and again.Humanoid.Health == 200)
end)

local dumpFlag = table.find(process.args, "--dump-ui") -- writes the UI tree as JSON, for previews
if dumpFlag then
	Mock.step(6)
	pick(me, "Kapri")
	Mock.step(1)
	key(Enum.KeyCode.M, true)
	fs.writeFile(process.args[dumpFlag + 1], serde.encode("json", Mock.dump(me.PlayerGui)))
end
print(("\n%d passed, %d failed"):format(passed, failed))
process.exit(failed == 0 and 0 or 1)
