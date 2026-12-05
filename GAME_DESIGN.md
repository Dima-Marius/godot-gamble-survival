# Devil's Gamble · Game design

**The Devil determines what you must survive. Fortune determines what you become.**

## Product commitments

A commercially polished, solo-developed Windows PC game for eventual Steam release. Up to four online players each control a hero and defend one shared fortress. Waves grow more dangerous while preparation, exploration, investment and cooperation let the party build increasingly unusual combinations. Independent playtesting will determine its commercial prospects.

The seven design pillars are cooperative survival, strategic preparation, gambling-driven build diversity, escalating combat chaos, risk versus reward, emergent specialization and replayability through interacting systems.

The four-phase loop, negative-or-neutral roulette, positive-only blessings, shared loss condition and freedom to mix builds are core decisions. The specific content, numbers, resource list and encounter schedule below are candidates for playtesting. The current build is described in [ARCHITECTURE.md](ARCHITECTURE.md).

## Single-player alpha

The hero defends a 500 HP fortress through twenty progressively spawned waves. Ranged, magical, siege and elite enemies join the original roster. The Iron Bailiff marks the hero's position for a physical strike in wave 15. The Cinder Abbot prepares a magical pulse around the core in wave 20. Preparation lasts up to 30 seconds and starts after the curse reveal. The player begins with 120 gold and gains more through combat, mining and wave clears. The hero recovers up to 85 HP between waves.

The preparation phase lets the player build, upgrade, repair or sell within a marked grid. Arrow Towers fire rapidly, Cannon Towers punish clusters, Arcane Towers chain damage, Frost Towers slow enemies and Walls redirect them. Enemies route around defenses when possible and breach a structure if the fortress is sealed. A preparation button lets the player start the wave as soon as the defense is ready.

The fortress falling or the hero dying ends this run. Hero death causing immediate defeat is a temporary single-player rule. The co-op design still centers defeat on the shared fortress.

Each round begins with a mandatory curse reveal, then preparation, survival and resolution. Reveal time is separate from the 30-second preparation timer. The active curse expires at wave clear. A slot spin during preparation costs 50 gold and permanently adds one blessing for this run. Each preparation allows two spins. Starting gold and existing wave-clear bonuses retain their Milestone 03 values.

Gold deposits pay into the same gold account as wave rewards. Timber and stone go into separate run balances. A tower uses three wood to cover up to eight gold of construction cost, and a wall does the same with three stone. Picking a resource with right-click walks to it and gathers until depleted or interrupted. Deposits replenish by time.

A Chaos Stone falls on a seeded, authored wilderness location every third preparation starting at wave 2, provided the previous stone expired or was destroyed. The Pale, Runed and Crowned stones have 145, 250 and 360 HP. Landing starts with a brief impact sequence. Attacking attracts guardians, and shattering awards gold, stone, XP and a chance to fill a free equipment slot for the rarer stones. The event can remain active as an attack wave begins.

Credited kills grant XP. Leveling gives an attribute point and a random draft. Strength favors damage, armor and health. Agility favors mobility, attack speed and critical hits. Intelligence favors spell power, mana and economic efficiency. The hero starts with Ember Bolt and can equip up to four active abilities plus passives. Twenty-five items occupy six slots and use preparation-only purchases and sales. Equipment modifies stats through the same rules as blessings.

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

| Outcome | Odds | Prototype effect |
| --- | ---: | --- |
| SKIP | 21.8% | The round proceeds without a curse. |
| Bankruptcy | 8.4% | Lose 25% of current gold immediately, rounded down. |
| Blood Moon | 10.9% | The upcoming wave has 50% more enemies, rounded up. |
| Inflation | 10.9% | Construction, upgrades and equipment cost 35% more this round. |
| Rage | 10.1% | Enemies move and attack 25% faster this wave. |
| Fragile Fortress | 9.2% | Buildings and the fortress take 35% more damage this wave. |
| Death Mark | 8.4% | The hero takes 40% more damage this wave. |
| Betrayal | 4.2% | Marks and disables 25% of existing towers this wave, rounded up. With zero eligible towers the reveal resolves without an effect. |
| Silence | 5.9% | Ability cooldowns are 35% longer this round. |
| Famine | 5.9% | Gathering yields fall by 35% this round. |
| Double Trouble | 4.2% | Two additional elite Oathbreakers join the end of the wave. |

## Divine Slots and interactions

Spend fictional gold earned during the run. Every paid roll grants a benefit. The risk is the defense, gear or ability the player could have bought with that gold. Blessings generally last for the run. Candidate rarities are common, rare, epic, legendary and mythic. Later, symbol combinations may select special blessings. All fortune systems use in-game resources exclusively. Real-money wagering, purchasable gambling currency, tradable winnings and cash-outs are outside the design.

Examples include attack speed, extra projectiles, mining income, tower damage, critical hits that trigger lightning or summon temporary clones, multicast, lost gold converted to permanent damage, and kills that grant permanent attributes. Store stack rules, caps, trigger conditions and durations in data as real effects are introduced.

| Implemented blessing | Rarity | Effect per stack | Stack cap |
| --- | --- | --- | ---: |
| Sharpened Steel | Common | +12% hero damage | 3 |
| Swift Hands | Common | +12% hero attack speed | 3 |
| Fleet Footed | Common | +10% movement speed | 2 |
| Fortified Soul | Common | +12% maximum hero HP, with the added HP immediately available | 3 |
| Reinforced Towers | Common | +12% tower damage | 3 |
| Merchant's Favor | Common | 10% lower construction costs | 2 |
| Midas Touch | Rare | +15% gold from enemy kills | 3 |
| Rapid Artillery | Rare | +12% tower attack speed | 3 |
| Blood Recovery | Rare | Heal 3 hero HP per credited kill | 3 |
| Explosive Death | Epic | Credited deaths deal 18 magical damage to up to six enemies within 2.4 units | 1 |
| Soul Collector | Epic | Every six credited kills after acquisition grant +2 hero damage | 1 |
| Golden Sacrifice | Legendary | Every five gold lost to curses grant +1 hero damage, with the remainder carried forward | 1 |

Slot odds are weights normalized over the eligible rewards. Maxed blessings leave the pool and the displayed odds update. Hero, tower and explosion kills are all credited to the solo run. Flat damage gains from Soul Collector and Golden Sacrifice combine with additive attack bonuses. Merchant's Favor changes the base construction price before Inflation multiplies it.

The alpha adds ten blessings to the original twelve. Keen Fortune, Vampiric Edge, Split Shot, Echo of the Divine and Storm Critical support critical hits, lifesteal, extra attacks and spell echoes. Prospector, Woodland Hand and Chaos Dividend reward expeditions. Arcane Pressure powers spells during Silence, and Devilbound powers hero attacks during a curse. The slot interface shows the exact pool and rules.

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
