# Game bible

This is the source of creative truth. Every agent reads it on every run.

**If a decision is not in this file, do not invent it. Ask the owner.**
Use `ask_human`. Guessing is how the studio drifts.

You may propose a bible edit. You may not write this file. The owner edits
it, or explicitly asks Cursor to. Studio agents never write it.

Last updated: 2026-11-16 (grass and dirt fills)

---

## Working title

**Oak Hamlet.** Tentative. This is the name of the game, including the window
title. It is not the name of the land, the village, or a sign. The region
stays unnamed. Do not letter this title onto the world.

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
open question. Do not add a field, a crop, or a farmer. The quiet screen
behind the chapel is not a crop garden.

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
5. **One home, widening world.** Leaf's house is the cabin. The village is the
   heart of the region he looks after. Compact surrounding places open over
   time. Do not turn this into a huge open world, and do not found a second town.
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

There is no XP bar and no coins in this early game. A tool changes what you
can do in the world. It does not gain power by being used.

### The early ladder — chosen

The workshop is the **cabin yard** (`game/scenes/cabin.tscn`), the one-screen
place reached from the upper-left exit of the forest. The forge and the saw
stay outdoors in that yard. The cabin interior is not part of this ladder.
Do not move the forge indoors, and do not remove the interior unless the
owner asks.

The village is where finished boards are spent. The walk is village, forest,
cabin. That is one trip out and one trip home, not a trip for every log. The
three small trees stand in the yard, or just outside it on the forest side of
that exit, so chopping and sawing happen in the same visit.

This is the first progression. Do not add a step, a material, or a station
that is not listed here. The wood hammer is found in the west cottage
before any repair. The first repair is the east cottage door in the
village. Do not put that repair in the cabin yard. The yard is the
workshop.

1. **Empty hands pick things up.** The player starts with no tools. In the
   cabin yard are a rusty axe, a cold forge, and, beside the forge, a few
   stones and one lump of old iron. Hands can carry those. Hands cannot cut
   a tree.
2. **The forge wakes up.** Standing at the forge with the stones and the old
   iron, the player restores the axe. The forge visibly changes. That is the
   first world change. Those scraps are not chopped, mined, or smelted, and
   the forge does not burn a fuel item.
3. **The restored axe cuts only small trees.** Three small trees stand in the
   cabin yard, or just outside it on the forest side of the cabin exit. Each
   is one log. They are enough for the first repair. They do not need to
   respawn for that repair. Do not turn the rest of the forest into resource
   nodes for this step, and do not put these three trees on the village painting.
4. **The sawhorse turns a log into boards.** The yard already has a sawhorse.
   That is the saw: a place, not a tool in the hands. It works once the player
   has a log. The sawmill and lumber pile already in the yard are part of the
   picture. They are not a second station and not a second recipe. One small log
   saws into 3 boards. One large log saws into 6 boards. A large log is not
   required for the first repair. One saw blade, found later, is fitted once.
   After that, a long trunk saws into one bridge timber. Do not add another
   saw rank.
5. **The wood hammer is in the west cottage.** It is on the desk. The west
   cottage is not Leaf's house, and the hammer is not his. Take it. It is
   not forged, and it is not hidden behind a repair. Until it is carried,
   every wood repair says it needs the wood hammer, even when the materials
   are already in hand. Chopping, the forge, and the saw do not need it, so
   boards can still be made. The hammer stays in hand. It does not wear out,
   and it does not become the stone hammer.
6. **Nine boards and the wood hammer fix the east cottage door.** The door
   is the gold marker already on the village painting, `HouseDoorEast`. It
   costs 9 boards, the whole yield of the three small trees. With the hammer
   and those boards, the player fixes it. The door then opens
   `house_east_interior`, one screen. The better piece of iron is on the
   floor there. No one moves in yet. Do not name that neighbor.
7. **The axe is improved once.** Bring that iron to the forge. The axe can
   then cut large trees, and it can still cut the small ones. Two large trees
   stand on a short spur of the forest path, between the walk to the cabin
   and the fork to the river. They block `clearing`, one quiet screen. The
   cabin, meadow, and glade paths stay open, and so does the walk up to the
   river. Each large log saws into 6 boards. The upgrade does not add a
   percentage. It changes which trees can fall. Do not turn the rest of the
   forest into resource nodes.
