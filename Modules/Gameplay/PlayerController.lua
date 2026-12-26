--!strict

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local PlayerController = {}
PlayerController.__index = PlayerController

function PlayerController.new(context)
	return setmetatable({
		_context = context,
		_connections = {},
		_actions = nil,
		_savedWalkSpeed = nil,
		_humanoid = nil,
		_careerSpeed = nil,
	}, PlayerController)
end

function PlayerController:Start(match)
	self:Stop()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		error("Career Mode requires a spawned local character with a HumanoidRootPart.", 0)
	end
	self._humanoid = humanoid
	self._savedWalkSpeed = humanoid.WalkSpeed
	self._careerSpeed = math.clamp(12 + self._context.Profile.Attributes.Speed * 0.12, 12, 24)
	humanoid.WalkSpeed = self._careerSpeed
	self._actions = match
	table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		local controls = self._context.Settings.Controls
		if input.KeyCode == controls.Pass then
			match:PassFromCharacter(root.Position, root.CFrame.LookVector)
		elseif input.KeyCode == controls.Shoot then
			match:ShootFromCharacter(root.Position, root.CFrame.LookVector)
		elseif input.KeyCode == controls.Tackle then
			match:TackleFromCharacter(root.Position, root.CFrame.LookVector)
		end
	end))
end

function PlayerController:Stop()
	for _, connection in ipairs(self._connections) do
		connection:Disconnect()
	end
	table.clear(self._connections)
	if self._humanoid and self._humanoid.Parent then
		if self._savedWalkSpeed then self._humanoid.WalkSpeed = self._savedWalkSpeed end
	end
	self._humanoid = nil
	self._savedWalkSpeed = nil
	self._careerSpeed = nil
	self._actions = nil
end

return PlayerController
