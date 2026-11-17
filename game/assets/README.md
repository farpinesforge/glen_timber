Where pictures go. The look is `docs/art-pipeline.md`. The game is
`docs/game-bible.md`. Do not invent a texture path. A file the game loads
that is not here breaks `godot --headless`.

Two files are already in use. Leave them here until a task moves them:

- `sprites/player_facing.png` — Leaf's idle sheet, 160×48, five 32×48 cells:
  down, up, side, 3/4 toward, 3/4 away. The engine flips side and 3/4 for left.
- `backgrounds/village_v1.png` — the village ground, 1024×384. One painting.
  The camera follows. Do not slice it into tiles.
- `tiles/collision_solid.png` — 16×16 magenta stamp for CollisionTiles.
  Hidden while playing. This is solidity, not scenery.

## Where a new file goes

Ground never covers Leaf. An object he can walk behind is its own picture,
sorted with him by the position of its feet. A tree is that picture twice:
the trunk sorts at the top of the stump and the crown at the bottom of the
leaves. Grass and dirt already in the
scenes are two repeating pictures, filled by one shared material each.
`tiles/` stays the collision stamp. Do not build a tile map for the grass
or the dirt, and do not flatten those fills back to a solid color.

| Kind | Folder | What belongs there |
|---|---|---|
| Leaf's later sheets | `sprites/characters/leaf/` | Walk, pick-up, swing. Same facing trick as the idle sheet. Not one file per direction. |
| A named person | `sprites/characters/villagers/<name>/` | Empty until the owner names that person. |
| Something he carries | `sprites/items/materials/` | `log.png`, `large_log.png`, `stones.png`, `building_stone.png`, `iron.png`, `boards.png`, `trunk.png`, `timber.png`, `straps.png`. Each is 32×32. A small log, a large log, a trunk, a timber, and boards do not share a picture. |
| A tool icon | `sprites/items/tools/` | `axe_rusty.png`, `axe_restored.png`, `axe_improved.png`, `saw_blade.png`, `wood_hammer.png`, `stone_hammer.png`. Each is 32×32. The improved axe is a broader head, not a third axe. |
| An object he can walk behind | `sprites/props/` | `tree_round.png` (48×64), `tree_great.png` (64×80), `tree_pine.png` (40×80), `stump_round.png`, `stump_great.png`. Later: forge, a cottage front, a bridge that gets repaired. |
| Grass and dirt | `sprites/ground/` | `grass.png` is 128×128 and `dirt.png` is 64×64, both seamless. Scenes sample them through `shaders/grass_fill.tres` and `shaders/dirt_fill.tres`, one rectangle at a time. |
| Ground for one place | `backgrounds/places/<place>/` | Grass, path, water, and buildings that are only the picture. One image. He is always drawn on top of it. |
| The stick, Use, and the words | `ui/` | `stick_ring.png`, `stick_knob.png`, `use_plate.png`, `use_plate_down.png`, `font.png`. No hotbar, no bars, no coin icon. |
| Collision stamp | `tiles/` | The hidden magenta tile only. |

Place folders that exist: `cabin`, `cabin_interior`, `village`, `village_green`,
`inn`, `overlook`, `forest`, `meadow`, `glade`, `river`, `lakeside`, `house_west`.
Do not add a place folder for a scene that is not in the game.

PNG only. The sawhorse is a prop or part of the cabin picture, not a carried
tool. The hammer, when he swings it, is a frame on Leaf's use sheet.
