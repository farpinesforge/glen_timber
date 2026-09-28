# Game bible

This is the source of creative truth. Every agent reads it on every run.

**If a decision is not in this file, do not invent it. Ask the owner.**
Use `ask_human`. Guessing is how the studio drifts.

You may propose a bible edit. You may not write this file. The owner edits
it, or explicitly asks Cursor to. Studio agents never write it.

Last updated: 2026-09-28 (restoration and exploration pass)

---

## One-sentence pitch

You make a home in a quiet, beautiful corner of a warm fantasy countryside.
Explore compact nearby places, gather simple materials, repair and build what
has been neglected, and gradually bring life back to the region. Each meaningful
improvement should reveal something new: a path, a place, a villager, a shop,
an ability, or a possibility. It is not a Zelda sword game.

## North-star fantasy

This game is an **escape to a warm and simple fantasy world** of forests,
fields, countryside, paths, cottages, and small villages. The player should
want to spend time there even when they are not chasing an objective.

The deeper satisfaction is **making that world better and more alive**.
The player starts in a place that feels pleasantly too quiet. Over time, the
same world becomes prettier, busier, more useful, and more connected because of
what the player has restored, built, and unlocked.

The player is **not defined by a single profession**. "Carpenter" was an early
version of the premise. Carpentry, gathering, repair, and helping people may
all serve the larger fantasy. The player is not required to remain a job-sim
carpenter.

A useful shorthand is: **homesteader at heart, traveler in progression.**

Home is emotionally important. Exploration supplies novelty. What you discover
away from home should eventually feed back into making home and the surrounding
region better.

Farming is not part of that sentence. How much farming exists, if any, is an
open question. Do not add a field, garden, crop, or farmer.

---

## Pillars

1. **A beautiful place to escape to.** Warm forests, fields, paths, cottages,
   rivers, hills, and villages matter as much as mechanics. Protect the feeling
   of "I like being here."
2. **Build to explore; explore to build.** Building and exploration are not
   separate games. Improvements open routes and possibilities. Exploration
   reveals people, materials, problems, and opportunities that feed back into
   the home region.
3. **Visible change is the reward.** Whenever possible, progress should alter
   the world itself: a bridge stands, a cottage is occupied, a shop opens, a
   path clears, lights appear in windows, or people begin using a place.
4. **Unlocks create anticipation.** The player should often think, "Now I can
   finally go there," "Now I can build that," or "I wonder who moves in next."
   New areas, people, shops, abilities, and building possibilities are stronger
   rewards than numbers going up by themselves.
5. **One home, widening world.** The game has one emotionally important home
   area plus compact surrounding regions that open over time. Do not turn this
   into a huge open world.
6. **People make progress feel alive.** New villagers are meaningful rewards,
   not anonymous population units. Improving the region should make it a place
   people want to live in or return to.
7. **Simple actions, meaningful outcomes.** Individual interactions should be
   obvious and easy: walk, gather, carry, repair, build, talk, open a path.
   Complexity should come from what these actions unlock, not from long crafting
   chains or difficult controls.
8. **Short satisfaction, long progression.** A small objective can finish in a
   few minutes. Larger restoration goals may span several sessions. The game
   should support long-term play without requiring long individual sittings.
9. **Peaceful, not empty.** Traditional combat is not part of the core game.
   Interest comes from discovery, restoration, people, world change, light
   environmental problems, and anticipation of what opens next.
10. **Charm over grit.** Cute, warm, slightly odd, readable, and human. Never
    grim, never bombastic, never a chosen-one power fantasy.
11. **No fail spiral.** The player should not permanently ruin the region.
    Friction can slow progress or create choices, but the overall direction is
    forward.
12. **Scope discipline is part of the design.** Prefer a small number of
    meaningful systems that combine well over many shallow systems added because
    other life sims have them.

These pillars describe the game. They are not a backlog. Do not turn a pillar
into a task. Plan only a next step the owner has actually chosen.

---

## The long-term goal

The long-term fantasy is **bringing life back to a quiet corner of the world**.

This is not a population-management objective. Do not frame it as "reach 50
villagers" or "raise happiness to 90%." The player should feel the change
directly in the world.

A successful late-game area might contain restored homes, people walking routes
that used to be quiet, active shops where boarded-up buildings once stood,
repaired paths and public spaces, countryside that was unreachable earlier, and
a home area that still feels cozy but clearly more alive than at the start.

There may eventually be a final major restoration or narrative endpoint. The
exact ending is **not yet decided**.

---

## Core progression

The preferred macro-loop is:

