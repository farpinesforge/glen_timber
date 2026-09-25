# Game bible

This is the source of creative truth. Every agent reads it on every run.

**If a decision is not in this file, do not invent it. Ask the owner.**
Use `ask_human`. Guessing is how the studio drifts.

You may propose a bible edit, but you may not write this file yourself.
The owner edits it, or answers a question that they then copy in.

Last updated: 2026-09-25 (carpenter pass)

---

## One-sentence pitch

You are the village carpenter. In a few minutes you walk to a short
woods, chop a log with an axe, saw it into lumber at the sawhorse,
and hammer it (plus a nail or two) into a repair or a marked plot.
Old tools, Harvest Moon warmth, no fights, no metallurgy. It is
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
5. **You are the carpenter.** You live here. People need fences, shops,
   and cottages fixed or raised. You are not a blacksmith, not a farmer,
   not a city-planner, not a dungeon hero.
6. **One wood chain, then stop adding steps.** Chop → saw at the
   sawhorse → hammer. Nails come from a pouch you already have. Ideal
   sitting: a few chops, one saw, a few hammer taps, *see* the thing.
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

Look references stay about **the picture**. Gameplay is **village
carpenter** (see below). Do not import Earthbound's battles or Harvest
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

- **World:** a classic-fantasy **village larger than the phone** (camera
  follows you; first map is 3×2 screens, 1920×720) plus a **short woods**
  that stays **one screen**. Cute, not epic. No named land.
- **Who's there:** a real village that's too quiet — a couple of people
  with one line each, empty cottages waiting, things to repair. Not a
  deserted island, not a crowded HM town.
- **The hero:** unnamed **carpenter**. Lives here. No backstory without
  asking.
- **Other beings:** villagers and maybe a chicken. Nothing to fight in
  the next milestones.

---

## How a sitting works (the loop)

You carry three old tools and switch which one is active. They do not
wear out. There is no tool XP.

1. **Village (scrolls).** Walk until you see a broken thing and/or a
   marked plot. You have a
   **pouch of nails** (a number). Nobody smelts anything.
2. **Woods (short).** Active tool = **axe**. Two taps on a tree → **logs**.
   Tree becomes a stump (respawn later, rules not picked).
3. **Sawhorse in the village.** Active tool = **saw**. The saw *only
   works here* — not out in the woods. Tap: **log → lumber**.
4. **Plot or repair.** Active tool = **hammer**. Two to four taps (a
   tiny build beat, not a minigame). Spend **lumber + nails**. Then
   either the broken thing looks fixed, or a whole pre-drawn piece
   **snaps** onto the plot.
5. **Stop.** You can see the change. Under five minutes if the woods
   stay tiny.

**Stone** can sit on the ground as pick-up rocks for later recipes
(a well, a step). It is not a second career. No pickaxe, no metal,
no making nails. Ever-as-core: metal is not a loop. A single later
"iron fitting" would need the owner to say yes.

Counts only: `logs`, `lumber`, `nails`, maybe `stone`. No oak vs pine.
No plank types.

### Tools (do not invent more)

| Tool | Where it works | What it does |
|---|---|---|
| Axe | Woods, on a tree | Tree → logs |
| Saw | Village sawhorse only | Log → lumber |
| Hammer | Plot or broken thing | Spend lumber + nails; 2–4 taps; snap/repair |
| Hands | Rocks, signs, doors | Pick up / read |

A shop that *sells more nails* can wait. The first pouch is enough.

### Combat

Parked. Play carpenter first.

### Talking

A couple of one-line villagers plus signs. They can mention the fence
or the carpenter. No quest log.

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
- Stick to walk. Face button uses the **active tool** (or pick up).
  A small control cycles axe / saw / hammer. Not an attack button.

---

## What exists in the repo today

A top-down room with walls, a walking character, a sword swing, and a
goblin. That was a **movement and touch-control test**, built before
this look-and-feel pass.

It is **not** the product. Do not add more combat, loot, or dungeon
dressing to it. Do not write tasks that "finish the Zelda slice."

## Next playable (Milestone 2) — carpenter's first fence

Village + tiny woods + sawhorse + three tools + one wood spend.

Done when you can:

1. Walk the village (cozy palette, sawhorse, a couple of one-liners)
2. Switch between axe, saw, and hammer
3. Enter the woods, chop 2–3 trees into **logs**, walk back
4. Saw those logs into **lumber** at the sawhorse
5. Hammer **lumber + nails** into **one** first spend — **ask which**:
   repair a standing broken fence, or snap a fence onto a marked plot
6. See 2–4 hammer taps, then the fence whole
7. Fit the trip in about five minutes

**Not** in this milestone: pickaxe, metal, buying nails, a house
recipe, HP, enemies, extra plank types, tile building.

## Explicitly out of scope until the owner says yes

- Sword combat, HP, Tiny Island woods fights
- Smelting, making nails, metal as a career, pickaxe (until asked)
- Tile building, many recipes, oak vs pine, tool durability / XP
- Hammer minigames (2–4 taps is the ceiling)
- Puzzle locks, quest logs, a third screen
- Naming the hero or the land
- Pixel-art sprites, sound, music
- Chrono Trigger–quality animation
- Online anything

---

## Open questions (do not resolve these yourself)

- **First fence: repair vs snap-on-plot?**
- Tree respawn rate
- When a shop sells extra nails
- When the first **house** recipe appears
- Names
- Combat: still parked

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
