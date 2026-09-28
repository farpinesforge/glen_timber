# AI Game Studio

A small team of AI agents that design, build, test, and review a 2D pixel-art
action-adventure game in Godot 4 — with hard limits on what they can touch and
how much they can spend.

This is the **foundation**, not the finished studio. It has four agents, real
filesystem and Godot tools, persistent state, and cost controls. The game
itself is currently a dark blue rectangle.

---

## Quick start

```bash
cd ~/Projects/ai-game-studio

# One-time setup
python3 -m venv .venv
./.venv/bin/python -m pip install -r requirements.txt

# See it work, for free, with no API key
STUDIO_OFFLINE=1 ./studio.sh demo
```

`./studio.sh` is a launcher that finds the virtualenv and the project for you.
It works from any directory, so `~/Projects/ai-game-studio/studio.sh test` is
fine too. Everything below uses it.

That last command runs a complete task through all four agents with a fake
model. It costs nothing and makes no network calls, but the tools are real —
it genuinely edits a file on disk and cleans up after itself.

To make it real, put `OPENAI_API_KEY=sk-...` in a `.env` file at the repo
root. That file is gitignored and agents cannot read it.

```bash
./studio.sh check      # confirms tooling, keys, models, limits
./studio.sh plan "Rebuild the first room as a cute village square you can walk around"
./studio.sh status     # see the tasks it created
./studio.sh run        # work the top-priority task
```

Always run `check` before `run`. It tells you what's configured and what it
will cost you. `run` does **one task** and stops, so you can look at the
result before anything else happens.

---

## Commands

| Command | What it does |
|---|---|
| *(no args)* / `guide` | Where you are and the next safe command. Does not start work. |
| `help` | Order, sample commands, and whether you wait or type. |
| `check` | Verifies Godot, git, API keys, models, and budget. Run this first. |
| `demo` | Full pipeline with a fake model. Free. |
| `plan "<goal>"` | Director reviews a goal. Does not start work. |
| `approve-direction` | Sends that brief to the Planner and Slicer. |
| `approve-plan` | Turns proposed tasks into ready work. Required before `run`. |
| `questions` | Lists questions agents asked you. |
| `answer Q001 "..."` | Answers a question and unblocks its task. |
| `status` | Goal, every task and its status, open questions, spend today. |
| `run --tasks N` | Works the next N ready tasks (default 1). |
| `task T001` | Runs one specific task. |
| `cancel T001` | Drops a task from the queue. Does not undo files. |
| `retry T001` | Gives a stopped task one more attempt. |
| `feedback T001 "..."` | Saves what you saw in play and sends that task back once. |
| `withdraw Q002` | Takes back an answer so later plans do not follow it. |
| `show T001` | Full JSON for a task, including its history. |
| `graph` | Who may talk to whom, and which model each agent uses. |
| `test` | Runs the GDScript suite, then proves every playable scene still works. |
| `play` | Opens the game in a window. |
| `edit` | Opens the project in the Godot editor. |

Add `--approve` to permit individual model calls above the escalation
threshold. Without it, an expensive call stops the run instead of spending.

---

## The team

```
You <-> Director            vision, pushback, your approval
          |
        Planner             statement of work, no file lists
          |
        Slicer              tiny ordered tasks
          |
   Programming Lead         brief, diff review, closes after QA
      /            \
 Programmer       QA        edits and tests  /  checks criteria
```

Messages may only travel along those lines. The Programmer and QA Tester never
talk to each other — everything goes through the Lead, so one agent always owns
the decision about whether work passes. Try it and you get a `RoutingError`.

The graph lives in `studio/config.py` as a list of pairs:

```python
ALLOWED_EDGES = [
    ("director", "planner"),
    ("slicer", "programming_lead"),
    ("programming_lead", "programmer"),
    ...
]
```

Adding a Designer, or giving the Lead a second Programmer, is a matter of
appending rows and writing a prompt file. No other code changes.

---

## How work flows

1. You give the **Director** a goal. They check it against the bible and
   may push back or ask you a question. Nothing is planned yet.
2. You run `approve-direction`. The **Planner** writes a short statement of
   work. The Director signs it or sends it back (twice at most).
3. The **Slicer** cuts that statement into tiny ordered tasks. You read the
   board and `approve-plan`. Luna does not start until you do.