**Explore → discover a need or opportunity → gather, solve, or restore → the
world changes → something new unlocks → explore again → return home and see
the region grow.**

Not every session needs every step. The best unlocks create a small cascade
rather than only paying currency.

### Examples — shape only, not promises

These show the intended shape of progression. Do not implement one unless the
owner selects it.

- Repair a bridge, and the valley beyond becomes reachable.
- Restore an old inn, and travelers begin to appear.
- Fix a mill, and it becomes visually active.
- Restore an empty cottage, and a specific villager moves in.
- Clear an old trail, and a compact new area opens.
- Rebuild a dock, and a compact new destination becomes reachable.

The important part is **cause and visible effect**. A repair should matter in
the world, not merely check a box.

---

## World structure and exploration

- **Home anchor:** the current village is the emotional center. The player
  returns to it and watches it change. The painted map is
  `assets/backgrounds/village_v1.png` (1024×384). The design view is 640×360.
  The camera follows the player. Do not resize this map, add an edge, or invent
  a new region until the owner names the edge and the size.
- **Widening countryside:** compact surrounding regions unlock gradually. A
  forest, meadow, river, foothill, lakeside, or another tiny settlement are
  compatible kinds of place. They are not an approved list.
- **Not open world:** new areas should be small, authored, readable, and useful.
  A region can be one screen or a compact cluster. Prefer a few distinctive
  places over a large map of repeated content.
- **A new area can be small.** One beautiful environment, one notable problem,
  one useful unlock, and one memorable person can be enough. Do not invent
  dozens of mechanics to justify a place.
- **Travel should have a purpose:** a route, resource, person, view, building
  opportunity, or restoration target worth returning for.
- **Return home matters.** Discoveries away from home should often change what
  is possible at home. The game is not a sequence of disposable levels.

The exact number of regions, and the final balance of home-building to
exploration, are **not yet fixed**.

A northern extension of the village, including a farmer-home marker, was an
experiment. It is not a decided region. Do not plan from it.

---

## Building and restoration

Building is a central satisfaction. This is **not a freeform city builder**.

Default direction:

- repair things already present in the world
- complete obvious construction sites or marked opportunities
- place substantial objects and buildings as whole authored pieces, not
  tile-by-tile construction
- let the finished object change the picture and, when appropriate, the gameplay

The player should be able to look at something and remember that it is there
because they fixed or built it.

Do not add dense construction UI, zoning, road grids, worker assignment,
population optimization, or SimCity-style management unless the owner changes
this direction.

Decoration and customization may exist later. Their scope is still open. They
must support the authored warm look rather than turn the game into an
unbounded editor.

---

## Villagers and a living town

Villagers are a **major long-term reward**.

The region begins pleasantly too quiet: room for people, empty or inactive
buildings, and places that are not yet in use. As the player improves the area,
specific people can arrive, return, visit, or decide to stay.

Principles:

- Prefer **handcrafted individuals** over anonymous population counts.
- An arrival should feel like an event, even if it is presented very simply.
- Whenever possible, a villager is both an emotional reward and a gameplay
  unlock: a shop, a restored building, a new kind of task, a route, or a busier
  street. Those unlocks are the long-term shape. They are not approved content
  until the owner picks one.
- The player is making a place worth living in, not managing citizens as units.
- Do not add population-capacity math, happiness dashboards, worker allocation,
  or demographic simulation.
- Dialogue stays concise and charming. Deep friendship meters, romance,
  schedules, marriage, and elaborate social simulation are **not approved**.

**What may be built now:** at most a couple of villagers in the home area, one
line each. Ask the owner who they are and what they say before adding anyone.
Do not invent a neighbor, a name, or a line. No shop, no arrival event, and no
new service until the owner asks for that specific person.

---

## Peaceful obstacles, not combat

Traditional combat is **not part of the core game**.

Do not add swords or dedicated weapons, attack combos, HP, armor, damage
builds, aggro, enemy-kill objectives, loot from defeated creatures, bosses, or
dungeon-clear loops.

The world may still contain friction. Prefer environmental or non-lethal
obstacles. A fallen tree, a broken bridge, debris, or a blocked path are
examples of the right *kind* of problem. Do not build one unless the owner
selects it.

Non-lethal creatures and pests are an open question. Do not add them, and do
not add a way to fight them, until the owner decides.

If the game ever needs more action, try traversal, tool use, timing, or
non-lethal creature interaction before proposing combat.

---

## Problem-solving and tasks

The game may include light problem-solving. It is **not a puzzle game**.

