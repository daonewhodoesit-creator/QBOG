-- Builds build/Quaternity.rbxl (a ready-to-open place) and build/QuaternityInstaller.lua
-- (paste into Studio's Command Bar) from src/.
-- From the quaternity folder: lune run tools/build   (needs Rojo for the place file)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local ROOTS = {
	{ service = "ReplicatedStorage", path = "src/ReplicatedStorage/Quaternity", name = "Quaternity" },
	{ service = "ServerScriptService", path = "src/ServerScriptService/QuaternityServer", name = "QuaternityServer" },
	{ service = "StarterPlayerScripts", path = "src/StarterPlayerScripts/QuaternityClient", name = "QuaternityClient" },
}
local INIT = { ["init.lua"] = "ModuleScript", ["init.server.lua"] = "Script", ["init.client.lua"] = "LocalScript" }

if not fs.isDir("build") then
	fs.writeDir("build")
end

----------------------------------------------------------------------
-- Installer
----------------------------------------------------------------------
local out = { fs.readFile("tools/installer_header.lua") }
local function emit(parent, name, class, sourcePath)
	local source = sourcePath and fs.readFile(sourcePath) or ""
	assert(not string.find(source, "]====]", 1, true))
	table.insert(out, ("add(%q, %q, %q, [====[\n%s]====])\n"):format(parent, name, class, source))
end
local function walk(path, name, parent)
	local class, source = "Folder", nil
	for file, initClass in INIT do
		if fs.isFile(path .. "/" .. file) then
			class, source = initClass, path .. "/" .. file
		end
	end
	emit(parent, name, class, source)
	local entries = fs.readDir(path)
	table.sort(entries)
	for _, entry in entries do
		local full, here = path .. "/" .. entry, parent .. "/" .. name
		if fs.isDir(full) then
			walk(full, entry, here)
		elseif not INIT[entry] then
			emit(here, string.gsub(entry, "%.lua$", ""), "ModuleScript", full)
		end
	end
end
for _, r in ROOTS do
	walk(r.path, r.name, r.service)
end
table.insert(out, fs.readFile("tools/installer_footer.lua"))
fs.writeFile("build/QuaternityInstaller.lua", table.concat(out, "\n"))

----------------------------------------------------------------------
-- Place file, with the plaza already built so it can be edited in Studio
----------------------------------------------------------------------
local rojo = process.exec("rojo", { "build", "-o", "build/Quaternity.rbxl" })
assert(rojo.ok, rojo.stderr)
local place = roblox.deserializePlace(fs.readFile("build/Quaternity.rbxl"))
local shared = place:GetService("ReplicatedStorage"):FindFirstChild("Quaternity")

local function run(module)
	local env = { game = place, workspace = place:GetService("Workspace"), script = module, require = run }
	for _, t in { "Instance", "Vector3", "CFrame", "Color3", "Enum" } do
		env[t] = roblox[t]
	end
	return luau.load(module.Source, { debugName = module.Name, environment = setmetatable(env, { __index = getfenv() }) })()
end
-- Lune's instances have no WaitForChild
roblox.implementMethod("Instance", "WaitForChild", function(self, name)
	return self:FindFirstChild(name)
end)
assert(shared)
run(place:GetService("ServerScriptService").QuaternityServer.WorldBuilder).build()
fs.writeFile("build/Quaternity.rbxl", roblox.serializePlace(place))
print("built build/Quaternity.rbxl and build/QuaternityInstaller.lua")
