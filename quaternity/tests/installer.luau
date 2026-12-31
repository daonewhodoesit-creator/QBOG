-- Runs build/QuaternityInstaller.lua twice and checks what it created.
-- From the quaternity folder: lune run tests/installer
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Mock = require("./mock")

local starter = Mock.game:GetService("StarterPlayer")
local scripts = Mock.new("StarterPlayerScripts")
scripts.Parent = starter

local built = 0
for _ = 1, 2 do
	local env = {
		game = Mock.game, workspace = Mock.workspace, Instance = { new = Mock.new }, Enum = roblox.Enum,
		print = function() end, warn = error,
		require = function(module)
			assert(module.Name == "WorldBuilder")
			return { build = function()
				built += 1
				local world = Mock.new("Model")
				world.Name = "QuaternityWorld"
				world.Parent = Mock.workspace
			end }
		end,
	}
	luau.load(fs.readFile("build/QuaternityInstaller.lua"), { environment = setmetatable(env, { __index = getfenv() }) })()
end
assert(built == 1, "the map must be built once and then kept")

local count = 0
local function compare(path, node)
	for _, entry in fs.readDir(path) do
		local full = path .. "/" .. entry
		if fs.isDir(full) then
			compare(full, node[entry])
		else
			local target = string.match(entry, "^init%.") and node or node[(string.gsub(entry, "%.lua$", ""))]
			assert(target.Source == fs.readFile(full), full .. " differs")
			count += 1
		end
	end
end
compare("src/ReplicatedStorage/Quaternity", Mock.game:GetService("ReplicatedStorage").Quaternity)
compare("src/ServerScriptService/QuaternityServer", Mock.game:GetService("ServerScriptService").QuaternityServer)
compare("src/StarterPlayerScripts/QuaternityClient", scripts.QuaternityClient)
assert(#scripts:GetChildren() == 1)
print(("installer ok: %d scripts match src/"):format(count))