Good problems are easy to understand: a bridge is broken, a cottage is empty
and damaged, a path is blocked, a place would be fit for someone if it were
repaired. Those are examples of clarity, not a list of approved tasks.

Avoid riddles, lock-pattern puzzles, obscure logic, pixel hunts, and solutions
that require a guide. The challenge is making progress through the world, not
proving cleverness.

---

## Resources, tools, and crafting

Keep the resource economy **small and legible**.

An early prototype loop was: tree → logs → lumber → hammer into a repair.
That is a useful example of the right *complexity*. It does not define the
player's profession, and it is not automatically the next task.

Principles:

- prefer a few broad materials over many nearly identical variants
- avoid long production chains
- no metallurgy career, smelting tree, or dozens of crafting stations
- tools are for interacting with and improving the world, not for combat
- gathering should feed a visible purpose relatively quickly
- a new material matters when it creates a new possibility, not a larger inventory
- tools do not wear out, and there is no tool XP, unless the owner later says so

Exact materials, tools, processing stations, and side activities are **open**.
Ask before adding a tool, a resource, a station, or a repair. Do not choose the
axe, the saw, the hammer, or a different action on the owner's behalf.

---

## How a short sitting should feel

A short session should usually produce at least one satisfying beat:

1. **See a clear opportunity.** A repair, route, person, building, resource, or
   next unlock is understandable.
2. **Do a small amount of useful activity.** Walk, explore, gather, carry, talk,
   or interact.
3. **Make or advance a change.** Repair something, contribute to a larger
   project, unlock a route, activate a place, or prepare for an arrival.
4. **Receive visible feedback.** The world looks or behaves differently, or a
   clearly anticipated next possibility opens.

A micro-objective should often fit in roughly **2–5 minutes**. Larger goals may
span several such sittings. Do not require a long session in order to feel that
something was accomplished.

---

## What this game is not

- Not a Zelda clone. No sword, dungeon-clear loop, chosen hero, or combat-first
  identity.
- Not a side-scroller.
- Not a grim souls-like or an open-world epic.
- Not a high-craft Chrono Trigger / Secret of Mana sprite showcase. Those are
  too polished for this project's intended charm and production scale.
- Not Stardew's resolution or full feature set. Stardew is a modern, finer-pixel
  cousin whose warmth we like. We are not cloning its farm, romance, mines,
  schedules, or giant item catalog.
- Not a full farming sim. Do not add a garden, field, crop, or farmer until the
  owner explicitly asks.
- Not a job simulator about being a carpenter. Carpentry can be one activity
  inside the larger restoration fantasy.
- Not a tile-by-tile city builder or a SimCity grid.
- Not a population-management game.
- Not a puzzle game.
- Not a combat game.
- Not a survival game. No hunger, harsh death loop, or hostile "go deeper"
  wilderness progression.
- Not a giant procedural content treadmill.
- Not a live-service game built around artificial waiting or frustration.

---

## Inspirations — what we take, what we leave

Ideas should cite one of these references or a pillar in this bible. "It would
be cool if…" is not enough reason to add scope.

Look references stay primarily about **picture, tone, and pacing**. Do not
import a reference game's entire feature set because it appears here.

### Earthbound (primary look + charm)

**Take:** slightly awkward cute sprites; simple, readable towns; odd humour;
characters that look like neighbors rather than warriors; the feeling of walking
around and smiling at the world.

**Leave:** a huge cross-country map, PSI combat, the 1990s America setting, long
story dungeons. "A wider world" here means a handful of compact places that feel
connected, not a continent.

### Harvest Moon, SNES (primary look + warmth)

**Take:** chunky 16-bit tiles; cozy farm/town/field colours; houses and paths that
read at a glance; a world that looks tended and friendly; the pleasure of making
a place nicer.

**Leave:** seasons-as-the-whole-game, shipping boxes, marriage, energy bars, a
big crop grid, and a daily farming checklist unless the owner later chooses
specific pieces.

### Stardew Valley (warmth only)

**Take:** the feeling of a pretty, gentle place you want to stand in; the pleasure
of seeing a home area become more useful and alive.

**Leave:** the pixel density, UI chrome, giant item catalog, mines and combat,
full farm sim, and social-schedule complexity.

### Chrono Trigger / Secret of Mana (what we are not aiming at)

**Take:** nothing as a default. They were an early "16-bit quality" reference.
The owner finds them too high-craft for this game.

**Leave:** ATB, parties, world maps, lush battle sprites. If a proposed sprite or
scene would look at home in Chrono Trigger and out of place in Earthbound, it is
too fancy.

