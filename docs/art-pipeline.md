# Art brief (ChatGPT project source + studio rules)

**If you are ChatGPT or another image model:** this file is the only
style guide you need. Do not invent a different genre, palette, camera,
or hero. Do not draw a sword, a dungeon, or a farm sim. When the human
asks for an image, obey the **Job** they name (village, woods, player
sheet, tools, villager) and the hard constraints in that job.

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
- A person is about **16 pixels wide and 24 pixels tall** on a
  **640×360** screen. Many small buildings fit on one screen.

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

## The village (when asked for the village background)

One PNG, **exactly 640×360**.

Must include, all in 3/4 SNES town view, daytime cream sky `#f3ead4`:

- Dirt path `#c4a574` and grass `#7cb86a`
- A few **wood cottages** `#8b5e3c` (simple, chunky roofs)
- A **stone well** `#7a7568`
- A **sawhorse** in the square (two legs + a beam — readable at a
  glance; this is where logs become lumber)
- A **fence** with **one obvious broken gap** (the first repair)
- **One empty rectangular dirt plot** (a building footprint, waiting)
- The place should look **too quiet**: not abandoned-ruined, not a
  festival crowd
- **No player sprite, no villagers** on this painting (we overlay
  people in-engine). No chickens required.

Optional tiny extras: a stump, a crate, a leaning board. Do not fill
every pixel. Leave air.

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
| Village BG | **640×360** | Full screen |
| Woods BG | **640×360** | Full screen |
| Tool row | **48×16** | Three 16×16 |
| Future tile | 16×16 cells | Only if asked |

- **PNG.** No JPEG, WebP, GIF.
- **Nearest-neighbour pixels.** No blur, no AA, no gradients, no glow,
  no drop shadows, no film grain.
- **No text on the image.**
- Characters: transparent (or magenta key). Backgrounds: opaque, fill
  the 640×360, no letterbox bars.

If you output a large “fake pixel” picture, the human will ask you to
nearest-neighbour downscale to the exact size. Prefer generating at the
exact size the first time.

---

## Jobs — do only the one the human names

When they say **Job: village**, produce only `village.png` rules.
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

`Job: village — generate the PNG now. Follow the art brief.`

`Job: woods — generate the PNG now. Follow the art brief.`

`Job: player — generate the 64×96 walk sheet now. Follow the art brief.`

`Job: tools — generate the 48×16 tool row now. Follow the art brief.`

---

## For the Godot repo (humans / studio)

```
game/assets/sprites/player_walk.png
game/assets/backgrounds/village.png
game/assets/backgrounds/woods.png
game/assets/sprites/tools.png
```

Godot: `Sprite2D` `hframes=4` `vframes=4` on the player sheet. Rooms
are a 640×360 `Sprite2D` (or `TextureRect`). Collision is separate
invisible shapes.

**Generate first:** village, then woods, then player. Skip tilesets
until those three look right on a phone.

PNG only. Do not commit a path the game loads until the file exists
(headless Godot fails on missing textures).