4. `run` hands the next unblocked task to the **Programming Lead**.
5. The Lead briefs the **Programmer**, then reviews the real diff.
6. **QA** checks each criterion. A miss goes back to the Programmer through
   the Lead. If the Lead already approved the diff and QA approves, the
   task is done.

Agents signal their judgement by ending a reply with `VERDICT: APPROVE`,
`VERDICT: REVISE`, or `VERDICT: BLOCKED`. A task that fails three cycles is
marked `blocked` and waits for you.

### Definition of done

No agent gets to decide the game "feels finished". Every task carries criteria
like:

- `speed is an @export variable`
- `player cannot pass through a tile marked as solid`
- `game/tests/run_tests.gd passes with no failures`

A criterion with no evidence is NOT MET. That rule is in QA's prompt and is
what keeps the studio honest.

---

## Cost control

This matters more than anything else here, so it is enforced in three places.

**Before every model call**, `BudgetGuard.check()` refuses if a limit would be
crossed — so hitting a limit costs nothing.

| Limit | Default | Override |
|---|---|---|
| Per task | $0.50 | `STUDIO_MAX_USD_PER_TASK` |
| Per day | $5.00 | `STUDIO_MAX_USD_PER_DAY` |
| Model calls per task | 24 | `STUDIO_MAX_CALLS_PER_TASK` |
| Revision cycles per task | 3 | `STUDIO_MAX_REVISION_CYCLES` |
| Needs `--approve` above | $0.25/call | `STUDIO_ESCALATION_USD` |

On top of that, each agent has a `max_turns` ceiling on its tool-use loop, so
a single agent cannot spin indefinitely even within budget.

Luna does the high-volume work. The Programmer and QA Tester default to
`gpt-5.6-luna`. Only the Manager and Lead use Terra (`gpt-5.6-terra`), and they
run far less often — planning, briefs, and pass/fail. Terra is not for
writing or checking code:

```bash
export STUDIO_CHEAP_MODEL=gpt-5.6-luna
export STUDIO_STRONG_MODEL=gpt-5.6-terra
```

Spend is recorded per task and per day in the state file and survives restarts,
so the daily cap holds across separate runs.

### Using other providers

