--!strict

local KitManager = {}
KitManager.__index = KitManager

local DEFAULT_KITS = {
	North = {
		Color = Color3.fromRGB(35, 105, 235),
		Secondary = Color3.fromRGB(245, 245, 245),
		ShirtTemplate = "",
		PantsTemplate = "",
	},
	South = {
		Color = Color3.fromRGB(220, 55, 55),
		Secondary = Color3.fromRGB(245, 245, 245),
		ShirtTemplate = "",
		PantsTemplate = "",
	},
	Goalkeeper = {
		Color = Color3.fromRGB(245, 190, 35),
		Secondary = Color3.fromRGB(25, 25, 25),
		ShirtTemplate = "",
		PantsTemplate = "",
	},
}

local function makeWeldedPart(parent, bodyPart, name, size, offset, color, material)
	local overlay = Instance.new("Part")
	overlay.Name = name
	overlay.Size = size
	overlay.CFrame = bodyPart.CFrame * offset
	overlay.Color = color
	overlay.Material = material or Enum.Material.Fabric
	overlay.CanCollide = false
	overlay.CanTouch = false
	overlay.CanQuery = false
	overlay.Massless = true
	overlay.Anchored = false
	overlay.Parent = parent

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = bodyPart
	weld.Part1 = overlay
	weld.Parent = overlay
	return overlay
end

local function setClothing(character, kit)
	if kit.ShirtTemplate ~= "" then
		local shirt = character:FindFirstChildOfClass("Shirt") or Instance.new("Shirt")
		shirt.ShirtTemplate = kit.ShirtTemplate
		shirt.Parent = character
	end
	if kit.PantsTemplate ~= "" then
		local pants = character:FindFirstChildOfClass("Pants") or Instance.new("Pants")
		pants.PantsTemplate = kit.PantsTemplate
		pants.Parent = character
	end
end

function KitManager.new(context)
	return setmetatable({
		_context = context,
		_kits = context.Settings.Kits or DEFAULT_KITS,
	}, KitManager)
end

function KitManager:Apply(character, team, number, isGoalkeeper)
	local kit = isGoalkeeper and self._kits.Goalkeeper or self._kits[team]
	if not kit then kit = DEFAULT_KITS[team] end
	setClothing(character, kit)

	local highlight = Instance.new("Highlight")
	highlight.Name = "CareerModeKitHighlight"
	highlight.Adornee = character
	highlight.FillColor = kit.Color
	highlight.FillTransparency = 0.78
	highlight.OutlineColor = kit.Color
	highlight.OutlineTransparency = 0.08
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = character

	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if torso and torso:IsA("BasePart") then
		local front = makeWeldedPart(
			character,
			torso,
			"CareerModeJerseyFront",
			Vector3.new(math.max(0.5, torso.Size.X * 0.82), math.max(0.5, torso.Size.Y * 0.72), 0.035),
			CFrame.new(0, 0, -torso.Size.Z / 2 - 0.025),
			kit.Color
		)

		local surface = Instance.new("SurfaceGui")
		surface.Name = "CareerModeNumber"
		surface.Face = Enum.NormalId.Front
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 48
		surface.Parent = front

		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.Text = tostring(number)
		label.TextColor3 = kit.Secondary
		label.TextScaled = true
		label.Parent = surface

		makeWeldedPart(
			character,
			torso,
			"CareerModeJerseyBack",
			Vector3.new(math.max(0.5, torso.Size.X * 0.82), math.max(0.5, torso.Size.Y * 0.72), 0.035),
			CFrame.new(0, 0, torso.Size.Z / 2 + 0.025) * CFrame.Angles(0, math.pi, 0),
			kit.Color
		)
	end

	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local tag = Instance.new("BillboardGui")
		tag.Name = "CareerModePlayerTag"
		tag.Size = UDim2.fromOffset(110, 22)
		tag.StudsOffset = Vector3.new(0, 2.8, 0)
		tag.AlwaysOnTop = false
		tag.Adornee = head
		tag.Parent = character

		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.Text = isGoalkeeper and ("GK  " .. tostring(number)) or tostring(number)
		label.TextColor3 = kit.Secondary
		label.TextStrokeTransparency = 0.35
		label.TextScaled = true
		label.Parent = tag
	end
end

return KitManager
