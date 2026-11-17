# Art brief (ChatGPT project source + studio rules)

**If you are ChatGPT or another image model:** this file is the only
style guide you need. Do not invent a different genre, palette, camera,
or hero. Do not draw a sword, a dungeon, or a farm sim. When the human
asks for an image, obey the **Job** they name (ground, prop, item,
player sheet, villager) and the hard constraints in that job.

**If you are a human or the Godot studio:** same file. Drop a finished
PNG in the folder `game/assets/README.md` names for that job. The two
files already in use stay where they are: `sprites/player_facing.png`
and `backgrounds/village_v1.png`. Gameplay may stay on colored rectangles
until a file that matches the sizes below exists.

Last updated: 2026-11-16 (grass and dirt fills)

---

## Who you are drawing for

A **cute 16-bit SNES** phone game. The working title is **Oak Hamlet**. Do not letter it onto the picture. The player is **Leaf**. He keeps a
quiet corner from a cabin yard: he chops, saws boards, and later repairs
something so a neighbor can use it. He does not own the village, and he
is not an adventurer.

Mood: warm, charming, a little odd, slightly empty. You should want to
stand in the place. Not grim. Not epic. Not lonely-survival. Not heroic.

Session fantasy: a few minutes, then the town looks a bit nicer.

---

## Picture references — take and leave

Use these names only as **look**. Do not copy their gameplay, UI, or
plots.

### Take (this is the look)

**Earthbound (Mother 2), SNES**
- Slightly awkward, cute people; big-ish heads; simple readable shapes
- Towns that look like someone lives there, not a painted backdrop
- Odd charm, not “premium animation”
- Characters look like neighbors, not warriors

**Harvest Moon, SNES** (the 1990s farm game, not the later remakes)
- Chunky 16-bit tiles; dirt paths; wood houses; fields you can read at a
  glance
- Warm, dusty, tended, friendly
- Low detail per tile; few colors per object

**Stardew Valley — feeling only**
- “I want to stand here.” That warmth.
- Do **not** copy Stardew’s pixel density, UI, or pretty-modern lighting.

### Leave (do not aim at these)

- **Chrono Trigger / Secret of Mana, except their trees:** too lush, too
  many unique frames, too “wow.” A person or a scene that would look at
  home in Chrono Trigger and weird in Earthbound is too fancy. A tree
  crown may use their clumped leaves: a few round lobes, a lighter patch
  on the upper left, a darker underside, a short trunk.
- **Zelda:** no sword, no dungeons, no green tunic hero, no heart HUD
- **Dark fantasy / Souls / gothic:** no.
- **Anime, realistic 3D, oil painting, HD pixel-overdraw**
- **Tiny Island Survival combat look:** no HP orbs, no weapons on the
  back, no “deeper darker forest”

Pixel budget is **real SNES / Harvest Moon chunky**, not modern indie HD
pixels pretending to be 16-bit.

---

## Camera

- **2D top-down, slight 3/4** (you see a bit of the south-facing wall of
  a house). Same camera as Earthbound / SNES Harvest Moon / 2D Zelda
  overworld.
- **Not** true isometric (no 30° diamond tiles).
- **Not** side-view, not first person, not over-the-shoulder.
- The **phone shows 640×360** at a time. Leaf's existing idle cell is
  **32×48**. The village painting is **1024×384** and **scrolls**. The
  camera follows him and stops at the map edges. Do **not** resize that
  painting, slice it into tiles, or cram it into one 640×360 frame.
- Ground (grass, path, water) is always behind him. A tree, a cottage
  front, the forge, and a bridge are separate pictures, sorted with him
  by the position of their feet, so he can walk behind them.

---

## Palette (use these hexes)

Keep the picture warm and a bit dusty. Do not go neon. Do not use
hero-cape primary blue or enemy-alert red as the main accents.

| Use | Hex | Notes |
|---|---|---|
| Grass / fields | `#7cb86a` | Soft meadow, not an action-stage green |
| Path / dirt | `#c4a574` | Harvest Moon lane |
| Cottage / lumber / fences | `#8b5e3c` | Wood |
| Stone / well / rocks | `#7a7568` | Muted, not dungeon grey |
| Leaf's skin | `#e8b89a` | Warm |
| Leaf's sweater | `#6a9ec7` | Soft blue, **not** a hero cape |
| Tool metal / straw accent | `#e0c36a` | Hammer, saw teeth, axe haft wrap — **not a sword** |
| Villager / friend cloth | `#d67a7a` | Rosy, friendly, not “low HP red” |
| Sky / cream | `#f3ead4` | Daytime sky, paper, HUD later. Never pure white fills |
| Hair (Leaf) | dark brown, near `#3a2a20` | Same in every frame |
| Pants (Leaf) | muted brown, near `#6b5344` | |

