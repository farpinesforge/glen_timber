# Product decisions

The owner's answers. The living creative document is `docs/game-bible.md`.
This file is the shorter log of *why* those answers were locked, plus
engineering consequences.

Last updated: 2026-09-25 (gameplay pass)

## Settled (see the bible for the full version)

| Question | Answer |
|---|---|
| Camera | Top-down 3/4 walk. Zelda for *camera and walls only*. |
| Look | Earthbound cute + Harvest Moon SNES cozy. Not CT-lush, not Stardew-fine. |
| Place | Fantasy **village + woods**, cute not epic. Starts empty/broken. |
| Role | **Restorer.** You bring the place back. Not mayor-sim, not full farmer, not dungeon hero. |
| A sitting | 2–5 minutes. Success = the town looks a little better (one repair/unlock). |
| Long arc | Town looking more alive is #1. Map opening (woods, river, later a hamlet) is #2, in service of better restorations and new tools. |
| Building | Unlock/repair **pre-made** pieces. No grid city-builder. |
| Resources | Gather a little while walking; the meaningful spend/craft is **at home / in town**. Tiny inventory. No tech tree. |
| Talk | Signs and one-liners. No dialogue system. |
| Puzzles | None. Gentle tasks only. |
| Combat | Not the game. Later maybe shoo a pest. No sword, no HP. |
| Fail | None. You only go slower. |
| Explore vs home | Unlocked as "both matter." Split not chosen; first prototype is one screen that has a square *and* a few bits to pick up. |
| Current Godot room | Movement test only. Not the product. |
| Next milestone | Village square + one visible, repeatable restore chore. Owner still picks *which* broken thing. |

## Process

| Question | Answer |
|---|---|
| When agents need you | They log a question, park the task, and stop. You answer later. |
| What needs your OK | New milestones/plans, new mechanics, visual changes, scope bumps |
| How much runs at once | One task, then it stops |
| What they may not touch | `docs/game-bible.md` |

## Open (also listed in the bible)

- First broken object (fence / well / garden / stall)
- Explore vs stand-and-repair feel (tune after a prototype)
- First tool, first villager line, first extra screen
- Shoo-a-pest: ever?
- The hero's name (deliberately unnamed)

## Why this loop (not "Stardew + Earthbound + Zelda")

The owner likes building worlds *and* walking around, on a phone, in
short sittings, with no appetite for Zelda combat or puzzle homework.
**Repair pre-made village pieces** gives a visible "I built that" moment
without a fiddly builder UI. **Gather then spend at home** gives a reason
to take a few steps without turning the game into an RPG. **Town-alive
first, map second** keeps the fantasy focused: you are saving a place,
not touring a continent.

## Engineering consequences

**Mobile-first.** `InputSource` + stick. Second button is pick up / drop /
use-on-nearby-repair, never attack.

**One-screen prototype first.** A woods map is a later unlock, not the
next task.

**Placeholder art.** Bible palette for new work. Legacy `palette.gd` is
the old sword room until rebuild.

**No-fail means no decay systems** in the first milestones (no hunger,
no crop death, no reputation crash).
