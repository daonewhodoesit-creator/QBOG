game:GetService("Players").CharacterAutoLoads = false
local starterPlayer = game:GetService("StarterPlayer")
workspace.FallenPartsDestroyHeight = -120 -- falling off the map respawns you quickly
starterPlayer.EnableMouseLockOption = false -- Shift is sprint
if not pcall(function()
	starterPlayer.LuaCharacterController = Enum.CharacterControlMode.Legacy
end) then
	warn("[Quaternity] Set StarterPlayer > LuaCharacterController to Legacy in the Properties window.")
end
if not workspace:FindFirstChild("QuaternityWorld") then
	require(made["ServerScriptService/QuaternityServer/WorldBuilder"]).build()
end
if game:GetService("ServerScriptService"):FindFirstChild("KapriServer") then
	warn("[Quaternity] The Kapri test scripts are in this place too, and both use Q and set walk speed. Use a separate place until Phase 3 joins them.")
end
print("[Quaternity] installed. Press Play to test.")
