# Godot agent handbook

How to build and verify this game in Godot 4.7.2. The **game bible** decides
what the game is. This file decides how it gets implemented and proved.

When the two disagree, the bible wins and you `ask_human`.

This describes what this project actually has. It is not a Godot tutorial.
If you need a pattern that is not here, that is a sign the work is new — say
so rather than inventing a system the project has never used.

## Definition of done

A task is done when all of this is true. Use the verification procedure below.
`AGENTS.md` is the same bar, with the game and the traps written out.

1. Read the task, then read the files it names before you change them.
2. Reuse what is there. A second way to do something already solved is a bug.
3. Define the smallest change and its observable acceptance criteria.
4. Do not touch a file the task did not list, except the test that locks the change.
5. Write focused tests. Reproduce the failure, save the evidence, implement the change and rerun.
6. Try to disprove the change. Exercise the neighboring case that must stay the same, and the case that would make this change wrong.
7. Verify boot, then exercise the changed scenes through Godot MCP as described below.
8. Run `check_scene` on every scene you added or changed.
9. Run `run_tests`. Compare failures against the ones that were already there.
10. Read the console output. A pass with errors printed is not a pass.
11. Report the claim, why it follows the bible, what you tried in order to disprove it, the checks you ran, and what is still wrong.

Never report success because the edit applied. An edit that applies and a
game that works are different claims.

## Verification procedure

1. Treat earlier reports as hypotheses. Establish the starting revision and
   local changes. Record a concrete counterexample that would invalidate
   each claim. Debug the cause with observed state, logs and breakpoints
   or a temporary probe. Compare an independent observation against the
   implementation, such as measuring physical clearance instead of comparing
   a spawn constant to itself.
2. Test rules in isolation and effects in an instantiated scene. Drive movement
   through InputSource. Start outside the trigger and wait for physics.
   Inspect the destination, return, facing and idle position after settling.
   In headless mode instantiate the destination explicitly. Recheck failures
   with state reset between cases and repeat from restored facts.
3. Discover Godot MCP tools and use run_project for the affected game flow.
   Use a disposable copy containing the exact changed code, its own unique
   Godot userdata identity and no owner save. Verify isolation before launch.
   Never reset Keeper in a window. A temporary driver can exercise real scenes,
   send input, log nodes and save frames after RenderingServer.frame_post_draw.
   Check get_debug_output while active and the isolated log after exit.
   Inspect screenshots for visible changes at design and phone widths. Look
   for errors even when pictures exist. If MCP is unavailable or fails,
   debug it, run the binary directly and disclose the remaining gap.
4. Challenge the test in a separate disposable copy. First pass the clean
   case, then introduce one realistic defect at a time, such as retaining
   a felled trunk collider, moving a return into a wall or shifting a trigger
   without its marker. Verify the named assertion fails for the intended
   reason. If it survives, improve the test and retry. Discard the faulty
   files, verify the working diff and repeat on clean code. Never inject
   faults into the working tree, saves, safety checks or another user's run.
5. Run the full applicable suite. Inspect diagnostics and compare against a
   baseline. Report which versions, scenes, actions, frames and mutations
   were actually checked and which remain uncertain. Update affected proof
   instructions when the procedure changes, respecting document ownership.

For world changes also read [the tile and collision plan](tile-and-collision-plan.md).
Measure the playable boundary, the rendered viewport and the trigger shape
separately. Check edges, seams, diagonals, side approaches, narrow passages,
both directions, and blocked and repaired states. Verify visible markers
against active shapes, and sorting against rendered frames. A clear footprint
alone cannot establish a route. Never move a protected map edge to satisfy
a test.

## What each check actually proves

This matters more than any other section. These three are not
interchangeable, and picking the wrong one is how broken work ships.

| Check | Proves | Does not prove |
| --- | --- | --- |
| `run_godot_check` | The project boots and the **main scene** loads. | That any other scene works. It never loads them. |
| `check_scene <path>` | That one scene is playable: a camera follows the player, the player starts inside the play area, triggers can detect the player, and the scenes it links to exist. | That gameplay is fun or that art is right. |
| `run_tests` | The GDScript suite in `game/tests/` passes, including tests that walk the player and watch signals fire. | Anything with no test written for it. |

