# Product decisions

The owner's answers. The living creative document is `docs/game-bible.md`.
This file is the shorter log of *why* those answers were locked, plus
engineering consequences.

Last updated: 2026-09-25

## Settled (see the bible for the full version)

| Question | Answer |
|---|---|
| Camera | Top-down 3/4 walk. Zelda for *camera and walls only*, not for combat. |
| Look | Blend of Earthbound (cute, slightly awkward, funny) and Harvest Moon SNES (chunky, cozy, warm). Picture only — not their full gameplay. |
| Not the look | Chrono Trigger / Secret of Mana as a quality target (too polished). Stardew's pixel density (too fine). |
| Place | Classic fantasy **village + nearby woods**, cute not epic. |
| Tone | Warm, charming, a little odd. |
| Session length | 2–5 minutes. "Large world" means a lived-in town, not a continent. |
| Combat / conflict | Soft real-time if anything: tool, item, bump, run-away. **Not** a sword. Specific verb still open. |
| Core activity | Open. Owner knows the feeling more than the job. |
| Story weight now | Minimal. No dialogue systems. |
| Current Godot room | Movement / touch test only. Not the product. |
| Next milestone | Rebuild as a village square, no sword, no goblin. |

## Process

| Question | Answer |
|---|---|
| When agents need you | They log a question, park the task, and stop. You answer later. |
| What needs your OK | New milestones/plans, new mechanics, visual changes, scope bumps |
| How much runs at once | One task, then it stops |
| What they may not touch | `docs/game-bible.md` |

## Open (also listed in the bible)

- What a sitting is *for* (wander, tend, talk, light adventure, …)
- The first soft-action verb
- Discrete stages vs one connected village-and-woods
- How story appears later
- Whether anything is ever hostile
- The hero's name (deliberately unnamed)

## Why we separated look from loop

The owner named Earthbound, Harvest Moon, Stardew, Chrono Trigger, and
Zelda in one breath. Treating that as one genre would have produced a
confused "cute SNES farm-RPG-adventure." They later said those names were
**mostly the picture**. Gameplay stays allowed to be something else; we
just retired the Zelda sword as the default.

## Engineering consequences

**Mobile-first drives the input abstraction.** Gameplay reads `InputSource`.
The HUD stick stays. Do not assume a second button is "attack."

**Landscape, sensor.** `SCREEN_SENSOR_LANDSCAPE` (4) against a 640×360
viewport.

**Renderer is `mobile`.** Vulkan/MoltenVK on macOS, Metal on iOS.

**Placeholder art is a hard rule.** Missing textures fail the headless boot
check. The *target* colours are in the bible. `game/scripts/palette.gd`
still matches the legacy sword room until the village rebuild.