Model calls go through [LiteLLM](https://docs.litellm.ai/), which routes on the
model string. Any agent can use any provider:

```bash
export STUDIO_STRONG_MODEL=anthropic/claude-sonnet-4-5   # needs ANTHROPIC_API_KEY
export STUDIO_CHEAP_MODEL=gemini/gemini-2.5-flash        # needs GEMINI_API_KEY
```

Model names change often. If a call fails with "model not found", check your
provider's current list and set the variables above.

---

## Safety

Agents are confined to this repository.

- **Reads**: anywhere in the repo, except `.env` and `.git/` internals.
- **Writes**: only `game/` and `docs/`. Agents cannot edit `studio/` — they
  can't change their own limits, prompts, or routing rules.
- **Paths** are resolved through `realpath` before checking, so `../..` and
  symlinks can't escape.
- **Shell** commands run with `shell=False` (no pipes, redirects, or expansion)
  and only these executables are permitted: `ls cat head tail wc find grep rg
  python python3 pytest git godot`.
- **Blocked outright**: `rm -rf`, `sudo`, `curl`, `wget`, `ssh`, `git push`,
  `git reset --hard`, `git clean`, command substitution, and more.
- **Git**: agents can run status, diff, and commit. They cannot push, rebase,
  reset, or rewrite history.

Every one of these rules has a test in `studio/tests/test_sandbox.py`. If you
loosen something, those tests are where you'll see the consequence.

---

## Repository layout

```
studio/                 The AI studio (Python). Agents cannot write here.
  config.py             Agents, models, routing graph, budgets, shell allowlist
  sandbox.py            Path and command safety
  state.py              Persistent JSON state
  budget.py             Spending guard
  llm.py                Provider-agnostic model calls (+ offline fake mode)
  cli.py                Command-line interface
  demo.py               Free scripted run of the whole pipeline
  agents/base.py        The agent loop: call model, run tools, repeat
  workflows/router.py   Enforces the communication graph
  workflows/pipeline.py The work cycle
  prompts/              One markdown file per role
  state/                studio_state.json lives here (gitignored)
  tests/                Python test suite

game/                   A normal Godot 4.7 project. Agents work here.
  project.godot         Mobile-oriented: 640x360, GL Compatibility, portrait
  scripts/              GDScript
  scenes/               .tscn files
  tests/                Headless GDScript tests
  assets/               Art and audio (mostly empty)

docs/                   Design notes and architecture decisions
```

---

## Running things yourself

```bash
./studio.sh test                # GDScript tests
./studio.sh play                # boot the game in a window
./studio.sh edit                # open the Godot editor

# Python tests (67 of them; the Godot ones are the slow part)
cd ~/Projects/ai-game-studio
STUDIO_OFFLINE=1 ./.venv/bin/python -m pytest studio/tests -q
```

If you invoke Godot by hand, note that **`--path` is relative to your current
directory**, so `--path game` only works from the repo root. Use an absolute
path and it works anywhere:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless \
  --path ~/Projects/ai-game-studio/game --script res://tests/run_tests.gd
```

Writing a GDScript test: create `game/tests/test_thing.gd`, start it with
`extends "res://tests/case.gd"`, and add methods named `test_*`. The runner
finds them automatically.

Note that autoloads like `InputSource` are **not** available under
`--script`, so tests instantiate what they need directly:
`load("res://scripts/input_source.gd").new()`.

---

## Troubleshooting

**`Invalid project path specified: "game", aborting.`**
Godot's `--path` is relative to your shell's working directory. Either `cd` to
the repo first, or use `./studio.sh test` / `./studio.sh play`, which pass an
absolute path.

**The Godot editor hangs on launch and has to be force-quit.**
Most likely the renderer. This project now uses the **Mobile** renderer
(Vulkan via MoltenVK on macOS, Metal on iOS); the GL Compatibility renderer it
originally used is known to hang on launch on some Macs. If it still hangs,
delete the import cache and let Godot rebuild it:

```bash
rm -rf ~/Projects/ai-game-studio/game/.godot
./studio.sh test          # rebuilds the cache headlessly
```

To narrow down whether it's Godot or this project, open `Godot.app` on its own.
If the Project Manager never appears, the problem is your Godot install, not
the project.

**`No module named 'studio'`**
You ran `python -m studio.cli` from outside the repo. Use `./studio.sh`.

**Godot prints `ERROR:` lines but everything passed.**
Godot emits errors during normal shutdown ("ObjectDB instances were leaked",
"resources still in use at exit"). They are harmless. `./studio.sh test`
filters them out; so does the QA agent.

## About the game

A cute, cozy 16-bit top-down game: you are the **village carpenter**.
Chop logs, saw them at the sawhorse, hammer lumber and nails into a
repair or a marked plot. No fights, no smelting.

**iOS phones are the primary target**, with desktop as a convenience for
testing.

Two decisions follow from that and are baked into the agents' prompts:

- **Input is abstracted.** Gameplay code never reads `Input` directly; it goes
  through the `InputSource` autoload, which accepts both keyboard and touch. A
  virtual joystick feeds the same code path a keyboard does.
- **Placeholder art only.** Agents use `ColorRect` and the bible palette. AI is
  bad at coherent sprite art, and a missing texture breaks the headless boot
  check.

The screen is landscape (`SCREEN_SENSOR_LANDSCAPE`, so the phone can be held
either way up). 640×360 is the design resolution, not the iPhone's pixel
size: the game fills the phone and `expand` shows a bit more width on
modern 19.5:9 screens. The desktop window is a larger iPhone-aspect
preview so laptop tests are not a tiny 640×360 postage stamp.

What you can play today is a leftover **movement test**. The next milestone
is village + woods + axe/saw/hammer + one fence.

How to run the studio without letting it cook unsupervised is
`docs/how-we-run.md`.

## How ideas stay grounded

The creative source of truth is `docs/game-bible.md`. It is injected into
**every** agent's prompt on every run. It records the pitch, the pillars, the
Earthbound + Harvest Moon look, what we refuse to copy from Zelda / Chrono
Trigger / Stardew, the village setting, and what is explicitly out of scope.

Rules that keep agents from inventing a different game:

- If it is not in the bible, they must `ask_human` instead of guessing.
- They cannot edit the bible. Only you can.
- New plans land as **proposed** tasks. Nothing starts until you run
  `./studio.sh approve-plan`.
- A question parks that task. You answer when you want:
  `./studio.sh questions` then `./studio.sh answer Q001 "your answer"`.
- Copy anything lasting into the bible yourself, so the next run still has it.

That is how you can tell an idea did not come out of nowhere: it either cites
the bible, or it is sitting in `./studio.sh questions` waiting for you.
