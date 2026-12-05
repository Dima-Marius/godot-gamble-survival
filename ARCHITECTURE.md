# Architecture and running the survival prototype

## Project layout

Godot 4.7.2, typed GDScript, Windows, Forward+ via D3D12. `project.godot` selects Jolt and launches `res://scenes/world.tscn` by its existing UID. The original ground, lighting and camera remain in the arena.

| File or directory | Responsibility |
| --- | --- |
| `scenes/world.tscn`, `scripts/world.gd` | Compose the arena and own the run, phase transitions, personal gold, input routing and restart. |
| `scripts/hero.gd`, `scripts/enemy.gd`, `scenes/enemy.tscn` | Hero movement and attack commands, enemy movement and attack decisions, and the reusable enemy scene with a dedicated mouse-picking area. |
| `scripts/health.gd` | Composable hero, fortress and enemy health. Emits actual damage, health changes and one death. Dead actors are ineligible for healing or further damage. |
| `systems/wave_director.gd` | Schedules spawn requests, tracks living tickets and emits completion when the schedule and living set are both empty. |
| `resources/*.tres`, `resources/waves/*.tres` | Enemy stats and visual dimensions, plus each wave's ordered enemy list, interval and gold reward. |
| `scripts/arena_camera.gd`, `scripts/arena_feedback.gd`, `scenes/health_bar.gdshader` | Local camera, world-space health bars, hit flashes, attack traces and floating combat text. |
| `ui/survival_hud.tscn`, `ui/survival_hud.gd` | Native Godot HUD, notifications, terminal overlay and restart button. |
| `tests/survival_smoke.gd` | Headless and rendered smoke checks, including a complete automated run at the default settings. |

Keep Godot script and shader UID sidecars with their files. The editor regenerates the ignored `.godot/` cache on import.

## Run and combat flow

1. World enters preparation at wave 1. The default 20-second timer runs before each wave, and the hero can reposition. The fortress starts at 500 HP, the hero at 325 HP and personal gold at zero. These defaults are editable.
2. World starts survival and asks the wave director to start the current definition. The director emits a progressively paced stream of spawn requests, each with a unique ticket. Every death removes a ticket once. The HUD's enemy count includes scheduled and living enemies.
3. Right-clicking an enemy queues a ray query against the enemy picking layer. Other valid clicks project onto the Y = 0 plane and clamp to ±29 in X/Z. A ground command clears the hero's attack target. A target command moves the hero into range and repeats the attack until it kills the target or receives a new command. Reissuing a command does not reset the attack cooldown.
4. Enemies advance on the fortress. They fight a hero in immediate melee reach when outside fortress attack range and resume their approach when the hero leaves reach. They steer sideways around near neighbors and spread along the fortress perimeter. Movement uses direct transforms on flat ground.
5. On enemy death, World hides the actor, queues it for removal and grants its gold only for a valid ticket. A cleared wave grants its configured gold bonus. Between waves the hero recovers up to 85 HP by default. Fortress damage carries over. Clearing the tenth wave wins. Destruction of the fortress or death of the hero ends the run immediately. Hero death is a temporary single-player defeat rule.
6. World stops simulation at the first terminal outcome. The Restart run button reloads the scene through a guarded deferred request. This restores gold, health, camera, wave state, spawn schedule and effect lifetimes.

The World scene exports the preparation duration, starting gold and hero recovery. Select Hero for speed, damage, reach and attack cadence. Edit the actor Health nodes for maximum HP. Use WaveDirector and its WaveDefinition resources to adjust the wave schedule, intervals and bonuses. The archetype files contain enemy stats and reward values.

## Ownership and extension points

World translates local controls into hero commands. The hero, enemy and health components handle rules without reading the HUD or camera. World explicitly steps combat and wave logic on physics ticks. Health, phase, gold and result signals feed presentation. There are no global singletons or random gameplay rolls. Spawning, lane offsets and target decisions are deterministic for the same tick inputs.

World owns preparation and terminal states. The director owns spawning and completion, so pre-wave events can enter the run before the director begins. A future host can own physics steps, tickets, health, resource transactions, wave state and resolved random outcomes. Clients can send commands and present replicated results. Godot physics across peers should not be assumed to run in lockstep.

## Launch and manual smoke test

Open `project.godot` in Godot 4.7.2 and let the graphical editor finish importing so Forward+ can build its cache. Press **F5**.

1. In preparation, right-click terrain to move. Give a new destination while moving. Pan with the arrow keys and zoom with the wheel.
2. As the first enemies appear, right-click a Grunt from outside your reach. Watch the hero close the gap and attack. Right-click open ground to cancel, then reselect the enemy. Inspect the health bars, hit flash, damage number, gold popup and HUD.
3. Defend all ten waves. Verify advancing counts, runner/brute silhouettes, wave start and clear messages, and the victory panel. Stay idle on another run to lose the fortress, or stand in melee range of several enemies to lose the hero.
4. Click **Restart run**. Check wave 1, the opening countdown, full health, default camera and the initial gold.

From PowerShell in the project root, substitute the installed Godot console path as needed.

```powershell
$godot = 'D:\Users\dimam\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --import
& $godot --headless --path . --fixed-fps 60 --script res://tests/survival_smoke.gd
```

The test dispatches actual mouse and keyboard events for controls and restart. It issues hero commands directly for the full ten-wave combat run. A separate crowd test holds the base alive long enough to track enemy spacing. Use a manual run to assess combat feel, readability and difficulty.

## Recover Git history

The original `devils-gamble-foundation.bundle` remains in the project root. `devils-gamble-milestone-02.bundle` carries the foundation and survival checkpoints together. Clone it into a new sibling directory.

```powershell
git clone .\devils-gamble-milestone-02.bundle ..\devils-gamble-checkout
git -C ..\devils-gamble-checkout log --oneline
```
