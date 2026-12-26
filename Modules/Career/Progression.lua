--!strict

local Progression = {}
Progression.__index = Progression

function Progression.new(dependencies)
	return setmetatable({
		_attributes = dependencies.attributes,
		_profile = dependencies.profile,
	}, Progression)
end

function Progression:ApplyMatchResult(changes)
	local profile = self._profile
	for _, name in ipairs(self._attributes.Names) do
		local delta = changes[name] or 0
		profile.Attributes[name] = math.clamp(profile.Attributes[name] + delta, 0, 100)
	end
	profile.MatchesPlayed += 1
	profile.Experience += math.max(0, math.floor((changes.Experience or 0) + 0.5))
	return profile.Attributes
end

return Progression
