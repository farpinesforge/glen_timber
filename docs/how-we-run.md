# How we run the studio

Dean has the vision. Agents (and Cursor) have the tools. This is the loop
that keeps a long unsupervised run from making a mess.

## Two different "agents"

1. **Cursor in this chat** — reads `.cursor/rules/`. Can edit `studio/`
   when we are improving the factory.
2. **Studio roles** (`./studio.sh`) — read the bible + `studio/prompts/`.
   They cannot edit `studio/` or the bible.

A Cursor rule does **not** automatically apply to `studio.sh` agents. If a
rule should bind them too, put it in `studio/prompts/_shared_context.md`.

## Which one to use

This chat is the right tool when the change has to look right across the
map: every entrance, a new region, a judgment about what is already built.
The studio is the right tool for one checked edit with a paper trail.

The studio will not take a ten-file pass. It also will not call a task done
just because a check the boot never loads came back clean. After you play,
`./studio.sh feedback T001 "what you saw"` can fix the scene paired with
that task's script — where the player stood, the colour of the screen, the
trigger you walked through — even when the slice put the picture in the
other file. A note about a different place is still sent back.

## The two documents agents cannot write

`docs/game-bible.md` is what the game is. `docs/godot-handbook.md` is how it
gets built and proved in Godot: the definition of done, collision layers,
canonical scene shapes, and what each check can and cannot prove. Both are
yours. Agents read them and may only propose changes through `ask_human`.

The handbook goes to the Lead, Programmer, and QA. The planning roles do not
write GDScript, so they do not carry it.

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
4. Read the sliced board. `./studio.sh approve-plan` — refuses vague,
   oversized, or unordered tasks.
5. `./studio.sh run` — **one** task. The Lead briefs, reviews, and closes
   it only after QA passes.
6. Play the game yourself. Then decide whether to run the next task.

Do not `run --tasks 5` until one task has come back clean.

## What a good task looks like

- One edit per task. At most two files and exactly two criteria.
  A map edge, a marker, and a walking test are three tasks, ordered.
- The statement may be one outcome. The Slicer may cut that outcome
  into as many as three tasks. It may not glue them back together.
- The board (`./studio.sh status`) is the queue. `run` takes the next
  task whose dependencies are `done`.
- No feel-words. "The carpenter flips when walking left" is good.
  "Walking feels better" is rejected.

If the Director asks a question, answer it (`./studio.sh questions`) before
you approve more work. An unanswered product question is how scope creeps.

## What we do not add yet

No extra roles (art director, creative director) until a real Programmer
task has succeeded. More hops cost money and hide who decided.

## When something goes wrong

One attempt is a brief, an edit, and a check. A task gets 3 attempts,
then it stops. The summary names the last problem.

`./studio.sh retry T001` allows one more attempt. Then `./studio.sh run`.
`./studio.sh feedback T001 "what you saw"` does the same after you have
played, and later plans follow that note. It does not start the run.
If the Lead sees your note is about a file that task never touched, it
says so and the task goes back the way it was; the coach tells you which
task to give the note to instead. Nothing is edited on a misrouted note.
`./studio.sh cancel T001` drops the task. It does not undo files.
`./studio.sh show T001` prints the notes, not the raw status log.

A file edited outside the task list is sent back without another review.
A brief that describes a feature instead of one edit is sent back to the
Lead once before the Programmer sees it.
QA cannot close a task unless every criterion has its own MET line.
`./studio.sh test` runs the GDScript suite and then loads every playable
scene to prove a camera follows the player, the player starts on screen, and
triggers can detect them. The boot check only ever loads the main scene, so
that scene pass is the only thing that covers a new area.
`./studio.sh withdraw Q002` takes back one answer so the next plan does
not follow it. Other answers stay.
