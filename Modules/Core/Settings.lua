--!strict

return {
	Logging = {
		Level = "INFO",
		Prefix = "[CareerMode]",
	},
	World = {
		FolderName = "CareerModeLocal",
		PitchLength = 320,
		PitchWidth = 200,
		PitchThickness = 1,
		GoalWidth = 24,
		GoalHeight = 8,
		GoalDepth = 5,
		SurfaceColor = Color3.fromRGB(47, 122, 65),
		LineColor = Color3.fromRGB(238, 238, 224),
	},
	Match = {
		HalfDurationSeconds = 300,
		IntermissionSeconds = 8,
		TargetFPS = 30,
		TeamSize = 11,
	},
	Controls = {
		Pass = Enum.KeyCode.F7,
		Shoot = Enum.KeyCode.F8,
		Tackle = Enum.KeyCode.F9,
	},
	Physics = {
		BallRadius = 1.1,
		Gravity = 90,
		Friction = 0.985,
		PassSpeed = 72,
		ShotSpeed = 112,
	},
	Career = {
		StartingAttribute = 50,
		MaximumAttribute = 100,
		MinimumAttribute = 0,
	},
}
