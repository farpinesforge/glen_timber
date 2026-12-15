# Agents

Standing orders for every agent that changes this repo, including Cursor
and the studio Programmer. Slower and shown is the job. A fast guess is a
failed task.

Dean is the owner. He has the vision. If `docs/game-bible.md` does not
settle a product, story, look, or scope question, ask him and stop.

## What this game is

**Glen & Timber** is the name of the game and the window title. It is not
the name of the land, the village, or a sign. Do not letter it onto the
world. The region stays unnamed.

The player is **Leaf**. His house is the cabin in the yard. The west
cottage is not his house. He is an ordinary resident, not a warrior and
not a job-sim carpenter. "Carpenter" is an old premise. Do not bring it back.

The fantasy is a quiet, warm countryside he makes more alive by gathering,
repairing, and opening what was neglected. Each repair should reveal a
path, a place, or a thing he can do next. It is not a Zelda sword game.
That sentence stays in the bible.

Primary platform is iPhone, held landscape, either way up. Desktop WASD
is for development. Design size is 640×360. The desktop window is an
iPhone-shaped preview. Phones show extra width, so nothing may depend on
an exact width.

Look: cute, chunky, warm 16-bit (Earthbound, Harvest Moon, Secret of Mana,
Chrono Trigger). Nearest-neighbour. No gradients, glow, or anti-aliased
corners. Palette and the exact HUD live in the bible. Do not restyle them.

### How he plays

One thumb stick, bottom-left, partly see-through. One Use button,
bottom-right, partly see-through. Gameplay reads `InputSource`, never
`Input`. There is no attack button, no hotbar, no tool cycler, and no
second button. The place he is standing decides what Use does.

Top-left is one line on a dark panel. With nothing in reach, that line
names the next step (`game/scripts/guide.gd`). Standing at something
replaces it with what the button will do, including what is missing. It
stays one line. Top-right is the picture of each thing he is carrying.
Logs and boards show a count. Small logs and large logs are separate
pictures and separate counts. The row does not choose a tool.

### The chain that exists

The bible's "What exists in the repo today" is the chain. Do not add a
step, a material, a station, or a neighbor. In short: empty hands, rusty
axe, stones, and old iron in the yard; the forge restores the axe; three
small yard trees become small logs; the sawhorse makes 3 boards from a
small log; the wood hammer is already in the west cottage; 9 boards and
that hammer open the east cottage; better iron there improves the axe
once at the forge; two large forest trees become large logs; a large log
saws into 6 boards; 12 boards lay the clearing walk; building stone opens
the center cottage; the saw blade there turns two long trunks into
timbers; one timber opens the chapel; rough iron inside becomes two
straps; the last timber and both straps repair the river bridge; the wood
hammer repairs the lakeside dock; the boat is a door to the island; the
stone hammer and the island's stone set the chapel wall and open the
garden; the stone hammer sets the second lakeside cabin. When that is
done, the panel falls back to the walk-and-use hint.

The center cottage, the chapel garden, and both lakeside cabins are empty
of people. Do not invent a neighbor's name or a line of speech.

Out until Dean says yes: combat, HP, swords, coins, XP, a third axe rank,
another saw rank, fuel, nails, ingots, farming, crops, a shopkeeper, sound,
and naming the land. The open questions at the bottom of the bible stay
open. Do not answer them in code.

### What is stale

`docs/decisions.md` is an old note. The bible wins. The first paragraphs
of `README.md` still describe an early prototype. Do not treat "dark blue
rectangle," "action-adventure," or "the player is the carpenter" as the
game. `scenes/main.tscn` still points at a missing `scenes/enemy.tscn`.
The boot lines "Game booted. First room ready." and "The goblin falls."
belong to that old sword room. Leave them. Do not recreate `enemy.tscn`.

## Where truth lives

| Question | Read | Who may write it |
| --- | --- | --- |
| What the game is | `docs/game-bible.md` | Cursor, only when Dean asks. Studio agents never. |
| How to build and prove it | `docs/godot-handbook.md` | Cursor, when the proof rules change. Studio agents follow it. |
| How this repo is played and changed | this file and `CONTRIBUTING.md` | Cursor, when Dean asks for the bar. |
| What a studio run may do | `studio/prompts/` | Cursor, when Dean asks for reliability work. A `studio.sh` agent cannot edit `studio/`. |

The live painted village uses the `CollisionTiles` layer Dean paints, plus map-edge
walls. Do not infer collision from the painting. Do not generate a walk
cycle or redraw Leaf. Align and plant frames he supplies. Missing textures
fail headless boot. Do not reference a PNG that is not on disk.

State lives in `game/scripts/keeper.gd` and is written to
`user://savegame.save`. Headless runs, including the suite, do not read or
write that file. The editor and a desktop launch share
`~/Library/Application Support/Godot/app_userdata/Glen & Timber/`.
An older save may still sit in the `Oak Hamlet` folder from before the
rename. Do not migrate it unless Dean asks. Do not call `Keeper.reset()`
from a windowed process: that process loads his real save and will rewrite
it if the facts change or the window closes.

### Reuse prop collision

New placeable solid props carry their artwork, ground anchor, and collision
in one reusable scene. Place, copy, or paint that scene from the shared
palette. Keep the footprint in the shared resource so every copy of the
same prop behaves the same. Short props block at their base. A tree blocks
at its trunk and Leaf can walk behind its crown. Use shared TileSet physics
for solid terrain tiles.

Reuse the existing [Pixel Tales props](game/assets/sprites/props/pixel_tales/)
before creating a variant. A placed prop owns its footprint. When migrating
a prop, remove any legacy collision stamps under it and test movement in
both layouts. Keep the live village's hand-painted solids and repair rules
where Dean has left them in place.

## Proof, every time

