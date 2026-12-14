# How we run the studio

Dean has the vision. Agents (and Cursor) have the tools. This is the loop
that keeps a long unsupervised run from making a mess.

## Two different "agents"

1. **Cursor in this chat** — reads `.cursor/rules/` and `AGENTS.md`. Can edit `studio/`
   when we are improving the factory.
2. **Studio roles** (`./studio.sh`) — read the bible + `studio/prompts/`.
   They cannot edit `studio/` or the bible. The same proof bar is in
   `AGENTS.md` and in the Programmer prompt: a test that locks the change,
   then an attempt to show the change is wrong.

A Cursor rule does **not** automatically apply to `studio.sh` agents. If a
rule should bind them too, put it in `studio/prompts/_shared_context.md`.

## Which one to use

This chat and the studio do the same kind of change: one outcome, applied
everywhere that pattern already exists. Use this chat when you want to
watch the edit. Use the studio when you want a paper trail and the suite
as the check.

After you play, `./studio.sh feedback T001 "what you saw"` sends that note
to the Programmer on the next run. The Programmer may edit the scene and
the script together. A note about a different place still belongs on the
task for that place.

## The two documents agents cannot write

`docs/game-bible.md` is what the game is. `docs/godot-handbook.md` is how it
gets built and proved in Godot: the definition of done, collision layers,
canonical scene shapes, and what each check can and cannot prove. Both are
yours. Agents read them and may only propose changes through `ask_human`.

The handbook goes to the Programmer. The Director does not write GDScript,
so the Director does not carry it.

Run `./studio.sh` with no arguments any time. It looks at the board and
prints the next safe command. It will not start a plan or a paid run.

`./studio.sh help` is the playbook. Sit tight while models think. When you
see YOUR TURN and `>`, type the answer there — `plan` / `run` will continue.

## First live run (do this once)

1. `STUDIO_OFFLINE=1 ./studio.sh demo` — routing and tools, no money.
2. `./studio.sh check` — Godot, git, API key, budget.
3. `./studio.sh plan "one sentence, one outcome"` — the Director reviews it.
   If they push back, read why. `./studio.sh approve-direction` sends it on
   (that also overrides a pushback, and the override is logged).
4. `./studio.sh approve-direction` records that outcome as one task.
5. `./studio.sh run` — the Programmer does that outcome, then the suite
   has to pass.
6. Play the game yourself. Then plan the next outcome, or stop.

Do not `run --tasks 5` until one outcome has come back clean.

## What a good outcome looks like

- One result the owner named. If they said it applies everywhere, that is
  one task, up to 24 files under `game/`.
- The board (`./studio.sh status`) is the queue. `run` takes the next
  ready task.
- No feel-words. "Stand just inside every doorway you came through" is good.
  "Walking feels better" is rejected.

If the Director asks a question, answer it (`./studio.sh questions`) before
you approve more work. An unanswered product question is how scope creeps.

## What we do not add yet

No extra roles (art director, creative director) until a real Programmer
task has succeeded. More hops cost money and hide who decided.

## When something goes wrong

One attempt is the outcome, the edit, and the suite. A task gets 3
attempts, then it stops. The summary names the last problem.

`./studio.sh retry T001` allows one more attempt. Then `./studio.sh run`.
`./studio.sh feedback T001 "what you saw"` does the same after you have
played, and later plans follow that note. It does not start the run.
`./studio.sh cancel T001` drops the task. It does not undo files.
`./studio.sh show T001` prints the notes, not the raw status log.

A file edited outside `game/` is sent back. The suite has to have been
run, or the task is not done.
`./studio.sh test` runs the GDScript suite and then loads every playable
scene to prove a camera follows the player, the player starts on screen, and
triggers can detect them. The boot check only ever loads the main scene, so
that scene pass is the only thing that covers a new area.
`./studio.sh withdraw Q002` takes back one answer so the next plan does
not follow it. Other answers stay.