A scene that is not the main scene is only covered by `check_scene`. Because
the boot check loads only the main scene, a new area, room, or screen that
you never passed to `check_scene` is unverified, and you must say so rather
than claiming it loads.

Some tests were already failing before your task. Run the suite, and if a
failure is in a file your task did not touch, report it as pre-existing. Do
not try to fix it; that is another task.

## Project facts

- Godot 4.7.2. Project name `Glen & Timber` (the window title). Renderer `mobile`. Main scene `res://scenes/cabin.tscn`.
- Design size 640×360, stretch `canvas_items`, aspect `expand`. Phones fill
  the screen and show extra width, so nothing may depend on an exact width.
- `textures/canvas_textures/default_texture_filter=0` is nearest-neighbour.
  Pixel art must stay unfiltered. Do not enable smoothing.
- Autoload `InputSource` (`res://scripts/input_source.gd`). Gameplay reads
  `InputSource`, never `Input` directly, so touch and keyboard stay equal.
- Input actions that exist: `move_up`, `move_down`, `move_left`,
  `move_right`, `attack`. Referring to an action that is not in
  `project.godot` fails at runtime, not at parse time.

### Collision layers

| Layer | Bit | What is on it |
| --- | --- | --- |
| 1 | 1 | World solids: map-edge walls, `CollisionTiles`. |
| 2 | 2 | The player body. |
| 3 | 4 | Things a weapon may hit. |
| 4 | 8 | The weapon hitbox. |

The player is `collision_layer = 2`, `collision_mask = 1`: it lives on layer
2 and collides with world solids. **An `Area2D` that must notice the player
sets `collision_mask = 2`.** Mask 1 is the single most repeated bug in this
project; it parses, boots, and silently never fires.

Visible size is not collision size. A tall tree blocks at its trunk, not its
canopy. A house blocks at its walls.

### Where files go

```
game/
  assets/backgrounds/   ground pictures. village_v1.png stays put.
  assets/backgrounds/places/<place>/
                        later ground for one scene. Never covers the player.
  assets/sprites/       player_facing.png stays put.
  assets/sprites/characters/leaf/
                        later walk and use sheets
  assets/sprites/items/ materials and tool icons
  assets/sprites/props/ objects the player can walk behind
  assets/sprites/ground/ grass.png and dirt.png, the repeating fills
  assets/ui/            stick ring, Use plate, pixel font. No hotbar.
  assets/tiles/         the hidden collision stamp only
  shaders/              ground_fill.gdshader and the two fill materials
  scenes/               .tscn, one per screen or reusable object
  scripts/              .gd, named to match its scene
  tests/                test_*.gd, plus the runners
```

`game/assets/README.md` is the list. Do not invent a texture path, and do
not drop a new PNG next to `player_facing.png`. Grass and dirt are one
`ColorRect` each, with `shaders/grass_fill.tres` or
`shaders/dirt_fill.tres`. The shader samples the picture in world pixels,
one texel per pixel. Grass repeats every 128, dirt every 64, so rectangles
that meet stay in step. That is one quad per rectangle. Do not replace it
with a `TileMapLayer` of cells, and do not
drop the material. Wood, stone, water, and the gold `Visible` marks stay
flat color. The village painting stays a painting. The corner row of what Leaf
is carrying is drawn on the player from `sprites/items/`. It is not a hotbar.
The phone is held landscape. The thumb stick is bottom-left and the one Use
button is bottom-right, both on the player, in every place. The top-left
message sits on a dark panel with a wood edge. With nothing in reach it
names the next step, in one line, and an action turns that edge gold. The stick and the Use plate are partly see-through. Those pictures, and
the pixel font, are in `assets/ui/`. Do not replace them with flat
rectangles. Do not copy the stick, the button, or a second message into a
scene.

A scene's script is `game/scripts/<same name>.gd`. Do not nest deeper
without being told to.

## Canonical shapes

### A world scene

