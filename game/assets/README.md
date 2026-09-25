Drop finished PNGs here. The full style guide (also meant to be uploaded
into a ChatGPT project) is `docs/art-pipeline.md`.

- `sprites/player_facing.png` — idle sheet, 160×48, five 32×48 cells:
  down, up, side, 3/4 toward, 3/4 away. Engine flips side/3/4 for left.
- `sprites/player_walk.png` — exactly 64×96, 4×4 grid of 16×24, when we
  have a walk cycle
- `backgrounds/village_v1.png` — current village map (1024×384). The
  camera follows the carpenter. Design view is 640×360; iPhones show
  that or a bit more width.
- `tiles/collision_solid.png` — 16×16 magenta stamp for CollisionTiles.
  Paint or erase it on `village.tscn` in the Godot editor; it is hidden
  while playing.
- `backgrounds/woods.png` — exactly 640×360 (one screen), when we have it

PNG only. Do not add a file and forget to tell the studio — missing
textures break `godot --headless`.
