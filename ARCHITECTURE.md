# Architecture and running the prototype

## The running project

Godot 4.7.2, typed GDScript, Windows, Forward+ via D3D12. `project.godot` selects Jolt, uses canvas-items stretch and launches `res://scenes/world.tscn` by its existing UID. The prototype calculates movement directly on a flat plane.

| File or directory | Responsibility |
| --- | --- |
| `project.godot`, `icon.svg`, `icon.svg.import` | Engine settings, startup scene and project icon. |
| `scenes/world.tscn` | One handcrafted arena. The World root has seven direct children named Ground, Sun, WorldEnvironment, Camera, Hero, Base and Enemy. Meshes, materials, transforms, lighting and initial camera settings are editable in the scene. |
| `scripts/world.gd` | World binds those actor nodes, translates ground clicks into a destination and advances the hero and the single enemy on physics ticks. |
| `scripts/arena_camera.gd` | Camera owns local arrow-key panning and wheel zoom. |
| `scripts/*.gd.uid` | Stable Godot script identities. Keep them alongside their scripts. |
| Root Markdown documents | Agent workflow, product design, visual direction, architecture, milestone status and history. |

The initial workspace also contained empty `assets/`, `resources/`, `systems/` and `ui/` directories. They have no runtime responsibilities. Git tracks files, so they can be absent in a new checkout. Godot regenerates its ignored `.godot/` cache on import.

## How a frame works

- A pressed right mouse button reaches World's unhandled-input callback. The active arena camera projects the screen position onto the horizontal plane at Y = 0. A valid intersection sets the hero's target with X/Z clamped to ±29 and the hero's current height preserved.
- On a physics tick, the hero moves toward that target at 5 units/s. The enemy starts at (12, 0.7, −5) and moves at 2 units/s toward the base's X/Z at its own height. It stops on the first tick within 1.9 units of the base center. Reaching the base currently ends its behavior.
- Each render frame, the camera reads the four arrow keys, projects its axes onto the horizontal plane and normalizes diagonal input. It pans at 15 units/s, including beyond the terrain. Each wheel notch changes orthographic size by 2, clamped to 10–40. Camera movement is local presentation state.
- Reloading the scene restores its authored positions and camera. World initializes the destination from the hero's starting position. The scene has one enemy placed at startup.

## Why this structure

The arena used to be assembled entirely in `_ready()`. It now opens in the editor as it appears in the game. A single scene suffices for one instance of each actor. Keeping camera input on the Camera and movement on World separates presentation from the two existing movement rules. Actor and camera speeds and the enemy stopping distance are exported inspector properties. Meshes and materials remain local scene resources.

Introduce reusable actor scenes when independent behavior or repeated instantiation justifies them. Use Godot Resources for actual shared definitions such as wave composition, costs or abilities. Keep authoritative health and damage in gameplay code when they first exist. A HUD can observe changes with signals. The current prototype has no autoloads, event bus, combat framework, RNG or networking.

## Constraints for future systems

The product target is host-authoritative co-op. The host should validate requests and own spawns, health/damage, spending, placement, waves, random outcomes, timed modifiers and special events. Clients can project a local click to a world-space request and render outcomes. Keep stable IDs where an entity must be addressed across peers. Physics and RNG on separate machines cannot be presumed to stay in lockstep.

When the first random mechanic is approved, give its gameplay owner a seedable generator. Be able to replay a seed and roll order in a test. Distribute the host's resolved outcome to clients. Keep visual randomness independent. Timed modifiers need one owner for application, stack rules and removal. Introduce these pieces only as an implemented mechanic needs them.

## Launch and smoke test

Open `project.godot` in Godot 4.7.2, allow the initial import to finish and press **F5**. To run from PowerShell in the project root using the installed Windows console executable, use the commands below.

```powershell
$godot = 'D:\Users\dimam\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --import
& $godot --path .
```

On another machine, assign its Godot 4.7.2 executable path to `$godot`. The first graphical editor import also prepares the Forward+ shader cache. For a bounded startup check after import, run `& $godot --headless --path . --quit-after 120`. This checks startup only. Exercise the controls to verify behavior.

1. Expect a green plane, a blue hero, a gold fortress and one red enemy, seen from above at an angle.
2. Right-click two different ground points, including a new point while the hero is moving. The hero should change course and stop at the destination. Pan toward an edge and click beyond it. The hero should stop inside the terrain.
3. Pan with each arrow key and try two adjacent arrows together. The camera should pan relative to the view at a constant height. Scroll both ways until each zoom limit holds.
4. From launch, watch the enemy for about eight seconds. It should approach the gold cube, stop alongside it and stay there.
5. Press **F8**, then **F5**. Expect the original positions and camera settings again. For refactors, compare the rendered opening view and the same inputs against the preceding revision.

## Recover the foundation history

The first handoff includes `devils-gamble-foundation.bundle` beside `project.godot`. It contains a `main` branch with two commits, starting with the untouched prototype. From the project root, this command creates an independent checkout in a new sibling directory.

```powershell
git clone .\devils-gamble-foundation.bundle ..\devils-gamble-checkout
git -C ..\devils-gamble-checkout log --oneline
```

The bundle is the handoff artifact. It is intentionally excluded from its own history. Future work in a clone can use ordinary local Git commits.
