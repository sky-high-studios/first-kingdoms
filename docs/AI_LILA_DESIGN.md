# AI And Lila Design For First Kingdoms

## Purpose

Apply ProductOS Lila and AI-native game ideas to `Old Earth: First Kingdoms` without breaking the grounded AoE-style game.

The guiding idea:

```text
The game is material life first.
AI helps the player notice, learn, remember, and experiment.
AI does not replace villagers, resources, scouting, building, combat, or strategy.
```

## ProductOS Sources Applied

- `GamesOS/lila/README.md`
- `GamesOS/lila/LILA_CANON.md`
- `GamesOS/lila/THE_LOGOS.md`
- `GamesOS/lila/THE_PURPOSE.md`
- `GamesOS/lila/AI_AND_THE_LAW.md`
- `GamesOS/lila/ENGINE_FIRST.md`
- `GamesOS/ai-infusion/README.md`
- `GamesOS/ai-infusion/PER_GAME_CHECKLIST.md`
- `GamesOS/docs/research/future-of-ai-native-worlds-and-game-design.md`
- `GamesOS/docs/research/ai-native-gameplay-experience-research.md`
- `GamesOS/docs/HYBRID_GAME_SIMULATION_ENGINE_IDEAS.md`
- `GamesOS/templates/AI_FEATURE_CONTRACT_TEMPLATE.md`
- `GamesOS/build-specs/OLD-EARTH-FIRST-NODE-BUILD-SPEC.md`

The project alignment is declared in `../LILA_ALIGNMENT.md`.

## Doctrine

AI features must pass this test:

```text
Does this help the player understand or enjoy grounded RTS play better?
```

Allowed:

- explain the current game state
- suggest next steps
- warn about idle villagers or low population cap
- adapt enemy tactics from an authored tactic library
- summarize the match afterward
- help generate bounded skirmish scenarios during development
- later: help players design custom maps or faction variants through validated data

Forbidden:

- spending resources
- moving units without explicit player command
- building for the player
- auto-winning battles
- inventing new rules mid-match
- replacing wood, food, stone, gold, villagers, buildings, armies, or scouting with abstract AI systems
- runtime cloud AI in kid/family builds without adult/studio approval

## Lila Interpretation

In ProductOS, Lila is the shared operating system for games: a law-system that makes games
recognition trainers. A game compresses cause and effect so the player feels a law fire, builds a
recognizer, and later sees the same pattern in life.

For First Kingdoms, Lila should feel like meaningful play with material reality:

- wood comes from forests
- food comes from berries, farms, animals, and mills
- stone comes from quarries
- gold comes from mines and trade
- villages grow through labor, planning, and defense
- players learn by trying, failing, observing, and improving

The key laws for this game:

- Law of Return: every build-order choice comes back.
- Law of Arising: every army, shortage, raid, and collapse has causes.
- Law of Tides: economy and combat move in windows.
- Law of Mirrors: the base reflects the player's attention.
- Law of Consent: AI is bound by allowed verbs and player command.

AI should make this play more alive by reflecting what happened:

```text
"Your village ran out of houses before it ran out of food."
"Your lumber camp shortened the wood route."
"The enemy attacked because your army waited at home too long."
"This match looked like a Builder opening: economy first, army late."
```

## Feature 1: State-Aware Steward

Pattern from ProductOS AI Infusion: `state_aware_guide`

Player value:

- makes RTS easier to learn without flattening the strategy
- gives hints from current state instead of generic tutorials
- supports kids/families and new strategy players

Runtime AI status:

- disabled by default
- authored fallback first
- later can use a local/cloud model behind the AI Feature Contract

State inputs:

- resources
- population used/cap
- selected units/buildings
- idle villager count
- current build mode
- available production buildings
- visible enemy pressure
- recent failed commands
- current objective

Allowed outputs:

- one-sentence hint
- warning
- short celebration
- post-match recap line

Forbidden outputs:

- exact hidden enemy plan
- automated commands
- lore-critical claims
- long lectures

First authored hint ladder:

| State | Hint |
|---|---|
| selected nothing for 20 seconds | "Select villagers and right-click trees, berries, stone, or gold." |
| population full | "Build a house before training more units." |
| enough wood and no barracks | "A barracks turns your food and wood into defense." |
| no food income | "Place a mill near food or build a farm." |
| enemy units near town center | "Pull spearmen toward the Town Center before villagers are caught." |
| many villagers carrying far | "A nearby camp shortens the walk and speeds the economy." |

## Feature 2: Adaptive Rival Commander

