# Art brief (ChatGPT project source + studio rules)

**If you are ChatGPT or another image model:** this file is the only
style guide you need. Do not invent a different genre, palette, camera,
or hero. Do not draw a sword, a dungeon, or a farm sim. When the human
asks for an image, obey the **Job** they name (village tile, village-all,
woods, player sheet, tools, villager) and the hard constraints in that job.

**If you are a human or the Godot studio:** same file. Drop finished
PNGs under `game/assets/`. Gameplay may stay on colored rectangles until
a file that matches the sizes below exists.

Last updated: 2026-09-25

---

## Who you are drawing for

A **cute 16-bit SNES** phone game. The player is the **village
carpenter**. They live in a **too-quiet fantasy village**, walk into a
**short friendly woods**, chop logs, saw them at a **sawhorse**, and
hammer lumber and nails into a fence or a marked plot.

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

- **Chrono Trigger / Secret of Mana:** too lush, too many unique frames,
  too “wow.” If it would look at home in Chrono Trigger and weird in
  Earthbound, it is too fancy.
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
- The **phone shows 640×360** at a time. A person is **16×24** in that
  view. The **village is larger than the phone** and **scrolls**. The
  camera follows the carpenter and stops at the map edges. This is
  normal SNES-town behavior. Do **not** cram the whole village into
  one 640×360 painting.
- The **woods stay small** (one phone screen) so a 2–5 minute sitting
  can include a chop trip.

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
| Carpenter skin | `#e8b89a` | Warm |
| Carpenter sweater | `#6a9ec7` | Soft blue, **not** a hero cape |
| Tool metal / straw accent | `#e0c36a` | Hammer, saw teeth, axe haft wrap — **not a sword** |
| Villager / friend cloth | `#d67a7a` | Rosy, friendly, not “low HP red” |
| Sky / cream | `#f3ead4` | Daytime sky, paper, HUD later. Never pure white fills |
| Hair (carpenter) | dark brown, near `#3a2a20` | Same in every frame |
| Pants (carpenter) | muted brown, near `#6b5344` | |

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

## The carpenter (player)

- Unnamed. Young adult. Ordinary. Lives in the village.
- Reads as **carpenter**, not adventurer: sweater `#6a9ec7`, simple
  pants, dark hair, skin `#e8b89a`.
- Optional: a **tiny hammer on the belt**, identical in every frame.
- Idle hands are empty. **Do not draw a sword. Do not draw an axe on
  the back** (the axe is a tool they switch to in the woods, not a
  costume).
- Proportions: SNES RPG, big head, short legs, 16×24 box.
- Cute and slightly awkward (Earthbound), not handsome-anime, not
  chibi-baby.

**Walk sheet (when asked for the player):**

- One PNG, **exactly 64×96 pixels**.
- Grid **4×4**, each cell **16×24**, cells touch, **no gaps, no
  borders, no labels**.
- Columns left → right: stand, step (left foot), stand, step (right foot).
- Rows top → bottom: face **down**, **left**, **right**, **up**.
- Same outfit and face in all 16 cells. Only legs and a slight bob
  change. Nothing clipped by the cell edge.

---

## The village (scrolling map)

The village is **3 phone-screens wide and 2 tall**:

**1920×720 pixels** total (3 × 640 wide, 2 × 360 tall).

Image models almost always fail a single 1920×720 pixel-perfect PNG.
**Draw it as six tiles of exactly 640×360.** Godot will place them in
a grid and scroll a camera across them as one place. Paths and grass
**must match on shared edges** (same dirt color, same path height
where two tiles meet).

```
North (y=0):   [0,0] west-north   [1,0] mid-north   [2,0] east-north
South (y=1):   [0,1] west-south   [1,1] mid-south   [2,1] east-south
```

Filenames: `village_0_0.png` … `village_2_1.png`
(column_row, origin **top-left / north-west**).

Shared world rules for every tile:

- Same 3/4 SNES town view, daytime cream sky `#f3ead4` (sky only on
  tiles that show the horizon; interior tiles may be all ground)
- Dirt `#c4a574`, grass `#7cb86a`, wood `#8b5e3c`, stone `#7a7568`
- Too quiet, charming, not ruined, not a festival
- **No player, no villagers** painted in (we overlay them)
- No text, no UI
- A **main dirt path** should run through the town and **continue
  across tile edges** so the stitch does not jump

Landmark placement (do not move these to a different tile):

| Tile | Must include |
|---|---|
| **[1,1] mid-south** | The **square**: sawhorse, stone well, fence with **one broken gap**, **one empty rectangular dirt plot** |
| **[0,1] west-south** | Path that **exits the LEFT edge** (this is the door toward the woods) |
| **[1,0] mid-north** | More cottages, quieter yards |
| **[0,0] [2,0] [2,1]** | Extra cottages, trees, fences, empty air. No second well. No second sawhorse. |

