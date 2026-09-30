# Architecture and the reasoning behind it

Written for someone new to both game development and agent orchestration.
Each section says what was chosen and, more importantly, what it would cost to
change your mind later.

## The one idea you need

An "AI agent" is a loop:

1. Send the conversation to a model, along with a list of tools it may use.
2. If the model asks to use a tool, run it and append the result.
3. Repeat until the model answers in plain text.

That's it. It's about 60 lines in `studio/agents/base.py`. Everything else in
this project is safety rails and bookkeeping around that loop.

---

## Decision: custom orchestration, not a framework

**Chosen:** roughly 700 lines of Python using the standard library.

**Considered:** OpenAI Agents SDK, LangGraph, CrewAI.

The two requirements that mattered most — an explicitly controlled
communication graph, and hard spending caps checked before every call — are
exactly the things frameworks put behind their own abstractions. The Agents SDK
has "handoffs", which are close to our routing but not the same: a handoff is
something the *model* decides, whereas we want the *system* to decide and to
refuse disallowed hops. Implementing that on top of a framework means fighting
it.

Writing the loop ourselves means the whole system fits in your head, and the
cost guard is a plain function call you can read.

**Cost of changing:** low. The agent loop is one file. If we later want
framework features like built-in tracing or parallel agents, `base.py` is what
gets replaced; the tools, sandbox, state, and routing don't care.

---

## Decision: LiteLLM as the only real dependency

**Chosen:** `litellm` for model calls, `pytest` for tests. Nothing else.

LiteLLM buys two specific things:

1. One call signature for OpenAI, Anthropic, and Gemini. Switching a single
   agent to Claude is a string change.
2. `completion_cost()` computes the dollar cost of a call from its real token
   counts. Without it we'd be maintaining a price table by hand, and cost
   tracking is the feature you said matters most.

**Cost of changing:** low. Everything funnels through `llm.complete()`, which
is about 20 lines. Swapping in raw provider SDKs means rewriting that function
and nothing else.

---

## Decision: routing as data

`config.ALLOWED_EDGES` is a list of `(sender, recipient)` pairs. `Router.send()`
refuses anything not on the list.

```
Director -> Slicer -> Programming Lead
                         /            \
                    Programmer        QA
```

The Programmer and QA Tester deliberately have **no edge between them**. If QA
could send failures straight to the Programmer, nobody would own the decision
about whether work passes, and a Programmer–QA pair could loop between
themselves indefinitely — burning money with no supervision. Routing through
the Lead means every rejection is a decision someone made.

To add a Designer later: append edges, write `studio/prompts/designer.md`, add
an entry to `AGENTS`. `test_the_graph_can_be_rewired_without_code_changes`
exists to prove this is really data and not logic.

**Cost of changing:** trivial by design.

---

## Decision: verdict lines instead of structured output

Agents end a review with `VERDICT: APPROVE`, `VERDICT: REVISE`, or
`VERDICT: BLOCKED`, parsed by one regex in `pipeline.py`.

The alternative is a second model call that returns structured JSON. That is
more reliable but doubles the number of calls at every decision point, and
decision points are where the expensive models run.

The safe default matters here: an unparseable reply is treated as **REVISE**,
never APPROVE. A confused agent can waste a cycle but cannot accidentally ship
broken work.

**Cost of changing:** low, and localised to `parse_verdict()`. If the cheap
models turn out to be unreliable at emitting the line, switch to structured
output for reviews only.

---

## Decision: JSON state, not SQLite

One file at `studio/state/studio_state.json`, written atomically via temp file
and `os.replace`, so an interrupted run can't corrupt it.

You can open it and read the studio's entire memory: goal, milestones, tasks
with acceptance criteria and full history, decisions, test results, every
message sent, and spend by day and by task.

**Cost of changing:** low. Nothing outside `state.py` knows how state is
stored. Move to SQLite when the file gets large enough to be slow, or when you
want concurrent agents writing at once — which is the real trigger, since JSON
rewrites the whole file on every save.

---

## Decision: sandbox by allowlist, not denylist

Reads are allowed anywhere in the repo. Writes are confined to `game/` and
`docs/`, which means **agents cannot edit `studio/`** — they can't raise their
own budget, rewrite their own prompts, or add themselves a routing edge.

Paths are resolved through `realpath` before being checked, so `../../` and
symlinks are both handled by the same check. Shell commands run with
`shell=False` against an allowlist of executables, so there is no pipe,
redirect, or glob surface to abuse in the first place; the denylist of
destructive patterns is a second layer, not the primary defence.

This is the part of the system most worth being paranoid about, so it has the
largest test file.

---

## Decision: Godot with headless CLI testing

Godot was the right call for this project: real 2D (not 3D with the camera
turned sideways), a mature tilemap and pixel-art pipeline, iOS export, free,
and — the deciding factor — a genuine headless mode. Agents can run
`godot --headless --script res://tests/run_tests.gd` and read the output.
Without that, agents can't verify their own work, and the studio is just a
code generator.

The test runner in `game/tests/run_tests.gd` is about 60 lines of GDScript
rather than the GUT addon, because a test runner we can read beats one more
dependency in the project.

One wrinkle worth knowing: **Godot prints `ERROR:` lines during a completely
normal exit** (leaked ObjectDB instances, resources still in use). Taking those
at face value made every clean run look like a failure. `real_errors()` in
`studio/tools/godot.py` filters the known-benign lines, and
`test_shutdown_noise_is_not_treated_as_a_failure` pins that behaviour so nobody
"fixes" it back.

---

## Decision: mobile-first input abstraction

iOS phones are the target, so gameplay code never touches `Input` directly. It
reads the `InputSource` autoload, which merges keyboard axes and a touch vector
into one `get_move_vector()`.

Retrofitting touch onto code that reads the keyboard everywhere is a painful
refactor across every gameplay script. Putting the seam in on day one costs
almost nothing, and desktop support falls out for free. Both the Programmer and
the Lead prompts enforce it.

---

## Decision: simple Git now, worktrees later

Agents can run `git status`, `git diff`, and `git commit` with explicitly named
paths. They cannot push, rebase, reset, or clean.

Per-programmer branches aren't needed with one Programmer — there's nothing to
run in parallel and nothing to conflict. The path to get there is clear:
`git worktree add` a directory per Programmer, point the sandbox root at that
worktree instead of the repo root, and have the Lead merge. The sandbox already
resolves everything against a single configurable root, which is the piece that
would otherwise be hard.

---

## What this foundation deliberately does not do

- **Run agents in parallel.** JSON state assumes one writer.
- **Compact long conversations.** Each activation starts fresh, which keeps
  costs predictable but means agents don't accumulate context within a task
  beyond what's in the state file.
- **Retry forever.** A dropped connection is retried a few times, then the
  task parks as `needs_revision` so you can `./studio.sh run` again.
- **Switch models in the middle of a task.** The Programmer and QA use the
  strong model. The cheap model shipped scenes that could not be played.
  The budget caps still stop a run. The studio does not escalate further
  on its own.

Each of these is a deliberate omission, not an oversight. Add them when you
actually feel the absence.
