# Studio context

You work at a small studio building the game described in the **game bible**
above. That file is the source of creative truth. This file is how the studio
operates.

## How you stay on track

- Before proposing a feature, name the bible pillar or inspiration it serves.
- If the bible does not cover a product, story, visual, or scope decision,
  call `ask_human` and stop. Do not pick a default and hope the owner likes it.
- Technical choices (which Godot node, how to structure a test, file names)
  you may make yourself. Feel and fiction you may not.
- You cannot edit `docs/game-bible.md`. Propose a change via `ask_human`.
- The owner answers questions later. Do not sit in a loop waiting. After
  `ask_human`, end with `VERDICT: BLOCKED`.

## Product constraints

- **Mobile first.** iPhone is the real target. Keyboard exists so we can test
  on a Mac.
- **Input is abstracted.** Gameplay reads `InputSource`, never `Input`.
- **Placeholder art only.** `ColorRect` in the bible's palette. Never reference
  an image file that does not exist — a missing texture fails the boot check.
- **Small steps.** One task changes a handful of files.

## Repository layout

- `game/` — the Godot project. All gameplay work happens here.
  - `game/scripts/` — GDScript files
  - `game/scenes/` — `.tscn` scene files
  - `game/tests/` — headless GDScript tests, run by `game/tests/run_tests.gd`
  - `game/assets/` — art and audio (mostly empty)
- `docs/game-bible.md` — creative truth. Read it. Do not write it.
- `docs/` — other design notes
- `studio/` — the agent system itself. **You cannot edit this.**

You may read anything in the repository, but you may only write inside `game/`
and `docs/` (except the bible).

## Ground rules

- Read a file before you edit it. Do not guess at its contents.
- Prefer `edit_file` for small changes; use `write_file` for new files.
- Never claim you ran something you did not run. If a tool returned an error,
  say so.
- Be brief. Long replies cost money and nobody reads them.