### The Legend of Zelda (camera and readable world interaction only)

**Take:** top-down (3/4) walking; readable compact spaces; solid walls; simple
world interactions; the pleasure of seeing an unreachable place and later
opening the route.

**Leave:** the sword, dungeons, bosses, combat loop, heart HUD, silent epic hero.
A repaired bridge or cleared path can gate exploration without becoming a Zelda
dungeon. Do not build that gate until the owner selects it.

### Goblin Sword / Kingdom Rush (pacing only)

**Take:** a sitting you can finish on a bus.

**Leave:** slash combat, towers, side-scrolling.

### Tiny Island Survival (phone gather loop only)

**Take:** short sittings; walk out, interact with a simple resource, return with
a useful handful; cute pixels; destinations that are close enough to feel
comfortable on a phone.

**Leave:** HP, weapons, armor upgrades, ads as the design center, "go deeper" as a
combat climb, shipwreck-survival tone.

---

## Setting and tone

- **World:** a small classic-fantasy countryside. The home area is the current
  village. Compact surrounding places may open later. Cute, grounded, and
  beautiful rather than epic. No named land yet.
- **Starting feeling:** real and inhabited, but noticeably too quiet. Some empty
  or inactive buildings, broken connections, and room for life to return. Not a
  deserted island and not a bustling finished town.
- **Player:** unnamed. No fixed profession. Ordinary and grounded. No chosen-one
  backstory unless the owner decides otherwise. The existing idle sheet stays;
  do not redraw it.
- **People:** none yet. A couple of one-line villagers in the home area are
  allowed after the owner names them. Further arrivals are a later reward.
- **Fantasy level:** classic-fantasy countryside is approved. Exact magic,
  creatures, lore, kingdoms, and supernatural rules are still open.
- **Threat level:** peaceful. The world can have obstacles and mystery without
  villains or violence.

The reason this region became quiet is **not yet decided**. Do not invent plague,
war, curse, evil king, disaster, or any other backstory.

---

## Look

The look remains **cute, chunky, warm 16-bit SNES**, primarily inspired by
Earthbound and Harvest Moon SNES.

Until real pixel art exists, characters and props are `ColorRect`s, plus the
owner-supplied player sheet. Do not invent texture paths. Do not draw new
sprites.

Think Harvest Moon dirt paths and Earthbound skin-and-sweater colours: warm, a
bit dusty, not neon. Forests, fields, villages, rivers, bridges, cottages, and
roads should feel pleasant to revisit.

| Thing | Hex | Why |
|---|---|---|
| Grass / fields | `#7cb86a` | softer meadow, less "SNES action stage" |
| Path / dirt | `#c4a574` | Harvest Moon lane |
| Cottage / wood | `#8b5e3c` | house walls, fences, timber |
| Stone / well | `#7a7568` | muted, not dungeon-grey |
| Player skin | `#e8b89a` | warm ordinary person |
| Player cloth | `#6a9ec7` | soft blue, not hero-cape blue |
| Accent / tool | `#e0c36a` | straw-gold / old tool accent, never a sword |
| Villager / friend | `#d67a7a` | rosy, friendly, not "enemy red" |
| Sky / HUD text | `#f3ead4` | cream, never pure white |

Nearest-neighbour scaling. Chunky rectangles. No gradients, glow, modern HD
pixel overdraw, or dramatic combat posing.

The player should read as an **ordinary resident**, not as a warrior and not
necessarily as a carpenter. The current sheet is
`assets/sprites/player_facing.png` (five 32×48 idle poses). Flip it for left.
Do not redraw or restyle it unless the owner supplies new frames.

The sword/goblin room is legacy. Do not treat its colours, combat, or enemies
as the product.

Village solids are the `CollisionTiles` 16×16 layer, painted by the owner, plus
map-edge walls. Do not infer collision from pixel colors. Do not invent a second
collision system.

A trigger the player must touch to change scene or area is **visible while
testing**. Give that `Area2D` a child `ColorRect` named `Visible`, the accent
colour `#e0c36a`, the same rectangle as its `CollisionShape2D`. It must be
easy to see in play and in the Godot editor. Do not hide it, and do not make
it transparent, unless the owner explicitly asks for that box to be
transparent. Walls, `CollisionTiles`, and other solids stay invisible.

---

## Platforms and controls

- **Primary:** iPhone, landscape, either way up.
- **Desktop:** WASD for development is fine.
- Gameplay reads `InputSource`, never `Input` directly.
- Controls stay very simple and comfortable on touch.
- There is **no attack button**.
- The interaction and tool-selection UI is **not yet decided**. Do not add a
  hotbar, a tool cycler, or extra action buttons until the owner chooses them.
