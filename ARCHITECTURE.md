# Architecture and running the survival prototype

## Project layout

Godot 4.7.2, typed GDScript, Windows, Forward+ via D3D12. `project.godot` selects Jolt and launches `res://scenes/main_menu.tscn`. Play opens `res://scenes/world.tscn`, whose existing UID is retained.

| File or directory | Responsibility |
| --- | --- |
| `scenes/world.tscn`, `scripts/world.gd` | Compose the arena and own the run, phase transitions, personal gold, input routing and restart. |
| `scripts/hero.gd`, `scripts/enemy.gd`, `scenes/enemy.tscn` | Hero commands, path following, enemy targeting, timed slows and the reusable enemy picking area. |
| `scripts/health.gd` | Composable actor and building health. Records attack source and damage type, then emits actual damage, health changes and one death. |
| `systems/wave_director.gd` | Schedules spawn requests, tracks living tickets and emits completion when the schedule and living set are both empty. |
| `resources/*.tres`, `resources/waves/*.tres` | Enemy stats and visual dimensions, plus each wave's ordered enemy list, interval and gold reward. |
| `scripts/arena_camera.gd`, `scripts/arena_feedback.gd`, `scenes/health_bar.gdshader` | Local camera, world-space health bars, hit flashes, attack traces and floating combat text. |
| `ui/survival_hud.tscn`, `ui/survival_hud.gd` | Native Godot HUD, notifications, terminal overlay and restart button. |
| `tests/survival_smoke.gd` | Headless and rendered smoke checks, including a complete automated run at the default settings. |
| `systems/construction_service.gd`, `systems/defense_grid.gd` | Validates building transactions and owns occupied cells, walkable paths and breach paths. |
| `resources/buildings/`, `scripts/defense_building.gd`, `scenes/defense_building.tscn` | Inspector-editable tower and wall definitions, reusable structure health, cooldowns, effects and geometry. |
| `scenes/arena_landmarks.tscn`, `scripts/build_preview.gd`, `ui/construction_hud.*` | Editable arena landmarks, placement preview, catalog and selected structure actions. |
| `tests/construction_smoke.gd` | Build and gold validation, attacks, UI, routing, breaches and stress checks. |
| `systems/fortune_run.gd`, `resources/fortune_catalog.tres` | Seeded weighted outcome selection, per-run blessing stacks, cached stat coefficients, and trigger bookkeeping. |
| `ui/fortune_hud.gd`, `ui/fortune_wheel.gd` | Curse and blessing status, visual wheel and reels, odds, tooltips, and presentation controls. |
| `tests/fortune_smoke.gd` | Fortune rules, phase transitions, economic integrations, UI outcome matching, full ten-wave run and explosive-wave stress checks. |
| `systems/expedition_run.gd`, `systems/hero_progress.gd` | Run-owned wilderness, inventory, gathering, draft, cast and progression state. |
| `resources/alpha_catalog.tres`, `resources/enemies/`, `resources/waves/` | Spell, passive, gear, enemy and wave definitions. |
| `scenes/wilderness.tscn`, `scripts/wilderness_site.gd` | Authored resource and meteor positions, site yields, regeneration and meteor health. |
| `ui/expedition_hud.gd`, `ui/expedition_map.gd`, `ui/main_menu.gd` | Alpha interface, minimap, draft, equipment and menu controls. |
| `tests/alpha_smoke.gd` | Menu, expedition, hero build, boss, twenty-wave run, restart and large-wave stress fixture. |

Keep Godot script and shader UID sidecars with their files. The editor regenerates the ignored `.godot/` cache on import.

## Run and combat flow

1. World starts each round with **Curse reveal**, followed by **Preparation**, **Survival** and **Resolution**. The reveal advances automatically after 2.85 seconds by default. It leaves the 30-second preparation timer untouched. The fortress starts at 500 HP, the hero at 325 HP and personal gold at 120. These defaults are editable.
2. World starts survival and asks the wave director to start the current definition. The director emits a progressively paced stream of spawn requests, each with a unique ticket. Every death removes a ticket once. The HUD's enemy count includes scheduled and living enemies.
3. Right-clicking an enemy queues a ray query against the enemy picking layer. Other valid clicks project onto the Y = 0 plane and clamp to ±29 in X/Z. A ground command clears the hero's attack target. A target command moves the hero into range and repeats the attack until it kills the target or receives a new command. Reissuing a command does not reset the attack cooldown.
4. Enemies advance on the fortress, detour around obstacles and attack the next blocker on the breach path if no route exists. Melee retaliation requires a clear line. Near the core they spread along the perimeter. With larger groups, separation uses enemies in adjacent spatial buckets.
5. On enemy death, World hides the actor, queues it for removal and credits the kill, XP, gold and triggers through the wave ticket or the roaming enemy's one-shot death signal. A cleared wave grants gold, expires the curse and opens a brief resolution. The hero recovers up to 85 HP between waves. Clearing wave 20 wins. Losing the fortress or hero ends the solo run.
6. World stops simulation at the first terminal outcome. **Restart run** reloads the scene through a guarded deferred request. This restores gold, health, camera, wave state and effect lifetimes and clears structures and occupancy.

The World scene exports the preparation duration, starting gold and hero recovery. Select Hero for speed, damage, reach and attack cadence. Edit the actor Health nodes for maximum HP. Use WaveDirector and its WaveDefinition resources to adjust the wave schedule, intervals and bonuses. The archetype files contain enemy stats and reward values.

## Building, navigation and combat

