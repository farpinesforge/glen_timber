# Game bible

This is the source of creative truth. Every agent reads it on every run.

**If a decision is not in this file, do not invent it. Ask the owner.**
Use `ask_human`. Guessing is how the studio drifts.

You may propose a bible edit, but you may not write this file yourself.
The owner edits it, or answers a question that they then copy in.

Last updated: 2026-09-25

---

## One-sentence pitch

A cute, cozy 16-bit fantasy village you wander in short phone sittings —
Earthbound-charming people in a Harvest-Moon-warm town and woods. What you
*do* there besides walk is still open. It is not a Zelda sword game.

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
5. **Soft action, not hero-slash.** If something happens in real time, it
   is a tool, an item, a bump, or running away — not a sword swing. Do not
   invent the specific verb; ask.
6. **Story as a reason to return, not a system.** One sentence of setup is
   enough for now. No dialogue trees or cutscenes until the owner says yes.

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
- Not a farming sim unless the owner later says the loop is tending.
  We borrowed Harvest Moon's *look*, not its chores — yet.
- Not turn-based unless the owner later says so.

---

## Inspirations — what we take, what we leave

Ideas must cite one of these. "It would be cool if…" is not a citation.

The owner said these names are about **the picture**, not a promise to
copy the gameplay. Do not import Earthbound's battle system or Harvest
Moon's farming just because they are listed here.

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

**Leave:** seasons-as-the-whole-game, shipping boxes, marriage, the
daily chore checklist — unless the owner later chooses "tending" as
the loop.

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

**Leave:** the sword, the dungeon loop, the silent epic hero, item-gated
overworlds as the product identity.

### Goblin Sword / Kingdom Rush (pacing only)

**Take:** a sitting you can finish on a bus.

**Leave:** slash combat, towers, side-scrolling.

---

## Setting and tone

- **World:** a small classic-fantasy **village** and the woods beside it.
  Cute, not epic. Cottages, a path, trees, maybe a fence. No named land.
  Do not invent a cosmology.
- **Tone:** warm, charming, a little funny. Earthbound-odd is welcome;
  grim is not.
- **The hero:** unnamed. Not "an adventurer in a hero cloak" as the
  identity. A regular-looking person who belongs in a village. Do not
  name them or write a backstory without asking.
- **Other beings:** if something moves besides the player in the *next*
  playable, prefer a villager, a chicken, or a harmless critter over a
  goblin you are meant to slay. Ask before adding a hostile enemy.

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
- On-screen stick stays. An extra face button is allowed only if we have
  a locked verb (talk, use tool, pick up). Do not assume that button is
  "attack."

---

## What exists in the repo today

A top-down room with walls, a walking character, a sword swing, and a
goblin. That was a **movement and touch-control test**, built before
this look-and-feel pass.

It is **not** the product. Do not add more combat, loot, or dungeon
dressing to it. Do not write tasks that "finish the Zelda slice."

## Next playable (Milestone 2) — rebuild soon

Replace the test room with a **village square** (or the path at the
edge of town) that matches this bible.

Done when you can:

1. Walk in eight directions and hit solid cottage/fence/tree blocks
2. See the cozy palette (fields, path, wood) instead of the old
   action-stage colours
3. Use the on-screen stick (and keyboard) to walk
4. Be in a place that reads as "cute village," not "arena"
5. Finish a wander in well under five minutes

**Not** required for this milestone (ask if someone wants to add them):

- A sword, an attack button, a goblin, or any kill loop
- A chosen "job" (farming, talking, questing)
- Dialogue systems
- A second screen or a door that goes somewhere meaningful

After the owner walks the village, we pick the first real verb.

## Explicitly out of scope until the owner says yes

- Sword combat, health bars, "defeat the enemy"
- A second map, a dungeon, or a world map
- Farming, inventory, shops, stats, loot
- Dialogue trees, NPCs with written lines, a plot
- Naming the hero or the land
- Pixel-art sprites, sound, music
- Chrono Trigger–quality animation
- Online anything

---

## Open questions (do not resolve these yourself)

- **What is a sitting *for*?** The owner knows the feeling, not the
  activity yet. Do not pick farming, talking, or adventuring as the loop.
- **What is the first soft-action verb?** Tool, item, bump, pick-up, or
  run-away — not a sword. Ask before implementing one.
- Stages you pick vs one connected village-and-woods?
- How story shows up later without becoming a writing project?
- Whether anything is ever hostile?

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
