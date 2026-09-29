"""Tools for reading and updating persistent studio state.

These are how the Director and Slicer turn a goal into tracked work, and how any
agent records a conclusion worth remembering after the process exits.
"""

from __future__ import annotations

import json

from studio.task_quality import same_files_as_open_task, sow_problems, task_problems
from studio.tools.registry import ToolContext, obj, tool


def _visible_milestones(data: dict) -> list[dict]:
    """A milestone whose tasks were all cancelled is history, not the next job."""
    tasks = data.get("tasks") or []
    shown = []
    for milestone in data.get("milestones") or []:
        linked = [t for t in tasks if t.get("milestone_id") == milestone["id"]]
        if linked and all(t["status"] == "cancelled" for t in linked):
            continue
        shown.append(milestone)
    return shown


def _visible_decisions(data: dict) -> list[dict]:
    """Hide the text of an answer the owner has taken back."""
    withdrawn = {
        q["id"] for q in data.get("questions", []) if q["status"] == "withdrawn"
    }
    kept = []
    for decision in data.get("decisions", []):
        text = decision.get("text") or ""
        if text.startswith("Withdrew "):
            kept.append(decision)
            continue
        if any(qid in text for qid in withdrawn):
            continue
        kept.append(decision)
    return kept[-10:]


@tool(
    "state_read",
    "Read the current project state: goal, milestones, and all tasks with their status "
    "and acceptance criteria.",
    obj({}, required=[]),
)
def state_read(ctx: ToolContext) -> str:
    data = ctx.store.data
    view = {
        "goal": data["project"].get("goal", ""),
        "milestones": _visible_milestones(data),
        "tasks": [
            {
                "id": t["id"],
                "title": t["title"],
                "status": t["status"],
                "priority": t["priority"],
                "assignee": t["assignee"],
                "revision_count": t["revision_count"],
                "acceptance_criteria": t["acceptance_criteria"],
                "files_to_touch": t.get("files_to_touch", []),
                "out_of_scope": t.get("out_of_scope", ""),
                "how_to_verify": t.get("how_to_verify", ""),
                "depends_on": t.get("depends_on", []),
            }
            for t in data["tasks"]
            if t["status"] != "cancelled"
        ],
        "cancelled_task_ids": [
            t["id"] for t in data["tasks"] if t["status"] == "cancelled"
        ],
        "recent_decisions": _visible_decisions(data),
        "recent_test_results": data["test_results"][-5:],
        "open_questions": [q for q in data.get("questions", []) if q["status"] == "open"],
        "recent_answers": [
            q for q in data.get("questions", []) if q["status"] == "answered"
        ][-5:],
        "withdrawn_question_ids": [
            q["id"] for q in data.get("questions", []) if q["status"] == "withdrawn"
        ],
        "owner_feedback": (data.get("feedback") or [])[-8:],
    }
    return json.dumps(view, indent=2)


@tool(
    "create_milestone",
    "Create a milestone: a group of tasks that together deliver something playable. "
    "Acceptance criteria must be objectively checkable, not vague feelings.",
    obj(
        {
            "title": {"type": "string", "description": "Short milestone name."},
            "acceptance_criteria": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Concrete, verifiable conditions for completion.",
            },
        }
    ),
)
def create_milestone(ctx: ToolContext, title: str, acceptance_criteria: list[str]) -> str:
    milestone = ctx.store.add_milestone(title, acceptance_criteria)
    return f"Created milestone {milestone['id']}: {title}"


@tool(
    "record_sow",
    "Record the statement of work. One outcome by default. A second only if the first "
    "cannot be proven without it. Everything else belongs in out_of_scope. "
    "No files. Replaces any previous statement.",
    obj(
        {
            "titles": {
                "type": "array",
                "items": {"type": "string"},
                "description": "One short outcome title per slice of the statement, in run order.",
            },
            "done_when": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Observable result for the title at the same index.",
            },
            "out_of_scope": {
                "type": "array",
                "items": {"type": "string"},
                "description": "What that outcome must not drag in, same index.",
            },
        },
        required=["titles", "done_when", "out_of_scope"],
    ),
)
def record_sow(
    ctx: ToolContext,
    titles: list[str],
    done_when: list[str],
    out_of_scope: list[str],
) -> str:
    problems = sow_problems(titles, done_when, out_of_scope)
    if problems:
        return "ERROR: statement rejected.\n- " + "\n- ".join(problems)
    outcomes = [
        {
            "title": title.strip(),
            "done_when": done.strip(),
            "out_of_scope": scope.strip(),
        }
        for title, done, scope in zip(titles, done_when, out_of_scope)
    ]
    ctx.store.set_statement(outcomes, status="draft")
    lines = [f"Recorded {len(outcomes)} outcome(s):"]
    for index, outcome in enumerate(outcomes, start=1):
        lines.append(f"  {index}. {outcome['title']} — {outcome['done_when']}")
    return "\n".join(lines)