Every playable area follows this. The forest shipped without a camera and
rendered as an empty grey screen, which is why the camera is not optional.

```
Forest                      Node2D, script res://scripts/forest.gd
  Player                    instance of res://scenes/player.tscn
    Camera2D                a camera lives under the player so it follows
  NorthExitTrigger          Area2D, collision_mask = 2
    CollisionShape2D        RectangleShape2D
    Visible                 ColorRect, #e0c36a, same rectangle
```

The root carries `metadata/area_size` as a `Vector2` so the camera and
`check_scene` agree on how big the area is.

### Camera

A scene larger than the 640×360 screen needs a camera. A fixed single-screen
room is already fully visible and does not.

- One `Camera2D`, under the player, so the view follows.
- Set limits from the area size in `_ready()` and call `make_current()`.
- `position_smoothing_enabled = true`, speed `8.0`.

Leaf and the props he can walk in front of or behind share one sort.
`scripts/depth.gd` turns it on when he enters a place. Do not set his
`z_index` above those props. A tree is two pieces of one picture: the
trunk sorts at the top of the stump and the crown at the bottom of the
leaves. Ground, water, and the village painting stay behind him.

```gdscript
func _ready() -> void:
	var cam := $Player/Camera2D as Camera2D
	var size: Vector2 = get_meta("area_size", Vector2(960, 1080))
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.make_current()
```

A scene bigger than one screen with no enabled camera renders as background
only. The player is still there; you just cannot see anything. `check_scene`
fails this.

### A trigger the player walks into

```
SouthExitTrigger            Area2D
  collision_layer = 0       it is not a solid
  collision_mask = 2        it watches the player's layer
  monitoring = true
  CollisionShape2D          RectangleShape2D
  Visible                   ColorRect, #e0c36a, matching rectangle, z_index 2
```

`Visible` is a testing aid the owner asked for. Give the `ColorRect` the same
rectangle as the collision shape and `mouse_filter = 2`. Make it transparent
only when the task explicitly says to.

### Changing scene

Connect in `_ready()`, guard against re-entry, and hand the path to
`SceneFade.change_to`. That autoload fades to black, swaps the scene, then
fades back in (about half a second). It also tells `InputSource` to ignore
movement and buttons until the fade-in finishes. Do not call
`change_scene_to_file` from `body_entered`; that frees a physics body in the
middle of a physics callback.

```gdscript
var _leaving: bool = false

func _ready() -> void:
	$SouthExitTrigger.body_entered.connect(_on_south_exit_body_entered)

func _on_south_exit_body_entered(body: Node2D) -> void:
	if body != $Player or _leaving:
		return
	if not SceneFade.change_to("res://scenes/forest.tscn"):
		return
	_leaving = true
```

`change_to` returns false when a fade is already running. Set `_leaving`
only after a true return. A false return is not a departure, and treating
it as one locks that scene's exits. A door that is still shut returns
before the call, the way `HouseDoorEast` checks `Keeper.east_door_open`.

Headless test runs skip the fade and the scene swap. Facing is still
recorded. A test that only checks `_leaving` does not wait on the picture.

`change_scene_to_file` replaces the whole scene. Facing is the exception:
`SceneFade` copies the player's facing onto the next one, so walking up
into a scene still faces up. Do not set facing in each exit.

Where they land the first time is that scene's `Player` position, chosen
for the entrance this scene is usually entered from. Coming back, the exit
sets the destination script's `return_spawn` before `SceneFade.change_to`,
and the destination applies it in `_ready`. Do not add a second spawn system.
Stand a few pixels inside that doorway, close enough that the exit is still
beside them, and not on the trigger itself.

Check that the arriving player does not stand on the trigger that sends them
back. Two areas whose spawns sit inside each other's exits bounce the player
between them forever, and nothing in the boot check or the tests will notice.

## Writing a test that proves behaviour

Tests live in `game/tests/test_*.gd` and extend `res://tests/case.gd`. Every
method starting with `test_` runs.

A test **may `await`**, and for anything physical it must. A signal such as
`body_entered` does not fire during the call that added the node; it fires
when physics next ticks. `case.gd` gives you `in_tree(packed)` and
`physics_frames(n)`:

