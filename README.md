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
STUDIO_OFFLINE=1 ./.venv/bin/python -m studio.cli demo
```

That last command runs a complete task through all four agents with a fake
model. It costs nothing and makes no network calls, but the tools are real —
it genuinely edits a file on disk and cleans up after itself.

To make it real, add an OpenAI key:

```bash
export OPENAI_API_KEY=sk-...
./.venv/bin/python -m studio.cli check      # confirms tooling, keys, limits
./.venv/bin/python -m studio.cli plan "Build a room with a player who can walk and swing a sword"
./.venv/bin/python -m studio.cli status     # see the tasks it created
./.venv/bin/python -m studio.cli run        # work the top-priority task
```

Always run `check` before `run`. It tells you what's configured and what it
will cost you.

---

## Commands

| Command | What it does |
|---|---|
| `check` | Verifies Godot, git, API keys, models, and budget. Run this first. |
| `demo` | Full pipeline with a fake model. Free. |
| `plan "<goal>"` | Studio Manager turns a goal into a milestone and tasks. |
| `status` | Goal, every task and its status, spend so far today. |
| `run --tasks N` | Works the next N ready tasks through the full cycle. |
| `task T001` | Runs one specific task. |
| `show T001` | Full JSON for a task, including its history. |
| `graph` | Who may talk to whom, and which model each agent uses. |

Add `--approve` to permit individual model calls above the escalation
threshold. Without it, an expensive call stops the run instead of spending.

---

## The team

```
        Studio Manager          plans, sets acceptance criteria, final say
              |
        Programming Lead        briefs, reviews code, routes work
         /           \
   Programmer      QA Tester    writes code    /    verifies it
```

Messages may only travel along those lines. The Programmer and QA Tester never
talk to each other — everything goes through the Lead, so one agent always owns
the decision about whether work passes. Try it and you get a `RoutingError`.

The graph lives in `studio/config.py` as a list of pairs:

```python
ALLOWED_EDGES = [
    ("studio_manager", "programming_lead"),
    ("programming_lead", "programmer"),
    ...
]
```

Adding a Designer, or giving the Lead a second Programmer, is a matter of
appending rows and writing a prompt file. No other code changes.

---

## How work flows

1. You give the **Studio Manager** a goal. It creates tasks, each with
   acceptance criteria that can be objectively checked.
2. The Manager assigns a task to the **Programming Lead**.
3. The Lead writes a concrete brief: which files, what the code must do.
4. The **Programmer** reads the code, makes the change, runs the Godot boot
   check and the tests.
5. The Lead reviews the **actual diff**, not the Programmer's description of it.
   Fails go back down with specific notes.
6. **QA** checks each acceptance criterion separately and reports MET or NOT
   MET with evidence. Failures go back to the Lead.
7. The Lead reports up. The **Manager** approves only if every criterion is met.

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
| Model calls per task | 40 | `STUDIO_MAX_CALLS_PER_TASK` |
| Revision cycles per task | 3 | `STUDIO_MAX_REVISION_CYCLES` |
| Needs `--approve` above | $0.25/call | `STUDIO_ESCALATION_USD` |

On top of that, each agent has a `max_turns` ceiling on its tool-use loop, so
a single agent cannot spin indefinitely even within budget.

Cheap models do the high-volume work. The Programmer and QA Tester default to
`gpt-5-mini`; only the Manager and Lead use the stronger model, and they run
far less often:

```bash
export STUDIO_CHEAP_MODEL=gpt-5-mini
export STUDIO_STRONG_MODEL=gpt-5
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
# Python tests (65 of them; the Godot ones are the slow part)
STUDIO_OFFLINE=1 ./.venv/bin/python -m pytest studio/tests -q

# Godot tests, directly
/Applications/Godot.app/Contents/MacOS/Godot --headless --path game --script res://tests/run_tests.gd

# Boot the game to look at it
/Applications/Godot.app/Contents/MacOS/Godot --path game
```

Writing a GDScript test: create `game/tests/test_thing.gd`, start it with
`extends "res://tests/case.gd"`, and add methods named `test_*`. The runner
finds them automatically.

Note that autoloads like `InputSource` are **not** available under
`--script`, so tests instantiate what they need directly:
`load("res://scripts/input_source.gd").new()`.

---

## About the game

A 2D pixel-art top-down action-adventure, in the spirit of Goblin Sword and
classic Zelda. **iOS phones are the primary target**, with desktop as a
convenience for testing.

Two decisions follow from that and are baked into the agents' prompts:

- **Input is abstracted.** Gameplay code never reads `Input` directly; it goes
  through the `InputSource` autoload, which accepts both keyboard and touch. A
  virtual joystick feeds the same code path a keyboard does.
- **Placeholder art only.** Agents use `ColorRect` and flat colours. AI is bad
  at coherent sprite art, and a missing texture breaks the headless boot check.

The combat system is deliberately undecided. Build the prototype, play it, then
choose.
