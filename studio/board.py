"""How a human reads the board: order, deps, files, last note."""

from __future__ import annotations

from studio.state import Store


def format_history(task: dict) -> str:
    """Notes a person can read. Status bookkeeping is left out."""
    lines = ["History:"]
    shown = False
    for event in task.get("history") or []:
        note = (event.get("note") or "").strip()
        if not note:
            continue
        shown = True
        when = (event.get("at") or "").replace("T", " ")[:16]
        lines.append(f"  {when}  {note}")
    if not shown:
        lines.append("  (no notes yet)")
    return "\n".join(lines)


def stopped_help(task: dict) -> str:
    return (
        f"\n{task['id']} is stopped. It will not start on its own.\n"
        f"  One more try:  ./studio.sh retry {task['id']}\n"
        f"  Drop it:       ./studio.sh cancel {task['id']}\n"
        "Files on disk stay either way.\n"
    )


def last_note(task: dict) -> str:
    history = task.get("history") or []
    if not history:
        return ""
    return (history[-1].get("note") or "") or ""


def waiting_on(store: Store, task: dict) -> list[str]:
    waiting: list[str] = []
    for dep_id in task.get("depends_on") or []:
        try:
            dep = store.get_task(dep_id)
        except KeyError:
            waiting.append(f"{dep_id} (missing)")
            continue
        if dep["status"] != "done":
            waiting.append(f"{dep_id} {dep['status']}")
    return waiting


def format_task(store: Store, task: dict) -> str:
    files = ", ".join(task.get("files_to_touch") or ["(no files)"])
    lines = [
        f"{task['id']}  {task['status']:<15} pri {task['priority']}  {task['title']}",
        f"       files: {files}",
    ]
    deps = task.get("depends_on") or []
    blocked = waiting_on(store, task)
    finished = [
        dep_id
        for dep_id in deps
        if not any(item.startswith(dep_id) for item in blocked)
    ]
    if finished:
        lines.append(f"       follows: {', '.join(finished)} (already done)")
    if blocked:
        lines.append(f"       waiting: {', '.join(blocked)} — this one cannot start yet")
    if task.get("out_of_scope"):
        lines.append(f"       not: {task['out_of_scope']}")
    if task.get("how_to_verify"):
        lines.append(f"       verify: {task['how_to_verify']}")
    for criterion in task.get("acceptance_criteria") or []:
        lines.append(f"       - {criterion}")
    note = last_note(task)
    if note:
        lines.append(f"       last: {note}")
    return "\n".join(lines)


def format_board(store: Store) -> str:
    if not store.data["tasks"]:
        return "No tasks yet."
    lines = ["Board (run order: priority, then created, skipping unmet deps):"]
    ordered = sorted(
        store.data["tasks"],
        key=lambda t: (t["priority"], t.get("created_at") or "", t["id"]),
    )
    for task in ordered:
        lines.append(format_task(store, task))
    nxt = store.next_task()
    if nxt:
        lines.append(f"\nNext to run: {nxt['id']}  {nxt['title']}")
    else:
        waiting = [
            t
            for t in store.data["tasks"]
            if t["status"] in ("backlog", "needs_revision") and not store.dependencies_met(t)
        ]
        if waiting:
            lines.append("\nNothing runnable. A task is waiting on an earlier one.")
    return "\n".join(lines)


def plan_order_problems(tasks: list[dict]) -> list[str]:
    """A batch of slices must be ordered, or a human cannot tell what runs first."""
    if len(tasks) < 2:
        return []
    if any(t.get("depends_on") for t in tasks):
        return []
    if len({t.get("priority", 3) for t in tasks}) == 1:
        return [
            "These tasks are unordered. Set priority 1, then 2, then 3, "
            "or set depends_on so later slices wait."
        ]
    return []
