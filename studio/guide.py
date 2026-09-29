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


def latest_to_play(store: Store) -> dict | None:
    """The task the owner just ran, including one that stopped."""
    ranked = [
        task
        for task in store.data["tasks"]
        if task["status"] in ("done", "blocked", "needs_revision")
    ]
    if not ranked:
        return None
    return max(ranked, key=lambda task: task.get("updated_at") or "")


def latest_done(store: Store) -> dict | None:
    done = [task for task in store.data["tasks"] if task["status"] == "done"]
    if not done:
        return None
    return max(done, key=lambda task: task.get("updated_at") or "")


def _ready_to_run(store: Store, task: dict) -> str:
    """What ./studio.sh prints when a task can start. Play comes after, not before."""
    if task.get("status") == "needs_revision":
        opening = "This task is going back once, with your note. Do not plan a new one."
    else:
        opening = "One task is approved and has not started. Do not plan this again."
    lines = [
        opening,
        f"  {task['id']}  {task['title']}",
    ]
    heard = store.latest_feedback(task["id"])
    if heard:
        shown = heard if len(heard) <= 800 else heard[:800].rstrip() + "…"
        lines.append(f"  Your note: {shown}")
    description = (task.get("description") or "").strip()
    if description:
        lines.append(f"  {description}")
    finished = []
    for dep_id in task.get("depends_on") or []:
        try:
            dep = store.get_task(dep_id)
        except KeyError:
            continue
        if dep["status"] == "done":
            finished.append(dep_id)
    if finished:
        lines.append(
            f"  {', '.join(finished)} already finished. This is the piece still left."
        )
    files = ", ".join(task.get("files_to_touch") or [])
    if files:
        lines.append(f"  files: {files}")
    criteria = task.get("acceptance_criteria") or []
    if criteria:
        lines.append("  This run is finished when:")
        for criterion in criteria[:2]:
            lines.append(f"    - {criterion}")
    lines.append("  ./studio.sh run")
    lines.append("Play only after that run tells you the task is done.")
    lines.append("Do not pass --tasks 5 until this one came back clean.")
    return "\n".join(lines)


def look_for(task: dict) -> str:
    """What the owner should check in play, and how to send it back."""
    lines = [f"Check {task['id']}: {task['title']}"]
    criteria = task.get("acceptance_criteria") or []
    if criteria:
        for criterion in criteria[:2]:
            lines.append(f"  - {criterion}")
    else:
        lines.append("  This task has no check you can see in the game.")
    lines.append("If you see no change, or it is not good enough:")
    lines.append(f"  ./studio.sh feedback {task['id']} \"what you saw\"")
    return "\n".join(lines)


def next_step(store: Store) -> NextStep:
    direction = store.data.get("direction") or {}
    if direction.get("status") in ("pending", "pushed_back") and not store.open_questions():
        command = "./studio.sh approve-direction"
        if direction["status"] == "pushed_back":
            brief = (direction.get("brief") or "").strip()
            shown = brief if len(brief) <= 1200 else brief[:1200].rstrip() + "\n…"
            body = (
                "The Director pushed back. Nothing was built.\n"
                "Change the goal and plan again, or override with the same command:\n"
                f"  {command}"
            )
            if shown:
                body += "\n\n" + shown
            where = "the Director pushed back"
        else:
            brief = (direction.get("brief") or "").strip()
            shown = brief if len(brief) <= 1200 else brief[:1200].rstrip() + "\n…"
            body = (
                "The Director wrote a brief. Nothing is built yet.\n"
                "If this is the one change you want:\n"
                f"  {command}\n"
                "If it is the wrong change, do not approve. Plan a smaller goal.\n"
            )
            if shown:
                body += "\n" + shown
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
            "If you played it and know what is wrong:\n"
            f"  ./studio.sh feedback {task['id']} \"what you saw\"\n"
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
            _ready_to_run(store, task),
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

    done = latest_done(store)
    if done is not None:
        return NextStep(
            "the last task is ready for you to look at",
            "./studio.sh play",
            look_for(done) + "\n  ./studio.sh play\n"
            "If it is good enough, plan the next small outcome.\n",
        )
    return NextStep(
        "nothing is waiting",
        './studio.sh plan "the next small outcome"',
        "The board is idle.\n"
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
