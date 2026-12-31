-- StarterPlayerScripts.QuaternityClient.Controllers.UIController (ModuleScript)
-- Builds the screens and decides which one is visible.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Network = require(ReplicatedStorage:WaitForChild("Quaternity"):WaitForChild("Network"))
local InputController = require(script.Parent.InputController)
local UI = script.Parent.Parent.UI

local UIController = {}
local player = Players.LocalPlayer
local screens = {}
local openMenu = nil -- "CharacterSelect", "SettingsMenu" or nil

local function isPlaying()
	local state = player:GetAttribute("SpawnState")
	return state ~= nil and state ~= "Menu" -- also true while respawning
end

-- Shows the base screen (title or HUD) with at most one menu on top.
local function show(menu)
	local justOpened = menu ~= openMenu
	openMenu = menu
	local playing = isPlaying()
	screens.MainMenu.gui.Enabled = not playing and menu ~= "CharacterSelect"
	screens.HUD.gui.Enabled = playing and menu == nil
	screens.CharacterSelect.gui.Enabled = menu == "CharacterSelect"
	screens.SettingsMenu.gui.Enabled = menu == "SettingsMenu"
	InputController.setGameplay(playing and menu == nil)
	if menu == "CharacterSelect" and justOpened then
		screens.CharacterSelect.refresh()
	end

	local front = menu and screens[menu] or (not playing and screens.MainMenu) or nil
	local gamepad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	GuiService.SelectedObject = gamepad and front and front.firstButton or nil
end

local function close()
	show(nil)
end

local function toggle(menu)
	show(openMenu ~= menu and menu or nil)
end

local function selectCharacter(characterId)
	local reached, ok, message = pcall(function()
		return Network.get("SelectCharacter"):InvokeServer(characterId)
	end)
	if not reached then
		return false, "Could not reach the server, please try again."
	end
	if ok then
		close()
	end
	return ok, message
end

function UIController.start()
	player:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) -- the HUD has its own

	screens.HUD = require(UI:WaitForChild("HUD")).new()
	screens.MainMenu = require(UI:WaitForChild("MainMenu")).new({
		play = function()
			show("CharacterSelect")
		end,
		settings = function()
			show("SettingsMenu")
		end,
	})
	screens.CharacterSelect = require(UI:WaitForChild("CharacterSelect")).new({ confirm = selectCharacter, close = close })
	screens.SettingsMenu = require(UI:WaitForChild("SettingsMenu")).new({ close = close })

	InputController.Pressed:Connect(function(action)
		if isPlaying() and action == "Characters" then
			toggle("CharacterSelect")
		elseif isPlaying() and action == "Settings" then
			toggle("SettingsMenu")
		end
	end)
	player:GetAttributeChangedSignal("SpawnState"):Connect(function()
		show(openMenu)
	end)
	show(nil)
end

return UIController
