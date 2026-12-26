--!strict

local CharacterAnimator = {}
CharacterAnimator.__index = CharacterAnimator

local ANIMATIONS = {
	R6 = {
		Idle = "rbxassetid://180435571",
		Walk = "rbxassetid://180426354",
		Run = "rbxassetid://180426354",
	},
	R15 = {
		Idle = "rbxassetid://507766666",
		Walk = "rbxassetid://507777826",
		Run = "rbxassetid://507767714",
	},
}

function CharacterAnimator.new(context)
	return setmetatable({
		_context = context,
		_controllers = {},
	}, CharacterAnimator)
end

function CharacterAnimator:Attach(model, humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	local rigAnimations = humanoid.RigType == Enum.HumanoidRigType.R6 and ANIMATIONS.R6 or ANIMATIONS.R15
	local tracks = {}

	for name, animationId in pairs(rigAnimations) do
		local animation = Instance.new("Animation")
		animation.Name = "CareerMode" .. name
		animation.AnimationId = animationId
		local success, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		animation:Destroy()
		if success and track then
			track.Looped = true
			track.Priority = name == "Idle" and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Movement
			tracks[name] = track
		end
	end

	local controller = {
		Model = model,
		Humanoid = humanoid,
		Tracks = tracks,
		Current = nil,
	}

	function controller:Play(name, speed)
		if self.Current == name then
			local currentTrack = self.Tracks[name]
			if currentTrack then currentTrack:AdjustSpeed(speed or 1) end
			return
		end

		for trackName, track in pairs(self.Tracks) do
			if trackName == name then
				if not track.IsPlaying then track:Play(0.15) end
				track:AdjustSpeed(speed or 1)
			elseif track.IsPlaying then
				track:Stop(0.15)
			end
		end
		self.Current = name
	end

	function controller:Update()
		if not self.Model.Parent or not self.Humanoid.Parent then return end
		local moving = self.Humanoid.MoveDirection.Magnitude > 0.05
		if not moving then
			self:Play("Idle", 1)
		elseif self.Humanoid.WalkSpeed >= 20 then
			self:Play("Run", math.clamp(self.Humanoid.WalkSpeed / 16, 0.8, 1.5))
		else
			self:Play("Walk", math.clamp(self.Humanoid.WalkSpeed / 12, 0.8, 1.35))
		end
	end

	function controller:Destroy()
		for _, track in pairs(self.Tracks) do
			pcall(function() track:Stop(0.1); track:Destroy() end)
		end
		table.clear(self.Tracks)
	end

	controller:Play("Idle", 1)
	table.insert(self._controllers, controller)
	return controller
end

function CharacterAnimator:Step()
	for index = #self._controllers, 1, -1 do
		local controller = self._controllers[index]
		if not controller.Model.Parent then
			controller:Destroy()
			table.remove(self._controllers, index)
		else
			controller:Update()
		end
	end
end

function CharacterAnimator:Cleanup()
	for _, controller in ipairs(self._controllers) do
		controller:Destroy()
	end
	table.clear(self._controllers)
end

return CharacterAnimator