A change is not done when the edit applies. It is done when a test locks
the behavior, the game itself has been exercised, and an honest attempt
to show the change is wrong has failed.

Every agent must independently challenge prior findings. Use judgment to
add checks beyond this minimum wherever a regression could hide. Follow
[the verification procedure](docs/godot-handbook.md#verification-procedure).
Write unit and scene tests, reproduce, debug, and deliberately introduce
a plausible regression in a disposable copy to prove the test catches it.
Report the failing assertion and restored result. Keep faults out of the
working tree, real saves, and shared sessions.

When implementation or proof rules change, keep the relevant agent-facing
instructions and examples aligned within your editing authority. Report
conflicts you cannot edit. Review [the tile and collision plan](docs/tile-and-collision-plan.md)
for world work. Its proposals require approval before changing art or map rules.

### 1. Write the test first when you can

GDScript tests live in `game/tests/test_*.gd`, extend `res://tests/case.gd`,
and use methods named `test_`. A behavior change needs a test that fails
if that behavior is removed. Assert the outcome the player sees: the
line, the count, the door, the scene, the picture path. A test that only
checks a node exists does not lock a behavior.

When the bug is already reproducible, run the new test before the fix and
keep the failure. That is the evidence the test can catch the bug. Then
make the change and run it again.

Python changes under `studio/` need a pytest. Do not weaken or delete a
test to get a green run.

### 2. Run the game, not only the suite

Look for a connected Godot MCP server (tools that open the editor, run a
scene, inspect nodes, or read the game's output). If one is connected,
use it on the scene you changed. Drive the affected action. Read the
nodes and the output. Do not stop at a unit test.

Godot MCP is configured per environment. Discover its tools each session.
A version query alone proves connectivity only. Use run_project and inspect
the debug output or isolated run log. If none is connected, say so in
the report and use the real Godot binary. Do not claim you used an MCP
you did not call. Do not claim you played a scene you did not run.

```bash
./studio.sh test
```

That imports the project, runs `res://tests/run_tests.gd`, then
`res://tests/check_scene.gd` on every playable scene. Godot is
`/Applications/Godot.app/Contents/MacOS/Godot` unless `GODOT_BIN` is set.
The project is Godot 4.7.2. Renderer `mobile`. Main scene
`res://scenes/cabin.tscn`.

What each check proves is in the handbook. Short version:

- `run_godot_check` boots the main scene only.
- `check_scene` proves one scene is playable. It does not prove the new rule.
- `run_tests` proves the tests that exist. A behavior with no test is unproved.

Read the text. Exit code 0 is not a pass if the output contains
`SCRIPT ERROR`, `ERROR: `, `Parse Error`, `Failed to load script`, or
`Cannot open file`. `WARNING` alone does not fail the suite. Leak lines
at shutdown are noise. The missing `enemy.tscn` errors are the old sword
room. Report them as pre-existing. Do not "fix" them inside another task.

A pixel, layout, or HUD change also needs a picture of the running game.
Headless `Viewport.get_texture()` is null, so capture from a windowed
run. A `--script` that is not the tree's current scene does not write the
save, because `Keeper.save_current` returns when `current_scene` is null.
Do not make the owner's play session the test, and do not reset Keeper in
a windowed process. If you cannot see the window, say which check you
could not run.

`./studio.sh play` opens the game for Dean. Do not start `./studio.sh run`
or any other paid studio command unless he asks.

### 3. Try to disprove it

Write the claim in one sentence. Then attack it. Run at least these,
whichever can apply:

- The same pattern in every other scene that already has it. A door fixed
  in one cottage and broken in another is a failed change.
- The action with the tool or material missing, and again with it present.
- The action when the job is already done. It must not pay the cost twice.
- The next step and the previous step. The guide must not skip or repeat.
- A fresh `Keeper` and a restored save, if the change touches facts.
  Headless tests must not touch the real save file.
- The thing that was supposed to stay still: the other icon, the other
  count, the stick, the return spawn, the facing after a scene change.

A check you did not run is a claim you do not have. Say that. Do not
upgrade it into "works."

If the attempt succeeds in breaking the change, the change is wrong. Fix
it and attack it again. Do not explain the failure away.

### 4. Explain the reasoning

The report to Dean separates what you saw from what you inferred.

- Claim: one sentence.
- Why this, and not a new system: the bible line or the existing pattern.
- What would have shown it was wrong.
- What you ran, and the result, including the red run before the fix when
  you had one.
- What you could not run.
- Files changed.

"70 passed" is not a reason. Name the behavior the new test exercised.

## How to change the game

Prefer a small, reversible edit over a rewrite. Copy the scene or script
that already does the job. If the handbook has no pattern for it, say the
pattern is new and keep the edit small. Do not invent a second inventory,
a second save, a second collision map, or a second button.

An `Area2D` that must notice Leaf sets `collision_mask = 2`. Mask 1 never
fires. A scene change goes through `SceneFade.change_to`. A trigger the
player must touch stays visible (`ColorRect` named `Visible`, `#e0c36a`)
unless Dean asks for that box to be hidden.

Commit only when Dean asks. Use `/usr/bin/git`. The wrapper at
`/usr/local/bin/git` adds a trailer this git rejects. There is no remote.
Do not invent one. Do not update git config. Do not force-push. Do not
amend a commit you did not just make in this conversation.

A failure in a file you did not touch is pre-existing. Report it. Do not
widen the task to make the whole repository green.

`studio/tests/test_bible.py::test_every_role_sees_the_places_that_exist`
still expects the words "unwired HouseDoorWest". The west cottage door has
been wired for a long time, so that assertion fails. Do not unwire the
door to satisfy it, and do not treat the failure as something your game
edit caused. Leave the test until Dean asks for the studio tests to be
made green.
