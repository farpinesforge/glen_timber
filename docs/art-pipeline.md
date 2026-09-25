# Art pipeline

How we store, name, and use pictures. Gameplay can stay on `ColorRect`
placeholders until a file that matches this doc lands in `game/assets/`.

Last updated: 2026-09-25

---

## Do you need another tool?

**For the game engine: no.** Godot 4 already loads PNG. We do not need
Unity atlases, TexturePacker, or Spine.

**For making the pictures: yes, something besides this repo.** I (the
studio / Cursor) should not invent sprite files. Image models live
outside the Godot project.

Honest ranking if you want **as little hand-editing as possible**:

1. **Best odds of "download and drop in":** a pixel-art *sprite* tool
   (PixelLab, Scenario, similar), not a general chatbot. They are built
   for grids and walk cycles.
2. **ChatGPT / GPT Image / Gemini image:** fine for **full-screen
   backgrounds** (640×360 village or woods). Weak at **tiny consistent
   walk sheets**. You will often get blur, wrong frame size, or a
   character that changes clothes between frames. Budget several
   regenerations; do not expect one-shot perfection.
3. **Least work that still looks 16-bit:** a CC0 pack (Kenney, LPC-alikes)
   recolored to the bible palette. Not unique, but it wires up in an hour.
4. **Aseprite / Pixelorama:** only if you are willing to nudge pixels.
   Pixelorama is free. Skip this until a model output is *almost* right.

**Recommendation:** use ChatGPT for the two **room backgrounds** first
(models are better at one picture than at 16 tiny frames). Use the
character-sheet prompt below for the carpenter; if three tries still
miss the grid, switch that one sheet to a pixel-art sprite site or a
CC0 base. Do not start in Aseprite unless you want to.

I can hook a PNG up in Godot once it lives under `game/assets/` and
matches the sizes below. I cannot promise a chatbot will hit those
sizes.

---

## Where files go

```
game/assets/
  sprites/        characters, tools, held items (sheets)
  tiles/          16×16 terrain and building pieces (optional)
  backgrounds/    full-screen 640×360 paintings (village, woods)
  ui/             buttons, icons (later)
```

Godot paths (what scripts use):

- `res://assets/sprites/player_walk.png`
- `res://assets/backgrounds/village.png`
- `res://assets/backgrounds/woods.png`

Rules:

- **PNG only.** No JPEG, no WebP, no GIF, no PSD in this folder.
- **One purpose per file.** Do not mix the player and a house on one sheet.
- **Never reference a path that does not exist.** Missing textures fail
  the headless boot check. Keep `ColorRect` until the file is in git.
- Agents may *use* files you add here. They must not invent new asset
  names. Palette hexes stay in `docs/game-bible.md`.

Import: Godot creates a `.import` sidecar. Leave it. Project already
uses nearest-neighbour (`textures/canvas_textures/default_texture_filter=0`).

---

## Sheets vs loose frames

**Characters and walk cycles: one sprite sheet.** Not 16 separate PNGs.

Why: Godot can slice a grid with `hframes` / `vframes` (or a
`SpriteFrames` resource). One file stays in register — same palette,
same outline, same size. Separate files drift and clutter git.

**Rooms, first two screens: one full-screen PNG each** is the lazy,
model-friendly path. A 16×16 *tileset* sheet is more SNES-authentic and
better long-term, but it is more work to author and to paint collision.
Start with backgrounds; move to tiles when the village has more than
two screens.

**Tools (axe, saw, hammer):** one small sheet or three tiny PNGs. Either
is fine. Prefer one `tools.png` if an image model is drawing them.

---

## Sizes and format (locked)

Viewport is **640×360**. Character cell is **16×24** (your pick: SNES /
Earthbound / Harvest Moon).

| Thing | Pixel size | File |
|---|---|---|
| One character frame | 16×24 | cell inside a sheet |
| Player walk sheet | **64×96** | 4 columns × 4 rows of 16×24 |
| Villager (idle only, later) | 16×24 or 32×24 sheet | same cell size |
| Background | **640×360** | `backgrounds/village.png`, `woods.png` |
| Tile (if we tile later) | 16×16 | sheet of N×M tiles, PNG |

**Format:** PNG, RGBA (transparency). No baked drop shadows, no
anti-aliasing, no glossy filter. Flat index-looking colours. Use the
bible palette when you can:

`#7cb86a` grass · `#c4a574` path · `#8b5e3c` wood · `#7a7568` stone ·
`#e8b89a` skin · `#6a9ec7` sweater · `#e0c36a` tool accent ·
`#d67a7a` villager · `#f3ead4` cream

Transparent pixels around the character, not a solid grey box.

If a model **cannot** do real alpha, use **magenta `#FF00FF`** as the
background and say so in the filename (`player_walk_magenta.png`). We
can key that out. Do not use black or white as the key (those are in
the art).

---

## Walk cycle (how Godot will read the sheet)

One image, **exactly 64×96 pixels**, no padding between cells, no
labels, no numbers on the image.

```
Columns (x) = animation frames, left → right
  0 = stand / contact
  1 = step (left foot)
  2 = stand / passing
  3 = step (right foot)

Rows (y) = facing, top → bottom
  0 = down (toward camera)
  1 = left
  2 = right
  3 = up (away from camera)
```

