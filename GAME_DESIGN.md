# Devil's Gamble · Game design

**The Devil determines what you must survive. Fortune determines what you become.**

## Product commitments

A commercially polished, solo-developed Windows PC game for eventual Steam release. Up to four online players each control a hero and defend one shared fortress. Waves grow more dangerous while preparation, exploration, investment and cooperation let the party build increasingly unusual combinations. Independent playtesting will determine its commercial prospects.

The seven design pillars are cooperative survival, strategic preparation, gambling-driven build diversity, escalating combat chaos, risk versus reward, emergent specialization and replayability through interacting systems.

The four-phase loop, negative-or-neutral roulette, positive-only blessings, shared loss condition and freedom to mix builds are core decisions. The specific content, numbers, resource list and encounter schedule below are candidates for playtesting. The current build is described in [ARCHITECTURE.md](ARCHITECTURE.md).

## Milestone 02 playtest build

The hero defends a 500 HP fortress through ten progressively spawned waves of Grunts, Runners and Brutes. Each wave starts after 20 seconds of preparation. Kills and clears award personal gold. Between waves the hero recovers up to 85 HP, while damage to the fortress persists. The arena currently uses direct movement and a single approach.

The fortress falling or the hero dying ends this run. Hero death causing immediate defeat is a temporary single-player rule. The co-op design still centers defeat on the shared fortress.

## One round

| Phase | Player experience |
| --- | --- |
| Devil's Roulette | Reveal one global curse or a neutral **SKIP** before preparation. Any exception that targets a single hero must identify that hero. The reveal gives the team time to adapt. |
| Preparation | With limited time, choose among mining, harvesting, hunting neutrals, exploring for meteor stones, constructing or upgrading defenses, buying gear or abilities, and using Divine Slots. Coordinate who leaves the base and what the team can afford. |
| Survival | Manually move, select targets, position and cast as enemies converge on the fortress. Towers fire automatically. Late waves should remain readable even as builds multiply attacks and triggers. |
| Resolution | Award rewards, allow recovery and let players assess their builds. Advance to the next round. Defeating the final encounter wins the run. Losing the fortress core ends it in defeat. |

Phase lengths, enemy counts, wave counts and difficulty are configurable design values. Preparation should force interesting trade-offs with enough time to act on a curse.

## Heroes, controls and builds

Target controls are right-click ground to move, right-click an enemy to attack, Q/W/E/R for active abilities, configurable item/build hotkeys, wheel zoom, keyboard pan and a recenter command. Edge scrolling is a candidate. Manual control, responsiveness and distinct combat decisions matter throughout a run.

Everyone starts with access to the same basic systems. Abilities, equipment, blessings and investment create roles. Fighter builds favor damage and survivability. Architects build, repair and improve towers. Harvesters invest in the economy. Explorers chase stones, neutral creatures and loot. Gamblers specialize in odds and curse interactions. Summoners use minions for combat, defense or income. Players may mix roles or all take the same one. Each investment path needs active, interesting decisions.

Future abilities may deal targeted or area damage, control crowds, move or heal heroes, provide shields, summon units, generate resources, alter construction or interact with fortune. Define targeting, costs, cooldowns, damage, scaling and triggered effects as data when building the first abilities that use them.

## Fortress, world and economy

The fortress core stands at the center of the arena. Possible structures include walls, gates, arrow/cannon/magical towers, traps, resource generators, utility buildings, shops and fortune buildings. Placement, costs, health, damage, ownership, upgrades and host validation matter once construction exists. Enemies encountering a sealed route must be able to attack a structure or find a valid alternative.

Start with a small handcrafted arena and one approach. The intended world also has forests, deposits, neutral camps, open combat spaces, several approach routes, valid random event sites and dangerous outer regions. Broader terrain generation and biomes depend on validation of the core loop.

