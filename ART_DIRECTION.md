# Art direction

## What the camera should show

Aim for a recognizable F12 screenshot from a playable medieval dark-fantasy strategy game. At the normal high, zoomed-out gameplay angle, a player should be able to locate their hero, the fortress, incoming enemies, a dangerous spell and a safe route in a glance. Test this during a busy wave as well as an empty arena.

Use stylized, relatively low-poly 3D models with distinct silhouettes, restrained textures and clear team colors. Keep terrain readable, medieval structures simple and ordinary gameplay lighting natural. Warcraft III informs silhouettes, League of Legends the hierarchy of information, Dota 2 the darker atmosphere, and Deadlock the responsiveness of feedback.

## The prototype palette

| Element now | Visual role |
| --- | --- |
| Blue armored figure with steel helm, pauldrons and sword | The player's hero. The HUD uses the same field kit for the portrait. |
| Red and amber fighters, violet brutes and crest-bearing specialists | Low-poly enemy silhouettes. Named bosses have larger profiles and persistent ground warnings during their windup. |
| Gold core on a stone plinth with corner columns | The shared fortress. It should remain easy to find as the camera moves. |
| Muted green ground, pale approach, low-poly pines and a thin build boundary | Mark the tactical area and incoming route. Keep decorations outside the construction grid. |

The World scene contains the original placeholder meshes and materials. Its orthographic camera begins at (18, 24, 18), facing the origin, at size 22. These are tested prototype settings. Future assets should be evaluated from the gameplay camera before detailing them.

The survival build uses a cyan selection ring, billboard health bars, brief hit flashes, a short attack trace and floating damage or gold. The temporary native HUD puts wave information at the upper left and health and gold along the bottom to leave the approach readable.

The construction HUD sits on the upper right. Build mode reveals the tile grid and tints the whole footprint green or red. Defenses use stone footing, dark platforms, a recognizable crossbow or cannon silhouette, and violet or ice-blue crystals for magic towers. These shapes, the arena landmarks and attack effects are provisional in-engine geometry.

The outer map adds forests, a broken stone ruin, a rune shrine and several routes toward the core. Gold seams and stone outcrops use different shapes. Chaos Stones are blue, purple or amber, with a matching rarity callout and a purple minimap marker. Spell impacts stay brief so the target and boss warnings remain visible.

## Effects and interface

- Devil's Roulette uses a charcoal and crimson panel with a bronze pointer. Numbered segments match the visible odds, and the wheel stops on the selected curse.
- Divine Slots uses ivory reels on a dark blue panel. Each reel shows a symbol and its name. The result names the blessing, rarity and exact effect.
- Use controlled spell effects, clear team identification and compact, functional MOBA-style panels. Keep actions quick to reach and leave the battlefield visible.
- Future hero HUD information includes portrait, health, mana, abilities, cooldowns, inventory and resources. Team and encounter information includes four party health indicators, core health, wave number, prep countdown and enemies remaining. Other needs include active curses/blessings, minimap, construction choices and special-event notifications.

## Production limits

Exclude futuristic technology, cyberpunk, mecha, science-fiction weapons and photorealism. Avoid over-detailed models, ornamental borders, oversized panels, oversaturated magic, excessive bloom, cinematic gameplay lighting, clutter and generic AI fantasy promotional imagery. Clarity under load takes priority over graphical fidelity.

Use placeholder geometry and appropriately licensed reusable assets during development. Verify commercial-use rights and preserve required attribution before importing external material. Final menus, HUD assets and promotional polish follow gameplay validation.
