# Pin: Old Earth: First Kingdoms

## What This Is

Old Earth: First Kingdoms is the grounded AoE-style real-time strategy game for Sky Games.

The game keeps the familiar material logic of classic settlement RTS games:

```text
villagers -> wood / food / stone / gold -> houses / farms / barracks / walls -> army -> age up -> expand -> win
```

Theme packs do not replace that reality. They modify it through faction identity, architecture, technology, map discoveries, terrain pressure, and campaign framing.

## Current Focus

Build the first Godot 4 production slice:

- RTS camera pans and zooms.
- Villagers, scout, spearmen, town centers, houses, barracks, and natural resources exist on one map.
- Player can select units, gather resources, build houses/barracks, train spearmen, and attack.
- Enemy AI trains spearmen and pressures the player town center.
- Win/loss is based on town center destruction.

## North Star

Make the grounded settlement fantasy feel good before expanding theme depth.

```text
Chop wood. Gather food. Quarry stone. Mine gold.
Build a village. Train soldiers. Defend home. Push across the map.
```

The Old Earth layer makes each civilization distinct, but the player should never lose contact with real materials, labor, terrain, buildings, and survival pressure.

## First Slice Controls

- Left click: select unit or building.
- Shift + left click or drag: add/remove units from selection.
- Drag left mouse: box-select units.
- Double left click: select visible units of the same type.
- Right click: move, gather, or attack.
- Right click with a selected production building: set rally point.
- Right click a resource with selected Town Center: rally new villagers directly to work.
- Left click minimap: jump camera.
- `E`: attack-move selected units, then left click ground.
- `Delete` / `Backspace`: cancel selected unfinished foundation.
- `V`: train villager from selected Town Center.
- `H`: place house with selected villager.
- `B`: place barracks with selected villager.
- `L`: place lumber camp.
- `M`: place mining camp.
- `F`: place mill.
- `R`: place farm.
- `C`: place Archery Range after Village age.
- `Y`: place Stable after Village age.
- `N`: place Market after Village age.
- `T`: train spearman from selected barracks.
- `T`: train archer/horseman from selected Archery Range/Stable.
- `X`: cancel the latest queued unit from selected production building.
- `G`: advance from Camp to Village age at selected Town Center.
- `I`: select idle villager.
- `WASD`: pan camera.
- Mouse wheel: zoom.
- `F12`: capture screenshot.

## First Playable Must-Haves

- Godot project opens locally.
- Terrain, resources, player base, and enemy base render.
- Start resembles a classic grounded RTS opening: Town Center, 3 villagers, scout, sheep, berries, and nearby wood/stone/gold.
- Villagers gather wood, food, stone, and gold.
- Resources return to valid drop-off buildings.
- Villagers place foundations, construct buildings, and repair damaged buildings.
- Finished houses increase population cap; unfinished buildings do not train, drop off, or add population.
- Unfinished foundations can be cancelled with a partial refund.
- Attack-move acquires visible enemies while units move.
- Fog of war hides unknown map space and blocks commands against unseen enemies.
- Minimap shows explored land, visible land, resources, units, buildings, and current camera.
- Production buildings support rally points.
- Town Center resource rally sends new villagers straight to gathering.
- Hover readouts identify units, buildings, resources, HP, task, and remaining resource amount.
- Town Center advances from Camp to Village age.
- Village age unlocks Archery Range, Stable, Market, Archer, and Horseman.
- Town Center trains villagers.
- Production buildings train one unit at a time, show queue progress, and refund cancelled queued units.
- Lumber camps, mining camps, mills, and farms can be placed.
- Barracks train spearmen.
- Spearmen attack enemy units/buildings.
- Enemy trains and attacks.
- HUD shows resources and population.
- Destroying either town center ends the match.

## Design Doctrine

- Grounded mechanics first.
- Theme modifiers second.
- Lore third.
- AI helps the player notice, learn, remember, and experiment.
- AI never replaces material play or player command.

Do not convert wood, food, stone, gold, villagers, houses, farms, roads, walls, armies, trade, and defense into abstract currencies.

## AI / Lila Direction

Read `LILA_ALIGNMENT.md` and `docs/AI_LILA_DESIGN.md` before adding AI features.

The first AI-native layer is built: authored state-aware steward hints, authored adaptive rival tactics, and deterministic match recap. Runtime AI stays disabled until the game works with deterministic fallbacks and an explicit AI feature contract.
