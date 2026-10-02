# Product decisions

Last updated: 2026-09-25 (carpenter pass)

Living spec: `docs/game-bible.md`. The table below is the 2026-09-25
pass. The bible supersedes it: the working title is Oak Hamlet, Leaf,
the cabin-yard ladder, and one village painting at
`assets/backgrounds/village_v1.png`. Oak Hamlet is the name of the
game, not the land. New pictures go where `game/assets/README.md` says.

## Settled

| Question | Answer |
|---|---|
| Role | Village **carpenter** |
| Wood chain | Axe (woods) → logs → **saw at sawhorse only** → lumber → hammer |
| Nails | Start with a pouch. Not crafted. Metal is never a core loop. |
| Tools in v1 | Carry and switch: axe, saw, hammer. Saw only works at the sawhorse. |
| Hammer | 2–4 taps, then snap/repair. No timing minigame. |
| Building | Repair existing **and** recipe-snap on marked plots |
| Map | Village **scrolls** (3×2 screens, 1920×720). Woods stay one 640×360 screen. |
| Combat | Parked |
| Current Godot room | Movement test only |

## Open

- First fence: repair vs plot-snap
- Nail shop, house recipe, tree respawn
- Names

## Why this stays small

The carpenter fantasy is the extra **saw** step, not a second industry.
Nails-as-a-number keeps "old tools" without a forge. Three tools is
already the most I'd put on a phone HUD; more tools wait.

## Engineering

Counts: `logs`, `lumber`, `nails` (+ optional `stone`).
Active-tool enum. Face button = use. Cycle control for the three tools.
Sawhorse is a village interact zone, not an inventory item.
