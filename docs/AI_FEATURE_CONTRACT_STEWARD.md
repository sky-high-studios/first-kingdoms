# AI Feature Contract: First Kingdoms Steward

## Feature Summary

- AI feature id: `first_kingdoms.steward`
- Pattern: `state_aware_guide`
- Enabled now: `false`
- Runtime mode: `none`
- Player value: helps players understand grounded RTS state and next actions
- Where the player sees it: advisor/steward hint line near HUD
- What it improves: first-session clarity, strategy learning, recovery from idle/stuck states

## State Inputs

- `current_objective`: current tutorial or skirmish goal
- `player_resources`: wood, food, stone, gold
- `population`: used and cap
- `idle_villagers`: count
- `selected_entities`: selected unit/building types
- `production_state`: available town center, barracks, queues
- `economy_state`: active gatherers by resource, long carry route warnings
- `military_state`: military count and visible enemy pressure
- `recent_failures`: failed placement, missing resources, blocked population

## Lila Contract

- Laws: Law of Return, Law of Arising, Law of Tides, Law of Mirrors, Law of Consent
- Plane: Physical / Material + Karmic / Social
- Teaching dial: Wordless during action, Named in recap/steward language
- Canon role: lawful steward of the settlement, not a generic chatbot
- Consent boundary: may only comment, hint, celebrate, warn, or mark optional locations

## Allowed Actions

- `comment`: short observation
- `hint`: one next-step hint
- `celebrate`: short success acknowledgement
- `warn`: readable risk warning
- `mark_optional_location`: future-only, pings suggested camp/farm location

## Forbidden Actions

- Complete the objective for the player.
- Spend currency or consume inventory.
- Move, attack, or build without explicit player command.
- Reveal hidden enemy plans.
- Create canonical lore, quest truth, or rewards.
- Use player personal data in prompts.

## Content Outputs

- One-sentence hint.
- Short in-character comment.
- Post-match recap line.

## Fallback

Runtime AI is disabled. Use authored hint table in `AI_LILA_DESIGN.md`.

## Cost Budget

- Max generations per session: `0` for first playable
- Cooldown seconds: `20` for authored hints
- Cache strategy: static lines
- Local/cloud provider: none

## Safety And Disclosure

- Disclosure required: `false` while authored-only
- Kid/family safety notes: no personal profiling, no cloud telemetry
- Adult/studio approval required before enabling runtime AI: `true`

## QA And Evidence

- The game works with runtime AI disabled.
- Authored fallback covers the first playable.
- Playtest question: did players understand what to do faster?
- Playtest question: did hints preserve agency?

## Ship Decision

- Keep runtime AI disabled.
- Build authored steward hints first.