- Context-sensitive interaction is compatible with the direction: near an
  obvious thing, the available action should be easy to understand. Do not build
  that UI until the owner asks.

---

## What exists in the repo today

The playable scene is `game/scenes/village.tscn`: a top-down village, a walking
player, and a following camera. That walk is the current game.

A separate room with a sword swing and a goblin was an early movement and
touch-control test. It is **not the product**. Do not add combat, loot, enemies,
or tasks that "finish the Zelda slice."

Carpenter-era ideas in old tasks or old docs are prototype history. Do not
continue them unless this file explicitly preserves them. A separate house
interior is not approved.

---

## Next step — not chosen yet

Do not write tasks for a feature this file has not chosen.

Before a plan adds any of the following, the Director asks the owner and waits:

- a change to the village map's size or edges
- a new place
- a tool, a resource, or a repair
- a villager, including their name and their line
- a shop, an arrival, or any other unlock

The owner names the thing. Agents do not pick a fence, a woods, a bridge, a
field, or a neighbor because it would fit the pillars.

---

## Commercial / monetization guardrails

The game should be able to support itself without turning the peaceful fantasy
into artificial frustration.

Do **not** design around energy systems that stop play and sell refills,
multi-hour construction timers whose purpose is to sell speed-ups, pay-to-skip
tedious gathering, intrusive ads as the core loop, or monetized failure.

Premium purchase, later region expansions, or cosmetics that preserve the
authored look are compatible directions to discuss later. They are not a decided
business model.

The exact monetization model is still open.

---

## Explicitly out of scope until the owner says yes

- Traditional combat, swords, HP, enemy-kill loops, bosses, loot-from-kills
- Dungeon design or Zelda-style combat progression
- Open-world scale, and any map resize the owner has not named
- A northern farm area, a farmer, or a farmer's home
- Population-management simulation
- Tile-by-tile city building, zoning, worker assignment
- Smelting or metallurgy as a career, giant crafting trees
- Dozens of resource variants, or plank and ore tiers
- Tool durability, tool XP, and repair chores for the tools themselves
- Farming, gardens, crops, and farming-sim systems
- Puzzle locks, riddles, obscure logic gates
- Deep friendship meters, romance, marriage, elaborate NPC schedules
- Naming the hero or the land
- A tragic or violent backstory for the quiet region
- A separate house-interior scene
- New pixel-art sprites, sound, and music
- Chrono Trigger–quality animation
- Online multiplayer or social systems
- Energy timers, pay-to-wait, or frustration-based monetization

---

## Open questions — do not resolve these yourself

Ask the owner when a feature depends on one of these. Do not pick an answer
and continue.

- Why did the region become quiet?
- Who is the player? New here, returning, or already part of the place?
- What is the first restoration, and what does the player see change?
- What is the first gather or tool action, if the next slice needs one?
- Which map edge should grow, if any, and by how much?
- How many surrounding regions are planned?
- What are the core resources and tools?
- How much farming, gardening, fishing, cooking, or other life-sim activity
  exists, if any?
- How much decoration or customization exists?
- Who are the first one-line villagers, and what do they say?
- How does a later villager qualify to arrive, and how is that arrival shown?
- How deep do relationships become beyond a short line and a useful presence?
- What is the first shop, service, or ability unlock?
- Is there day, night, weather, seasons, or other time passing?
- Is there an ending, and what is it?
- What is the monetization model?
- Are non-lethal creatures part of the game, and how are they handled?
- How magical is the setting?

---

## How agents use this file

- Planning a feature: quote the pillar, progression principle, or inspiration it
  serves. Then stop if the owner has not chosen the specific thing.
- Examples are not promises. A section that calls an idea an example is not
  permission to build it.
- A colour, name, mechanic, story fact, new system, or scope bump that is not
  here: `ask_human`.
- Prefer a change the player can see over a number going up.
- The owner contradicts this file: ask before following either, then the owner
  updates the bible or explicitly asks Cursor to.
- Technical choices (node types, file layout, test shape) may be made by agents.
  Product, feel, scope, story, and business-model choices may not.
- If a task still assumes "the player is the carpenter," treat that as stale
  unless the task says it is only reusing an old prototype the owner just chose.
- If a task still says "sword," "goblin," "combat room," "finish the Zelda
  slice," "farmer," or "northern farm," treat it as stale and ask instead of
  implementing it.
