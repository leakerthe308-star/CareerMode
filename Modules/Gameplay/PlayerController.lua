--!strict

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PlayerController = {}
PlayerController.__index = PlayerController

function PlayerController.new(context)
	return setmetatable({
		_context = context,
		_connections = {},
		_keys = {},
		_match = nil,
		_player = nil,
		_camera = nil,
		_savedCameraSubject = nil,
		_savedCameraType = nil,
	}, PlayerController)
end

function PlayerController:Start(match)
	self:Stop()
	local player = match._teams:GetPlayers("North")[1]
	if not player or not player.Humanoid or not player.Root then
		error("Career Mode could not initialize the controlled avatar clone.", 0)
	end

	self._match = match
	self._player = player
	self._camera = Workspace.CurrentCamera
	if self._camera then
		self._savedCameraSubject = self._camera.CameraSubject
		self._savedCameraType = self._camera.CameraType
		self._camera.CameraType = Enum.CameraType.Custom
		self._camera.CameraSubject = player.Humanoid
	end

	table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			self._keys[input.KeyCode] = true
		end
		local controls = self._context.Settings.Controls
		local root = player.Root
		if input.KeyCode == controls.Pass then
			match:PassFromCharacter(root.Position, root.CFrame.LookVector)
		elseif input.KeyCode == controls.Shoot then
			match:ShootFromCharacter(root.Position, root.CFrame.LookVector)
		elseif input.KeyCode == controls.Tackle then
			match:TackleFromCharacter(root.Position, root.CFrame.LookVector)
		end
	end))
	table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			self._keys[input.KeyCode] = nil
		end
	end))
	table.insert(self._connections, RunService.RenderStepped:Connect(function()
		if not self._player or not self._player.Humanoid.Parent then return end
		local camera = Workspace.CurrentCamera
		local forward = camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
		local right = camera and camera.CFrame.RightVector or Vector3.new(1, 0, 0)
		forward = Vector3.new(forward.X, 0, forward.Z)
		right = Vector3.new(right.X, 0, right.Z)
		if forward.Magnitude > 0 then forward = forward.Unit end
		if right.Magnitude > 0 then right = right.Unit end

		local direction = Vector3.zero
		if self._keys[Enum.KeyCode.W] or self._keys[Enum.KeyCode.Up] then direction += forward end
		if self._keys[Enum.KeyCode.S] or self._keys[Enum.KeyCode.Down] then direction -= forward end
		if self._keys[Enum.KeyCode.D] or self._keys[Enum.KeyCode.Right] then direction += right end
		if self._keys[Enum.KeyCode.A] or self._keys[Enum.KeyCode.Left] then direction -= right end
		if direction.Magnitude > 1 then direction = direction.Unit end
		self._player.Humanoid:Move(direction, false)
	end))
end

function PlayerController:Stop()
	for _, connection in ipairs(self._connections) do connection:Disconnect() end
	table.clear(self._connections)
	table.clear(self._keys)
	if self._camera then
		pcall(function()
			self._camera.CameraSubject = self._savedCameraSubject
			self._camera.CameraType = self._savedCameraType or Enum.CameraType.Custom
		end)
	end
	self._camera = nil
	self._savedCameraSubject = nil
	self._savedCameraType = nil
	self._match = nil
	self._player = nil
end

return PlayerController