Combat, mining, harvesting, exploration and events feed the economy. Gold is the first candidate. Wood, stone and rare magical crystals should each earn their place. Players should weigh reliable defenses and income against personal power from skills and gear, and against less predictable blessings. Personal funds and the team treasury need distinct spending rules. Spending team resources on chance requires the team's consent.

**Chaos Stones** is a working name. A meteor lands at a random valid location outside the fortress. Notify the team, potentially with a minimap marker. Attacking it may attract hostile creatures. Destroying it may grant rare equipment, gold, magical resources, blessings or a temporary team bonus. The value comes from deciding whether the reward justifies being far from the base as a wave approaches.

## Devil's Roulette

One spin per round, with visible odds and a clear statement of the effect, target and duration. Support reproducible rolls, apply each effect once and remove temporary modifiers on expiry. Curses should invite a response. An enemy-count increase, for example, makes area damage more valuable.

| Candidate outcome | Effect |
| --- | --- |
| SKIP | The round proceeds without a curse. |
| BANKRUPTCY | Lose a percentage of unspent gold. |
| BLOOD MOON | More enemies join the wave. |
| SILENCE | Ability cooldowns increase. |
| INFLATION | Shop prices increase. |
| BETRAYAL | Some defenses temporarily malfunction or shut down. |
| DEATH MARK | One identified hero takes increased damage. |
| DOUBLE TROUBLE | Additional bosses appear. |

## Divine Slots and interactions

Spend fictional gold earned during the run. Every paid roll grants a benefit. The risk is the defense, gear or ability the player could have bought with that gold. Blessings generally last for the run. Candidate rarities are common, rare, epic, legendary and mythic. Later, symbol combinations may select special blessings. All fortune systems use in-game resources exclusively. Real-money wagering, purchasable gambling currency, tradable winnings and cash-outs are outside the design.

Examples include attack speed, extra projectiles, mining income, tower damage, critical hits that trigger lightning or summon temporary clones, multicast, lost gold converted to permanent damage, and kills that grant permanent attributes. Store stack rules, caps, trigger conditions and durations in data as real effects are introduced.

| Candidate combination | Why a player might pursue it |
| --- | --- |
| BANKRUPTCY + GOLDEN SACRIFICE | Gold lost to the curse grants damage for the run. |
| BLOOD MOON + SOUL COLLECTOR | More enemies mean more kills that can earn permanent gains. |
| SILENCE + ARCANE PRESSURE | Longer cooldowns increase spell damage. |
| DEATH MARK + BERSERKER | Incoming damage raises attack speed, rewarding a riskier position. |
| MULTICAST + CHAIN LIGHTNING + SPELL CRITICALS | One cast can produce several critical chains. |

Candidate triggers cover attack, hit, critical hit, kill, damage received, ability cast, resource gain or loss, curse application, blessing acquisition, and wave start or completion. Introduce events as a real interaction needs them. Preserve surprising combinations while bounding recursion, event growth and invalid numerical results. Profile late-game loads before optimizing for hundreds of enemies.

## References and design questions

Warcraft III's *Infection Attack* informs survival, economy and base defense. *Custom Hero Survival* informs hero customization and waves. Other Warcraft III custom maps inform experimentation. Dota 2 informs controls, attributes, items and interactions. League of Legends informs clarity. Metin2 informs meteor risk/reward. Balatro informs multiplicative builds. Deadlock informs responsive feedback. Co-op survival games inform teamwork and emergent roles. Use original names, content and licensed assets.

These questions need prototypes or developer decisions.

- What phase lengths, wave curve, final encounter and solo-to-party scaling sustain a full run?
- Which income is personal or shared, how is consent expressed, and which extra materials create a meaningful choice?
- Which curse odds and durations invite adaptation? Which blessing costs, weights, stack limits and trigger limits keep all three investments useful?
- How much travel risk makes a stone worth chasing? How do construction rules keep the approach defensible and enemies able to respond?
- How many abilities, items and simultaneous effects can a player read and actively use? Which mixed builds lead players to want another run?