Optional: stump, crate, leaning boards. Leave empty grass. A scrolling
town needs **space to walk**, not six busy postcards.

If the human instead asks for **Job: village-full** and you can
honestly output **exactly 1920×720** with the same layout (square in
the lower-middle, woods exit on the lower-left), one PNG is allowed.
Prefer the six tiles.

---

## The woods (when asked for the woods background)

One PNG, **exactly 640×360**.

- A **short** path the player can cross in seconds. Friendly. Close to
  town. **Not** a deep dark forest, **not** a maze, **not** a dungeon.
- Path enters from **one edge** (the village side) and then **stops**
  or loops as a small clearing.
- **4–6 trees** that look choppable (simple trunks, chunky canopy).
- A few **loose rocks** on the ground (pick-up stone later).
- Grass `#7cb86a`, wood `#8b5e3c`, stone `#7a7568`.
- Daytime, same world as the village. No fog of war, no eyes in the
  dark, no monsters.
- **No people.**

---

## Tools (when asked)

Old-fashioned only: **axe, saw, hammer**. Wood + a little straw-gold
metal `#e0c36a`. No chainsaw, no gun, no magic staff.

Prefer **one sheet** `tools.png`: three 16×16 icons in a row (48×16),
transparent background, same chunky rules.

---

## Villagers (later, only if asked)

Same 16×24 cell size, Earthbound-neighbor look, cloth `#d67a7a` or
other soft non-neon colors. Idle 1–2 frames is enough. No weapons.

---

## Technical rules (every image)

| Asset | Exact pixels | Notes |
|---|---|---|
| Player walk | **64×96** | 4×4 of 16×24 |
| Village (stitched) | **six × 640×360** | Grid 3×2 → world **1920×720** |
| Village (optional one file) | **1920×720** | Only if exact; square in lower-middle |
| Woods BG | **640×360** | One screen; does not scroll |
| Tool row | **48×16** | Three 16×16 |
| Future tile | 16×16 cells | Only if asked |

- **PNG.** No JPEG, WebP, GIF.
- **Nearest-neighbour pixels.** No blur, no AA, no gradients, no glow,
  no drop shadows, no film grain.
- **No text on the image.**
- Characters: transparent (or magenta key). Room tiles: opaque,
  exactly 640×360, no letterbox. Village world is 1920×720 after
  stitch.

If you output a large “fake pixel” picture, the human will ask you to
nearest-neighbour downscale to the exact size. Prefer generating at the
exact size the first time.

---

## Jobs — do only the one the human names

When they say **Job: village**, ask which tile (`0_0` … `2_1`) if they
did not name one; then produce **only that 640×360 tile**.
When they say **Job: village-all**, produce all six, one after another,
keeping edges consistent.
When they say **Job: woods**, only woods.
When they say **Job: player**, only the 64×96 sheet.
When they say **Job: tools**, only the tool row.

After an image, reply with a short checklist, not a new essay:

- Pixel size (W×H)
- Which job
- Palette used
- Confirm: no sword, no text, no people on BGs

### Ready-to-run lines the human can send you

You already have this file. They only need to type:

`Job: village tile 1_1 — generate the PNG now. Follow the art brief.`

`Job: village-all — generate all six 640×360 tiles in order. Follow the art brief.`

`Job: woods — generate the PNG now. Follow the art brief.`

`Job: player — generate the 64×96 walk sheet now. Follow the art brief.`

`Job: tools — generate the 48×16 tool row now. Follow the art brief.`

---

## For the Godot repo (humans / studio)

```
game/assets/sprites/player_walk.png
game/assets/backgrounds/village_0_0.png
game/assets/backgrounds/village_1_0.png
game/assets/backgrounds/village_2_0.png
game/assets/backgrounds/village_0_1.png
game/assets/backgrounds/village_1_1.png
game/assets/backgrounds/village_2_1.png
game/assets/backgrounds/woods.png
game/assets/sprites/tools.png
```

Godot: `Camera2D` on the carpenter, limits = village rect
(0, 0)–(1920, 720). Background tiles are six `Sprite2D`s at
`(col * 640, row * 360)`. Player walk sheet: `hframes=4` `vframes=4`.
Collision is separate invisible shapes — the painting is not the
hitbox.

**Generate first:** village **1_1** (the square), then **0_1** (woods
exit), then the other four tiles, then woods, then player.

PNG only. Do not commit a path the game loads until the file exists
(headless Godot fails on missing textures).
