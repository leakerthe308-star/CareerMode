--!strict

local CareerUI = {}
CareerUI.__index = CareerUI

function CareerUI.new(parent, profile, attributes)
	local frame = Instance.new("Frame")
	frame.Name = "CareerPanel"
	frame.Size = UDim2.fromOffset(250, 260)
	frame.Position = UDim2.new(1, -270, 0, 20)
	frame.BackgroundColor3 = Color3.fromRGB(20, 25, 34)
	frame.BackgroundTransparency = 0.1
	frame.Visible = false
	frame.Parent = parent
	local text = Instance.new("TextLabel")
	text.Name = "Attributes"
	text.Size = UDim2.new(1, -20, 1, -20)
	text.Position = UDim2.fromOffset(10, 10)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.Font = Enum.Font.Gotham
	text.TextSize = 17
	text.Parent = frame
	local self = setmetatable({ _frame = frame, _text = text, _profile = profile, _attributes = attributes }, CareerUI)
	self:Refresh()
	return self
end

function CareerUI:Refresh()
	local lines = { self._profile.Name, "Position: " .. self._profile.Position, "Overall: " .. self._attributes.GetOverall(self._profile.Attributes, self._profile.Position) }
	for _, name in ipairs(self._attributes.Names) do
		local value = self._profile.Attributes[name]
		table.insert(lines, string.format("%s: %d (%s)", name, math.floor(value + 0.5), self._attributes.GetGrade(value)))
	end
	self._text.Text = table.concat(lines, "\n")
end

function CareerUI:SetVisible(visible)
	self._frame.Visible = visible
end

function CareerUI:Destroy()
	self._frame:Destroy()
end

return CareerUI