That is 16 frames. Godot: `Sprite2D` with `hframes = 4`, `vframes = 4`.
Walk speed ~6–8 fps. Idle = column 0 of the current row.

If a model can only do **2 walk frames**, duplicate them into columns
1 and 3 and leave 0 and 2 as idle — but *ask it for 4 first*.

Do **not** put each direction in a separate file (`walk_down.png`, …)
unless the sheet attempt fails three times.

---

## Copy-paste prompts

### A. Carpenter walk sheet (the hard one)

Paste into ChatGPT (or any image model) as a **single image request**.
If it asks for a size, say **64×96 pixels**, 1:1 pixels, no upscale.

```
Create ONE pixel-art sprite sheet for a video game. This is a technical asset, not a poster.

HARD CONSTRAINTS (must all be true):
- Final image EXACTLY 64 pixels wide by 96 pixels tall. Not 65, not 128, not 512.
- Perfect grid: 4 columns × 4 rows. Each cell EXACTLY 16 pixels wide by 24 pixels tall.
- Cells touch. 0 pixels of padding, 0 pixels of gap, no gutters, no borders between frames.
- No text, no numbers, no watermark, no filename, no UI chrome on the image.
- Transparent background in every cell (alpha 0). If you cannot do alpha, fill ONLY the unused pixels with magenta #FF00FF and nothing else magenta on the character.
- 1-bit / chunky SNES pixel art. NO anti-aliasing, NO blur, NO gradients, NO glow, NO drop shadow, NO film grain.
- Recolor to this palette as much as possible: skin #e8b89a, sweater #6a9ec7, wood/tool #8b5e3c and #e0c36a, pants a muted brown, hair dark brown. Cute, slightly awkward Earthbound + Harvest Moon (SNES) vibe. NOT Chrono Trigger quality, NOT realistic, NOT anime.

CHARACTER:
- Unnamed village carpenter, young adult, reads as ordinary, not a knight.
- 16×24, 3/4 top-down SNES RPG proportions (big head, short legs).
- Idle pose holds nothing. Do not draw a sword. Optional tiny hammer on belt, same in EVERY frame.

SHEET LAYOUT (rows top to bottom, columns left to right):
Row 0 face DOWN: col0 stand, col1 walk L foot, col2 stand, col3 walk R foot
Row 1 face LEFT: same 4-frame walk
Row 2 face RIGHT: same 4-frame walk
Row 3 face UP: same 4-frame walk

CONSISTENCY:
- Same outfit, hair, palette, outline in all 16 frames.
- Only the legs and a slight body bob change between walk frames.
- Feet must stay inside the 16×24 box. Do not clip.

Output a single PNG. Do not describe the sheet — just produce the image.
```

If the result is a *large* fake-pixel picture, ask: “Downscale to
exactly 64×96 using nearest-neighbour, no sharpening.” Then check in
Preview / Aseprite that it is really 64×96.

### B. Village background (easier for chat models)

```
Pixel-art SNES background for a cozy fantasy village square. Technical game asset.

HARD CONSTRAINTS:
- EXACTLY 640 pixels wide by 360 pixels tall.
- Chunky 16-bit pixels, like Harvest Moon (SNES) + Earthbound towns. Not HD, not Stardew density, not Chrono Trigger lush.
- No characters, no UI, no text, no watermark.
- No anti-aliasing, no blur, no modern lighting.
- Top-down / 3/4 view, camera matching a 2D RPG (not isometric 30°).

CONTENT:
- Dirt path #c4a574, grass #7cb86a, cottage wood #8b5e3c, stone well #7a7568.
- A few cottages, a fence with one broken gap, a sawhorse in the square, one empty rectangular plot of dirt (building plot).
- Quiet, slightly empty, charming. Daytime, cream sky #f3ead4.

Single PNG, 640×360.
```

### C. Woods background

```
Pixel-art SNES background, short woodland path. Technical game asset.

HARD CONSTRAINTS:
- EXACTLY 640×360 pixels.
- Chunky Earthbound / Harvest Moon SNES pixels. No HD, no blur, no text, no people.
- 3/4 top-down 2D RPG view.

CONTENT:
- A SHORT path (the player should cross it in seconds), 4–6 choppable-looking trees, a few loose grey-brown rocks on the ground, grass #7cb86a.
- Not a deep dark forest, not a dungeon. Friendly and close to town.
- Path should clearly enter from one edge (village side) and stop, not a maze.

Single PNG, 640×360.
```

---

## How the game will use them

1. You drop the PNG in the folder above and tell me the filename.
2. I set `Sprite2D` / `SpriteFrames` (player) or a `Sprite2D` behind the
   village (background). Collision stays on invisible physics shapes —
   the painting does not need to match hitboxes perfectly.
3. Walk: pick row from facing, advance column while `InputSource` says
   we are moving.

Until those files exist, keep rectangles. That is still correct.

---

## What to generate first (least pain)

1. `backgrounds/village.png` (640×360)  
2. `backgrounds/woods.png` (640×360)  
3. `sprites/player_walk.png` (64×96)  

Skip tilesets and extra villagers until those three are in the project
and look acceptable on a phone.
