--!strict

local StadiumGenerator = {}

local function part(parent, name, size, position, color, material)
	local instance = Instance.new("Part")
	instance.Name = name
	instance.Size = size
	instance.Position = position
	instance.Anchored = true
	instance.CanCollide = true
	instance.Color = color
	instance.Material = material
	instance.Parent = parent
	return instance
end

function StadiumGenerator.Create(parent, center, settings)
	local length, width = settings.PitchLength, settings.PitchWidth
	local stadium = Instance.new("Model")
	stadium.Name = "Stadium"
	stadium.Parent = parent

	local standColor = Color3.fromRGB(40, 48, 64)
	local trimColor = Color3.fromRGB(27, 32, 43)
	for _, sign in ipairs({ -1, 1 }) do
		local z = sign * (length / 2 + 34)
		for tier = 1, 5 do
			local y = tier * 4
			local depth = 7
			part(stadium, "StandTier", Vector3.new(width + 80, 3, depth), center + Vector3.new(0, y, z + sign * tier * depth * 0.55), standColor, Enum.Material.Concrete)
		end
		part(stadium, "StandRoof", Vector3.new(width + 100, 3, 44), center + Vector3.new(0, 25, z + sign * 17), trimColor, Enum.Material.Metal)
	end
	for _, sign in ipairs({ -1, 1 }) do
		local x = sign * (width / 2 + 37)
		for tier = 1, 4 do
			part(stadium, "SideStandTier", Vector3.new(8, 3, length + 50), center + Vector3.new(x + sign * tier * 4, tier * 4, 0), standColor, Enum.Material.Concrete)
		end
	end

	local lampColor = Color3.fromRGB(232, 243, 255)
	for _, xSign in ipairs({ -1, 1 }) do
		for _, zSign in ipairs({ -1, 1 }) do
			local position = center + Vector3.new(xSign * (width / 2 + 18), 42, zSign * (length / 2 + 12))
			part(stadium, "FloodlightPole", Vector3.new(2, 42, 2), position - Vector3.new(0, 21, 0), trimColor, Enum.Material.Metal)
			local lamp = part(stadium, "Floodlight", Vector3.new(16, 2, 7), position, lampColor, Enum.Material.Neon)
			local light = Instance.new("SurfaceLight")
			light.Face = Enum.NormalId.Bottom
			light.Brightness = 2
			light.Range = 70
			light.Parent = lamp
		end
	end
	return stadium
end

return StadiumGenerator
