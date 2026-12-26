--!strict

local ModuleLoader = {}
ModuleLoader.__index = ModuleLoader

local function getCompiler()
	local compiler = loadstring
	if type(compiler) ~= "function" then
		error("CareerMode requires executor loadstring support to compile downloaded modules.", 0)
	end
	return compiler
end

function ModuleLoader.new(configuration)
	assert(type(configuration) == "table" and type(configuration.baseUrl) == "string", "ModuleLoader.new requires baseUrl")
	return setmetatable({
		_baseUrl = configuration.baseUrl:gsub("/+$", "") .. "/",
		_cache = {},
		_fetch = configuration.fetch,
	}, ModuleLoader)
end

function ModuleLoader:_request(url)
	if self._fetch then
		local ok, result = pcall(self._fetch, url)
		if not ok then
			error(tostring(result), 0)
		end
		return result
	end
	local httpGet = game and game.HttpGet
	if type(httpGet) == "function" then
		local ok, result = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(result) == "string" then
			return result
		end
	end
	local environment = _G
	if type(getgenv) == "function" then environment = getgenv() or _G end
	local synEnvironment = environment.syn
	local request = environment.request or environment.http_request
	if type(synEnvironment) == "table" then request = request or synEnvironment.request end
	if type(request) == "function" then
		local response = request({ Url = url, Method = "GET" })
		if type(response) == "table" and response.Success and type(response.Body) == "string" then
			return response.Body
		end
		error("HTTP request failed for " .. url .. ": " .. tostring(response and (response.StatusCode or response.StatusMessage)), 0)
	end
	error("No supported HTTP function is available to fetch " .. url, 0)
end

function ModuleLoader:Load(path)
	assert(type(path) == "string" and not path:match("^/") and not path:find("..", 1, true), "Invalid module path")
	if self._cache[path] ~= nil then
		return self._cache[path]
	end

	local url = self._baseUrl .. path
	local ok, source = pcall(function()
		return self:_request(url)
	end)
	if not ok then
		error(string.format("CareerMode could not fetch %s: %s", path, tostring(source)), 0)
	end
	if type(source) ~= "string" or source == "" then
		error("CareerMode received empty source for " .. path, 0)
	end
	local compiled, compileError = getCompiler()(source, "CareerMode." .. path)
	if not compiled then
		error(string.format("CareerMode could not compile %s: %s", path, tostring(compileError)), 0)
	end
	local ran, result = pcall(compiled)
	if not ran then
		error(string.format("CareerMode failed while loading %s: %s", path, tostring(result)), 0)
	end
	if type(result) ~= "table" then
		error("CareerMode module must return a table: " .. path, 0)
	end
	self._cache[path] = result
	return result
end

function ModuleLoader:LoadAll(paths)
	local loaded = {}
	for _, path in ipairs(paths) do
		loaded[path] = self:Load(path)
	end
	return loaded
end

function ModuleLoader:ClearCache()
	table.clear(self._cache)
end

return ModuleLoader
