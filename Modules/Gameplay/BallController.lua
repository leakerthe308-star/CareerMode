--!strict

local BallController = {}
BallController.__index = BallController

function BallController.new(context)
	local world = context.Settings.World
	local physics = context.Settings.Physics
	local ball = Instance.new("Part")
	ball.Name = "CareerBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * (physics.BallRadius * 2)
	ball.Anchored = true
	ball.CanCollide = false
	ball.Color = Color3.fromRGB(245, 245, 240)
	ball.Material = Enum.Material.SmoothPlastic
	ball.Parent = nil

	return setmetatable({
		_part = ball,
		_radius = physics.BallRadius,
		_physics = context.Modules["Modules/Gameplay/PhysicsController.lua"].new(context.Settings.Physics),
		_velocity = Vector3.zero,
		_possession = nil,
		_pitchLength = world.PitchLength,
		_pitchWidth = world.PitchWidth,
		_goalWidth = world.GoalWidth,
		_goalHeight = world.GoalHeight,
		_attackDirection = { North = -1, South = 1 },
		_onGoal = nil,
	}, BallController)
end

function BallController:Start(parent, center, onGoal)
	self._part.Parent = parent
	self._center = center
	self._physics:SetGroundHeight(center.Y + 0.5)
	self._onGoal = onGoal
	self:Reset(center)
end

function BallController:Reset(position)
	self._part.Position = position + Vector3.new(0, self._radius + 0.5, 0)
	self._velocity = Vector3.zero
	self._possession = nil
	self._lastShooter = nil
	self._lastAction = nil
end

function BallController:GetPosition()
	return self._part.Position
end

function BallController:GetPossession()
	return self._possession
end

function BallController:GetLastShooter()
	return self._lastShooter
end

function BallController:GetLastAction()
	return self._lastAction
end

function BallController:ClearLastAction()
	self._lastShooter = nil
	self._lastAction = nil
end

function BallController:SwapEnds()
	self._attackDirection.North *= -1
	self._attackDirection.South *= -1
end

function BallController:SetPossession(player)
	self._possession = player
	self._velocity = Vector3.zero
	self:ClearLastAction()
end

function BallController:Kick(direction, power, shooter, actionType)
	if direction.Magnitude < 0.01 then
		return false
	end
	self._possession = nil
	self._velocity = direction.Unit * power
	self._lastShooter = shooter
	self._lastAction = actionType or "kick"
	return true
end

function BallController:Pass(targetPosition, power, passer)
	local direction = targetPosition - self._part.Position
	return self:Kick(direction, power, passer, "pass")
end

function BallController:Step(deltaTime)
	if not self._part.Parent then
		return
	end
	if self._possession then
		local root = self._possession.Root
		if root and root.Parent then
			self._part.Position = root.Position + root.CFrame.LookVector * 3 + Vector3.new(0, -2, 0)
			self:_checkGoal(self._part.Position)
			return
		end
		self._possession = nil
	end

	local position, velocity = self._physics:Step(self._part.Position, self._velocity, math.min(deltaTime, 0.05), self._radius)
	local friction = math.clamp(1 - deltaTime * 0.55, 0, 1)
	self._velocity = Vector3.new(velocity.X * friction, velocity.Y, velocity.Z * friction)
	self._part.Position = position
	self:_checkGoal(position)
end

function BallController:_checkGoal(position)
	local relative = position - self._center
	local halfLength = self._pitchLength / 2
	if math.abs(relative.Z) <= halfLength or math.abs(relative.X) >= self._goalWidth / 2 then
		return
	end
	if position.Y - self._center.Y > self._goalHeight + 1 then
		return
	end
	local scoringTeam = relative.Z * self._attackDirection.North > 0 and "North" or "South"
	if self._onGoal then
		self._onGoal(scoringTeam, self._lastShooter)
	end
	self:Reset(self._center)
end

function BallController:Cleanup()
	if self._part then
		self._part:Destroy()
	end
end

return BallController