```gdscript
func test_south_trigger_detects_leaf() -> void:
	var village := await in_tree(load("res://scenes/village.tscn"))
	var trigger := village.get_node("SouthExitTrigger")
	village.get_node("Player").position = trigger.position
	await physics_frames(2)
	assert_true(village._leaving, "overlapping the south trigger starts the exit")
	village.queue_free()
```

This example checks overlap only. Pair it with real movement from a clear approach.
Without the `await`, the assert runs before physics has done anything and the
test proves nothing. If you call a helper that awaits, `await` the helper too.

Autoloads such as `InputSource` are available in tests. The suite times out
after 120 seconds, so an `await` on something that never happens fails loudly
rather than hanging.

## Lifecycle

- `_ready()` runs once, after the node and its children are in the tree.
- `_process(delta)` runs per drawn frame. Frame rate varies.
- `_physics_process(delta)` runs at a fixed rate. Movement and collision go
  here so behaviour does not change with frame rate.
- `queue_free()` removes a node safely at the end of the frame. `free()` is
  immediate and unsafe during callbacks.
- `@onready var x := $Path` resolves when the node enters the tree. A plain
  `var x := $Path` at class scope runs too early and returns null.
- Anything that mutates the physics world from inside a physics signal should
  go through `call_deferred`.

## Reading Godot output

Godot exits 0 in plenty of failing cases, so read the text, not just the code.

| What you see | What it means |
| --- | --- |
| `Parse Error` | GDScript will not compile. Nothing ran. |
| `Invalid get index 'x' on base: 'Nil'` | A node path returned null. Usually a renamed node or `$Path` read before `_ready`. |
| `Cannot open file` / missing resource | A `res://` path points at a file that does not exist. |
| `Removing a CollisionObject node during a physics callback` | Something freed a body inside a physics signal. Use `call_deferred`. |
| `RIDs were leaked` / `ObjectDB instances were leaked` at exit | Shutdown noise in headless runs. Not your bug. |

A scene that boots is not a scene that works. Most failures in this project
so far printed nothing at all.

## What Leaf remembers

Carry, repairs, which trees are down, and where he is standing live in
`game/scripts/keeper.gd`. The fields are static, so a scene change keeps
them. The same facts are written to `user://savegame.save` when they
change, when he arrives in a scene, and when the app is paused or the
window closes. The next launch opens that scene and puts him back. The
`SaveGame` autoload loads the file before the yard builds. Headless runs,
including the suite, do not read or write it. Do not add a second save, a
second inventory, a hotbar, or a tool cycler. Do not walk the scene tree
looking for nodes to persist. The place rebuilds from `Keeper`.

Copy the field that already matches the fact:

- A tool he keeps is a bool, or the `axe` string (`none`, `rusty`,
  `restored`, `improved`). The wood hammer and the stone hammer are not
  spent by a repair, and one does not become the other. Chopping, the
  forge, and the saw do not ask for a hammer.
- A stack of the same material is a count: `logs`, `large_logs`, `boards`,
  `trunks`, `timbers`, `straps`. Boards are not individual items.
- One finite lump is a bool that turns off when it is spent: the forge
  scraps, the better iron, the blade, the rough iron, and
  `has_building_stone`. That last bool is the one stack of building stone
  he can carry. The clearing pile and the island pile both use it.
- A specific tree is its id in `felled` (`small_1`, `large_1`). A specific
  long trunk is its id in `trunks_gone`. Those ids are unique across the
  whole game. Two scenes must not reuse one.
- A door or a repair is its own bool: `east_door_open`, `clearing_walk`,
  `center_door_open`, `chapel_open`, `bridge_repaired`, `dock_repaired`,
  `chapel_restored`, `hut_b_open`.

The scene file does not remember any of this. `_ready` reads `Keeper` and
builds the place again: a taken object stays hidden, a felled tree comes
back as a stump, a repaired door lets him through. Hiding a node only in
the scene that is running brings it back on the next visit.

