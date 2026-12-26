--!strict

local PitchGenerator = {}

local function createPart(parent, name, size, position, color, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Transparency = transparency or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function PitchGenerator.Create(parent, center, settings)
	local length = settings.PitchLength
	local width = settings.PitchWidth
	local thickness = settings.PitchThickness
	local halfLength, halfWidth = length / 2, width / 2
	local model = Instance.new("Model")
	model.Name = "Pitch"
	model.Parent = parent

	createPart(model, "PlayingSurface", Vector3.new(width, thickness, length), center, settings.SurfaceColor, Enum.Material.Grass)

	local lineHeight = thickness + 0.08
	local lineThickness = 0.35
	local lineY = center.Y + lineHeight / 2
	local lineColor = settings.LineColor
	local function line(name, size, offset)
		createPart(model, name, size, center + offset, lineColor, Enum.Material.SmoothPlastic)
	end

	line("TouchlineLeft", Vector3.new(lineThickness, 0.08, length), Vector3.new(-halfWidth, lineY - center.Y, 0))
	line("TouchlineRight", Vector3.new(lineThickness, 0.08, length), Vector3.new(halfWidth, lineY - center.Y, 0))
	line("GoalLineNorth", Vector3.new(width, 0.08, lineThickness), Vector3.new(0, lineY - center.Y, -halfLength))
	line("GoalLineSouth", Vector3.new(width, 0.08, lineThickness), Vector3.new(0, lineY - center.Y, halfLength))
	line("HalfwayLine", Vector3.new(width, 0.08, lineThickness), Vector3.new(0, lineY - center.Y, 0))
	local centerSpot = createPart(model, "CenterSpot", Vector3.new(0.8, 0.08, 0.8), Vector3.new(center.X, lineY, center.Z), settings.LineColor)
	centerSpot.Shape = Enum.PartType.Ball
	centerSpot.CanCollide = false

	local circleRadius = 22
	for segment = 1, 48 do
		local a1 = (segment - 1) * math.pi * 2 / 48
		local a2 = segment * math.pi * 2 / 48
		local p1 = Vector3.new(math.cos(a1) * circleRadius, lineY - center.Y, math.sin(a1) * circleRadius)
		local p2 = Vector3.new(math.cos(a2) * circleRadius, lineY - center.Y, math.sin(a2) * circleRadius)
		local delta = p2 - p1
		local piece = createPart(model, "CenterCircleSegment", Vector3.new(lineThickness, 0.08, delta.Magnitude), center + (p1 + p2) / 2, lineColor)
		piece.CFrame = CFrame.lookAt(piece.Position, piece.Position + delta)
	end

	for _, sign in ipairs({ -1, 1 }) do
		local z = sign * (halfLength - 16)
		local areaWidth, areaDepth = 82, 34
		line("PenaltyAreaLine", Vector3.new(lineThickness, 0.08, areaDepth), Vector3.new(-areaWidth / 2, lineY - center.Y, z - sign * (areaDepth / 2)))
		line("PenaltyAreaLine", Vector3.new(lineThickness, 0.08, areaDepth), Vector3.new(areaWidth / 2, lineY - center.Y, z - sign * (areaDepth / 2)))
		line("PenaltyAreaFront", Vector3.new(areaWidth, 0.08, lineThickness), Vector3.new(0, lineY - center.Y, z - sign * areaDepth))
		local goalAreaWidth, goalAreaDepth = 44, 6
		local goalAreaCenterZ = sign * (halfLength - goalAreaDepth / 2)
		line("GoalAreaSide", Vector3.new(lineThickness, 0.08, goalAreaDepth), Vector3.new(-goalAreaWidth / 2, lineY - center.Y, goalAreaCenterZ))
		line("GoalAreaSide", Vector3.new(lineThickness, 0.08, goalAreaDepth), Vector3.new(goalAreaWidth / 2, lineY - center.Y, goalAreaCenterZ))
		line("GoalAreaFront", Vector3.new(goalAreaWidth, 0.08, lineThickness), Vector3.new(0, lineY - center.Y, sign * (halfLength - goalAreaDepth)))
		local spot = createPart(model, "PenaltySpot", Vector3.new(0.8, 0.08, 0.8), center + Vector3.new(0, lineY - center.Y, sign * (halfLength - 12)), lineColor)
		spot.Shape = Enum.PartType.Ball
		spot.CanCollide = false
		local goalCenter = center + Vector3.new(0, thickness / 2 + settings.GoalHeight / 2, sign * (halfLength + settings.GoalDepth / 2))
		local goal = Instance.new("Model")
		goal.Name = sign < 0 and "NorthGoal" or "SouthGoal"
		goal.Parent = model
		local postSize = 0.8
		local goalX = settings.GoalWidth / 2
		local function post(name, size, offset)
			local part = createPart(goal, name, size, goalCenter + offset, lineColor)
			part.CanCollide = true
			return part
		end
		post("LeftPost", Vector3.new(postSize, settings.GoalHeight, postSize), Vector3.new(-goalX, 0, 0))
		post("RightPost", Vector3.new(postSize, settings.GoalHeight, postSize), Vector3.new(goalX, 0, 0))
		post("Crossbar", Vector3.new(settings.GoalWidth + postSize, postSize, postSize), Vector3.new(0, settings.GoalHeight / 2, 0))

		local netColor = Color3.fromRGB(205, 211, 218)
		for _, x in ipairs({ -goalX, 0, goalX }) do
			local net = createPart(goal, "NetSide", Vector3.new(0.15, settings.GoalHeight, settings.GoalDepth), goalCenter + Vector3.new(x, 0, sign * settings.GoalDepth / 2), netColor, Enum.Material.Fabric, 0.55)
			net.CanCollide = false
		end
		for _, y in ipairs({ -settings.GoalHeight / 2, 0, settings.GoalHeight / 2 }) do
			local net = createPart(goal, "NetBack", Vector3.new(settings.GoalWidth, 0.15, 0.15), goalCenter + Vector3.new(0, y, sign * settings.GoalDepth), netColor, Enum.Material.Fabric, 0.55)
			net.CanCollide = false
		end
	end

	return model
end

return PitchGenerator
