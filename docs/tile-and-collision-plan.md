# How to make art reusable in Glen & Timber

Planning audit, 2026-12-14. The meadow now has a two-cell Pixel Tales
pilot. Keep further placement scoped to the owner's decisions.
The [gallery](../art/index.html) indexes sheets. A search hit means the sheet
is worth inspecting. It says nothing about which cells join or block movement.
The purchased originals under art/source/pixel_tales are local and Git-ignored.
On a fresh checkout, obtain the licensed copy before reviewing the art.

## Meadow tile pilot

Commits `ca87f8d` and `03a4b41` add a fixed patch in the meadow at
(200, 248). [GroundPatch](../game/scripts/ground_patch.gd) places 24
walkable grass cells with eight solid stone cells along the south edge.
The [TileSet](../game/assets/sprites/ground/patch_tileset.tres) carries
the stone physics. The meadow retains its grass and dirt shader fills.
The two source cells came from `Blob tiles/ground/ground textures.png`
at zero-based column and row (4, 0) and (1, 3).

[Tile tests](../game/tests/test_tile_probe.gd) check selected atlas pixels,
layout, grass traversal, and stone collision in both the fixture and meadow.
They exercise both ends of the edge, a seam, and one diagonal approach.
In the isolated windowed fixture, Godot MCP confirmed Leaf's feet stopped
at x ≈ 176 and stayed there under continued input. The four sampled colors
were present in the rendered frame. The check used the Compatibility
renderer at 1280 × 590. The meadow itself was covered by headless tests.

The next terrain task is to prove one approved connected terrain family.
The patch uses explicit cell placement. It still needs separate tests for
editor terrain painting, corner and edge selection, and any partial
collision. Consider adding the tile tests to the studio's required check
list before relying on the pilot across more scenes. The current suite
discovers them automatically, but the completion gate does not explicitly
require their names.

## What the game does today

- [Art rules](art-pipeline.md), [asset locations](../game/assets/README.md)
  and the [bible](game-bible.md) protect the village painting, ground fills,
  tree treatment and Leaf. Visual terrain authoring would require Dean's
  decision on scope and resource location. Keep the village intact throughout.
- [Leaf](../game/scenes/player.tscn) uses a 12 × 8 rectangle centered at
  (0, −4) from his feet. His image frame is 32 × 48. Movement uses
  CharacterBody2D.move_and_slide. His layer is 2 and mask is 1. The world
  uses layer 1 and mask 0. A 16 px passage gives his feet 2 px on each side
  when centered horizontally. A larger actor may fail in that same gap.
- [Village](../game/scripts/village.gd) uses 786 painted cells in the audited
  revision, plus five edge rectangles. The [stamp](../game/assets/tiles/collision_tileset.tres)
  is a full 16 × 16 square centered on the cell. Alpha hides paint in play.
  The northern extension reaches y = −192. Use layer transforms and map_to_local
  / local_to_map, including negative cells. Never classify the painting by color.
- [Cabin](../game/scripts/cabin.gd) builds some solids in code. [Depth](../game/scripts/depth.gd)
  handles props and splits trunks from crowns. [River](../game/scripts/river.gd)
  adds a 96 × 72 gap blocker at (408, 156) until repair. A scene file alone
  misses these runtime behaviors. A ColorRect can be floor, scenery, a marker,
  a trigger overlay or part of a prop. Audit its parent and script first.

### Center cottage return regression (fixed)

A headless Godot 4.7.2 probe used the live player's shape, offset and mask after
two physics frames. Sampling static overlaps on a 2 px grid with four-way
connectivity from (480, 210) found clear approaches overlapping the three door
rectangles and both exits. West, east, forest and green returns were clear and
connected. This estimates access without driving input or firing the signals.

The original center return (560, 168) failed. Feet span x = 554…566 and y = 160…168.
Cell (34, 10) spans x = 544…560 and y = 160…176. Their interiors overlap by
6 × 8 px. In a separate run with center_door_open true, setting return_spawn
before instantiating the village put Leaf at (560, 168). With no input he
settled near (566, 169.33). A physics shape query identified CollisionTiles.
The original test compared the assigned constant without checking physics.