Pattern from ProductOS AI Infusion: `adaptive_opponent`

Player value:

- enemy feels smarter without cheating
- replayability improves through authored strategy choices

Rules:

- AI chooses from authored build orders and attack plans
- tactics have cooldowns and readable tells
- never perfectly counters every player success
- no model calls needed for first versions

Authored tactic library:

| Tactic | Trigger | Behavior |
|---|---|---|
| early spear raid | player has no barracks by minute 3 | train 3 spearmen and attack nearest drop-off |
| defend and boom | enemy town center below 65% hp | train villagers and hold spearmen near town center |
| punish greedy economy | player has 8+ villagers and 0 military | send spearmen to lumber camp |
| tower pressure later | player walls or turtles | build forward tower when towers exist |

Future AI use:

- model can classify player style after match
- engine still picks only from authored tactics

## Feature 3: Match Recap And Player Style Memory

Pattern from ProductOS: `personal_recap_memory`

Player value:

- helps players understand what happened
- supports learning and replays
- creates a light Lila reflection layer without diagnosis

Example recaps:

- "You played like a Builder: two camps before first barracks."
- "Your biggest bottleneck was population cap."
- "Your strongest move was moving spearmen before the Town Center fell."
- "Next test: build barracks before the enemy's second raid."

Memory policy:

- local-only by default
- short summaries only
- player can delete later
- no personal profiling labels
- style statements describe the match, not the person

## Feature 4: Living World Chatter

Pattern from ProductOS: `living_world_chatter`

Player value:

- makes villagers and buildings feel alive
- gives feedback without UI overload

Use cases:

- villager barks
- town center warnings
- barracks training lines
- enemy raid shouts
- end-of-age civic announcements

First version:

- authored short line pool
- no runtime AI

Later version:

- AI drafts barks offline
- designer approves/cache lines
- no critical gameplay truth in generated chatter

## Feature 5: Bounded Scenario Co-Creation

Pattern from ProductOS: `prompt_to_room` and `player_co_creation`

This is not for the first playable.

Future player fantasy:

```text
"Make a river map with two stone ridges and a central gold mine."
```

Engine contract:

- prompt becomes structured skirmish spec
- validator checks resource counts, base fairness, passable routes, and win conditions
- Godot builds the map from deterministic data
- player can save, edit, and replay the seed

Allowed co-creation objects:

- map seed
- terrain layout
- resource clusters
- neutral villages
- starting age
- enemy personality from authored list

Forbidden:

- arbitrary executable code
- copyrighted faction names/art
- unbalanced instant-win layouts unless marked sandbox
- online sharing without moderation

## Feature 6: AI Helper Management As Campaign Layer

Borrowed from `Old Earth: First Node`.

This belongs in campaign mode, not basic skirmish.

Player manages helpers like civic aides:

- Scribe: summarizes scouting and match state
- Quartermaster: flags resource bottlenecks
- Surveyor: marks good camp locations
- Drillmaster: explains army counters

They do not command units. They help the player think.

Management loop:

```text
assign helper focus
-> play the match
-> helper reports observations
-> player chooses one improvement
-> next match tests the improvement
```

## Implementation Roadmap

### Now

- Keep runtime AI disabled.
- Authored steward hints are implemented in `scripts/core/Main.gd`.
- Idle villagers, population block, no-military state, long carry routes, and resource return stats are tracked deterministically.
- Post-match recap is implemented from deterministic stats.
- Enemy tactic states are implemented from an authored library: defend, lumber pressure, greed punishment, spear raid, and town-center pressure.

### Next

- Add `AI_FEATURE_CONTRACT.md` for each optional AI feature.
- Add local telemetry summary: build order, first barracks time, first attack time, villager idle time, resource float.
- Add advisor panel toggle: `Tab` or icon.
- Add difficulty profiles based on authored enemy plans.

### Later

- Optional local/cloud AI for natural-language recap.
- Prompt-to-skirmish map generator with validator.
- Campaign helper roles.
- Co-op household advisor summaries.

## First Feature Built

`Authored Steward Hints` was built first.

Why:

- no cloud dependency
- directly improves first-session play
- preserves grounded RTS
- creates the state contract needed for future AI

Acceptance:

- hint system reads structured game state
- hints are short and actionable
- hints have cooldowns
- player can still ignore them
- smoke test passes with AI disabled

## Lila Quality Gate

Every proposed AI/Lila feature must answer:

1. Which law fires?
2. What grounded RTS cause creates the effect?
3. Does the player remain in command?
4. Does the game still work with runtime AI off?
5. Can the player feel the pattern before it is named?
