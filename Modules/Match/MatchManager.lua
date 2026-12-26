--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MatchManager = {}
MatchManager.__index = MatchManager

function MatchManager.new(context)
	return setmetatable({
		_context = context,
		_state = "Menu",
		_connections = {},
		_elapsed = 0,
		_half = 1,
		_breakRemaining = 0,
		_localCarryDistance = 0,
		_localCarryCredited = false,
		_lastLocalPosition = nil,
		_localMovementDistance = 0,
		_positioningClock = 0,
		_positioningHalfCredited = nil,
		_matchSettings = nil,
		_ui = nil,
		_world = nil,
	}, MatchManager)
end

function MatchManager:OpenMenu()
	local modules = self._context.Modules
	self._matchSettings = modules["Modules/Match/MatchSettings.lua"].Resolve(self._context.Settings.Match)
	local mainMenu = modules["Modules/UI/MainMenu.lua"]
	local player = self._context.Profile
	self._ui = mainMenu.new(self._context, function()
		self:StartMatch()
	end)
	local careerUI = modules["Modules/UI/CareerUI.lua"].new(self._ui._gui, player, self._context.Attributes)
	local toggle = Instance.new("TextButton")
	toggle.Name = "CareerToggle"
	toggle.Size = UDim2.fromOffset(150, 34)
	toggle.Position = UDim2.new(1, -165, 1, -48)
	toggle.Text = "Career Profile"
	toggle.Parent = self._ui._gui
	self._careerToggleConnection = toggle.Activated:Connect(function()
		careerUI:SetVisible(not careerUI._frame.Visible)
	end)
	self._careerUI = careerUI
	self._menuToggle = toggle
	self._state = "Menu"
	table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape then
			self:Shutdown()
		end
	end))
end

function MatchManager:StartMatch()
	if self._state == "Playing" then return end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then error("Career Mode cannot start until your character has spawned.", 0) end

	local modules = self._context.Modules
	local center = root.Position - Vector3.new(0, 3, 0)
	self._environment = modules["Modules/World/EnvironmentManager.lua"].new(self._context)
	self._world = self._environment:Create(center)
	self._teams = modules["Modules/Match/TeamManager.lua"].new(self._context)
	local teams = self._teams:Create(self._world, center, root)
	self._tracker = modules["Modules/Match/MatchTracker.lua"].new()
	self._tracker:Start()
	self._ball = modules["Modules/Gameplay/BallController.lua"].new(self._context)
	self._ball:Start(self._world, center, function(team, scorer)
		self._tracker:Goal(team, scorer)
		if scorer and scorer.IsLocal and scorer.Team == team then
			self._context.Evaluator:Record({ Type = "EffectiveShot", Success = true })
		end
		self._context.Logger:Info(team .. " scored.")
		self._scoreboard:Update(self._tracker.Score)
	end)
	self._ai = modules["Modules/Gameplay/FootballAI.lua"].new(self._context)
	self._goalkeeperAI = modules["Modules/Gameplay/GoalkeeperAI.lua"].new(self._context)
	self._playerController = modules["Modules/Gameplay/PlayerController.lua"].new(self._context)
	self._playerController:Start(self)

	local gui = self._ui._gui
	self._scoreboard = modules["Modules/UI/Scoreboard.lua"].new(gui)
	self._matchHUD = modules["Modules/UI/MatchHUD.lua"].new(gui)
	self._scoreboard:Update(self._tracker.Score)
	self._state = "Playing"
	self._elapsed = 0
	self._half = 1
	self._localCarryDistance = 0
	self._localCarryCredited = false
	self._lastLocalPosition = root.Position
	self._localMovementDistance = 0
	self._localCarryOrigin = nil
	self._positioningClock = 0
	self._positioningHalfCredited = nil
	self._ball:SetPossession(teams.North[1])
	self._context.Evaluator:BeginMatch()
	table.insert(self._connections, Players.LocalPlayer.CharacterAdded:Connect(function(newCharacter)
		task.defer(function()
			local newRoot = newCharacter:FindFirstChild("HumanoidRootPart")
			if newRoot and self._state == "Playing" then
				self._teams:SetLocalRoot(newRoot)
				self._playerController:Start(self)
			end
		end)
	end))
	table.insert(self._connections, RunService.Heartbeat:Connect(function(deltaTime)
		self:_step(deltaTime)
	end))
	self._context.Logger:Info("Local match started with 11 participants per side.")
end

