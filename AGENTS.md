# Working on Devil's Gamble

Devil's Gamble is a Godot 4.7.2 / GDScript game for Windows PC, targeting Steam. One developer owns the design and approves each increment. The product goal is four heroes defending one fortress in an online co-op survival roguelike. The runnable project is a ten-wave, single-player survival prototype.

## Before editing

1. Read [GAME_DESIGN.md](GAME_DESIGN.md) for product decisions and open questions, [ARCHITECTURE.md](ARCHITECTURE.md) for the running project, and [ROADMAP.md](ROADMAP.md) for the approved boundary. Check [CHANGELOG.md](CHANGELOG.md) for recent work and limitations. Read [ART_DIRECTION.md](ART_DIRECTION.md) before touching the scene, camera, effects or UI.
2. Inspect the actual scene, scripts, project settings and Git state. Preserve existing work, including uncommitted changes and Godot resource UIDs. An old prompt, screenshot or roadmap entry does not establish that a feature exists.
3. Identify the smallest observable result in the developer's request. State what would prove it works. Ask before expanding that scope. Challenge a feature if its cost, readability or play value is unclear.

## Current approval boundary

Milestone 02 authorizes the core survival loop through ten waves and a restartable win or loss. Multiplayer, construction, gathering, roulette, slots, Chaos Stones, ability drafting, equipment, final art, a main menu and permanent progression require a subsequent approved task. A recommendation in the roadmap is a proposal. Stop at each agreed checkpoint and report results.

## Implementation conventions

- Use typed GDScript, snake_case file and member names, and descriptive PascalCase scene node names. Keep scripts focused and attach behavior to the node that owns it.
- Author inspectable geometry and static settings in scenes. Compose reusable scenes once something needs a separate lifecycle or a second instance. Introduce Resources, signals or shared rules when concrete callers need them.
- Keep gameplay state independent of local camera, UI and effects. Later systems should share damage and modifier rules, expose balance values and own the lifetime of timed effects.
- Prefer native Godot features. Keep the singleton list, inheritance depth and dependency count small. Preserve existing inputs and launch paths when refactoring.
- Keep generated editor caches out of Git. Track scene sources, import settings and script UID sidecars. Verify commercial-use rights for external assets and dependencies before adding them.

## Finishing an increment

Run the configured main scene using the installed engine. On resource or path changes, also import and launch from a clean checkout. Exercise the changed behavior and the established smoke checks in [ARCHITECTURE.md](ARCHITECTURE.md). State which tests ran, point out diagnostics, and distinguish automated input from hands-on playtesting.

Record meaningful changes, test results and known limitations in [CHANGELOG.md](CHANGELOG.md). Update architecture when ownership, paths, controls or test steps change. Update design and art direction when the developer changes a decision. Keep roadmap status honest and recommend one small next task. Avoid silently installing tools, overwriting unrelated work or beginning another milestone.
