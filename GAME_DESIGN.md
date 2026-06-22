# Old Earth: First Kingdoms Game Design

## One-Sentence Loop

Guide villagers to gather real resources, build a settlement, train a grounded army, advance civic technology, and defeat or outbuild rival kingdoms.

## Genre

Grounded real-time strategy, inspired by the learnable mechanical spine of Age of Empires.

## Player Fantasy

Start from a small town center and make a real working settlement:

1. Secure food, wood, stone, and gold.
2. Build homes and production buildings.
3. Train a defensive force.
4. Scout the rival.
5. Expand the economy.
6. Age up into stronger civic forms.
7. Destroy the enemy town center or achieve a grounded civilization victory.

## Grounded Resource Model

| Resource | Reality Role | First Use |
|---|---|---|
| Wood | Shelter, tools, camps, production buildings | houses, barracks, camps |
| Food | Population growth and soldiers | villagers, scouts, infantry |
| Stone | durable civic construction | town center, walls, towers |
| Gold | specialists, advanced tech, trade | later upgrades and elite units |

No symbolic replacement resources in the core economy.

## First Faction: First Builders

The First Builders are a practical masonry and settlement faction.

Grounded identity:

- quarrying
- road laying
- durable buildings
- efficient repair
- early defensive planning

Theme-pack influence:

- `megalithic-stone-shapers`: better stone use, masonry, foundations.
- `star-fort-frequency-cities`: defensive geometry, tower/wall planning.

The theme appears as tech and architecture, not as an abstract economy.

## First Slice Scope

### Units

| Unit | Role |
|---|---|
| Villager | gather, build, repair later |
| Scout | fast map vision and harassment later |
| Spearman | first infantry counter unit |

### Buildings

| Building | Role |
|---|---|
| Town Center | base anchor, drop-off, villager production later |
| House | population cap |
| Barracks | spearman training |
| Lumber Camp | wood drop-off |
| Mining Camp | stone/gold drop-off |
| Mill | food drop-off |
| Farm | placed food source |

### First Win Condition

Destroy the enemy town center.

### First Loss Condition

Your town center is destroyed.

## Modernization Rules

- Reduce busywork, not strategy.
- Let villagers continue clear orders without micromanagement.
- Keep UI direct and readable.
- Make resources and drop-off logic visible.
- AI should pressure the player early but remain beatable.
- Co-op and advanced faction tech can come later.

## Near-Term Roadmap

1. Replace placeholder drawing with authored Godot scenes.
2. Add real construction time, builder assignment, and repair.
3. Add fog of war and minimap.
4. Add age advancement: Camp -> Village -> Fortified Town.
5. Add walls, towers, archers, cavalry, and siege.
6. Add faction bonuses and tech tree.
