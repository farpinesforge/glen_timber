# Game bible

This is the source of creative truth. Every agent reads it on every run.

**If a decision is not in this file, do not invent it. Ask the owner.**
Use `ask_human`. Guessing is how the studio drifts.

You may propose a bible edit, but you may not write this file yourself.
The owner edits it, or answers a question that they then copy in.

Last updated: 2026-09-25 (gather / build pass)

---

## One-sentence pitch

You live in a quiet cute fantasy village. In a few minutes you walk to
the woods, tap a tree with an axe, bring the wood home, and either
**repair** something that's already there or **snap a recipe** onto a
marked plot so a whole fence or cottage appears. Harvest Moon warmth,
Tiny Island Survival's short gather loop — without the fights. It is
not a Zelda sword game.

## Pillars

1. **Cute and readable in the hand.** Chunky pixels, warm colours, slightly
   goofy or soft silhouettes. If a character only works as a dramatic hero
   sprite, it is the wrong picture.
2. **A place, not a gauntlet.** The feeling to protect is "I like being
   here" — a village and the woods next to it — not "I cleared a room."
3. **Short, complete bursts.** A sitting is 2–5 minutes and should feel
   finished. Large Earthbound-style worlds are a *mood* we borrow, not a
   map size we build.
4. **Charm over grit.** Funny, warm, a little odd. Never grim, never epic.
5. **You live here and make it nicer.** The village is real but too
   quiet: a couple of one-line people, empty cottages, broken bits.
   You gather outside and spend inside. You are not a city-planner,
   not a full farmer, and not a dungeon hero.
6. **A sitting is gather-and-place, tiny.** Ideal: chop a little wood,
   walk back, spend it, *see* a repair or a new snapped building. Not
   "made numbers go up."
7. **No fail.** You cannot ruin the town. You only go slower.
8. **Signs and a couple of faces.** One-liners. No dialogue trees,
   schedules, or friendship meters.

## What this game is not

- Not a Zelda clone. No committed sword, no dungeon-clear loop, no "hero
  vs goblin" fantasy as the identity of the game.
- Not a side-scroller (Goblin Sword was an early reference for mobile
  pacing only).
- Not a grim souls-like or an open-world epic.
- Not a high-craft Chrono Trigger / Secret of Mana sprite show. Those are
  *too polished* for this project. We want Earthbound-cute and
  Harvest-Moon-cozy, not "wow, look at that animation budget."
- Not Stardew's resolution. Stardew is a modern, finer-pixel cousin.
  Our pixel budget is SNES / Harvest Moon chunky, even if we like
  Stardew's warmth.
- Not a farming sim. We borrowed Harvest Moon's *look* and the pleasure
  of a place getting nicer — not seasons, marriage, or a full field.
- Not a tile-by-tile builder and not a SimCity grid. Buildings **snap
  in whole** on marked plots when you pay the recipe. You also
  **repair** pieces that are already in the world.
- Not a puzzle game. Tasks should be obvious and gentle: pick up, carry,
  spend, repair. No lock-patterns or riddles.
- Not a combat game. A pest you can shoo is allowed later. A sword fight
  is not. Do not add HP, aggro, or "defeat."
- Not turn-based unless the owner later says so.

---

## Inspirations — what we take, what we leave

Ideas must cite one of these. "It would be cool if…" is not a citation.

Look references stay about **the picture**. Gameplay is **restore a
village** (see below). Do not import Earthbound's battles or Harvest
Moon's full farm just because they are listed here.

### Earthbound (primary look + charm)

**Take:** slightly awkward cute sprites; simple, readable towns; odd
humour; characters that look like people you might bump into, not
warriors. The feeling of walking around and smiling at the world.

**Leave:** a huge cross-country map, PSI combat, the 1990s America
setting, long story dungeons. "Large world" here means *a town that
feels like it has life*, not a continent.

### Harvest Moon, SNES (primary look + warmth)

**Take:** chunky 16-bit tiles; cozy farm/town/field colours; houses and
paths that read at a glance; a world that looks tended and friendly.

