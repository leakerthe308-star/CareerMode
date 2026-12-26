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

function TeamManager.new(context)
	return setmetatable({
		_context = context,
		_teams = { North = {}, South = {} },
		_center = nil,
		_attackDirection = { North = -1, South = 1 },
	}, TeamManager)
end

local function makeMarker(parent, team, index)
	local body = Instance.new("Part")
	body.Name = team .. "Player" .. index
	body.Shape = Enum.PartType.Cylinder
	body.Size = Vector3.new(2.5, 2, 2)
	body.Anchored = true
	body.CanCollide = false
	body.Material = Enum.Material.SmoothPlastic
	body.Color = team == "North" and Color3.fromRGB(60, 125, 255) or Color3.fromRGB(242, 70, 62)
	body.Parent = parent
	return body
end

function TeamManager:Create(parent, center, localRoot)
	self:Cleanup()
	self._center = center
	local formations = { North = HOME_FORMATION, South = AWAY_FORMATION }
	local roles = { "Goalkeeper", "Defender", "Defender", "Defender", "Defender", "Midfielder", "Midfielder", "Midfielder", "Midfielder", "Forward", "Forward" }
	for team, formation in pairs(formations) do
		for index, offset in ipairs(formation) do
			if team == "North" and index == 1 then
				local root = localRoot
				table.insert(self._teams[team], {
					Id = "LocalPlayer", Team = team, Role = self._context.Profile.Position,
					Root = root, Position = root.Position, IsLocal = true, IsGoalkeeper = false, HasBall = false,
				})
				continue
			end
			local marker = makeMarker(parent, team, index)
			local isGoalkeeper = index == 1 or (team == "North" and index == 2)
			local keeperSign = team == "North" and 1 or -1
			local position
			if isGoalkeeper then
				position = center + Vector3.new(0, 2, keeperSign * (self._context.Settings.World.PitchLength / 2 - 10))
			else
				position = center + Vector3.new(offset[1], 2, offset[3])
			end
			local role = roles[index]
			if team == "North" then
				role = index == 2 and "Goalkeeper" or roles[index]
				if index == 1 then role = "Forward" end
			end
			marker.Position = position
			table.insert(self._teams[team], {
				Id = team .. tostring(index), Team = team, Role = role,
				Root = marker, Marker = marker, Position = position, IsGoalkeeper = isGoalkeeper, HasBall = false,
				Speed = 21 + (index % 4) * 1.2,
			})
		end
	end
	return self._teams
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
	local player = self._teams.North[1]
	if player and player.Root and player.Root.Parent then
		player.Position = player.Root.Position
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
			if not player.IsLocal then
				player.Position = Vector3.new(player.Position.X, player.Position.Y, 2 * self._center.Z - player.Position.Z)
				player.Root.Position = player.Position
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
	if player.IsLocal or not player.Root or not player.Root.Parent then return end
	local offset = target - player.Position
	if offset.Magnitude < 0.1 then return end
	local maximum = (player.Speed or 18) * deltaTime
	local movement = offset.Unit * math.min(maximum, offset.Magnitude)
	player.Position += Vector3.new(movement.X, 0, movement.Z)
	player.Root.Position = player.Position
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
	for _, players in pairs(self._teams) do
		for _, player in ipairs(players) do
			if player.Marker then player.Marker:Destroy() end
		end
		table.clear(players)
	end
end

return TeamManager