You may add **a few** neighboring shades for dither or roof shadow
(darker wood, lighter grass). Do not introduce purple magic, cyan glow,
or black outlines so thick they look like a sticker.

**Transparency:** unused pixels on sprite sheets are **alpha 0**. If you
cannot do alpha, use **magenta `#FF00FF`** only as the background key —
never on clothes or tools.

---

## What must never appear

- Swords, shields, bows, armor, helmets, health bars, EXP
- Knights, chosen-ones, capes that read as “hero”
- Dungeons, lava, skulls, night-horror woods
- A huge world map, airships, time gates
- Dense Stardew-quality gardens, pixel-perfect wallpaper detail
- Modern objects (phones, cars, sneakers, guns)
- Text, watermarks, filenames, frame numbers, UI chrome **on the image**
- Named town or character (no signs with made-up names)

---

## Leaf (player)

- Ordinary young adult. Sweater `#6a9ec7`, simple pants, dark hair,
  skin `#e8b89a`. Not a warrior.
- Idle hands are empty. **Do not draw a sword. Do not draw an axe or a
  hammer on the body.** Those show up only in a use frame, when he is
  swinging.
- The idle sheet already exists: `sprites/player_facing.png`, **160×48**,
  five **32×48** cells (down, up, side, 3/4 toward, 3/4 away). The engine
  flips side and 3/4 for left. **Do not redraw it.**
- Cute and slightly awkward (Earthbound), not handsome-anime, not
  chibi-baby.

**A later sheet (only when asked):** save it under
`sprites/characters/leaf/`. Match the idle cell, **32×48**. One sheet,
not one file per direction. Cells touch, no gaps, no borders, no labels.

---

## Ground and the things that stand on it

The village ground already exists: `backgrounds/village_v1.png`,
**1024×384**. Leave it. Do not redraw it, resize it, or cut it into tiles.

A new place's ground is **one image** under
`backgrounds/places/<place>/`. He is always drawn on top of it. Grass,
paths, water, and shadows belong there. A building that is only scenery
and never covers him can stay in that painting.

Anything he can walk behind, or that appears and disappears, is its own
PNG under `sprites/props/`: a tree, a stump, the forge, a cottage front,
a bridge that later gets repaired. Put the picture's feet (the trunk
base, the wall bottom) at the bottom of the file, so the canopy or the
roof hangs above that point and can cover him. A tree is that picture
twice: the trunk sorts at the top of the stump, so his legs stay in
front of it, and the crown sorts at the bottom of the leaves. A cottage
or a crate is one piece, sorted at its feet. The village painting is
not split.

The trees already exist. `tree_round.png` is 48×64, `tree_great.png` is
64×80, `tree_pine.png` is 40×80. Chopping leaves `stump_round.png` or
`stump_great.png`. The round crowns are wide ovals: lighter clumps on
top, darker leaves underneath, a short trunk coming out of the middle
and widening at the ground. The pine is the narrow tiered tree. Do not
turn them back into rectangles.

Grass and dirt already in the scenes are `sprites/ground/grass.png`
(128×128) and `dirt.png` (64×64), both seamless. A scene samples one of them across
a rectangle, aligned to the world, so several path pieces read as one
surface. Do not paint a new ground image over them, and do not turn them
back into a flat color. The village painting stays
`backgrounds/village_v1.png`.

Shared rules for ground and props:

- Same 3/4 SNES town view, daytime cream sky `#f3ead4` where sky shows
- Dirt `#c4a574`, grass `#7cb86a`, wood `#8b5e3c`, stone `#7a7568`
- Too quiet, charming, not ruined, not a festival
- **No player, no villagers** painted into the ground
- No text, no UI

---

## A place's ground (when asked)

