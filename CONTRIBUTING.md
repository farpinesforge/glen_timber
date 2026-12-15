# Contributing

Glen & Timber is a quiet 2D game about Leaf. He gathers, repairs, and
opens a small countryside that has gone still. The game is played on an
iPhone held landscape. It is not a combat game and not a farming sim.

`docs/game-bible.md` decides what the game is. `AGENTS.md` is the bar for
anyone, human or agent, who changes the repo. This file is the checklist
for landing a change. If this file and the bible disagree, the bible wins
and you ask Dean before continuing.

## Before you edit

1. Read the bible section your change touches, and the matching part of
   `docs/godot-handbook.md`.
2. Find the scene or script that already does this job. Copy that shape.
3. If the bible does not settle a product, story, look, or scope choice,
   stop and ask. Do not pick a plausible answer.
4. Leave the open questions at the bottom of the bible open.

Do not add a step to the repair chain, a material, a neighbor, a button,
a hotbar, coins, XP, combat, or a farm. Do not letter "Glen & Timber" onto
the world. Do not infer village collision from the painting. Do not redraw
Leaf or generate a walk cycle.

## Placing reusable props

Drag a scene from [the Pixel Tales prop folder](game/assets/sprites/props/pixel_tales/)
into the map, or assign its [prop TileSet](game/assets/sprites/props/pixel_tales/props_tileset.tres)
to a `TileMapLayer` and paint from the Scene Collection. Enable Y Sort on
the map root and the prop layer, and keep the prop layer at Leaf's Z index.
The scene origin sits at the prop's base, and the scene includes its solid
footprint. Copy the placed scene or the painted cell to carry both together.

Edit the shared scene to change every copy of a prop. Give a genuinely
different footprint its own named variant. Use shared TileSet polygons for
terrain. When replacing an existing prop, clear its old collision stamps
and verify Leaf stops at the new footprint and can still pass around it.

## What a change must include

A behavior change ships with a test that fails if the behavior is removed.

- Gameplay: `game/tests/test_*.gd`, extending `res://tests/case.gd`,
  methods named `test_`. Put the scene in the tree and let frames run
  when the behavior is a signal, a door, or a prompt. Assert the thing
  the player would notice.
- Studio code: a pytest next to the other tests in `studio/tests/`.

When you can reproduce a bug, run the new test before the fix and keep
the failure. That shows the test is aimed at the bug.

Do not delete or loosen an existing test to make the run green.

## How to prove it

Run the suite from the repo root:

```bash
./studio.sh test
```

That is a headless Godot 4.7.2 import, the GDScript suite, then a playable
check of every scene. Read the output. These are failures even if the
process exits 0: `SCRIPT ERROR`, `ERROR: `, `Parse Error`,
`Failed to load script`, `Cannot open file`.

The suite does not prove a scene you never loaded, and it does not prove
a behavior you never asserted. After the suite:

- Run `check_scene` on every scene you added or changed. Booting the
  project only loads `res://scenes/cabin.tscn`.
- If a Godot MCP server is connected, use it to run the affected scene
  and perform the action. If none is connected, say so, and run Godot
  itself. Do not report a playtest you did not do.
- For a change you can see (HUD, sprite, layout), capture the running
  game. Headless viewports have no texture. A windowed Godot loads the
  real save under `Glen & Timber` in Godot's app userdata. Do not reset
  game state in that process, or the save will be rewritten.

## Validate the tests themselves

Apply the [handbook procedure](docs/godot-handbook.md#verification-procedure).
Recheck previous conclusions independently. For game changes include focused
unit tests, in-tree behavior tests, actual Godot MCP execution when available,
and a deliberate fault in a disposable copy. Record the claim, fixture,
observations, expected failure, clean rerun and gaps. A crash, parse error
or unrelated failure does not establish that the test detects the fault.
Keep corresponding instructions and examples current when the workflow changes.
Follow the repository's document ownership rules.

## Try to show it is wrong

Before you call the change done, attack the claim. Pick the cases that
can apply and run them:

| Attack | What you are trying to show |
| --- | --- |
| Same pattern, other place | The east door works and the center door, the chapel, or the dock does not. |
| Missing tool or material | Use still pays the cost, or the line no longer says what is missing. |
| Already finished | The repair spends boards, stone, or a timber a second time. |
| Step before and step after | The hint skips a step or names a step he has already done. |
| Save and a fresh game | Headless play wrote `savegame.save`, or a reload forgot the fact. |
| Neighbor that should be still | The other carry count, the other axe picture, facing, or the return spawn moved. |

If the attack breaks the change, the change is not done. Fix it and run
the attack again. If you could not run an attack, say which one and why.
Do not write "works" over a check you skipped.

## What to report

- The claim, in one sentence.
- The bible or existing pattern it follows.
- The test that locks it, and the red run before the fix if you had one.
- The attacks you ran and what they showed.
- The suite result, including errors you read in the log.
- What you could not verify.
- Files changed.

A pass count with no behavior named is not a report.

## Things that are already broken on purpose

`scenes/main.tscn` references a missing `scenes/enemy.tscn`. The boot
text about the first room and the goblin is that old sword room. Leave
it. A failure in a file your change did not touch is pre-existing. Name
it. Do not expand the change to chase it.

`studio/tests/test_bible.py::test_every_role_sees_the_places_that_exist`
expects "unwired HouseDoorWest". That door is wired, so the test fails.
Do not unwire it to make the test pass. Leave the test until Dean asks
for the studio suite to be made green.

## Git

Commit only when Dean asks. Use `/usr/bin/git`. This repo has no remote.
Do not add one, do not force-push, and do not change git config.

Do not start a paid `./studio.sh run` as part of a contribution unless
Dean asked for that run.

For map changes run the [exit and route checks](docs/godot-handbook.md#repeatable-exit-verification) and review the [world handoff](docs/tile-and-collision-plan.md#exit-and-route-handoff).
