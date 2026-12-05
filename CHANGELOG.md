# Changelog

## 2026-12-06 · Single-player alpha, milestones 04–07

- Expanded Fortune to eleven curse outcomes and twenty-two blessings. Equipment, attributes, new curses and conditional effects use the existing stat cache.
- Added an editable 84-unit wilderness with regenerating resource sites, wandering guards, three Chaos Stone rarities and multiple wave approach routes.
- Added XP, attributes, mana, armor and shields, sixteen draftable abilities and passive effects, twenty-five items, six equipment slots and a preparation-only shop.
- Expanded the normal run to twenty waves with ranged, siege, magical and elite enemies. The Iron Bailiff and Cinder Abbot use distinct telegraphed attacks.
- Added the main menu, pause, run summary, minimap, hero field kit, portrait, and build and expedition HUDs.

The original ten-wave test fixtures remain available through the regression suites. The alpha is balanced provisionally for solo play. Dense encounters can still exceed a 16.7 ms frame budget. Final animation, asset polish and hands-on balance validation remain follow-up work.

The headless alpha suite cleared twenty waves on seeds 42 and 918, with 466 and 448 fortress HP remaining. Both runs saw both bosses and reset successfully. The synthetic stress wave peaked at 113 live enemy nodes, including a camp creature, with six towers. Peak sampled physics was 20.37–26.10 ms headless and 25.22–64.41 ms rendered across lab runs, with other tests running concurrently during the higher rendered sample. These are peak samples and do not establish a steady frame rate. Godot's Windows certificate-store warning remained non-blocking.

## 2026-12-05 · Milestone 04 The Devil & Fortune

- Added the mandatory curse reveal, preparation, survival and resolution sequence. The weighted wheel shows the seven configured outcomes and resolves before preparation starts.
- Added Divine Slots with three matching animated reels, twelve stack-limited blessings, 50-gold spins and two spins per preparation by default. Capped rewards leave the eligible odds pool.
- Integrated Fortune into hero and tower stats, damage received, enemy population and speed, construction and upgrade prices, and kill gold. Marked Betrayal towers become dormant only during survival.
- Added curse-only Golden Sacrifice credit, Soul Collector progression and bounded Explosive Death chains. Reused the wave ticket for one reward per kill and capped visual effects separately from damage.
- Added status tooltips, a reduce-motion and reveal option, seeded debug controls, and Fortune smoke tests.

Godot 4.7.2 passed 156 headless checks and 160 rendered checks across the Fortune, construction and survival suites. The scripted ten-wave Fortune run ended with 214 hero HP, 500 fortress HP and 551 gold. A synthetic Blood Moon run scheduled 72 enemies, peaked at 54 live enemies against six towers, processed up to 24 bursts in a tick and paid all 72 bounties exactly once. Peak sampled physics was 21.54 ms headless and 42.70 ms rendered. These single-run measurements include a heavy burst scenario and leave room for frame-time profiling. Windows reported its existing certificate-store diagnostic.

Pricing, blessing strength and preparation pace still need hands-on playtesting.

## 2026-12-05 · Milestone 03 Build & Defend

- Added grid construction with green and red footprint previews, phase-gated gold transactions, structure selection, three tower levels, repairs and sales.
- Added Arrow, Cannon, Arcane and Frost Towers plus Walls. Tower kills use the existing wave ticket flow to award gold exactly once. Health records the source and type of a hit.
- Added cached grid routes for the hero and enemies, an enemy breach route for sealed defenses and local separation queries for larger crowds. Removed structure footprints become available immediately.
- Added editable fortress and arena landmarks, an expandable build menu, 120 starting gold, 30-second preparation and **Start wave early**. Increased enemy counts and spawn pressure across waves 8–10.
- Added construction tests for placement, costs, selection, tower mechanics, pathfinding, breach behavior, stress and restart. Updated the survival suite for a ten-wave run with one of each tower.

Godot 4.7.2 passed 103 headless checks and 111 rendered checks in a fresh project copy. The automated ten-wave clear finished with 59 hero HP, 500 fortress HP and 800 gold after building four towers. The 72-spawn stress scenario peaked at 54 live enemies with six towers. Peak sampled physics was 10.13 ms rendered and 27.07 ms headless. These are single-run observations, not a frame-rate benchmark. The Windows certificate store and shader cache still reported non-blocking diagnostics.

The arena still has one enemy entrance. Placement and movement use a flat grid, and tower damage resolves immediately with separate visual feedback. Gold costs, tower strength and wave pressure need hands-on playtesting.

## 2026-12-05 · Milestone 02 Core Survival Gameplay

- Added composed health, hero pursuit and repeated attacks, plus three enemy archetypes with local melee retaliation and spacing at the fortress.
- Added ten data-driven waves, a 20-second preparation countdown, personal gold, wave completion bonuses and 85 HP of provisional hero recovery between waves. Fortress damage carries over.
- Added the run HUD, world-space health bars, attack trace, selection ring, damage and gold popups, terminal overlays and restart. Hero death is a temporary single-player defeat condition.
- Added automated verification for movement and camera regressions, click-to-target, canceled pursuit, damage and attack cadence, spawn pacing, exact rewards, all ten waves, both defeat paths, restart, and crowd spacing.

Godot 4.7.2 passed 42 checks headless and 47 in a clean Forward+/D3D12 checkout, including five frame captures. The default automated clear earned 935 gold and finished with 50 hero HP and 485 fortress HP. Godot reported certificate-store and shader-cache write diagnostics in this environment. The main scene and rendered tests completed.

Combat values are provisional. Direct movement on the open plane permits some contact overlap. The camera can still pan outside the arena. Use hands-on playtesting for balance and feedback.

## 2026-12-05 · Foundation

- Captured the original project sources as a Git revision before refactoring. The baseline bundle contains both the original and the validated foundation.
- Moved the existing plane, light, environment, orthographic camera, hero, base and enemy into the main World scene. Preserved the World scene and script UIDs. The layout and materials can now be inspected at edit time.
- Gave the existing camera controls their own script. Exposed the existing movement speeds and approach distance for inspection. Kept the gameplay scope at right-click movement, camera pan/zoom and one enemy approaching the base.
- Added the agent guide, design, architecture, art direction, roadmap and change history at the project root.

### Verification

Ran Godot 4.7.2 on Windows. The original and refactored builds both passed automated behavior checks headless and in a rendered Forward+/D3D12 window. The checks exercised viewport mouse events and arrow-key input, movement to a picked ground point, terrain bounds, enemy approach and stop, zoom steps and limits, pan directions, camera elevation and scene reload. The captured 960 × 540 opening frames matched exactly. A fresh copy without an editor cache imported and passed the headless behavior checks. The configured game also launched directly in a Windows window.

### Known limitations

The arena uses a flat mathematical ground plane and direct movement. There is no collision or navigation around structures. The camera may pan beyond the terrain. The enemy stops at the gold cube. Health, attacks, waves, gold rewards, victory/defeat, a player-facing restart action, HUD, fortune systems and networking are future work.

The installed Windows engine logged a root-certificate-store read error on startup in this environment, including on the original project. The local scene and input checks completed. The first editor import could not save global preferences in the restricted profile. Repeating the import with the same engine and isolated preferences resolved the settings diagnostic.

A clone restored from the Git bundle passed the same input and image checks. On a fresh checkout, a headless-only import left the graphical run reporting shader-cache write errors. Opening the graphical editor for import created the cache and cleared those errors on the next launch.
