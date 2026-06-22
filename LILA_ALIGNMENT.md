# LILA_ALIGNMENT - Old Earth: First Kingdoms

This file declares the game's cell in the Lila grid: laws x plane(s) x teaching dial.

Source:

`C:\TE-Code\ProductOS\GamesOS\lila`

## The Cell

| Axis | This Game |
|---|---|
| Plane | Physical / Material + Karmic / Social, with light Aetheric later |
| Pillar | Physical / Material self-reliance and Economic / Resource sovereignty |
| Primary Laws | Law of Return, Law of Arising, Law of Tides |
| Secondary Laws | Law of Mirrors, Law of Consent |
| Teaching Dial | Named later, mostly Wordless in the first skirmish slice |

## Why This Cell

First Kingdoms is an RTS about grounded civilization:

```text
wood -> shelter and tools
food -> people and endurance
stone -> walls and civic durability
gold -> trade, specialists, and advanced knowledge
labor -> settlement
strategy -> survival
```

That is already Lila-compatible. The player learns laws by seeing cause connect to effect quickly:

- neglect houses -> production stops
- ignore wood -> no buildings
- overtrain army -> food collapses
- place camps well -> the economy accelerates
- raid greedily -> the rival returns pressure
- build only defense -> the opponent outgrows you

This game does not need abstract currencies to be spiritual. Its material cause-and-effect is the
recognition trainer.

## Law Of Return

One-line truth:

```text
Every act seeds its harvest.
```

RTS expression:

- every build-order choice comes back as strength or weakness
- early economy returns later as army size
- early neglect returns as population block, exposed villagers, or delayed age-up
- raids create counter-raids
- generosity in co-op later returns as shared defense and trade strength

First implementation:

- deterministic match recap names the returned consequence:
  - "Your early lumber camp paid back through faster barracks timing."
  - "Your delayed houses returned as a population block."

## Law Of Arising

One-line truth:

```text
Nothing stands alone. Remove the cause and the shape dissolves.
```

RTS expression:

- enemy pressure is not random; it arises from economy, barracks, and pathing
- a strong army arises from farms, houses, barracks, and worker time
- a weak village arises from broken supply lines
- the answer is often to remove the condition, not just fight the symptom

First implementation:

- steward hints identify causes:
  - "The attack is strong because the enemy barracks is untouched."
  - "Your food shortage comes from no mill or farm."

## Law Of Tides

One-line truth:

```text
Everything flows out and in. Move with the swing.
```

RTS expression:

- there are economic windows and attack windows
- spend when resources overflow
- defend when the rival wave is coming
- push after repelling an attack
- expand when the map is quiet

First implementation:

- enemy uses authored attack waves
- UI warns when the player has a timing window:
  - "The enemy raid failed. This is a good moment to counterattack or expand."

## Law Of Mirrors

One-line truth:

```text
Fix the small to mend the large.
```

RTS expression:

- the base is a mirror of the player's attention
- idle villagers reveal idle planning
- clogged economy reveals poor layout
- scattered army reveals poor intention

First implementation:

- post-match recap reflects play style without labeling the person:
  - "This match played like a Builder opening."
  - "This match played like a Defender opening."

## Law Of Consent

One-line truth:

```text
Nothing takes hold without agreement.
```

RTS expression:

- AI cannot act outside a bounded verb list
- player commands are explicit
- advisor hints do not move units, spend resources, or build
- future campaign agreements/contracts can become mechanics, but not in the first skirmish

First implementation:

- runtime AI disabled
- authored hints only
- no AI command authority

## Teaching Dial

First skirmish:

`Wordless -> Named`

The player mostly feels the laws through material RTS feedback. The game may name the pattern only
in recap or steward language after the player has already felt the consequence.

Campaign later:

`Named`

The steward can name "Return," "Arising," and "Tides" as discovered strategic principles.

## Tight Loop

The Lila loop is the RTS loop:

```text
choose a material action
-> see its consequence quickly
-> adapt the settlement
-> watch the rival respond
-> recognize the law
```

The bar:

Cause must connect to effect cleanly enough that the player can say:

```text
"That happened because of what I built, ignored, gathered, or risked."
```

## AI Alignment

Runtime AI follows `C:\TE-Code\ProductOS\GamesOS\ai-infusion`.

First AI-native feature:

`state_aware_guide`

The guide is a lawful steward, not a chatbot. It expresses Return, Arising, and Tides by noticing the
player's material game state and naming only what is already visible in the simulation.

Forbidden:

- no spending
- no moving units
- no building
- no hidden enemy omniscience
- no abstract replacement of grounded resources