The return now stays on the door centerline at (560, 158), clear of the
painted obstruction and trigger. No village cells changed. The [progression
test](../game/tests/test_keeper.gd) tracks the idle position after returning.
[Transition tests](../game/tests/test_transitions.gd) check authored positions,
HOME and *_RETURN constants against actual foot geometry, solids and direct
child triggers in a fresh world. Add explicit cases for dynamically computed
arrivals, nested triggers and state-dependent passages. Do not assume this
scan establishes a route or tests every save state.

### Field notes for the next pass

- All three yard trees used to leave a solid behind until reentry. Their
  stumps appeared at the interaction offset instead of the visual anchor.
  The live chop now releases the blocker and plants the same stump as reload.
  Test a failed cut, before and behind the trunk, immediately after a cut
  and on reentry. A rendered check confirmed the crown can fully hide Leaf.
- The two forest trees deliberately block a whole progression route. Each
  blocker spans 112 × 24 px. Shrinking either to a decorative trunk could
  open a bypass. Exercise the route with zero, one and two trees gone.
- All six forest exits responded to input from their arrival points with
  the clearing route open for that case. Measure from the outer trigger
  edge to the map boundary. The north gap is 0 px, cabin 76 px west,
  glade 80 px west, river 96 px east, meadow 120 px south and clearing
  128 px north. Extending a path also changes the generated Woods solids.
  Confirm the map design with Dean before moving any path or exit.
- At a 1280 × 590 preview the yard displayed about 781 game pixels across.
  Its right exit already ends at x = 640. The remainder was gray. Test
  the viewport separately from the map. Keep the yellow markers visible.
- Regression checks caught three isolated mutations on 2026-12-14. Retaining
  trunk collision failed all three cuts. Restoring y = 168 failed both the
  static clearance and live return checks. Moving the cabin marker's left
  edge 3 px failed the bounds check. Repeat on the current build.

## Placement rules

Use one owner of physical blocking at any given footprint. Bind ordinary static
terrain to shared Godot resources once. Give stateful objects their own existing
scene logic. No runtime lookup of a second collision map.

New solid props use reusable scenes. The [Pixel Tales palette](../game/assets/sprites/props/pixel_tales/props_tileset.tres)
places the same scenes used by the garden, meadow, and village preview. The
prop scene supplies its picture, footing, and collision together. Keep the
live village's painted solids until Dean approves its replacement. The
terrain-brush proposals below still have their own review and proof steps.

| Placement | What an agent paints or places | What owns movement |
| --- | --- | --- |
| Existing village | One background plus Dean's stamps | CollisionTiles and map edges only |
| Existing grass, dirt, surface detail | Existing fills or approved nonblocking overlay | No added solid |
| Future fixed bank, cliff or wall | Reviewed connected terrain with its edge and corner variants | TileSet physics polygons for the inaccessible part only |
| Tall standalone prop | Reusable scene anchored at the base | One footprint on the ground, separate from the image and depth order |
| Existing tree | Current trunk, crown and stump behavior | Preserve its current solid and verify the before and after states |
| Door | Opening between jambs, visible trigger and existing condition | Jambs stop feet. Area2D senses the intended body. A locked transition alone does not imply a physical wall |
| Repairable crossing | Reserve the crossing in the bank layout | Existing state-controlled blocker owns the gap. No solid water underneath |
| Animated surface | One logical tile with changing artwork | Same shape every frame unless an existing game rule changes it |

A walkable overlay cannot subtract a collider underneath. For a bridge, place
noncolliding art beneath the deck only where the crossing is reserved. Keep
the side water blocked. Test both banks, diagonal bypasses and the repaired
path after reload. Never disable the whole water layer to open one path.

Future walkers should include world bit 1 in their masks and declare their own
footprint and ground anchor. Keep Leaf's trigger mask 2 and explicit body
checks. Do not let another walker consume materials, change scenes or activate
Use. Whether actors block each other is a separate design choice. Physics
stops motion. If pathfinding is later approved, test each actor size against
the same boundaries and repair states before relying on a route.

## What to record per usable piece

Keep a versioned authoring index next to the gallery, with one stable ID per
piece or logical variant. Populate the gallery from it. Read actual collision
polygons and terrain assignments back from the Godot resources for verification.
The index records intent and provenance. Godot owns the live shapes.

