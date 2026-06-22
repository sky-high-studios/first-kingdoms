# Next Instance Handoff

## Project

`C:\Sky-Code\games\first-kingdoms`

Old Earth: First Kingdoms is the grounded AoE-style RTS seed.

Core rule:

```text
Grounded mechanics first. Theme and Lila deepen the loop. AI never replaces player command.
```

## Read First

Project files:

```text
PIN.md
README.md
LILA_ALIGNMENT.md
GAME_DESIGN.md
docs\AI_LILA_DESIGN.md
docs\AI_FEATURE_CONTRACT_STEWARD.md
TASK_GRAPH.json
```

Canonical ProductOS files:

```text
C:\TE-Code\ProductOS\GamesOS\lila\README.md
C:\TE-Code\ProductOS\GamesOS\lila\LILA_CANON.md
C:\TE-Code\ProductOS\GamesOS\lila\THE_LOGOS.md
C:\TE-Code\ProductOS\GamesOS\lila\THE_PURPOSE.md
C:\TE-Code\ProductOS\GamesOS\lila\AI_AND_THE_LAW.md
C:\TE-Code\ProductOS\GamesOS\ai-infusion\README.md
C:\TE-Code\ProductOS\GamesOS\ai-infusion\PER_GAME_CHECKLIST.md
```

## Current Working Build

Run:

```powershell
powershell -ExecutionPolicy Bypass -File C:\Sky-Code\games\first-kingdoms\tools\run-game.ps1
```

Verify:

```powershell
powershell -ExecutionPolicy Bypass -File C:\Sky-Code\games\first-kingdoms\tools\verify.ps1
```

Capture:

```powershell
powershell -ExecutionPolicy Bypass -File C:\Sky-Code\games\first-kingdoms\tools\capture_screenshot.ps1
```

## Current Slice

- Godot 4.6.3 project.
- RTS camera pan/zoom.
- Villagers, scout, spearmen.
- Town Center, house, barracks, lumber camp, mining camp, mill, farm.
- Wood, food, stone, gold.
- AoE-style opening with Town Center, 3 villagers, scout, sheep, berries, wood, stone, and gold.
- Selection, shift selection, drag select, right-click move/gather/attack/build/repair.
- Double-click same-type selection and `I` idle-villager selection.
- `E` attack-move with visible target acquisition.
- Villager and spearman training.
- Sequential per-building production queues with progress display and cancel/refund.
- Rally points from selected production buildings.
- Town Center rally to resources; new villagers auto-gather from resource rally.
- Hover readouts for units, buildings, resources, HP, tasks, and remaining resource amount.
- Building foundations, villager construction, repair, and completion-gated population/drop-off/training.
- Unfinished buildings can be cancelled with partial refund.
- Camp to Village age-up from Town Center.
- Village age unlocks Archery Range, Stable, Market, Archer, and Horseman.
- Fog of war, exploration memory, and minimap camera jumps.
- AoE-style resource bar, command panel, minimap panel, terrain paths, and distinct resource/unit silhouettes.
- Authored adaptive enemy pressure.
- State-aware steward hints in the HUD.
- Deterministic post-match recap.
- Town-center win/loss.

## Next Best Task

Extract the monolithic playable slice into production RTS systems.

Start with scene and script boundaries while preserving the current verified behavior:

- `scripts/core/Main.gd` is the current working source of truth.
- Preserve the finished-building rule: incomplete buildings do not add population, train, or receive resources.
- Preserve the visibility rule: enemies are only commandable when visible; explored enemy buildings can remain as memory.
- Preserve the rally rule: Town Center can rally to resources, and newly trained villagers should start gathering.
- Preserve attack-move: player units acquire only visible enemies while moving.
- Preserve cancellation: only unfinished player foundations can be cancelled/refunded.
- Preserve production queues: one active unit trains per building; queued units count against population and can be cancelled.
- Preserve the progression rule: Archery Range, Stable, Market, Archer, and Horseman are Village-age content.
- Keep runtime AI disabled; the steward and rival are deterministic authored logic.
- Extract units, buildings, economy, combat, and UI one at a time.
- Run `tools\verify.ps1` after every extraction.

Then update:

```text
TASK_GRAPH.json
captures\first-kingdoms-slice.png
```
