--!strict

local GoalkeeperAI = {}
GoalkeeperAI.__index = GoalkeeperAI

function GoalkeeperAI.new(context)
	return setmetatable({
		_context = context,
		_reactionRange = 48,
	}, GoalkeeperAI)
end

function GoalkeeperAI:Step(state, deltaTime)
	for _, goalkeeper in ipairs(state.Goalkeepers) do
		local ball = state.BallPosition
		local attackDirection = state.TeamManager:GetAttackDirection(goalkeeper.Team)
		local ownGoalZ = -attackDirection * state.HalfLength
		local towardGoal = math.abs(ownGoalZ - ball.Z)
		local targetX = math.clamp(ball.X, -state.GoalWidth / 2, state.GoalWidth / 2)
		local targetZ = ownGoalZ + attackDirection * 9
		if towardGoal < self._reactionRange and not state.BallPossession then
			targetZ = ownGoalZ + attackDirection * 4
		end
		state.TeamManager:MoveToward(goalkeeper, Vector3.new(targetX, state.GroundY + 2, targetZ), deltaTime)
		if towardGoal < 7 and (goalkeeper.Position - ball).Magnitude < 5 then
			state.Actions.KeeperClaim(goalkeeper)
		end
	end
end

return GoalkeeperAI