8. **Twelve boards and the wood hammer lay a walk in the clearing.** That is
   both large logs. The gap is the back of that quiet corner. Past it, on
   the ground, are one stack of building stone and two long trunks the last
   work left behind. The trunks are already felled. The axe does not cut them.
9. **The stone and the wood hammer open the center cottage.** The door is
   the gold marker `HouseDoorCenter` on the village painting. Boards cannot
   fix it. The clearing's stone can, and the wood hammer sets the door,
   because it is a door and not a masonry job. Inside is one screen and a
   saw blade on the table. The house is fit for someone. Nobody moves in
   until the owner names them and gives one line.
10. **The saw takes that blade once.** Bring it to the sawhorse. Ordinary logs
    still become boards. Each long trunk becomes one bridge timber. There is
    no saw level after this.
11. **The wood hammer and one timber shore the chapel door.** The glade
    itself stays open. The door's frame is rotten. Inside, kept dry, is a
    bundle of rough iron. The timber only fixes that frame.
12. **The forge makes two straps.** One button, once. The rough iron is
    spent. The axe does not change. This is not a tool rank. The forge does
    not make either hammer.
13. **The river bridge takes the wood hammer, the last timber, and both
    straps.** That is the whole crossing. Do not add a second payment for
    the same walk. From the first visit the gap says what it still needs.
    Until it is repaired, the channel blocks the lakeside. After it, the far
    bank opens. The first cabin there opens because he arrived.
14. **The wood hammer repairs the dock.** The planks are already on the
    lakeside. Putting them back costs no boards. A boat is already tied
    there. He does not build it. Stepping onto the repaired dock crosses
    the lake. The boat is a door, not a steered hull. Do not add a sail, a
    second boat, or nails.
15. **One island holds the stone hammer.** It is one screen. The stone
    hammer is already there, a finished tool, not a forge recipe. One stack
    of stone is with it. The wood hammer stays in hand. There is no hammer
    level.
16. **The stone hammer and that stone set the chapel wall.** Come back and
    set the cracked wall. That opens a short way out the back, onto one
    quiet garden. No one is there. Do not name anyone.
17. **The stone hammer sets the second lakeside cabin.** The stones are
    already in the wall. This job spends no stack of stone. The cabin opens
    empty. Nobody moves in until the owner names them and gives one line.
    Do not invent that name, that line, or a further repair.

A third axe rank waits until the owner names a tree the improved axe cannot
cut. Do not invent that tree, that region, or that rank.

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

- **Home anchor:** Leaf lives at the cabin. The village is the heart of the
  region, and the place he returns to when he wants to see it change. The
  painted map is `assets/backgrounds/village_v1.png` (1024×384). The design
  view is 640×360. The camera follows the player. Do not resize this map, add
  an edge, or invent a new region until the owner names the edge and the size.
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

The early economy is the ladder in **Core progression**. It is small on
purpose.

Materials in that ladder:

- **Stones and one lump of old iron**, picked up by hand beside the forge.
  They restore the rusty axe. They are not an ore vein.
- **Logs**, one per tree. A small tree's log saws into 3 boards. A large
  tree's log saws into 6 boards.
- **Boards**, made only at the sawhorse, one log at a time.
- **One stack of building stone**, found past the clearing walk. It opens
  the center cottage. It is not the stones that restore the axe.
- **One saw blade**, found in the center cottage. Fitted once.
- **Two long trunks**, already felled past the clearing walk. Each saws into
  one bridge timber after the blade is fitted.
- **One bundle of rough iron**, found in the chapel. The forge turns it into
  two straps, once. It does not change the axe.
- **One better piece of iron**, found only after the east cottage door
  opens the way. It improves the axe once. It is not smelted.
- **One more stack of building stone**, found on the island. It sets the
  chapel wall. It is the same kind of stone as the clearing stack.

No nails, ingots, fuel, coal, or a second crafting station. Stone stays
stone. Do not add a material because a building might someday need it.

Rules:

- The axe is found rusty, then restored, then improved once. Using it does
  not fill a bar. Each of those three states has its own picture. The
  improved picture is a broader head on the same axe, not a third axe.
  A small log, a large log, a long trunk, a timber, and a stack of boards
  each have their own picture, so the carry row can tell them apart.
- Tools do not wear out. There is no tool XP, no durability, and no
  blacksmith career. The forge restores the axe, improves it once, and
  later turns the chapel's rough iron into two straps. It does not gain
  more jobs than those.