A new repair says what is missing, and it spends nothing until the line is
the verb. A wood job checks `has_wood_hammer` first, then the material. A
stone job checks `has_stone_hammer` first. Then it spends the material and
sets the bool.

A new carried thing needs a field, a line in `reset()`, the same keys in
`snapshot()` and `_apply()`, a picture in `carry_hud.gd` (and in `_held()`,
or the corner will not refresh), the place that gives it, and the place
that spends it. A fact missing from the snapshot is forgotten on quit. A
test calls `Keeper.reset()` before it sets flags. One Godot process keeps
the statics, so a later test otherwise inherits the last one. `reset()`
does not write the file.

## Not decided — ask, do not invent

The bible leaves these open. There is no pattern here to copy because the
project has deliberately not built one. Adding any of them without being
asked is inventing scope:

tool selection or tool UI, dialogue, NPC behaviour, farming,
a crafting menu beyond the forge and the sawhorse, combat beyond what
exists, day/night, `AnimatedSprite2D` walk cycles, `TileSet` terrain
painting, and menus.

If a task seems to need one, `ask_human` and stop.

Do not redraw `assets/sprites/player_facing.png`. Do not infer collision from
the colours in a painted background; the owner paints `CollisionTiles`.

## Reference

- Godot 4.7 docs — https://docs.godotengine.org/en/4.7/
- Class reference — https://docs.godotengine.org/en/4.7/classes/
- GDScript basics — https://docs.godotengine.org/en/4.7/tutorials/scripting/gdscript/gdscript_basics.html
- Key concepts, nodes and scenes — https://docs.godotengine.org/en/4.7/getting_started/introduction/key_concepts_overview.html
- CharacterBody2D movement — https://docs.godotengine.org/en/4.7/tutorials/physics/using_character_body_2d.html
- Input handling — https://docs.godotengine.org/en/4.7/tutorials/inputs/
- TileMapLayer — https://docs.godotengine.org/en/4.7/classes/class_tilemaplayer.html
- Multiple resolutions and pixel art — https://docs.godotengine.org/en/4.7/tutorials/rendering/multiple_resolutions.html
- Command line and headless — https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html

## Repeatable exit verification

Use the repo root. Run `./studio.sh test` first so the local import cache
exists. Run `python3 tools/test_godot_runner.py` to exercise the runner
itself in temporary projects. Set GODOT_BIN if the Mac default differs.

The suite now rejects empty discovery, files with no tests, tests that never
call a case assertion, unloadable scripts and errors logged during test
execution. An awaited coroutine can abort and return to the runner even
after a passing assertion. The runner uses the [Godot Logger API](https://docs.godotengine.org/en/stable/classes/class_logger.html)
to catch that case. Continue reading the complete log, including startup,
imports, scene checks and shutdown outside that interval. Warnings alone
do not fail a method.

1. Run `python3 tools/prepare_exit_check.py`. Use the **printed temporary
   project path** with Godot MCP run_project. Leave scene unspecified.
   The staging tool copies the game and imports, assigns unique userdata
   and replaces SaveGame with [the driver](../tools/exit_check.gd) in the
   copy. Never install the driver in the live game.
2. Read get_debug_output while running. Wait for EXIT CHECK PASSED and
   inspect the staged userdata logs/godot.log even if the process has
   already exited. On macOS the directory is under
   `~/Library/Application Support/Godot/app_userdata/` with the same
   glen-exits-* name as the printed project parent. Inspect the ten PNGs.
   They show the approaches before movement, not the destinations.
3. The driver uses selected open gate facts, sends movement through
   InputSource, waits through both fades and checks the destination,
   facing and departure flag at 640×360 and 1280×590. Inspect the printed
   arrival coordinates too. It does not earn progression, check HUD text
   or prove every interaction. Run a separate fixture for any other claim.
4. If Vulkan fails, retain that evidence. Stage a second project with
   `python3 tools/prepare_exit_check.py --compatibility` to isolate
   rendering from gameplay. This is a diagnostic fallback only. Do not
   change the shipping renderer to get a clean check.

See [the world audit](tile-and-collision-plan.md#exit-and-route-handoff)
for the faulty cases, route approximations and next work.
