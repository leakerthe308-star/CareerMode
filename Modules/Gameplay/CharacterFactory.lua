--!strict

local Players = game:GetService("Players")

local CharacterFactory = {}
CharacterFactory.__index = CharacterFactory

function CharacterFactory.new(context)
	return setmetatable({
		_context = context,
		_source = nil,
		_template = nil,
		_originalState = {},
		_models = {},
	}, CharacterFactory)
end

function CharacterFactory:_captureAndHideOriginal()
	local character = Players.LocalPlayer.Character
	if not character then
		error("Career Mode could not find the local character to clone.", 0)
	end

	self._source = character
	table.clear(self._originalState)

	local previousArchivable = character.Archivable
	character.Archivable = true
	local cloned, template = pcall(function() return character:Clone() end)
	character.Archivable = previousArchivable
	if not cloned or not template then
		error("Career Mode could not create an appearance template: " .. tostring(template), 0)
	end
	self._template = template

	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			self._originalState[descendant] = {
				LocalTransparencyModifier = descendant.LocalTransparencyModifier,
				CanCollide = descendant.CanCollide,
				Anchored = descendant.Anchored,
			}
			descendant.LocalTransparencyModifier = 1
			descendant.CanCollide = false
			if descendant.Name == "HumanoidRootPart" then descendant.Anchored = true end
		elseif descendant:IsA("Humanoid") then
			self._originalState[descendant] = {
				WalkSpeed = descendant.WalkSpeed,
				JumpPower = descendant.JumpPower,
				AutoRotate = descendant.AutoRotate,
			}
			descendant.WalkSpeed = 0
			descendant.JumpPower = 0
			descendant.AutoRotate = false
		elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
			self._originalState[descendant] = {
				Transparency = descendant.Transparency,
			}
			descendant.Transparency = 1
		end
	end
end

function CharacterFactory:_cloneSource()
	local template = self._template
	if not template then
		error("The avatar appearance template is unavailable.", 0)
	end

	local success, clone = pcall(function()
		return template:Clone()
	end)

	if not success or not clone then
		error("Career Mode failed to clone the local avatar: " .. tostring(clone), 0)
	end

	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") or descendant:IsA("Tool") or descendant:IsA("ForceField") then
			descendant:Destroy()
		end
	end

	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	local root = clone:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		clone:Destroy()
		error("The cloned avatar must contain a Humanoid and HumanoidRootPart.", 0)
	end

	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.BreakJointsOnDeath = false
	humanoid.AutoRotate = true
	humanoid.PlatformStand = false
	humanoid.Sit = false

	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end

	for _, descendant in ipairs(clone:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.Massless = descendant ~= root
		end
	end

	root.CanCollide = false
	root.Massless = false
	clone:SetAttribute("CareerModeCharacter", true)

	return clone, humanoid, root
end

function CharacterFactory:Create(parent, position, name)
	if not self._source then
		self:_captureAndHideOriginal()
	end

	local model, humanoid, root = self:_cloneSource()
	model.Name = name
	model.Parent = parent
	model:PivotTo(CFrame.new(position))

	local record = {
		Model = model,
		Humanoid = humanoid,
		Root = root,
	}
	table.insert(self._models, record)
	return record
end

function CharacterFactory:Cleanup()
	for _, record in ipairs(self._models) do
		if record.Model and record.Model.Parent then
			record.Model:Destroy()
		end
	end
	table.clear(self._models)

	for instance, properties in pairs(self._originalState) do
		if instance and instance.Parent then
			for property, value in pairs(properties) do
				pcall(function()
					instance[property] = value
				end)
			end
		end
	end

	table.clear(self._originalState)
	if self._template then
		self._template:Destroy()
		self._template = nil
	end
	self._source = nil
end

return CharacterFactory
