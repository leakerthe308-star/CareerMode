--!strict

local MatchTracker = {}
MatchTracker.__index = MatchTracker

function MatchTracker.new()
	return setmetatable({
		Score = { North = 0, South = 0 },
		Events = {},
		StartedAt = 0,
	}, MatchTracker)
end

function MatchTracker:Start()
	self.Score = { North = 0, South = 0 }
	table.clear(self.Events)
	self.StartedAt = os.clock()
end

function MatchTracker:Record(event)
	event.Time = os.clock() - self.StartedAt
	table.insert(self.Events, event)
end

function MatchTracker:Goal(team, scorer)
	assert(team == "North" or team == "South", "Unknown scoring team")
	self.Score[team] += 1
	self:Record({ Type = "Goal", Team = team, Scorer = scorer })
end

return MatchTracker
