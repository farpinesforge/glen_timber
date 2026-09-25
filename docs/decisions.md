# Product decisions

The owner's answers. The living creative document is `docs/game-bible.md`.
This file is the shorter log of *why* those answers were locked.

Last updated: 2026-09-25 (gather / build pass)

## Settled

| Question | Answer |
|---|---|
| Look | Earthbound cute + Harvest Moon SNES cozy |
| Role | You live in a too-quiet village and make it nicer |
| Loop | Woods (axe / tap nodes) → tiny bag of wood & stone → repair **or** recipe-snap on a marked plot |
| Building | Both: repair what's there, and snap whole pre-drawn buildings onto plots. No tiles, no grid menu. |
| Gather feel | Walk up, 1–2 taps, bits drop. No tool durability. |
| Starting kit | Axe + hands. Wood from trees. Stone from loose rocks. No metal. Pick/shovel later. |
| Map | Two screens from the start: village + a *short* woods |
| People | A couple of one-line villagers; empty cottages waiting |
| Combat | None for now. Revisit only if gather/build feels too safe. Not Tiny Island fights. |
| A sitting | Designed so chop + one spend can fit in 2–5 minutes |
| Current Godot room | Movement test only |

## Open

- First spend: repair-fence vs snap-fence
- First house recipe timing
- Pickaxe timing; tree respawn
- Combat later, or never
- Names

## Why this, not full Tiny Island

Tiny Island Survival (Game Start) is a one-screen gather game with cute
pixels *and* weapons, HP, and forest combat. We took the **short gather
trip**. We left the **survival RPG**. Harvest Moon is the *vibe of living
in a village*, not the farm checklist.

Recipe-snap keeps "I built a house" without asking a thumb to lay walls.

Two screens plus a 3-minute sitting only works if the woods are a stub.
If agents build a large forest, they have broken the bible.

## Engineering

**InputSource** + stick; button = tool / pick up / pay recipe.

**Two scenes** (or two rooms) early: `village` and `woods`. Keep woods
tiny on purpose.

**Counts, not item objects:** `wood` and `stone` integers. Recipes are
numbers on plots.

**No decay, no HP, no durability** in the first milestones.
