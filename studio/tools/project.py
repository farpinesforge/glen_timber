"""Tools for reading and updating persistent studio state.

These are how the Studio Manager turns a goal into tracked work, and how any
agent records a conclusion worth remembering after the process exits.
"""

from __future__ import annotations

import json

from studio.tools.registry import ToolContext, obj, tool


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
        "milestones": data["milestones"],
        "tasks": [
            {
                "id": t["id"],
                "title": t["title"],
                "status": t["status"],
                "priority": t["priority"],
                "assignee": t["assignee"],
                "revision_count": t["revision_count"],
                "acceptance_criteria": t["acceptance_criteria"],
            }
            for t in data["tasks"]
        ],
        "recent_decisions": data["decisions"][-10:],
        "recent_test_results": data["test_results"][-5:],
        "open_questions": [q for q in data.get("questions", []) if q["status"] == "open"],
        "recent_answers": [
            q for q in data.get("questions", []) if q["status"] == "answered"
        ][-5:],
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
    "create_task",
    "Create a task. Every task needs acceptance criteria that QA can objectively verify, "
    "for example 'player cannot move through a wall tile'. Keep tasks small enough to "
    "finish in one pass.",
    obj(
        {
            "title": {"type": "string", "description": "Short task name."},
            "description": {"type": "string", "description": "What needs doing and why."},
            "acceptance_criteria": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Objectively checkable conditions for done.",
            },
            "priority": {
                "type": "integer",
                "description": "1 is highest, 5 is lowest. Default 3.",
            },
            "milestone_id": {"type": "string", "description": "Optional milestone id, e.g. 'M001'."},
        },
        required=["title", "description", "acceptance_criteria"],
    ),
)
def create_task(
    ctx: ToolContext,
    title: str,
    description: str,
    acceptance_criteria: list[str],
    priority: int = 3,
    milestone_id: str | None = None,
) -> str:
    task = ctx.store.add_task(title, description, acceptance_criteria, milestone_id, priority)
    return f"Created task {task['id']}: {title} (priority {priority})"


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
