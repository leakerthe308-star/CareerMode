--!strict

local MatchSettings = {}

function MatchSettings.Resolve(settings)
	return {
		HalfDurationSeconds = settings.HalfDurationSeconds,
		IntermissionSeconds = settings.IntermissionSeconds,
		TeamSize = settings.TeamSize,
		TargetFPS = settings.TargetFPS,
	}
end

return MatchSettings
