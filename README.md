# Old Earth: First Kingdoms

Grounded AoE-style RTS production seed in Godot 4.

## Start Here For New Instances

Read in this order:

1. `PIN.md` - current build direction and controls.
2. `LILA_ALIGNMENT.md` - how the RTS maps to Lila laws without losing grounded mechanics.
3. `docs/AI_LILA_DESIGN.md` - AI/Lila implementation plan.
4. `docs/AI_FEATURE_CONTRACT_STEWARD.md` - first bounded AI feature contract.

Canonical ProductOS sources:

```text
C:\TE-Code\ProductOS\GamesOS\lila\README.md
C:\TE-Code\ProductOS\GamesOS\lila\THE_LOGOS.md
C:\TE-Code\ProductOS\GamesOS\lila\AI_AND_THE_LAW.md
C:\TE-Code\ProductOS\GamesOS\ai-infusion\PER_GAME_CHECKLIST.md
```

Run:

```powershell
powershell -ExecutionPolicy Bypass -File tools/run-game.ps1
```

Verify:

```powershell
powershell -ExecutionPolicy Bypass -File tools/verify.ps1
```

Controls:

- Left click selects.
- Drag selects multiple units.
- Right click moves, gathers, or attacks.
- `V` trains a villager from selected Town Center.
- `H` places a house with a selected villager.
- `B` places a barracks with a selected villager.
- `L` places a lumber camp.
- `M` places a mining camp.
- `F` places a mill.
- `R` places a farm.
- `T` trains a spearman from selected barracks.
- `WASD` pans.
- Mouse wheel zooms.
