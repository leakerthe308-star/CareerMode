--!strict

local EnvironmentManager = {}
EnvironmentManager.__index = EnvironmentManager

local Lighting = game:GetService("Lighting")

function EnvironmentManager.new(context)
	return setmetatable({
		_settings = context.Settings.World,
		_modules = context.Modules,
		_folder = nil,
		_previousLighting = nil,
		_atmosphere = nil,
	}, EnvironmentManager)
end

function EnvironmentManager:Create(center)
	self:Cleanup()
	local ok, folderOrError = pcall(function()
		self._previousLighting = {
			ClockTime = Lighting.ClockTime,
			Brightness = Lighting.Brightness,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
		}
		Lighting.ClockTime = 18.5
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.fromRGB(110, 125, 150)
		Lighting.OutdoorAmbient = Color3.fromRGB(90, 105, 130)
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "CareerModeAtmosphere"
		atmosphere.Density = 0.22
		atmosphere.Offset = 0.15
		atmosphere.Color = Color3.fromRGB(199, 215, 238)
		atmosphere.Decay = Color3.fromRGB(85, 100, 130)
		atmosphere.Parent = Lighting
		self._atmosphere = atmosphere
		local folder = Instance.new("Folder")
		folder.Name = self._settings.FolderName
		folder.Parent = workspace
		self._folder = folder
		self._modules["Modules/World/PitchGenerator.lua"].Create(folder, center, self._settings)
		self._modules["Modules/World/StadiumGenerator.lua"].Create(folder, center, self._settings)
		return folder
	end)
	if not ok then
		self:Cleanup()
		error("Career Mode could not create its local environment: " .. tostring(folderOrError), 0)
	end
	return folderOrError
end

function EnvironmentManager:Cleanup()
	if self._folder then
		self._folder:Destroy()
		self._folder = nil
	end
	if self._atmosphere then
		self._atmosphere:Destroy()
		self._atmosphere = nil
	end
	if self._previousLighting then
		if Lighting.ClockTime == 18.5 then Lighting.ClockTime = self._previousLighting.ClockTime end
		if Lighting.Brightness == 2 then Lighting.Brightness = self._previousLighting.Brightness end
		if Lighting.Ambient == Color3.fromRGB(110, 125, 150) then Lighting.Ambient = self._previousLighting.Ambient end
		if Lighting.OutdoorAmbient == Color3.fromRGB(90, 105, 130) then Lighting.OutdoorAmbient = self._previousLighting.OutdoorAmbient end
		self._previousLighting = nil
	end
end

return EnvironmentManager
