# Roadmap

Only the foundation is approved for this execution. Each row below it is a candidate for a separate decision. Update the order using implementation cost and playtest results.

| Stage | Deliverable | Review checkpoint |
| --- | --- | --- |
| Foundation · complete | Preserve and test the single-arena movement prototype, expose the scene in the editor, document the vision and capture its Git history. | Launch the configured scene and verify the baseline controls, enemy approach and opening view. |
| Next proposed increment | Give the existing gold base health. Let the existing enemy damage it at a configurable interval after arriving. Keep the scope to these two actors. | Health stays full during approach, falls once per interval in range, clamps at zero and resets on scene reload. Inspect health in the Remote inspector or a focused test. |
| Single-player defense loop | In small steps, add responsive hero targeting and basic combat, one configurable enemy type, death and gold rewards, timed preparation, configurable waves, a minimal functional HUD, victory, defeat and restart. | Play one short run to victory and one to defeat. Check rewards, timing, HUD and a clean restart. |
| Minimum fortune slice | After approval, start with SKIP and two real curses, plus two positive blessing modifiers. Keep presentation minimal. | Observe each effect and its lifetime. Verify spending, duplicate application, stacking rules and reset. Learn whether the reveal changes a preparation decision. |
| Early two-player proof | As soon as the local loop works, test two heroes with one host. Do this before creating a catalog of content. | Both peers agree on positions needed for combat, wave state, base health, kills/rewards and any rolled outcomes. |
| Expand the core systems | Improve controls and combat feel through playtests. Extract abilities and modifiers as combinations require them. Add construction and enemy routing, expand waves, then deepen Roulette and Divine Slots. | Try a blocked route and a strong curse/blessing combination. Check counterplay, readability, bounded triggers and performance. |
| Economy and exploration | Trial mining/harvesting, Chaos Stones, items and emergent mixed builds. | Observe whether leaving the fortress or investing in economy creates a real trade-off. Drop chores and dominant strategies. |
| Four-player and late game | Expand co-op to four, test escalating waves and bosses, and improve HUD and visual feedback. Profile representative large fights. | A party can read threats, coordinate investments and complete or lose a run together. |
| Commercial validation and Steam demo | Run independent playtests before funding final assets or release preparation. | Look for voluntary replays, different viable builds, groups adapting to curses and understandable failures. Use observed demand, playtest feedback and solo-development cost to decide on a polished Steam demo. |

## Deferred work

Procedural worlds, multiple biomes, large ability/item catalogs, polished gambling interfaces, final art and menus, dedicated servers, matchmaking, accounts, databases and backend services all need later justification. Real-money gambling and tradable winnings are outside the product vision.

The next approval concerns only the single enemy damaging the single base. Wave spawning, player attacks, a health HUD and run-end screens have their own acceptance criteria in later increments.
