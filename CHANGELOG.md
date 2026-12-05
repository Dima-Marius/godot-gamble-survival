# Changelog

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
