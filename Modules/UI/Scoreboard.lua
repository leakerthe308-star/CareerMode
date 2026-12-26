--!strict

local Scoreboard = {}
Scoreboard.__index = Scoreboard

function Scoreboard.new(parent)
	local label = Instance.new("TextLabel")
	label.Name = "Scoreboard"
	label.Size = UDim2.fromOffset(260, 50)
	label.Position = UDim2.new(0.5, -130, 0, 18)
	label.BackgroundColor3 = Color3.fromRGB(18, 24, 32)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = parent
	return setmetatable({ _label = label }, Scoreboard)
end

function Scoreboard:Update(score)
	self._label.Text = string.format("NORTH  %d  -  %d  SOUTH", score.North, score.South)
end

function Scoreboard:Destroy()
	self._label:Destroy()
end

return Scoreboard