@tool(
    "create_task",
    "Create one tiny task a weak model can finish in a handful of turns. "
    "Required: exactly 2 objective criteria, at most 2 files, how_to_verify, "
    "and what this pass must not do. One edit only. A map edge, a marker, "
    "and a walk check are three tasks. "
    "Number them: priority 1 first, later tasks depends_on the earlier id. "
    "Feel-words and compound 'and then' briefs are rejected.",
    obj(
        {
            "title": {"type": "string", "description": "Short task name."},
            "description": {"type": "string", "description": "What needs doing and why."},
            "acceptance_criteria": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Objectively checkable conditions for done.",
            },
            "files_to_touch": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Repo paths this task may change, e.g. game/scripts/player.gd.",
            },
            "out_of_scope": {
                "type": "string",
                "description": "What this pass must not do.",
            },
            "how_to_verify": {
                "type": "string",
                "description": "The check QA must run: run_tests, run_godot_check, check_scene, or read_file, and what passing looks like.",
            },
            "priority": {
                "type": "integer",
                "description": "1 runs first. For a split feature use 1, then 2, then 3.",
            },
            "depends_on": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Task ids that must be done first, e.g. [\"T001\"].",
            },
            "milestone_id": {"type": "string", "description": "Optional milestone id, e.g. 'M001'."},
        },
        required=[
            "title",
            "description",
            "acceptance_criteria",
            "files_to_touch",
            "out_of_scope",
            "how_to_verify",
        ],
    ),
)
def create_task(
    ctx: ToolContext,
    title: str,
    description: str,
    acceptance_criteria: list[str],
    files_to_touch: list[str],
    out_of_scope: str,
    how_to_verify: str,
    priority: int = 3,
    milestone_id: str | None = None,
    depends_on: list[str] | None = None,
) -> str:
    problems = task_problems(
        acceptance_criteria=acceptance_criteria,
        files_to_touch=files_to_touch,
        out_of_scope=out_of_scope,
        title=title,
        description=description,
        how_to_verify=how_to_verify,
    )
    if problems:
        return "ERROR: task was rejected. Fix and call create_task again:\n- " + "\n- ".join(
            problems
        )
    duplicate = same_files_as_open_task(ctx.store.data["tasks"], files_to_touch)
    if duplicate:
        return (
            f"ERROR: task was rejected. {duplicate} already owns these files and is "
            "not done. Do not create a second task for the same edit."
        )
    try:
        task = ctx.store.add_task(
            title,
            description,
            acceptance_criteria,
            milestone_id,
            priority,
            files_to_touch=files_to_touch,
            out_of_scope=out_of_scope,
            depends_on=depends_on,
            how_to_verify=how_to_verify,
        )
    except (KeyError, ValueError) as exc:
        return f"ERROR: task was rejected. {exc}"
    after = f", after {', '.join(task['depends_on'])}" if task["depends_on"] else ""
    return f"Created task {task['id']}: {title} (priority {priority}{after})"


@tool(
    "record_decision",
    "Record a decision or conclusion that future runs should remember, such as an "
    "architecture choice or the reason work was rejected.",
    obj(
        {"text": {"type": "string", "description": "The decision and the reasoning behind it."}}
    ),
)
def record_decision(ctx: ToolContext, text: str) -> str:
    ctx.store.add_decision(ctx.agent, text, ctx.task_id)
    return "Decision recorded."


@tool(
    "ask_human",
    "Ask the owner a question you cannot answer from the game bible. Use this "
    "instead of inventing a name, mechanic, colour, story beat, or scope change. "
    "The task will be paused until they answer — do not keep working as if they said yes.",
    obj(
        {
            "question": {"type": "string", "description": "The question, in one or two sentences."},
            "why": {
                "type": "string",
                "description": "Why you cannot decide this from the bible or the current task.",
            },
            "topic": {
                "type": "string",
                "enum": ["design", "visual", "scope", "story", "bible", "technical"],
                "description": "What kind of decision this is. Default design.",
            },
            "options": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Optional suggested answers the owner can pick among.",
            },
        },
        required=["question", "why"],
    ),
)
def ask_human(
    ctx: ToolContext,
    question: str,
    why: str,
    topic: str = "design",
    options: list[str] | None = None,
) -> str:
    logged = ctx.store.add_question(
        ctx.agent, question, why, topic, options, ctx.task_id
    )
    return (
        f"Question {logged['id']} logged for the owner. "
        "Stop now. End your reply with VERDICT: BLOCKED. "
        "Do not invent an answer or continue the work."
    )