function MatchManager:_step(deltaTime)
	if self._state ~= "Playing" then return end
	if self._breakRemaining > 0 then
		self._breakRemaining -= deltaTime
		self._matchHUD:Update(self._breakRemaining, "HALF-TIME")
		if self._breakRemaining <= 0 then
			if self._half == 1 then
				self._half = 2
				self._elapsed = 0
				self._teams:SwapEnds()
				self._ball:SwapEnds()
				self._ball:Reset(self._ball._center)
				self._ball:SetPossession(self._teams:GetPlayers("North")[1])
			else
				self:_finishMatch()
			end
		end
		return
	end
	self._elapsed += deltaTime
	self._ball:Step(deltaTime)
	self._teams:UpdateLocalPlayer()
	self:_updatePossession()
	self:_recordLocalPerformance(deltaTime)
	local allPlayers = self._teams:GetAllPlayers()
	local opponents = { North = self._teams:GetPlayers("South"), South = self._teams:GetPlayers("North") }
	local state = {
		BallPosition = self._ball:GetPosition(),
		BallPossession = self._ball:GetPossession(),
		PossessionTeam = self._ball:GetPossession() and self._ball:GetPossession().Team,
		Players = allPlayers,
		Opponents = opponents,
		TeamManager = self._teams,
		HalfLength = self._context.Settings.World.PitchLength / 2,
		GoalWidth = self._context.Settings.World.GoalWidth,
		GroundY = self._ball._center.Y + 1,
		Goalkeepers = {},
		Actions = {
			Shoot = function(player) self:_aiShoot(player) end,
			Pass = function(player, teammate) self:_aiPass(player, teammate) end,
			Dribble = function(player, goalZ) self:_aiDribble(player, goalZ, deltaTime) end,
			Tackle = function(player, opponent) self:_aiTackle(player, opponent) end,
			KeeperClaim = function(player) self._ball:SetPossession(player) end,
		},
	}
	for _, player in ipairs(allPlayers) do
		player.HasBall = state.BallPossession == player
		if player.IsGoalkeeper then table.insert(state.Goalkeepers, player) end
	end
	self._ai:Step(deltaTime, state)
	self._goalkeeperAI:Step(state, deltaTime)
	local duration = self._matchSettings.HalfDurationSeconds
	if self._elapsed >= duration then
		if self._half == 1 then
			self._breakRemaining = self._matchSettings.IntermissionSeconds
			self._ball:Reset(self._ball._center)
		else
			self:_finishMatch()
		end
	end
	local remaining = math.max(0, duration - self._elapsed)
	self._matchHUD:Update(remaining, self._half == 1 and "1ST HALF" or "2ND HALF")
	self._scoreboard:Update(self._tracker.Score)
end

function MatchManager:_updatePossession()
	if self._ball:GetPossession() then return end
	if self._ball._velocity.Magnitude > 15 then return end
	local position = self._ball:GetPosition()
	local nearest, nearestDistance = nil, 5
	for _, player in ipairs(self._teams:GetAllPlayers()) do
		if player.Root and player.Root.Parent then
			local distance = (player.Position - position).Magnitude
			if distance < nearestDistance then nearest, nearestDistance = player, distance end
		end
	end
	if nearest then
		local lastShooter = self._ball:GetLastShooter()
		local lastAction = self._ball:GetLastAction()
		self._ball:SetPossession(nearest)
		if lastShooter and lastShooter.IsLocal and lastAction == "pass" and nearest.Team == "North" and nearest ~= lastShooter then
			self._context.Evaluator:Record({ Type = "AccuratePass", Success = true })
		end
		self._ball:ClearLastAction()
		if nearest.IsLocal then self._context.Evaluator:Record({ Type = "GoodPositioning", Success = true }) end
	end
end

function MatchManager:_recordLocalPerformance(deltaTime)
	local user = self._teams:GetPlayers("North")[1]
	if not user or not user.Root or not user.Root.Parent then return end
	local position = user.Root.Position
	if self._lastLocalPosition then
		local distance = (position - self._lastLocalPosition).Magnitude
		self._localMovementDistance += distance
		if self._localMovementDistance >= 100 then
			self._localMovementDistance -= 100
			self._context.Evaluator:Record({ Type = "EffectiveMovement", Success = true })
		end
	end
	self._lastLocalPosition = position

	if self._ball:GetPossession() == user then
		self._localCarryDistance += (position - (self._localCarryOrigin or position)).Magnitude
		self._localCarryOrigin = position
		if self._localCarryDistance >= 10 and not self._localCarryCredited then
			self._localCarryCredited = true
			self._context.Evaluator:Record({ Type = "SuccessfulDribble", Success = true })
		end
	else
		self._localCarryDistance = 0
		self._localCarryOrigin = nil
		self._localCarryCredited = false
	end

	self._positioningClock += deltaTime
	if self._positioningClock >= 30 then
		self._positioningClock = 0
		local ball = self._ball:GetPosition()
		local attackDirection = self._teams:GetAttackDirection("North")
		local isUsefulSupport = self._ball:GetPossession()
			and self._ball:GetPossession().Team == "North"
			and (position.Z - ball.Z) * attackDirection > 0
			and (position - ball).Magnitude >= 12
			and (position - ball).Magnitude <= 55
		if isUsefulSupport and self._positioningHalfCredited ~= self._half then
			self._positioningHalfCredited = self._half
			self._context.Evaluator:Record({ Type = "GoodPositioning", Success = true })
		end
	end
