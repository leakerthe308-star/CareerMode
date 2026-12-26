--!strict

local PerformanceEvaluator = {}
PerformanceEvaluator.__index = PerformanceEvaluator

function PerformanceEvaluator.new(dependencies)
	local exemptTechniques = {
		M1 = true,
		BicycleKick = true,
		Header = true,
		Volley = true,
		Flick = true,
		Trap = true,
		SpecialShot = true,
		SkillMove = true,
		Sprint = true,
		Reposition = true,
	}
	return setmetatable({
		_attributes = dependencies.attributes,
		_exemptTechniques = exemptTechniques,
		_match = nil,
	}, PerformanceEvaluator)
end

function PerformanceEvaluator:RegisterExemptTechnique(name)
	assert(type(name) == "string" and name ~= "", "Technique name must be a non-empty string")
	self._exemptTechniques[name] = true
end

function PerformanceEvaluator:IsExemptTechnique(name)
	return self._exemptTechniques[name] == true
end

function PerformanceEvaluator:BeginMatch()
	self._match = { successes = {}, errors = {}, events = {} }
end

function PerformanceEvaluator:Record(event)
	assert(type(event) == "table" and type(event.Type) == "string", "Performance event requires Type")
	if not self._match then self:BeginMatch() end
	table.insert(self._match.events, event)
	if event.Success then
		self._match.successes[event.Type] = (self._match.successes[event.Type] or 0) + 1
	elseif not self:IsExemptTechnique(event.Technique or event.Type) and event.ClearlyAvoidable then
		self._match.errors[event.Type] = (self._match.errors[event.Type] or 0) + 1
	end
end

function PerformanceEvaluator:Evaluate()
	local result = {}
	if not self._match then return result end
	local gains = {
		AccuratePass = { Pass = 0.25 },
		SuccessfulDribble = { Dribble = 0.25 },
		EffectiveShot = { Shoot = 0.2 },
		GoodPositioning = { Offense = 0.15 },
		SuccessfulTackle = { Defense = 0.25 },
		EffectiveMovement = { Speed = 0.1 },
	}
	for eventType, count in pairs(self._match.successes) do
		for attribute, amount in pairs(gains[eventType] or {}) do
			result[attribute] = (result[attribute] or 0) + math.min(count, 4) * amount
		end
	end
	local penalties = {
		LostPossession = { Dribble = 0.1 },
		MissedEasyPass = { Pass = 0.1 },
		PoorDefensiveChoice = { Defense = 0.1 },
	}
	for eventType, count in pairs(self._match.errors) do
		if count >= 3 then
			for attribute, amount in pairs(penalties[eventType] or {}) do
				result[attribute] = (result[attribute] or 0) - math.min(count - 2, 3) * amount
			end
		end
	end
	return result
end

return PerformanceEvaluator
