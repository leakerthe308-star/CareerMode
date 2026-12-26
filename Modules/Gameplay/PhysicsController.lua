--!strict

local PhysicsController = {}
PhysicsController.__index = PhysicsController

function PhysicsController.new(configuration)
	return setmetatable({
		_gravity = configuration.Gravity,
		_friction = configuration.Friction,
		_groundY = nil,
	}, PhysicsController)
end

function PhysicsController:SetGroundHeight(height)
	self._groundY = height
end

function PhysicsController:Step(position, velocity, deltaTime, radius)
	local nextVelocity = velocity + Vector3.new(0, -self._gravity * deltaTime, 0)
	local nextPosition = position + nextVelocity * deltaTime
	if self._groundY and nextPosition.Y - radius <= self._groundY then
		nextPosition = Vector3.new(nextPosition.X, self._groundY + radius, nextPosition.Z)
		nextVelocity = Vector3.new(nextVelocity.X * self._friction, math.max(0, -nextVelocity.Y * 0.28), nextVelocity.Z * self._friction)
	end
	return nextPosition, nextVelocity
end

return PhysicsController