end

function MatchManager:_aiShoot(player)
	if self._ball:GetPossession() ~= player then return end
	local goalZ = self._teams:GetAttackDirection(player.Team) * self._context.Settings.World.PitchLength / 2
	local direction = Vector3.new(-player.Position.X * 0.12, 0.16, goalZ - player.Position.Z)
	self._ball:Kick(direction, self._context.Settings.Physics.ShotSpeed, player)
end

function MatchManager:_aiPass(player, teammate)
	if self._ball:GetPossession() ~= player then return end
	self._ball:Pass(teammate.Position + Vector3.new(0, 1, 0), self._context.Settings.Physics.PassSpeed, player)
end

function MatchManager:_aiDribble(player, goalZ, deltaTime)
	if self._ball:GetPossession() ~= player then return end
	local target = Vector3.new(player.Position.X * 0.8, player.Position.Y, goalZ)
	self._teams:MoveToward(player, target, deltaTime * 1.25)
end

function MatchManager:_aiTackle(player, opponent)
	if (player.Position - opponent.Position).Magnitude <= 7 and self._ball:GetPossession() == opponent then
		self._ball:SetPossession(player)
		if player.Team == "North" then self._context.Evaluator:Record({ Type = "SuccessfulTackle", Success = true }) end
	end
end

function MatchManager:PassFromCharacter(position, lookVector)
	local user = self._teams:GetPlayers("North")[1]
	if self._ball:GetPossession() ~= user then return end
	local target = self._teams:FindSupport(user, self._ball:GetPosition())
	if target then
		local passRating = self._context.Profile.Attributes.Pass
		local power = self._context.Settings.Physics.PassSpeed * (0.8 + passRating / 250)
		self._ball:Pass(target.Position, power, user)
	else
		self._ball:Kick(lookVector, self._context.Settings.Physics.PassSpeed, user)
	end
end

function MatchManager:ShootFromCharacter(position, lookVector)
	local user = self._teams:GetPlayers("North")[1]
	if self._ball:GetPossession() ~= user then return end
	local target = Vector3.new(0, 0.15, self._teams:GetAttackDirection("North"))
	local direction = lookVector:Lerp(target, 0.45)
	local shootRating = self._context.Profile.Attributes.Shoot
	local power = self._context.Settings.Physics.ShotSpeed * (0.8 + shootRating / 250)
	self._ball:Kick(direction, power, user, "shot")
end

function MatchManager:TackleFromCharacter(position, lookVector)
	local user = self._teams:GetPlayers("North")[1]
	local opponents = self._teams:GetPlayers("South")
	local nearest, distance = nil, 8
	for _, opponent in ipairs(opponents) do
		local current = (opponent.Position - position).Magnitude
		if current < distance then nearest, distance = opponent, current end
	end
	local tackleRange = 5 + self._context.Profile.Attributes.Defense * 0.04
	if nearest and distance <= tackleRange and self._ball:GetPossession() == nearest then
		self._ball:SetPossession(user)
		self._context.Evaluator:Record({ Type = "SuccessfulTackle", Success = true })
	end
end

function MatchManager:_finishMatch()
	if self._state ~= "Playing" then return end
	self._state = "Full-time"
	self._context.Progression:ApplyMatchResult(self._context.Evaluator:Evaluate())
	if self._careerUI then self._careerUI:Refresh(); self._careerUI:SetVisible(true) end
	self._context.Logger:Info(string.format("Full-time: North %d - %d South", self._tracker.Score.North, self._tracker.Score.South))
end

function MatchManager:Shutdown()
	for _, connection in ipairs(self._connections) do connection:Disconnect() end
	table.clear(self._connections)
	if self._careerToggleConnection then
		self._careerToggleConnection:Disconnect()
		self._careerToggleConnection = nil
	end
	if self._playerController then self._playerController:Stop() end
	if self._ball then self._ball:Cleanup() end
	if self._teams then self._teams:Cleanup() end
	if self._environment then self._environment:Cleanup() end
	if self._scoreboard then self._scoreboard:Destroy() end
	if self._matchHUD then self._matchHUD:Destroy() end
	if self._careerUI then self._careerUI:Destroy() end
	if self._ui then self._ui:Destroy() end
	self._state = "Stopped"
end

return MatchManager