**Leave:** seasons-as-the-whole-game, shipping boxes, marriage, energy
bars, a big crop grid. A *single* obvious chore is welcome. A daily
farming checklist is not.

### Stardew Valley (warmth only)

**Take:** the *feeling* of a pretty, gentle place you want to stand in.

**Leave:** the pixel density, the UI chrome, the full farm sim. Do not
draw or placeholder at Stardew's level of detail.

### Chrono Trigger / Secret of Mana (what we are not aiming at)

**Take:** nothing as a default. They were an early "16-bit quality"
reference. The owner now finds them a bit *too* high-craft for this
game.

**Leave:** ATB, parties, world maps, lush battle sprites. If a proposed
sprite or scene would look at home in Chrono Trigger and out of place
in Earthbound, it is too fancy.

### The Legend of Zelda (camera only)

**Take:** top-down (3/4) walking; a single screen you can read at once;
walking into solid walls.

**Leave:** the sword, the dungeon loop, the silent epic hero. Tool-gated
shortcuts (axe → fallen tree) may show up later as *how the map opens*,
not as Zelda dungeons.

### Goblin Sword / Kingdom Rush (pacing only)

**Take:** a sitting you can finish on a bus.

**Leave:** slash combat, towers, side-scrolling.

### Tiny Island Survival (phone gather loop only)

**Take:** short sittings; walk out, tap a node, come back with a handful
of stuff; cute pixels; a woods that is *close*.

**Leave:** HP, weapons, armor upgrades, ads, "go deeper" as a combat
climb, shipwreck-survival tone. We tried the fights-on-the-side idea
and parked it. Gather is peaceful unless the owner later says otherwise.

---

## Setting and tone

- **World:** a small classic-fantasy **village** plus a **short woods**
  you walk into (its own screen). Cute, not epic. No named land.
- **Who's there:** a real village that's too quiet — a couple of people
  with one line each, empty cottages waiting, things to repair. Not a
  deserted island, not a crowded HM town.
- **The hero:** unnamed. A person who lives here. No backstory without
  asking.
- **Other beings:** villagers and maybe a chicken. Nothing to fight in
  the next milestones.

---

## How a sitting works (the loop)

1. **Start in the village.** See a broken thing and/or an empty marked
   plot (a rectangle on the ground that wants a recipe).
2. **Walk into the woods screen.** It must be close — a short path, a
   few nodes — so a 2–5 minute sitting can include the trip *and* the
   spend. Not a dungeon. Not Tiny Island's "deeper forest."
3. **Tap a node with the current tool.** First tool is an **axe**.
   Walk up, use it once or twice, get a few **wood**. The tree is gone
   (or a stump; it may come back later). No durability, no tool XP.
4. **Stone** is the other starting material. Until a pickaxe exists,
   stone is **loose rocks you pick up by hand**, not mined veins.
   Pickaxe and shovel unlock later when a recipe needs them. Do not add
   metal yet.
5. **Walk home.** Inventory is tiny: wood and stone counts, that's it.
6. **Spend the pile** on one of two things (both are allowed):
   - **Repair** a pre-placed broken object (gap in a fence, dry well).
   - **Recipe snap:** pay the cost at a **marked plot**; a whole
     pre-drawn building or fence appears. You do not place tiles.
7. **See the change.** Then stop. Ideal sitting: a few chops + one
   fence or one plot. Gather-only or build-only sittings are OK if the
   player chooses, but the *design* should make both fit in one burst.

Crafting is "pay the recipe." No tech tree, no workbench skill, no
five kinds of planks.

### Tools (do not invent more)

| Now | Later (ask first) |
|---|---|
| Hands (pick up rocks, interact) | Pickaxe (stone nodes) |
| Axe (trees → wood) | Shovel (dirt / clay / planting, if ever) |

The second on-screen button is **use tool / pick up / spend on nearby
plot or repair** — never attack.

### Combat

**Out of the next milestones.** Play the gather/build loop first. If
the woods feel too safe later, the owner may add a nuisance. Do not
add HP, weapons, or Tiny Island fights in the meantime.

### Talking

A couple of villagers with one line each ("The fence used to hold.")
plus signs. No quest log. No friendship meter.

---

## Look (placeholder era)