- The sawhorse is the saw. It is a place, not a carried tool.
- The wood hammer is found in the west cottage. The stone hammer is found
  on the island. Both stay in hand. The wood hammer does not become the
  stone hammer. A wood job asks for the wood hammer. A stone job asks for
  the stone hammer. There is no hammer level, and the forge does not make
  either one. The one button still does the work.
- A new material earns a place only when it makes a new kind of project
  possible. Ask before adding one.
- Coins are not in this early game. A shop can be discussed when the owner
  asks for a shopkeeper. Do not add coins so the shop has something to do.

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
  too polished for this project's intended charm and production scale. A tree
  crown may use their clumped leaves. The game does not take their animation,
  parties, or battle craft.
- Not Stardew's resolution or full feature set. Stardew is a modern, finer-pixel
  cousin whose warmth we like. We are not cloning its farm, romance, mines,
  schedules, or giant item catalog.
- Not a full farming sim. Do not add a field, a crop, or a farmer until the
  owner explicitly asks. The quiet screen behind the chapel is not a field.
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

### Chrono Trigger / Secret of Mana (tree crowns)

**Take:** how their trees are built. A crown of a few round leaf clumps, a
lighter patch on the upper left of a clump, a darker underside, and a short
trunk. That is scenery. Earthbound and Harvest Moon still decide the people
and the towns.

**Leave:** ATB, parties, world maps, lush battle sprites, and animation that
needs a dozen unique frames. A person or a scene that would look at home in
Chrono Trigger and out of place in Earthbound is too fancy. A tree may use
those clumped crowns, and it still has to read in this palette at a glance.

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
comfortable on a phone. A tool tier that lets the player cut a tree they can
already see.

**Leave:** HP, weapons, armor, ads as the design center, "go deeper" as a
combat climb, shipwreck-survival tone, and a forge with many rungs for many
tools.

---

## Setting and tone

- **World:** a small classic-fantasy countryside. The home area is the current
  village. Compact surrounding places may open later. Cute, grounded, and
  beautiful rather than epic. No named land yet.
- **Starting feeling:** real and inhabited, but noticeably too quiet. Some empty
  or inactive buildings, broken connections, and room for life to return. Not a
  deserted island and not a bustling finished town.
- **Player:** Leaf. He is ordinary and grounded. He holds the cabin's keeper
  post, which is not a trade and not a royal office. No chosen-one errand.
  The existing idle sheet stays; do not redraw it.
- **People:** none yet. A couple of one-line villagers in the home area are
  allowed after the owner names them. Further arrivals are a later reward.
- **Fantasy level:** classic-fantasy countryside is approved. Exact magic,
  creatures, lore, kingdoms, and supernatural rules are still open.
- **Threat level:** peaceful. The world can have obstacles and mystery without
  villains or violence.

## Who Leaf is, and why the work exists

Leaf does not own the village. He is not its landlord, and he is not founding
it. The cottages and paths were already there. They went quiet because the
keeper's work stopped: repairs left unfinished, the axe left rusty, the forge
left cold. Do not add a plague, a war, a curse, a villain, a fire, or a
collapse underneath that. Do not name the previous keeper, and do not decide
what happened to them.

The cabin is the keeper's post for this corner. The house, the forge, and the
sawhorse go with the post. The post was empty, and Leaf took it. That is why
he is allowed to repair things that are not his house, and why those repairs
are his to do. He was not sent by a kingdom, and he did not buy the region.
He wanted a home here, and this is the home that was open: you live in the
cabin by keeping the corner fit for other people to use.

Each repair has a practical stake. A path no one can walk, a building no one
can occupy, a route that does not connect. When it works, someone can be there
who could not be there before. Leaf does the work so the region can hold
neighbors again, not so the view will be prettier. The prettier view is what
the work leaves behind.

What he gets is those neighbors. Specific people, later, because a place they
need is fit to use. He is not paid, ranked, or celebrated for it. Do not add
coins, rent, or a royal reward as his reason.

Do not move his home into the village. The west cottage is not his house. Do
not turn the cabin into a second village. Do not invent the first neighbor.
Ask the owner who that person is before anyone arrives.

---

## Look

The look remains **cute, chunky, warm 16-bit SNES**, primarily inspired by
Earthbound and Harvest Moon SNES. Tree crowns also take the clumped leaves
of Secret of Mana and Chrono Trigger, named above.

