--!strict

local PlayerProfile = {}
PlayerProfile.__index = PlayerProfile

function PlayerProfile.new(initialAttributes)
	return setmetatable({
		Name = game:GetService("Players").LocalPlayer.DisplayName,
		Position = "Forward",
		Attributes = initialAttributes or {
			Offense = 50,
			Speed = 50,
			Defense = 50,
			Pass = 50,
			Dribble = 50,
			Shoot = 50,
		},
		MatchesPlayed = 0,
		Experience = 0,
	}, PlayerProfile)
end

function PlayerProfile:SetPosition(position)
	assert(position == "Forward" or position == "Midfielder" or position == "Defender" or position == "Goalkeeper", "Unsupported position")
	self.Position = position
end

return PlayerProfile