Until real pixel art exists, every character and prop is a `ColorRect`.
New work should use this **cozy / cute** table, not the old sword-room
primaries (hero-blue / goblin-red / gold blade).

Think Harvest Moon dirt paths and Earthbound skin-and-sweater colours:
warm, a bit dusty, not neon.

| Thing | Hex | Why |
|---|---|---|
| Grass / fields | `#7cb86a` | softer meadow, less "SNES action stage" |
| Path / dirt | `#c4a574` | Harvest Moon lane |
| Cottage / wood | `#8b5e3c` | house walls, fences |
| Stone / well | `#7a7568` | muted, not dungeon-grey |
| Player | `#e8b89a` | warm skin-tone block; sweater can be `#6a9ec7` (soft, not hero-cape) |
| Accent / tool | `#e0c36a` | straw-gold if we need a held item — **not** a sword |
| Villager / friend | `#d67a7a` | rosy, friendly, not "enemy red" |
| Sky / HUD text | `#f3ead4` | cream, never pure white |

Nearest-neighbour scaling. Chunky rectangles. No outlines required. No
invented texture paths.

The current Godot room (`game/scripts/palette.gd` and the sword/goblin
scene) is **legacy**. Do not treat those colours or that goblin as the
look of the game. Update `Palette` when the village milestone lands.

---

## Platforms and controls

- **Primary:** iPhone. Landscape, either way up.
- **Desktop:** WASD to walk, for us, not for players.
- Gameplay reads `InputSource`, never `Input`.
- On-screen stick stays. Second button: **use tool / pick up / pay
  recipe on the nearby plot or repair.** Not attack.

---

## What exists in the repo today

A top-down room with walls, a walking character, a sword swing, and a
goblin. That was a **movement and touch-control test**, built before
this look-and-feel pass.

It is **not** the product. Do not add more combat, loot, or dungeon
dressing to it. Do not write tasks that "finish the Zelda slice."

## Next playable (Milestone 2) — village, woods, axe, one spend

Two screens: **village** and a **tiny woods**. One tool: **axe**.
Materials: **wood** from trees, **stone** from ground rocks. One
visible spend that uses wood.

Done when you can:

1. Walk the village (cozy palette, cottages, a couple of one-line people
   or signs, empty plots marked)
2. Enter a woods screen and come back (a short path, not a maze)
3. Chop 2–3 trees with the axe; wood is counted
4. Pick up a couple of stones by hand (even if the first recipe is
   wood-only — so both materials exist)
5. Spend wood on **one** of these — **ask the owner which**, do not pick:
   - repair a broken fence already in the village, or
   - snap a short fence onto a marked plot
6. See the result and still be under ~five minutes for the full trip

**Not** in this milestone: pickaxe, shovel, metal, HP, enemies, a
build menu with many recipes, tile placement, a third screen.

## Explicitly out of scope until the owner says yes

- Sword combat, health bars, Tiny Island-style woods fights, game over
- Tile-by-tile building, a full farm grid, a recipe book with many items
- Metal, pickaxe, shovel (until a recipe needs them and the owner agrees)
- Puzzle minigames
- A third screen or a world map
- Dialogue trees, NPC schedules, friendship meters
- Tool durability and XP
- Naming the hero or the land
- Pixel-art sprites, sound, music
- Chrono Trigger–quality animation
- Online anything

---

## Open questions (do not resolve these yourself)

- **First spend: repair a fence already there, or snap a fence on a
  plot?** (Same look; different code. Ask.)
- When does the first *house* recipe appear (more wood, maybe stone)?
- When does the pickaxe appear?
- Do chopped trees respawn, and how fast?
- Combat: still parked. Do not "just add a slime."
- The hero's name and the land's name.

---


## How agents use this file

- Planning a feature: quote the pillar or inspiration it serves.
- A colour, name, mechanic, or scope bump that is not here: `ask_human`.
- The owner contradicts this file: ask before following either, then they
  will update the bible.
- Technical choices (node types, file layout, test shape) you may make.
  Product and feel choices you may not.
- If a task still says "sword" or "goblin," treat that as stale. Ask
  instead of implementing it.
