"""What to do next. Printed when you run studio.sh with no arguments.

This is a coach, not an autopilot. It never starts a plan or a paid run.
Those need the owner to type a goal or to decide the brief is good enough.
"""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

from studio.state import Store

READY = ("backlog", "needs_revision")
IN_FLIGHT = ("assigned", "in_progress", "in_review", "in_qa")


@dataclass(frozen=True)
class NextStep:
    where: str
    next_command: str
    body: str


def next_step(store: Store) -> NextStep:
    direction = store.data.get("direction") or {}
    if direction.get("status") in ("pending", "pushed_back") and not store.open_questions():
        command = "./studio.sh approve-direction"
        if direction["status"] == "pushed_back":
            body = (
                "The Director pushed back on the goal.\n"
                "  Change the goal and plan again, or override:\n"
                f"  {command}"
            )
            where = "the Director pushed back"
        else:
            body = (
                "The Director is ready. The Planner has not run.\n"
                f"  {command}"
            )
            where = "a direction is waiting for you"
        return NextStep(where, command, body)

    questions = store.open_questions()
    if questions:
        lines = ["Work is parked until you answer:"]
        for question in questions:
            lines.append(f"  {question['id']}  [{question['topic']}]  {question['text']}")
            if question.get("options"):
                lines.append(f"       options: {' | '.join(question['options'])}")
        qid = questions[0]["id"]
        lines.append("")
        lines.append(f"  ./studio.sh answer {qid} \"your decision\"")
        lines.append("  ./studio.sh questions")
        return NextStep(
            "agents asked you a question",
            f'./studio.sh answer {qid} "your decision"',
            "\n".join(lines),
        )

    proposed = [t for t in store.data["tasks"] if t["status"] == "proposed"]
    if proposed:
        lines = ["A plan is waiting. Nothing has started. Read every task:"]
        from studio.board import format_task

        for task in sorted(proposed, key=lambda t: (t["priority"], t["id"])):
            lines.append(format_task(store, task))
        lines.append("")
        lines.append("If this is right:   ./studio.sh approve-plan")
        lines.append("If this is wrong:   do not approve. Tighten the goal and plan again.")
        return NextStep(
            "a plan is waiting for you",
            "./studio.sh approve-plan",
            "\n".join(lines),
        )

    flying = [t for t in store.data["tasks"] if t["status"] in IN_FLIGHT]
    if flying:
        task = flying[0]
        return NextStep(
            "a task was left mid-flight",
            f"./studio.sh task {task['id']}",
            "This is unusual — a previous run probably died mid-cycle.\n"
            f"  {task['id']}  {task['title']}  ({task['status']})\n"
            f"  ./studio.sh task {task['id']}     (resume)\n"
            f"  ./studio.sh cancel {task['id']}   (drop it; files stay as they are)\n"
            f"  ./studio.sh status",
        )

    blocked = [t for t in store.data["tasks"] if t["status"] == "blocked"]
    if blocked and store.next_task() is None:
        task = blocked[0]
        from studio.board import last_note

        last = last_note(task)
        stale = ("do not rerun", "shrink the task", "settle the disagreement")
        if any(phrase in last.lower() for phrase in stale):
            last = ""
        note = f"  Last problem: {last}\n" if last else ""
        return NextStep(
            "a task is stopped",
            f"./studio.sh retry {task['id']}",
            "This task stopped. It will not start on its own.\n"
            f"  {task['id']}  {task['title']}\n"
            f"{note}"
            "To try once more, then start that attempt:\n"
            f"  ./studio.sh retry {task['id']}\n"
            "  ./studio.sh run\n"
            "To drop it and leave the files as they are:\n"
            f"  ./studio.sh cancel {task['id']}\n",
        )

    ready = [t for t in store.data["tasks"] if t["status"] in READY]
    if ready:
        task = store.next_task()
        if task is None:
            waiting = ready[0]
            dead = []
            for dep_id in waiting.get("depends_on") or []:
                try:
                    dep = store.get_task(dep_id)
                except KeyError:
                    dead.append(dep_id)
                    continue
                if dep["status"] == "cancelled":
                    dead.append(dep_id)
            if dead:
                return NextStep(
                    "a task is waiting on cancelled work",
                    f"./studio.sh cancel {waiting['id']}",
                    f"{waiting['id']} cannot run. It waits on cancelled {', '.join(dead)}.\n"
                    f"  ./studio.sh cancel {waiting['id']}\n",
                )
            task = waiting
        return NextStep(
            "work is approved and waiting",
            "./studio.sh run",
            "One task at a time. Watch it, then play the game.\n"
            f"  next: {task['id']}  {task['title']}\n"
            + (
                f"       after: {', '.join(task.get('depends_on') or [])}\n"
                if task.get("depends_on")
                else ""
            )
            + "  ./studio.sh run\n"
            "  ./studio.sh play\n"
            "Do not pass --tasks 5 until this one came back clean.",
        )

    if store.goal and not store.data["tasks"]:
        statement = store.data.get("statement") or {}
        if statement.get("status") == "needs_resplit":
            return NextStep(
                "the statement was too big to slice",
                f'./studio.sh plan "{store.goal}"',
                "Nothing was proposed. Plan a smaller first slice.\n"
                "One outcome. Put the rest out of scope.\n"
                f'  ./studio.sh plan "{store.goal}"\n',
            )
        return NextStep(
            "a goal is waiting, but there is no plan yet",
            f'./studio.sh plan "{store.goal}"',
            "Planning stopped before any task was created.\n"
            "Your answers are saved. Plan again so they get used:\n"
            f'  ./studio.sh plan "{store.goal}"\n',
        )

    if not store.data["tasks"] and not store.data["milestones"]:
        return NextStep(
            "no plan yet — first time through",
            "STUDIO_OFFLINE=1 ./studio.sh demo",
            "Do these in order:\n"
            "  1. STUDIO_OFFLINE=1 ./studio.sh demo     (free; proves the factory)\n"
            "  2. ./studio.sh check                     (Godot, keys, budget)\n"
            "  3. ./studio.sh plan \"one sentence, one outcome\"\n"
            "  4. Read the proposed tasks, then:\n"
            "       ./studio.sh approve-plan\n"
            "  5. ./studio.sh run                       (one task)\n"
            "  6. ./studio.sh play                      (you look)\n"
            "\n"
            "Never start step 5 until you have read step 4.",
        )

    return NextStep(
        "nothing is waiting",
        './studio.sh plan "the next small outcome"',
        "Last work is done, or the board is idle.\n"
        "  ./studio.sh play      (look at the game)\n"
        "  ./studio.sh status\n"
        "  ./studio.sh plan \"the next small outcome\"",
    )


def playbook() -> str:
    """The comment block at the top of studio.sh, which is the how-to."""
    lines: list[str] = []
    for raw in (Path(__file__).resolve().parent.parent / "studio.sh").read_text().splitlines():
        if raw.startswith("#!"):
            continue
        if raw.startswith("#"):
            lines.append(raw[2:] if raw.startswith("# ") else raw[1:])
            continue
        if lines:
            break
    return "\n".join(lines).strip() + "\n"


def render(store: Store) -> str:
    step = next_step(store)
    return (
        "Studio coach\n"
        "------------\n"
        f"You are here: {step.where}\n"
        f"\n{step.body}\n"
        f"\nNext command:\n  {step.next_command}\n"
    )