One PNG for that place, saved under `backgrounds/places/<place>/`.
This is a painted place, when one is asked for. It does not replace
`sprites/ground/grass.png` and `dirt.png`.
Friendly and close. **Not** a deep dark forest, **not** a maze, **not**
a dungeon. Daytime, same world as the village. No fog, no eyes in the
dark, no monsters, **no people**.

Trees he can walk behind, and trees he chops, are props under
`sprites/props/`, not part of this painting.

---

## Tools (when asked)

Old-fashioned only. Wood and a little straw-gold metal `#e0c36a`.
No chainsaw, no gun, no magic staff.

One PNG per icon, transparent, under `sprites/items/tools/`
(`axe_rusty`, `axe_restored`, `axe_improved`) or `sprites/items/materials/`
(log, large_log, stones, old iron, boards, trunk, timber). Do not draw a
third axe rank. The improved picture is the same axe with a broader head.
The swing of a hammer is not an icon: that frame lives on his use sheet.
The sawhorse is
part of the cabin picture, not a carried tool.

---

## Villagers (later, only if asked)

Do not draw one until the owner names that person. Then one folder,
`sprites/characters/villagers/<name>/`. Same **32×48** cell as Leaf.
Earthbound-neighbor look, cloth `#d67a7a` or another soft non-neon
color. Idle is enough. No weapons.

---

## Technical rules (every image)

| Asset | Exact pixels | Notes |
|---|---|---|
| Leaf idle (exists) | **160×48** | Five 32×48 cells. Do not redraw. |
| Later Leaf sheets | **32×48** cells | `sprites/characters/leaf/` |
| Village ground (exists) | **1024×384** | `village_v1.png`. Do not resize or retile. |
| Other ground | one image | `backgrounds/places/<place>/` |
| A prop | its own PNG | `sprites/props/`. Feet at the bottom of the file. Trees: `tree_round` 48×64, `tree_great` 64×80, `tree_pine` 40×80. |
| An item icon | **32×32** | `sprites/items/materials/` or `tools/`. The six carry icons are already there. |
| Collision stamp | **16×16** | `tiles/` only. Not scenery. |

- **PNG.** No JPEG, WebP, GIF.
- **Nearest-neighbour pixels.** No blur, no AA, no gradients, no glow,
  no drop shadows, no film grain.
- **No text on the image.**
- Characters and props: transparent (or magenta key). Ground: opaque.

If you output a large “fake pixel” picture, the human will ask you to
nearest-neighbour downscale to the exact size. Prefer generating at the
exact size the first time.

---

## Jobs — do only the one the human names

Save the file in the folder `game/assets/README.md` names for that job.
The village ground already exists as one painting,
`backgrounds/village_v1.png`. Do not write `village_0_0.png` or a
`sprites/tools.png` strip.

When they say **Job: ground**, one place's ground, saved under
`backgrounds/places/<place>/`.
When they say **Job: prop**, one object he can walk behind, saved under
`sprites/props/`.
When they say **Job: item**, one carried icon, saved under
`sprites/items/materials/` or `sprites/items/tools/`.
When they say **Job: player**, one later sheet for Leaf, saved under
`sprites/characters/leaf/`. Do not replace `sprites/player_facing.png`.

After an image, reply with a short checklist, not a new essay:

- Pixel size (W×H)
- Which job, and the folder it was saved in
- Palette used
- Confirm: no sword, no text, no people on ground pictures

---

## For the Godot repo (humans / studio)

The live village ground is one painting, `game/assets/backgrounds/village_v1.png`
(1024×384). Do not replace it with the six 640×360 tiles described above.
Those filenames are an old brief.

A new file goes in the folder for its job. `game/assets/README.md` is the
full list.

```
game/assets/sprites/characters/leaf/          later walk and use sheets
game/assets/sprites/items/materials/          log, stones, iron, boards
game/assets/sprites/items/tools/              axe_rusty, axe_restored, axe_improved
game/assets/sprites/props/                    tree, forge, stump, a bridge
game/assets/backgrounds/places/<place>/       ground that never covers him
game/assets/ui/                               stick ring, Use plate, pixel font
```

Ground stays behind him. A tree, a cottage front, the forge, and a bridge
are props, each sorted with him by the position of its feet, so he can
walk behind it. `tiles/` is the hidden collision stamp, not scenery.

PNG only. Do not commit a path the game loads until the file exists.
(headless Godot fails on missing textures).
