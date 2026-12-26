--!strict

local AttributeSystem = {}

AttributeSystem.Names = { "Offense", "Speed", "Defense", "Pass", "Dribble", "Shoot" }

local WEIGHTS = {
	Forward = { Offense = 0.24, Speed = 0.18, Defense = 0.05, Pass = 0.12, Dribble = 0.18, Shoot = 0.23 },
	Midfielder = { Offense = 0.14, Speed = 0.14, Defense = 0.13, Pass = 0.25, Dribble = 0.18, Shoot = 0.16 },
	Defender = { Offense = 0.06, Speed = 0.15, Defense = 0.34, Pass = 0.18, Dribble = 0.10, Shoot = 0.17 },
	Goalkeeper = { Offense = 0.03, Speed = 0.13, Defense = 0.42, Pass = 0.15, Dribble = 0.05, Shoot = 0.22 },
}

function AttributeSystem.CreateDefaults(value)
	local result = {}
	for _, name in ipairs(AttributeSystem.Names) do
		result[name] = math.clamp(value or 50, 0, 100)
	end
	return result
end

function AttributeSystem.Clamp(values)
	local result = {}
	for _, name in ipairs(AttributeSystem.Names) do
		local value = values[name]
		assert(type(value) == "number", "Missing numeric attribute: " .. name)
		result[name] = math.clamp(value, 0, 100)
	end
	return result
end

function AttributeSystem.GetGrade(value)
	assert(type(value) == "number", "Grade requires a number")
	if value >= 90 then return "S" end
	if value >= 80 then return "A" end
	if value >= 70 then return "B" end
	if value >= 60 then return "C" end
	if value >= 50 then return "D" end
	if value >= 40 then return "E" end
	if value >= 30 then return "F" end
	return "G"
end

function AttributeSystem.GetOverall(values, position)
	local weights = WEIGHTS[position] or WEIGHTS.Forward
	local overall = 0
	for name, weight in pairs(weights) do
		overall += math.clamp(values[name] or 0, 0, 100) * weight
	end
	return math.floor(overall + 0.5)
end

return AttributeSystem