The HUD sends requests to World. ConstructionService checks phase, catalog, footprint, hero position, core clearance, occupancy and gold. World owns the balance and broadcasts changes after a transaction. Sales and destruction release tiles immediately. Repairs and sales use configurable fractions of total investment. Towers upgrade through level 3 and gain health, damage, range and attack speed.

The two-unit grid holds a walkable AStarGrid2D and a weighted fallback that can lead enemies to a blocking structure. Placement, destruction and sales update only affected cells and invalidate cached routes. Enemies share a grid and each cache their own path. Buildings aim at living targets only when ready to fire or after a short retry interval. Cannon damage is applied at impact position, Arcane chains only to unhit targets, and Frost applies a temporary movement slow. Tower attacks resolve immediately and use short visual traces or projectiles for feedback.

## Fortune rules

World owns the phase and gold ledger. FortuneRun selects an outcome at most once per round and holds one global curse plus personal run-scoped blessings. Curse and slot RNG streams are independent. The wheel points to the chosen outcome and the reels show the symbol tuple stored on the granted blessing. A valid spin reserves the transaction, pays once and grants once before presentation. The provisional 0.9-second spin lock blocks concurrent requests even when the panel closes.

Effective stat order is `(base + flat gains) × (1 + sum of additive modifiers) × product of multiplicative factors`. Prices round up, damage and kill gold round to the nearest integer, and speed multipliers divide attack intervals. Damage received is integrated into CombatHealth. Temporary global damage multipliers reset at resolution. Health growth preserves missing HP and clamps on a reduction. Construction and upgrade costs, gold rewards, enemy population and actor combat stats use the same coefficient service.

Equipment and attributes supply personal rows to the same cache as blessing stacks. World remains the source of gold, phase and kill credit. ExpeditionRun owns material balances, item slots, cooldowns and world interactions. Construction quotes and charges a combined gold/material price through the existing construction transaction. Ability damage goes through CombatHealth, which applies physical armor and timed shields. Spell echoes are one extra pulse, and death chains retain the depth and per-tick caps. Draft, drop, crit and meteor choices use a seeded expedition stream independent of the two Fortune streams.

Kill rewards and triggers require a valid wave ticket. Explosive Death is queued rather than called recursively. It limits each burst to six live targets, each chain to four links, and each physics tick to 24 accepted bursts. The same ticket prevents double rewards from overlapping bursts. Golden Sacrifice receives gold losses only from curses. Betrayal marks a seeded selection of existing towers before preparation, disables them at survival start and restores them at resolution. Towers built afterward are outside that selection.

## Ownership and extension points

World translates local controls into hero commands. The hero, enemy and health components handle rules without reading the HUD or camera. World explicitly steps combat and wave logic on physics ticks. Health, phase, gold and result signals feed presentation. The run owns its random streams and there are no global singletons. A future host can own gold, combat and outcome selection, then replicate the results.

World owns preparation and terminal states. The director owns spawning and completion, so pre-wave events can enter the run before the director begins. A future host can own physics steps, tickets, health, resource transactions, wave state and resolved random outcomes. Clients can send commands and present replicated results. Godot physics across peers should not be assumed to run in lockstep.

## Launch and manual smoke test

Open `project.godot` in Godot 4.7.2 and let the graphical editor finish importing so Forward+ can build its cache. Press **F5**.

1. In preparation, right-click terrain to move. Give a new destination while moving. Pan with the arrow keys and zoom with the wheel.
2. Read the opening roulette and continue into preparation. Press **B** to place a defense or open **Divine Slots** to spend 50 gold on a blessing. Hover the fortune status bar for stacks and effective stats.
3. Use **Start wave early**, then right-click a Grunt to close the gap and attack. Watch towers fire, enemy pathing and gold income. Build between waves and try sealing the core on a test run so enemies have to breach.
4. Right-click deposits to harvest. Purple markers indicate a Chaos Stone. Use **T** to draft, **C** to allocate attributes, **I** for equipment, **Q/W/E/R** to cast at the cursor and **Space** to center the camera. **Esc** pauses outside menus.
5. Defend twenty waves. The summary shows wave, level, kills, gold earned, blessings, towers and stones. Restart restores starting resources, gear, skills and structures.

From PowerShell in the project root, substitute the installed Godot console path as needed.

```powershell
$godot = 'D:\Users\dimam\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
& $godot --path . --import
& $godot --headless --path . --fixed-fps 60 --script res://tests/survival_smoke.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/construction_smoke.gd
& $godot --headless --path . --fixed-fps 60 --script res://tests/fortune_smoke.gd -- --fortune-seed=42
& $godot --headless --path . --fixed-fps 60 --script res://tests/alpha_smoke.gd -- --fortune-seed=42
```

The original regressions keep their ten-wave fixtures, with a debug-only flag disabling alpha systems. The alpha suite starts at the configured menu and exercises the expanded run. Drop `--headless` and add `--disable-vsync` to run a rendered suite.

Debug builds can launch with `-- --fortune-seed=42 --force-curse=blood_moon --force-blessing=explosive`. IDs are in the FortuneCatalog. **F7** prints the curse, current blessing stacks and effective stats. Use a manual run to judge balance and readability.

## Recover Git history

The alpha bundle contains a local checkpoint built from the project sources. It preserves the configured repository and working files. The earlier foundation and Milestone 02 bundles are still available.

```powershell
git clone .\devils-gamble-alpha.bundle ..\devils-gamble-checkout
git -C ..\devils-gamble-checkout log --oneline
```
