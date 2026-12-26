--!strict

local Players = game:GetService("Players")

local MainMenu = {}
MainMenu.__index = MainMenu

function MainMenu.new(context, onStart)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CareerModeUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local panel = Instance.new("Frame")
	panel.Name = "MainMenu"
	panel.Size = UDim2.fromOffset(390, 250)
	panel.Position = UDim2.new(0.5, -195, 0.5, -125)
	panel.BackgroundColor3 = Color3.fromRGB(17, 23, 32)
	panel.Parent = gui
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -24, 0, 70)
	title.Position = UDim2.fromOffset(12, 12)
	title.BackgroundTransparency = 1
	title.Text = "CAREER MODE"
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.Parent = panel
	local start = Instance.new("TextButton")
	start.Size = UDim2.new(1, -48, 0, 54)
	start.Position = UDim2.new(0, 24, 0, 98)
	start.BackgroundColor3 = Color3.fromRGB(52, 128, 82)
	start.Text = "Start local match"
	start.TextColor3 = Color3.new(1, 1, 1)
	start.Font = Enum.Font.GothamBold
	start.TextSize = 20
	start.Parent = panel
	local controls = Instance.new("TextLabel")
	controls.Size = UDim2.new(1, -24, 0, 54)
	controls.Position = UDim2.fromOffset(12, 178)
	controls.BackgroundTransparency = 1
	controls.Text = "F Pass  |  G Shoot  |  T Tackle\nEsc closes Career Mode"
	controls.TextColor3 = Color3.fromRGB(210, 216, 224)
	controls.Font = Enum.Font.Gotham
	controls.TextSize = 14
	controls.Parent = panel
	local self = setmetatable({ _gui = gui, _panel = panel, _onStart = onStart, _connection = nil }, MainMenu)
	self._connection = start.Activated:Connect(function()
		self._panel.Visible = false
		self._onStart()
	end)
	return self
end

function MainMenu:Destroy()
	if self._connection then self._connection:Disconnect() end
	self._gui:Destroy()
end

return MainMenu
