-- ServerScriptService.QuaternityServer.Outfits (ModuleScript)
-- Turns each character's Outfit (Quaternity.Characters) into a Roblox avatar.
-- The faces, hair and clothes are public avatar items from the Roblox catalog, used by id.
-- To replace a whole look, put a HumanoidDescription named after the character in
-- ServerStorage.QuaternityOutfits.

local ServerStorage = game:GetService("ServerStorage")

local Outfits = {}

-- Roblox's own slim body
local BODY = { Torso = 376532000, LeftArm = 376530220, RightArm = 376531012, LeftLeg = 376531300, RightLeg = 376531703 }
local SKIN_PARTS = { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }

local cache = {}

function Outfits.describe(def)
	local folder = ServerStorage:FindFirstChild("QuaternityOutfits")
	local custom = folder and folder:FindFirstChild(def.Id)
	if custom and custom:IsA("HumanoidDescription") then
		return custom
	end
	if cache[def.Id] then
		return cache[def.Id]
	end
	local outfit = def.Outfit
	local description = Instance.new("HumanoidDescription")
	for _, part in ipairs(SKIN_PARTS) do
		description[part] = outfit.Skin
	end
	for part, id in pairs(BODY) do
		description[part] = id
	end
	description.Head = outfit.Head
	description.HairAccessory = tostring(outfit.Hair)
	description.HeightScale = outfit.Height
	description.BodyTypeScale = 1
	description.ProportionScale = 0.6
	description:SetAccessories({
		{ Order = 1, AssetId = outfit.Pants.Id, AccessoryType = Enum.AccessoryType.Pants, IsLayered = true },
		{ Order = 2, AssetId = outfit.Shirt.Id, AccessoryType = Enum.AccessoryType[outfit.Shirt.Type], IsLayered = true },
	}, false)
	cache[def.Id] = description
	return description
end

-- Recolours clothes that have a Tint and moves hair that has an offset. Call after the character has loaded.
function Outfits.tint(character, def)
	local tints = {
		[Enum.AccessoryType.Pants] = def.Outfit.Pants.Tint,
		[Enum.AccessoryType[def.Outfit.Shirt.Type]] = def.Outfit.Shirt.Tint,
	}
	for _, accessory in ipairs(character:GetChildren()) do
		local offset = def.Outfit.HairOffset
		if offset and accessory:IsA("Accessory") and accessory.AccessoryType == Enum.AccessoryType.Hair then
			local attachment = accessory:FindFirstChild("HairAttachment", true)
			if attachment then
				attachment.CFrame *= CFrame.new(-offset)
			end
		end
		local tint = accessory:IsA("Accessory") and tints[accessory.AccessoryType]
		local handle = tint and accessory:FindFirstChild("Handle")
		local surface = handle and handle:FindFirstChildOfClass("SurfaceAppearance")
		if surface then
			surface.Color = tint
		end
	end
end

return Outfits
