--!strict

local Logger = {}
Logger.__index = Logger

local LEVELS = {
	DEBUG = 1,
	INFO = 2,
	WARN = 3,
	ERROR = 4,
}

function Logger.new(configuration)
	return setmetatable({
		_prefix = configuration.Prefix or "[CareerMode]",
		_threshold = LEVELS[configuration.Level or "INFO"] or LEVELS.INFO,
	}, Logger)
end

function Logger:_write(level, ...)
	if LEVELS[level] < self._threshold then
		return
	end
	local values = table.pack(...)
	local parts = table.create(values.n)
	for index = 1, values.n do
		parts[index] = tostring(values[index])
	end
	print(string.format("%s [%s] %s", self._prefix, level, table.concat(parts, " ")))
end

function Logger:Debug(...) self:_write("DEBUG", ...) end
function Logger:Info(...) self:_write("INFO", ...) end
function Logger:Warn(...) self:_write("WARN", ...) end
function Logger:Error(...) self:_write("ERROR", ...) end

return Logger
