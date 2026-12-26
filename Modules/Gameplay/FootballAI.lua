--!strict

local FootballAI = {}
FootballAI.__index = FootballAI

function FootballAI.new(context)
	return setmetatable({
		_context = context,
		_decisionClock = 0,
	}, FootballAI)
end

local function nearestOpponent(player, opponents)
	local nearest, nearestDistance = nil, math.huge
	for _, opponent in ipairs(opponents) do
		local distance = (opponent.Position - player.Position).Magnitude
		if distance < nearestDistance then
			nearest, nearestDistance = opponent, distance
		end
	end
	return nearest, nearestDistance
end

function FootballAI:Step(deltaTime, state)
	self._decisionClock += deltaTime
	if self._decisionClock < 0.32 then return end
	self._decisionClock = 0
	local ballPosition = state.BallPosition
	for _, player in ipairs(state.Players) do
		if player.IsGoalkeeper or player.IsLocal then continue end
		local teamHasBall = state.PossessionTeam == player.Team
		local nearest = nearestOpponent(player, state.Opponents[player.Team])
		local target
		if player.HasBall then
			local goalZ = state.TeamManager:GetAttackDirection(player.Team) * state.HalfLength
			local distanceToGoal = math.abs(goalZ - player.Position.Z)
			if distanceToGoal < 72 and nearest and (nearest.Position - player.Position).Magnitude > 12 then
				state.Actions.Shoot(player)
			elseif nearest and (nearest.Position - player.Position).Magnitude < 28 then
				local teammate = state.TeamManager:FindSupport(player, state.BallPosition)
				if teammate and (teammate.Position - player.Position).Magnitude < 70 then
					state.Actions.Pass(player, teammate)
				else
					state.Actions.Dribble(player, goalZ)
				end
			else
				state.Actions.Dribble(player, goalZ)
			end
		elseif teamHasBall then
			target = state.TeamManager:SupportPosition(player, ballPosition)
		else
			target = state.TeamManager:DefensivePosition(player, ballPosition)
			if nearest and nearest.HasBall and (nearest.Position - player.Position).Magnitude < 10 then
				state.Actions.Tackle(player, nearest)
			end
		end
		if target then
			state.TeamManager:MoveToward(player, target, deltaTime)
		end
	end
end

return FootballAI