Trees are pictures in `assets/sprites/props/`: `tree_round.png` (the yard
tree), `tree_great.png` (the larger round tree), and `tree_pine.png`. A
felled tree leaves `stump_round.png` or `stump_great.png`. The trunk's foot
is the bottom of the file. Leaf stays in front of that trunk and can walk
behind the crown. Other things he can walk in front of and behind sort at
their feet. The village painting stays one picture behind him. Do not turn
those trees back into rectangles.

The two round trees are a full wide crown, not a ball on a stick. Lighter
clumps sit across the top, the underside is darker, and a short trunk
comes out of the middle and widens at the ground. The pine stays the
narrow tiered tree.

Grass and dirt fills are `assets/sprites/ground/grass.png` and `dirt.png`.
The grass picture is 128×128, so the blades stay large enough to read as
grass. The dirt picture is 64×64. Each repeats. Neighboring rectangles
share one alignment, so a path made of several pieces reads as one surface.
Do not flatten those fills back to a solid color, and do not retile the
village painting.

Other props stay `ColorRect`s until a picture exists for that prop. Do not
invent a texture path for a file that is not in `game/assets/`. Do not
redraw the player sheet.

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
pixel overdraw, or dramatic combat posing. The HUD is the same idea: a wood
edge on the dark panels, a stone ring for the thumb stick, a gold plate for
Use, and a chunky pixel font. Those pictures are in `game/assets/ui/`.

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

- **Primary:** iPhone, held landscape (horizontal), either way up.
- **Desktop:** WASD for development is fine. The bottom-left thumb stick is
  the same move, and it is on every screen. The right thumb uses the one
  button at the bottom-right. That button is on every screen too.
- Gameplay reads `InputSource`, never `Input` directly.
- Controls stay very simple and comfortable on touch.
- There is **no attack button**.
- There is **one interaction button**, bottom-right, under the right thumb.
  What it does depends on what the player is standing next to:
  - a pickup: take it
  - the forge, with the scraps or the better iron in hand: restore or improve the axe; with the rough iron: forge the straps
  - a small tree, with the restored or improved axe: chop
  - a large tree, with the improved axe: chop
  - the sawhorse, with the blade: fit it; with a long trunk after that, or with a log: saw
  - a wood repair, with the wood hammer and the boards, stone, timber, or straps it asks for
  - the dock, with the wood hammer: the planks are already there
  - the chapel wall, with the stone hammer and the island's stone
  - the second lakeside cabin, with the stone hammer: the stones are already in the wall
- If the tool or the material is missing, that same button says what is
  missing, in one line. It does not open a menu.
- Do not add a hotbar, a tool cycler, or a second action button.
- Closing the game keeps what he has done and where he is standing. The
  next launch puts him back there. The file is `user://savegame.save` on
  every platform, including iPhone, and it stays on that device.
- The top of the screen stays clear of both thumbs. Top-left is one message
  on a dark panel (`#3a2a20`) in cream (`#f3ead4`). When he is not standing
  at something, that line names the next step. Standing at something replaces
  it with what the button will do, including what is missing. It stays one
  line. It does not become a list. Later, one line of speech uses that same panel.
  Top-right shows the picture of each thing he is carrying, on the same dark
  backing. Logs and boards have their count beside the picture. That row does
  not choose a tool. The one button still decides the action.
- The thumb stick is a stone ring with a gold knob. The Use button is a gold
  plate with the word Use in ink. Both are partly see-through, so the ground
  shows through them. Both pictures, and the pixel font for the
  words, are in `game/assets/ui/`. The message panel and the carry row keep
  the dark backing and have a wood edge. When the message is an action, that
  edge is gold. Each carried picture sits in a small wood slot. Do not turn
  these back into flat rectangles.

---

## What exists in the repo today

The game starts in the cabin yard, `game/scenes/cabin.tscn`. Leaf begins
there with empty hands. The rusty axe, a few stones, and one lump of old iron
lie in the yard as pictures, and a cold forge stands with them. The sawhorse
already there can saw a small log into 3 boards. What he is carrying shows in
the top-right corner on a dark panel: the picture, and a count beside logs
and boards. A dark panel at the top-left says what the button will do. The
Use button sits bottom-right in every place. Three small trees stand in the
yard. A restored axe cuts them. The wood hammer is on the desk in the west
cottage, and every wood repair waits for it. Nine boards from those trees
fix the east cottage door. The better iron is on the floor inside. A second
trip to the forge improves the axe once. Two larger trees on a forest spur
block the clearing until that axe cuts them. A large log saws into 6 boards.
Twelve of those boards lay a walk in the clearing. The stone past it opens
the center cottage. The blade there lets the saw turn two long trunks into
bridge timbers. One timber opens the chapel. The iron inside becomes two
straps at the forge. The last timber and the straps repair the river
bridge. The lakeside is past that bridge. The wood hammer repairs the dock,
and the boat tied there crosses to one island. The stone hammer and one
stack of stone are on that island. They set the chapel's cracked wall and
open a quiet garden behind it. The stone hammer also sets the second
lakeside cabin. Both cabins are empty. No neighbor yet.

