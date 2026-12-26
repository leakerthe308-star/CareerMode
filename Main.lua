--!strict

local REPOSITORY_URL = "https://raw.githubusercontent.com/leakerthe308-star/CareerMode/character-system-rework/"
local compile = loadstring
if type(compile) ~= "function" then
	error("CareerMode requires executor loadstring support.", 0)
end

local function fetchText(url)
	if game and type(game.HttpGet) == "function" then
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" then return body end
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
		error("HTTP request failed: " .. tostring(response and (response.StatusCode or response.StatusMessage)), 0)
	end
	error("No supported HTTP function is available. Enable executor HTTP requests or game:HttpGet.", 0)
end

local ModuleLoaderSource = fetchText(REPOSITORY_URL .. "Modules/Core/ModuleLoader.lua")
local compiledLoader, compileError = compile(ModuleLoaderSource, "CareerMode.ModuleLoader")
if not compiledLoader then
	error("CareerMode failed to compile Modules/Core/ModuleLoader.lua: " .. tostring(compileError), 0)
end

local loaderRan, ModuleLoader = pcall(compiledLoader)
if not loaderRan or type(ModuleLoader) ~= "table" then
	error("CareerMode failed to initialize Modules/Core/ModuleLoader.lua: " .. tostring(ModuleLoader), 0)
end
local loader = ModuleLoader.new({
	baseUrl = REPOSITORY_URL,
	fetch = fetchText,
})

local Settings = loader:Load("Modules/Core/Settings.lua")
local Logger = loader:Load("Modules/Core/Logger.lua")
local logger = Logger.new(Settings.Logging)

local CareerMode = {
	_loader = loader,
	_context = nil,
	_started = false,
}

function CareerMode:Start()
	if self._started then
		logger:Warn("Career Mode is already running.")
		return self
	end

	local modulePaths = {
		"Modules/Career/AttributeSystem.lua",
		"Modules/Career/PlayerProfile.lua",
		"Modules/Career/PerformanceEvaluator.lua",
		"Modules/Career/Progression.lua",
		"Modules/World/PitchGenerator.lua",
		"Modules/World/StadiumGenerator.lua",
		"Modules/World/EnvironmentManager.lua",
		"Modules/Gameplay/PhysicsController.lua",
		"Modules/Gameplay/BallController.lua",
		"Modules/Gameplay/CharacterFactory.lua",
		"Modules/Gameplay/CharacterAnimator.lua",
		"Modules/Match/KitManager.lua",
		"Modules/Gameplay/PlayerController.lua",
		"Modules/Gameplay/FootballAI.lua",
		"Modules/Gameplay/GoalkeeperAI.lua",
		"Modules/Match/MatchSettings.lua",
		"Modules/Match/TeamManager.lua",
		"Modules/Match/MatchTracker.lua",
		"Modules/UI/Scoreboard.lua",
		"Modules/UI/MatchHUD.lua",
		"Modules/UI/CareerUI.lua",
		"Modules/UI/MainMenu.lua",
		"Modules/Match/MatchManager.lua",
	}
	local modules = self._loader:LoadAll(modulePaths)
	local context = {
		Settings = Settings,
		Logger = logger,
		Modules = modules,
	}

	local attributes = modules["Modules/Career/AttributeSystem.lua"]
	local profile = modules["Modules/Career/PlayerProfile.lua"].new(attributes.CreateDefaults(Settings.Career.StartingAttribute))
	local evaluator = modules["Modules/Career/PerformanceEvaluator.lua"].new({
		attributes = attributes,
	})
	local progression = modules["Modules/Career/Progression.lua"].new({
		attributes = attributes,
		profile = profile,
	})
	context.Profile = profile
	context.Attributes = attributes
	context.Evaluator = evaluator
	context.Progression = progression

	local manager = modules["Modules/Match/MatchManager.lua"].new(context)
	self._context = context
	self._context.MatchManager = manager
	manager:OpenMenu()
	self._started = true
	logger:Info("Career Mode initialized. No BLR remotes or match state are used.")
	return self
end

function CareerMode:Shutdown()
	if not self._started then
		return
	end
	local context = self._context
	if context and context.MatchManager then
		context.MatchManager:Shutdown()
	end
	self._context = nil
	self._started = false
	logger:Info("Career Mode shut down.")
end

return CareerMode
