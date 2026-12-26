# Blue Lock: Rivals — Client-Side Career Mode

A client-only Luau mod prototype that creates a local football pitch and runs a
separate, local match simulation. It does not depend on BLR's match state or
server implementation and does not call BLR remotes, write server-owned data,
or use DataStores.

> **Prototype limitations:** the 21 AI participants are locally simulated
> markers, not networked Roblox characters or animated rigs. Their behavior is
> formation-based and intentionally lightweight. This repository does not
> disable BLR's private style/flow/awakening code: that cannot be done reliably
> or safely from a generic client mod. Career calculations never read those
> systems' values; the original character and any game-side effects may still
> affect movement. See [BLR system isolation](#blr-system-isolation).
> Base pass/shoot/tackle behavior is an original local approximation, not an
> exact reproduction of BLR's private mechanics.

## Installation and execution

1. Use a Roblox client execution environment that permits Luau `loadstring`
   and HTTPS requests to `raw.githubusercontent.com`.
2. Run this entry point in that environment:

   ```lua
   loadstring(game:HttpGet("https://raw.githubusercontent.com/leakerthe308-star/CareerMode/main/Main.lua"))():Start()
   ```

3. Select **Start local match**. The pitch is generated around the current
   character position; the script does not teleport the character.
4. Use **F7** to pass, **F8** to shoot, **F9** to tackle, and **Esc** to shut down
   and remove the locally generated objects and UI.

The repository is public so the bootstrap can fetch its modules without
credentials. `Main.lua` downloads each module once per session and caches its
returned table. Review the source before executing it; the bootstrap compiles
remote source, so use only a repository revision you trust. During development,
the `character-system-rework` branch bootstrap is available at:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/leakerthe308-star/CareerMode/character-system-rework/Main.lua"))():Start()
```

### Executor requirements and compatibility

- Luau `loadstring(source, chunkName)` (the outer entry point itself must be
  compiled by the executor).
- HTTPS HTTP-get support: `game:HttpGet(url)` is attempted first. The fallback
  checks `request`, `http_request`, and `syn.request` executor conventions.
- `game`, `workspace`, Roblox services, `Instance`, `Color3`, `Vector3`,
  `CFrame`, `UDim2`, `Enum`, and `task` must be available.
- The local player must have a spawned character containing a `Humanoid` and
  `HumanoidRootPart`.
- No executor-specific filesystem, hook, or remote-call API is required.

If `loadstring` or HTTP access is unavailable, initialization stops with a
descriptive error. Executor HTTP APIs differ; if its `request` function uses a
different response shape, configure `ModuleLoader.new({ baseUrl, fetch })` with
a compatible fetch callback or adapt the bootstrap.

## Feature scope

Implemented as a local prototype:

- Generated pitch surface, halfway line, center circle, penalty areas, two
  goals/nets, stands, floodlights, atmosphere, and lighting restoration.
- Eleven locally cloned avatar rigs per side, including a separate clone of
  the user's avatar for direct control. Original avatar appearance is restored
  when the match shuts down. Home, away, and goalkeeper kits use configurable
  colors, optional clothing template IDs, jersey numbers, and player tags.
- A separately simulated ball with ground friction, passing, shooting,
  possession, tackle/keeper claims, and goal detection.
- Basic formation-aware teammate support, opponent pressure, defensive
  positioning, and goalkeeper movement; kickoff, score display, two timed
  halves, side switch, half-time, and full-time.
- Six independent 0–100 career attributes, position-weighted overall ratings,
  grades, a profile panel, and conservative positive performance progression.
- Reversible cleanup of local instances, event connections, lighting settings,
  and the temporary local `Humanoid.WalkSpeed` adjustment.

This is not a complete recreation of BLR's soccer gameplay. In particular,
There are no goalkeeper save animations, robust collision or offside rules,
persistent career saves, multiplayer synchronization, or integration with
BLR's existing match systems. Avatar locomotion uses local animation tracks;
custom football animations and advanced ball/player collision remain future work. The generated pitch is centered
on the player and may overlap the original map; the mod does not alter or hide
that map.

## BLR system isolation

Career attributes are stored in `PlayerProfile` and are the only player
attributes used by Career Mode calculations. Match code does not inspect BLR
styles, flows, awakenings, ability cooldowns, or style/flow stat multipliers,
and no ability/remotes are invoked. The actual character is retained, so the
mod temporarily sets its local `Humanoid.WalkSpeed` from Career Mode's Speed
attribute and restores the captured value on shutdown. Pass, shot, and tackle
are calculated by this project's local simulation; their controls and feel are
not guaranteed to match BLR exactly. That local adjustment
is best-effort: BLR may overwrite it, and other private client/server effects
cannot be reliably neutralized without modifying BLR systems. The mod does not
attempt to disable or overwrite those systems. Stop Career Mode if an original
game ability or movement effect interferes with the local match.

Progression is non-punitive in this prototype. Confirmed teammate receptions
after a user pass, goals, successful tackles, sustained ball-carry movement,
useful support positioning, and movement distance can contribute small gains.
Failed shots, headers, volleys, flicks, traps, skill moves, sprinting, and
repositioning do not cause attribute loss. Repeated poor decisions are not yet
scored as negative events.

## Module APIs and dependencies

Every Lua module returns a table. `Main.lua` loads and caches them by
repository-relative path, then injects configuration, modules, profile, and
career services into constructors. There are no circular module imports.

| Module | Public API / responsibility |
| --- | --- |
| `Modules/Core/Settings.lua` | Central configuration table for logging, pitch, match, physics, and career limits. |
| `Modules/Core/Logger.lua` | `Logger.new(settings)`; `Debug`, `Info`, `Warn`, `Error`. |
| `Modules/Core/ModuleLoader.lua` | `ModuleLoader.new({ baseUrl, fetch? })`; `Load(path)`, `LoadAll(paths)`, `ClearCache()`. Reports fetch, compile, execution, and return-shape errors with the module path. |
| `Modules/World/PitchGenerator.lua` | `Create(parent, center, worldSettings)` returns the generated pitch Model. |
| `Modules/World/StadiumGenerator.lua` | `Create(parent, center, worldSettings)` returns the stadium Model. |
| `Modules/World/EnvironmentManager.lua` | `new(context)`; `Create(center)`, `Cleanup()`. Owns the local world folder and reversible Lighting changes. |
| `Modules/Gameplay/PhysicsController.lua` | `new(physicsSettings)`; `SetGroundHeight(y)`, `Step(position, velocity, dt, radius)`. |
| `Modules/Gameplay/BallController.lua` | `new(context)`; `Start(parent, center, onGoal)`, `Reset`, possession/kick/pass APIs, `Step(dt)`, `Cleanup()`. |
| `Modules/Gameplay/CharacterFactory.lua` | `new(context)`; `Create(parent, position, name)`, `Cleanup()`. Clones the local avatar and restores its original local visibility/collision state. |
| `Modules/Gameplay/CharacterAnimator.lua` | `new(context)`; `Attach(model, humanoid)`, `Step()`, `Cleanup()`. Drives local idle/walk/run tracks. |
| `Modules/Match/KitManager.lua` | `new(context)`; `Apply(character, team, number, isGoalkeeper)`. Applies configurable local kit colors, clothing templates, and numbers. |
| `Modules/Gameplay/PlayerController.lua` | `new(context)`; `Start(match)`, `Stop()`. Controls the user's cloned avatar and restores the camera. |
| `Modules/Gameplay/FootballAI.lua` | `new(context)`; `Step(dt, state)` makes throttled formation/possession-based field-player decisions. |
| `Modules/Gameplay/GoalkeeperAI.lua` | `new(context)`; `Step(state, dt)` tracks the ball and claims nearby loose balls. |
| `Modules/Match/MatchSettings.lua` | `Resolve(settings)` returns the match settings used by a match. |
| `Modules/Match/TeamManager.lua` | `new(context)`; `Create(parent, center, localRoot)`, team queries, support/defensive positions, movement, `SwapEnds()`, `Cleanup()`. |
| `Modules/Match/MatchTracker.lua` | `new()`; `Start`, `Record`, `Goal`; owns local score and event history. |
| `Modules/Match/MatchManager.lua` | `new(context)`; `OpenMenu`, `StartMatch`, player action handlers, `Shutdown`. Orchestrates world, teams, simulation, and UI. |
| `Modules/Career/AttributeSystem.lua` | `CreateDefaults`, `Clamp`, `GetGrade`, position-weighted `GetOverall`. |
| `Modules/Career/PlayerProfile.lua` | `new()` creates a local profile; `SetPosition(position)` validates supported positions. |
| `Modules/Career/PerformanceEvaluator.lua` | `new({ attributes })`; `RegisterExemptTechnique`, `BeginMatch`, `Record`, `Evaluate`. |
| `Modules/Career/Progression.lua` | `new({ attributes, profile })`; `ApplyMatchResult(changes)` applies capped gains and match totals. |
| `Modules/UI/MainMenu.lua` | `new(context, onStart)`, `Destroy()`. |
| `Modules/UI/Scoreboard.lua` | `new(parent)`, `Update(score)`, `Destroy()`. |
| `Modules/UI/MatchHUD.lua` | `new(parent)`, `Update(seconds, status)`, `Destroy()`. |
| `Modules/UI/CareerUI.lua` | `new(parent, profile, attributes)`, `Refresh`, `SetVisible`, `Destroy`. |

## Development roadmap

1. **Foundation — implemented:** settings, logger, dynamic module loader,
   entry-point initialization, cache, and `Shutdown` cleanup.
2. **Local environment — implemented prototype:** generated pitch, markings,
   goals/nets, stands, lights, atmosphere, and cleanup/restoration.
3. **Gameplay — implemented prototype:** local ball integration, actual
   character input bindings, pass/shoot/tackle actions, and possession.
4. **Match systems — implemented prototype:** two 11-player cloned-avatar
   teams, configurable kits, locomotion animations, formation heuristics,
   keepers, goal/score tracking, timed halves, and UI.
5. **Career systems — implemented prototype:** local profile, six attributes,
   grades, weighted overall, event evaluation, and capped progression.
6. **Follow-up:** improve AI tactics and ball/player interactions; add measured
   passing/shot accuracy, role-specific tactical behavior, and optional
   persistence that remains entirely local.

Stages 1–5 provide a runnable architecture and basic local match loop, not
production-quality football simulation. Validate behavior in a disposable
Roblox client/executor before relying on it; this repository has no standalone
Roblox test harness.