The standing trees are pictures: a round yard tree, a larger round tree,
and a pine. Chopping one leaves the matching stump. Grass and dirt fills
are the repeating pictures in `assets/sprites/ground/`. The village
painting is unchanged.

Closing the game writes that progress, and the place he was standing, to
`user://savegame.save`. Opening it again puts him back. The headless suite
does not read or write that file.

The village, `game/scenes/village.tscn`, is the heart of the region. The
painted map is `assets/backgrounds/village_v1.png`. The camera follows. South
leads to the forest, north to the village green, and the west cottage door to
`house_west_interior`. The east cottage door opens `house_east_interior`
after nine boards. The center cottage door opens `house_center_interior`
after the clearing's stone. No one lives there yet.

Already reachable from those places: the green (north to the overlook, door
to the inn), the forest (cabin, river, meadow, glade, and, once the two
large trees are down, the clearing), the cabin yard and its interior, the
west cottage (the wood hammer is on the desk), the east cottage after nine
boards, the center cottage after the clearing's stone, the chapel once its
door is shored, the lakeside once the bridge is in, the island once the
dock is repaired, the chapel garden once the cracked wall is set, and the
second lakeside cabin once the stone hammer sets it. These are the current
countryside.
Do not add another place, and do not treat one of them as an unfinished
task, until the owner asks.

A sword room and a goblin were an early control test. They are **not the
product**. Do not add combat, loot, enemies, or tasks that "finish the Zelda
slice."

The cabin yard shows a house, a sawhorse, a sawmill, and a lumber pile. The
sawhorse is the saw. The sawmill and the lumber pile are only the picture.
The forge stays outdoors. Do not resize the village painting to hold any of
this.

The wood hammer, the dock, the boat, the island, the stone hammer, the
chapel wall, and both lakeside cabins are in the scenes. The second cabin
is empty. No neighbor yet.

---

## Next step — not chosen yet

The second lakeside cabin is open and empty. The chapel garden is quiet.
The first neighbor is still unnamed. Do not invent a name, a line, a
further island, or a steered boat.

Do not write tasks for a feature this file has not chosen.

Before a plan adds any of the following, the Director asks the owner and waits:

- a change to a map's size or edges
- a new place beyond the island and the chapel garden
- a material, station, or tool rank that is not in the early ladder
- a villager, including their name and their line
- a shop, coins, an arrival, or any other unlock

The owner names the thing. Agents do not pick a fence, a bridge, a field, or
a neighbor because it would fit the pillars.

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
- Smelting, fuel, nails, ingots, or a second crafting station
- Extra wood grades, ore tiers, or a third axe rank
- Tool durability, a tool XP bar, or another saw rank after the one blade
- Farming, crops, and farming-sim systems. The quiet screen behind the chapel is not a field
- Puzzle locks, riddles, obscure logic gates
- Deep friendship meters, romance, marriage, elaborate NPC schedules
- Naming the land. The player is Leaf. The working title Oak Hamlet does not name the land
- A tragic or violent reason the region went quiet. The work simply stopped
- Another building interior. The cabin, the west cottage, the east cottage,
  the center cottage, the chapel, the chapel garden, the island, and both
  lakeside cabins already exist
- Coins, until the owner asks for a shopkeeper
- Sound and music. Further pixel-art sprites beyond the trees in `sprites/props/` and the grass and dirt fills in `sprites/ground/`
- Chrono Trigger–quality animation
- Online multiplayer or social systems
- Energy timers, pay-to-wait, or frustration-based monetization

---

## Open questions — do not resolve these yourself

Ask the owner when a feature depends on one of these. Do not pick an answer
and continue.

- Which map edge should grow, if any, and by how much?
- How many surrounding regions are planned?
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