| Field group | Required information |
| --- | --- |
| Identity | Stable ID, family, purpose, source path and checksum, artist, license reference, approval status |
| Source | Zero-based top-left pixel region or atlas coordinates, cell size, margin, separation, span, pivot, scale, allowed transforms |
| Arrangement | Compatible neighbors on N, NE, E, SE, S, SW, W, NW as applicable, center terrain, exposed sides, permitted variants, example layout and forbidden joins |
| Rendering | Ground, feet-sorted or overhead, overhang, animation regions in playback order, timing and sync |
| Physics | Explicit passable, solid, partial or scene-owned choice, owner, layer and mask, intended boundary, approach side and state changes |
| Interaction | Existing handler, required facts, use point and reach or trigger, allowed actors, arrival clearance |
| Evidence | Godot resource path, source ID, atlas coordinates and alternative ID, example scene, test names, reviewed screenshot, checked source revision |

Unknown means unreviewed. Exclude unknowns from placement choices. Give unused
cells explicit roles such as padding, frame or alternate. Never default a
missing field to walkable. Invalidate review on changed source, changed shape
or remapped atlas IDs. Keep published IDs stable across sheet revisions.

### Worked example for the first terrain review

[Pixel Tales](https://grajopx.itch.io/pixel-tales-fantasy-rpg-and-farm-tileset)
supplies alternative Blob and Wang layouts. Inspect one family at a time.
The local Blob water/water-grass.png is 528 × 160, or 33 × 10 cells at 16 px.
It shows three 176 px wide bands. The supplied water-animation-info.png
specifies shoreline playback 1, 2, 3, 2 and waterfall playback 1, 2, 3, 4.
For a shoreline cell (x, y) in the first band, inspect (x+11, y), (x+22, y),
then (x+11, y) as the corresponding animation samples. Verify the rendered
sequence including the return frame. Do not assume a fourth source band.
The two five-row groups need independent inspection. Do not infer traversability
from the water color or auto-create 330 independent terrain choices.

Blob ground/road-grass.png is 176 × 80, or 11 × 5 cells. Use its layout as
a reference only. Wang water-tiles.png is 240 × 432. Coordinates cannot be
copied across layouts. Neither image dimensions nor a sheet name proves a
complete neighbor set.

## Build and acceptance order

1. **Lock existing behavior.** Keep the spawn regression above. Inventory
   each scene's visual nodes, static and scripted bodies, trigger rectangles,
   use points, conditional blockers and returns in a running physics tree.
   Record representative movement traces before replacing any placeholder.
2. **Review one isolated family.** After approval, use a development fixture
   outside the playable route. Compare Leaf and the art at native scale.
   Trace walkable boundaries explicitly on an enlarged grid. Resolve ambiguous
   banks and corners with Dean. No inference from alpha or graphic bounds.
3. **Author the terrain.** Choose a terrain matching mode from actual edges
   and corners. For a binary Blob family try Match Corners and Sides, treating
   a diagonal as relevant only with both adjacent sides connected. Enumerate
   the 256 possible eight-neighbor inputs and check the 47 normalized cases
   for that convention. Mark unsupported joins explicitly. Other families
   need their own rules. Define center and peering bits, empty neighbors,
   source regions, animations and physics on the shared TileSet. Keep purely
   decorative layers collision-disabled. Verify flipped and rotated variants
   individually or disallow them.
4. **Prove automatic painting.** Paint, extend, erase and repaint isolated
   cells, strips, ends, concave and convex corners, holes, junctions and map
   borders in several orders. Exercise editor painting and terrain-connect
   calls. Inspect changed neighbors after updates, including empty edges.
   Compare legal neighbor signatures and shape boundaries, allowing equivalent
   visual variants. A missing case must fail review even if Godot picked
   something visually plausible.
5. **Prove motion separately.** After physics sync, sweep the real foot shape
   from both sides across seams and corners, then drive InputSource through
   the same routes. Check clear lanes, sliding, diagonal cuts, narrow gaps,
   blocked shortcuts and idle spawns. Test missing and present materials,
   completed jobs, repeat Use, restored state and unaffected adjacent cells.
   Check visible depth against collision overlays at 640 × 360 and wider.
   A shape query cannot prove an interaction. Exercise its actual handler.
6. **Prove reuse.** Place the same resource in a second isolated layout with
   no local collision edits. Save, reopen, reimport and repeat. Require
   automated checks for unresolved IDs, blank frames, missing terrain cases,
   duplicate solids and blocked required routes. Run ./studio.sh test and
   inspect errors. Capture windowed evidence without loading or rewriting
   Dean's play session. Only then propose one reversible scene adoption.

The editor should eventually offer a reviewed terrain brush for fixed geometry
and a reusable scene for stateful objects. A newly painted scene still needs
route and interaction tests. Local adjacency cannot guarantee global access.

Godot references: [terrain peering bits](https://docs.godotengine.org/en/stable/tutorials/2d/using_tilesets.html),
[TileMapLayer terrain updates and coverage](https://docs.godotengine.org/en/stable/classes/class_tilemaplayer.html),
[TileData physics polygons](https://docs.godotengine.org/en/stable/classes/class_tiledata.html).

## Exit and route handoff

Verified 2026-12-14. Start with the [repeatable exit procedure](godot-handbook.md#repeatable-exit-verification).
The following openings let Leaf walk entirely off the map without changing
scene. These are regression coordinates in game pixels. No map was resized.

| Scene | Reproduce from | Input | Correct opening span | Destination |
| --- | --- | --- | --- | --- |
| Clearing | (260,306) or (380,306) | South | x 248–392 | Forest |
| Glade | (586,156) | East | y 144–216 | Forest |
| Meadow | (546,56) | North | x 400–560 | Forest |
| River after bridge repair | (902,169) | East | y 160–232 | Lakeside |
| Chapel interior after restoration | (270,62) or (370,62) | North | x 256–384 | Chapel garden |

The wall ends define each opening. The trigger and gold child share the
same rectangle. The chapel gap was invisible to a fresh-world perimeter
check because the closed wall covered it. Repeat edge checks after gates
open. A marker can match its shape perfectly while both miss an open lane.

- [Edge tests](../game/tests/test_world_edges.gd) drive seven approaches.
  They also sweep outward from clear points 48 px inside each boundary,
  sampling at 1 px intervals along it. A swept trigger overlap predicts
  coverage. A signal or scene change must still be tested separately.
- [Route tests](../game/tests/test_routes.gd) restore open geometry facts
  in memory and search from the actual player through the physics space.
  The four-direction 8 px search uses body sweeps and stops at rectangular
  transition areas. It assumes the current unscaled, axis-aligned scenes
  and direct child Area2D exits. It can miss narrow or diagonal routes.
  Investigate failures with finer steps and real input. Do not delete a
  failing target or teleport past a blocker. These tests never generate
  gameplay collision or infer solids from pixels.
- Negative checks sample the closed river, clearing, chapel and forest
  spur, including a single remaining tree. The gate search deliberately
  ignores transition interception. In disposable copies, narrowing the
  chapel trigger to 80 px failed both edge checks, shrinking the river gap
  blocker to 96×28 exposed a bypass, and extending the lower water blocker
  to 96×320 cut off the repaired route. Restoring each file cleared the fault.

### Next work in order

1. Prove repair approaches through movement and Use in locked states.
   Several existing tests assign work_position directly, which can put
   Leaf inside a solid. Start on the reachable side and verify the action
   prompt, missing resource, success, repeat and walk away. Start with the
   village center and east doors, then the dock and saw. Do not assume
   a path to an open trigger means the prior repair was reachable.
2. Check diagonal approaches and corner sliding. Compare tree bases to
   the live bodies in meadow, lakeside and glade. A visible decorative tree
   is not proof of either a collider or an approved footprint. Record
   mismatches for Dean before picking new geometry.
3. Keep the five interior forest endpoints and extra-width yard decision
   separate from these fixes. Check the HUD over the north exits at design
   width. The two-line panel partly obscured the meadow and chapel approaches
   in the staged fixture. The owner decides changes to layout and appearance.
4. Before approving any terrain brush, run the same route and gate checks
   against its isolated layout. Keep purchased PNGs outside Git.

The headless baseline still emits the old main.tscn enemy reference and a
macOS certificate diagnostic. On this Intel Mac the mobile renderer emitted
Vulkan compute pipeline errors. Keep these distinct from the behavior results.
