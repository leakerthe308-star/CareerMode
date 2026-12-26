--!strict

local MatchHUD = {}
MatchHUD.__index = MatchHUD

function MatchHUD.new(parent)
	local label = Instance.new("TextLabel")
	label.Name = "MatchHUD"
	label.Size = UDim2.fromOffset(240, 34)
	label.Position = UDim2.new(0.5, -120, 0, 72)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamMedium
	label.TextScaled = true
	label.Parent = parent
	return setmetatable({ _label = label }, MatchHUD)
end

function MatchHUD:Update(secondsRemaining, status)
	local minutes = math.floor(math.max(0, secondsRemaining) / 60)
	local seconds = math.floor(math.max(0, secondsRemaining) % 60)
	self._label.Text = string.format("%s  %02d:%02d", status, minutes, seconds)
end

function MatchHUD:Destroy()
	self._label:Destroy()
end

return MatchHUD
