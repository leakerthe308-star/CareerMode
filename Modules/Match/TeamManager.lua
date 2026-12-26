--!strict

local TeamManager = {}
TeamManager.__index = TeamManager

local HOME_FORMATION = {
	{ 0, 0, 0 }, { 0, 0, 0 }, { -30, 0, 66 }, { -10, 0, 72 }, { 10, 0, 72 },
	{ 30, 0, 66 }, { -24, 0, 25 }, { 0, 0, 30 }, { 24, 0, 25 },
	{ -17, 0, -40 }, { 17, 0, -40 },
}
local AWAY_FORMATION = {
	{ 0, 0, 0 }, { -30, 0, -66 }, { -10, 0, -72 }, { 10, 0, -72 }, { 30, 0, -66 },
	{ -36, 0, -25 }, { -12, 0, -25 }, { 12, 0, -25 }, { 36, 0, -25 },
	{ -17, 0, 40 }, { 17, 0, 40 },
}
local ROLES = { "Goalkeeper", "Defender", "Defender", "Defender", "Defender", "Midfielder", "Midfielder", "Midfielder", "Midfielder", "Forward", "Forward" }

function TeamManager.new(context)
	local modules = context.Modules
	return setmetatable({
		_context = context,
		_teams = { North = {}, South = {} },
		_center = nil,
		_attackDirection = { North = -1, South = 1 },
		_factory = modules["Modules/Gameplay/CharacterFactory.lua"].new(context),
		_animator = modules["Modules/Gameplay/CharacterAnimator.lua"].new(context),
		_kits = modules["Modules/Match/KitManager.lua"].new(context),
	}, TeamManager)
end

function TeamManager:Create(parent, center)
	self:Cleanup()
	self._center = center
	local formations = { North = HOME_FORMATION, South = AWAY_FORMATION }
	for team, formation in pairs(formations) do
		for index, offset in ipairs(formation) do
			local isLocal = team == "North" and index == 1
			local isGoalkeeper = team == "South" and index == 1 or team == "North" and index == 2
			local sign = team == "North" and 1 or -1
			local position
			if isGoalkeeper then
				position = center + Vector3.new(0, 0, sign * (self._context.Settings.World.PitchLength / 2 - 10))
			else
				position = center + Vector3.new(offset[1], 0, offset[3])
			end

			local record = self._factory:Create(parent, position, team .. "Player" .. index)
			local role = isLocal and self._context.Profile.Position or (isGoalkeeper and "Goalkeeper" or ROLES[index])
			local speed = isLocal and (12 + self._context.Profile.Attributes.Speed * 0.12) or 18 + (index % 4) * 1.1
			record.Humanoid.WalkSpeed = speed
			record.Humanoid.JumpPower = 0
			record.Humanoid.UseJumpPower = true
			self._kits:Apply(record.Model, team, isLocal and 23 or index, isGoalkeeper)
			self._animator:Attach(record.Model, record.Humanoid)

			table.insert(self._teams[team], {
				Id = team .. tostring(index),
				Team = team,
				Role = role,
				Model = record.Model,
				Humanoid = record.Humanoid,
				Root = record.Root,
				Position = record.Root.Position,
				IsLocal = isLocal,
				IsGoalkeeper = isGoalkeeper,
				HasBall = false,
				Speed = speed,
			})
		end
	end
	return self._teams
end

function TeamManager:StepAnimations()
	self._animator:Step()
end

function TeamManager:GetPlayers(team)
	return self._teams[team]
end

function TeamManager:GetAllPlayers()
	local result = {}
	for _, team in ipairs({ "North", "South" }) do
		for _, player in ipairs(self._teams[team]) do table.insert(result, player) end
	end
	return result
end

function TeamManager:UpdateLocalPlayer()
	for _, player in ipairs(self._teams.North) do
		if player.IsLocal and player.Root and player.Root.Parent then
			player.Position = player.Root.Position
		end
	end
end

function TeamManager:GetAttackDirection(team)
	return self._attackDirection[team]
end

function TeamManager:SwapEnds()
	self._attackDirection.North *= -1
	self._attackDirection.South *= -1
	for _, players in pairs(self._teams) do
		for _, player in ipairs(players) do
			player.Position = Vector3.new(player.Position.X, player.Position.Y, 2 * self._center.Z - player.Position.Z)
			if player.Model and player.Model.Parent then
				player.Model:PivotTo(CFrame.new(player.Position) * player.Root.CFrame.Rotation)
			end
		end
	end
end

function TeamManager:SetLocalRoot(root)
	local player = self._teams.North[1]
	if player then
		player.Root = root
		player.Position = root.Position
	end
end

function TeamManager:MoveToward(player, target, deltaTime)
	if player.IsLocal or not player.Humanoid or not player.Humanoid.Parent then return end
	local offset = Vector3.new(target.X - player.Position.X, 0, target.Z - player.Position.Z)
	if offset.Magnitude < 0.8 then
		player.Humanoid:Move(Vector3.zero, false)
		return
	end
	player.Humanoid.WalkSpeed = player.Speed or 18
	player.Humanoid:Move(offset.Unit, false)
	player.Humanoid:MoveTo(Vector3.new(target.X, player.Position.Y, target.Z))
	player.Position = player.Root.Position
end

function TeamManager:SupportPosition(player, ballPosition)
	local sign = self:GetAttackDirection(player.Team)
	local index = tonumber(player.Id:match("%d+")) or 1
	local lane = ((index % 3) - 1) * 24
	return Vector3.new(ballPosition.X + lane, player.Position.Y, ballPosition.Z + sign * 20)
end

function TeamManager:DefensivePosition(player, ballPosition)
	local attackSign = self:GetAttackDirection(player.Team)
	local ownGoal = self._center.Z + attackSign * -160
	local target = ballPosition:Lerp(Vector3.new(self._center.X, ballPosition.Y, ownGoal), 0.28)
	return Vector3.new(target.X, player.Position.Y, target.Z - attackSign * 12)
end

function TeamManager:FindSupport(player, ballPosition)
	local support, best = nil, -math.huge
	for _, teammate in ipairs(self._teams[player.Team]) do
		if teammate ~= player and not teammate.IsGoalkeeper then
			local distance = (teammate.Position - player.Position).Magnitude
			if distance > 5 and distance < 78 then
				local forward = (player.Position.Z - teammate.Position.Z) * self:GetAttackDirection(player.Team) * -1
				local score = forward - math.abs(teammate.Position.X - ballPosition.X) * 0.2
				if score > best then support, best = teammate, score end
			end
		end
	end
	return support
end

function TeamManager:Cleanup()
	self._animator:Cleanup()
	for _, players in pairs(self._teams) do
		for _, player in ipairs(players) do
			if player.Model and player.Model.Parent then player.Model:Destroy() end
		end
		table.clear(players)
	end
	self._factory:Cleanup()
end

return TeamManager
