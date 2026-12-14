"""Persistent studio memory, stored as one JSON file.

Chosen over SQLite because you can open it in an editor and understand the
entire state of the studio at a glance. Writes are atomic (temp file + rename)
so an interrupted run cannot leave a half-written file behind.

Swap this module for SQLite later if the file gets unwieldy; nothing outside
this module knows how state is stored.
"""

from __future__ import annotations

import json
import os
import tempfile
from datetime import date, datetime, timezone
from pathlib import Path
from typing import Any

from studio import config

SCHEMA_VERSION = 1

# Lifecycle a task moves through. The router and pipeline only ever set these.
TASK_STATUSES = (
    "proposed",       # in a plan the owner has not approved yet
    "backlog",        # created, not yet assigned
    "assigned",       # given to the Programming Lead
    "in_progress",    # Programmer is working
    "in_review",      # Lead is reviewing Programmer output
    "in_qa",          # QA is verifying acceptance criteria
    "needs_revision", # sent back down for another pass
    "blocked",        # needs a human
    "done",           # all acceptance criteria met
    "cancelled",      # owner dropped it; run will not pick it up
)


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def _empty_state() -> dict[str, Any]:
    return {
        "version": SCHEMA_VERSION,
        "project": {"goal": "", "created_at": _now()},
        "milestones": [],
        "tasks": [],
        "decisions": [],
        "test_results": [],
        "messages": [],
        "questions": [],
        "feedback": [],
        "direction": {},
        "statement": {},
        "spend": {"by_day": {}, "by_task": {}, "calls_by_task": {}},
        "counters": {"task": 0, "milestone": 0, "question": 0},
    }


class Store:
    """Load-modify-save wrapper around the JSON state file."""

    def __init__(self, path: Path | None = None):
        self.path = Path(path) if path else config.STATE_FILE
        self.data: dict[str, Any] = _empty_state()
        self.load()

    # -- persistence -------------------------------------------------------

    def load(self) -> None:
        if self.path.exists():
            with self.path.open("r", encoding="utf-8") as fh:
                self.data = json.load(fh)
            empty = _empty_state()
            for key, value in empty.items():
                self.data.setdefault(key, value)
            self.data["counters"].setdefault("question", 0)
            self.data.setdefault("direction", {})
            self.data.setdefault("statement", {})
            self.data.setdefault("feedback", [])
            for task in self.data.get("tasks", []):
                task.setdefault("files_to_touch", [])
                task.setdefault("out_of_scope", "")
                task.setdefault("depends_on", [])
                task.setdefault("how_to_verify", "")
        else:
            self.data = _empty_state()
            self.save()

    def save(self) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=str(self.path.parent), suffix=".tmp")
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as fh:
                json.dump(self.data, fh, indent=2, sort_keys=False)
                fh.write("\n")
            os.replace(tmp, self.path)
        except BaseException:
            Path(tmp).unlink(missing_ok=True)
            raise

    # -- project -----------------------------------------------------------

    def set_goal(self, goal: str) -> None:
        self.data["project"]["goal"] = goal
        self.save()

    def set_direction(self, goal: str, brief: str, status: str) -> None:
        self.data["direction"] = {"goal": goal, "brief": brief, "status": status, "at": _now()}
        self.save()

    def set_statement(self, outcomes: list[dict], status: str = "draft") -> None:
        self.data["statement"] = {"outcomes": outcomes, "status": status, "at": _now()}
        self.save()

    @property
    def goal(self) -> str:
        return self.data["project"].get("goal", "")

    # -- ids ---------------------------------------------------------------

    def _next_id(self, kind: str, prefix: str) -> str:
        self.data["counters"][kind] += 1
        return f"{prefix}{self.data['counters'][kind]:03d}"

    # -- milestones --------------------------------------------------------

    def add_milestone(self, title: str, acceptance_criteria: list[str]) -> dict:
        milestone = {
            "id": self._next_id("milestone", "M"),
            "title": title,
            "acceptance_criteria": acceptance_criteria,
            "status": "proposed",
            "created_at": _now(),
        }
        self.data["milestones"].append(milestone)
        self.save()
        return milestone

    # -- tasks -------------------------------------------------------------

    def add_task(
        self,
        title: str,
        description: str,
        acceptance_criteria: list[str],
        milestone_id: str | None = None,
        priority: int = 3,
        files_to_touch: list[str] | None = None,
        out_of_scope: str = "",
        depends_on: list[str] | None = None,
        how_to_verify: str = "",
    ) -> dict:
        """Create a task. Acceptance criteria are required and must be concrete."""
        if not acceptance_criteria:
            raise ValueError("A task must have at least one acceptance criterion.")
        deps = list(depends_on or [])
        self._check_dependencies(None, deps)
        task = {
            "id": self._next_id("task", "T"),
            "title": title,
            "description": description,
            "acceptance_criteria": acceptance_criteria,
            "files_to_touch": list(files_to_touch or []),
            "out_of_scope": out_of_scope,
            "how_to_verify": how_to_verify,
            "depends_on": deps,
            "milestone_id": milestone_id,
            "priority": priority,
            "status": "backlog",
            "assignee": None,
            "revision_count": 0,
            "history": [],
            "created_at": _now(),
            "updated_at": _now(),
        }
        self.data["tasks"].append(task)
        self.save()
        return task

    def get_task(self, task_id: str) -> dict:
        from studio.owner import normalize_task_id

        wanted = normalize_task_id(task_id)
        for task in self.data["tasks"]:
            if task["id"] == task_id or task["id"] == wanted:
                return task
        known = ", ".join(task["id"] for task in self.data["tasks"]) or "none"
        raise KeyError(
            f"No such task: {task_id}. Ids use a digit zero, like T009. Known: {known}"
        )

    def update_task(self, task_id: str, **changes: Any) -> dict:
        task = self.get_task(task_id)
        if "status" in changes and changes["status"] not in TASK_STATUSES:
            raise ValueError(f"Invalid status: {changes['status']}")
        note = changes.pop("note", None)
        task.update(changes)
        task["updated_at"] = _now()
        task["history"].append(
            {"at": _now(), "changes": {k: v for k, v in changes.items()}, "note": note}
        )
        self.save()
        return task

    def tasks_with_status(self, status: str) -> list[dict]:
        return [t for t in self.data["tasks"] if t["status"] == status]

    def dependencies_met(self, task: dict) -> bool:
        for dep_id in task.get("depends_on") or []:
            try:
                dep = self.get_task(dep_id)
            except KeyError:
                return False
            if dep["status"] != "done":
                return False
        return True

    def _check_dependencies(self, task_id: str | None, depends_on: list[str]) -> None:
        seen: set[str] = set()
        stack = list(depends_on)
        while stack:
            dep_id = stack.pop()
            if dep_id == task_id:
                raise ValueError(f"Dependency cycle involving {task_id}.")
            if dep_id in seen:
                continue
            seen.add(dep_id)
            dep = self.get_task(dep_id)
            stack.extend(dep.get("depends_on") or [])

    def next_task(self) -> dict | None:
        """Highest-priority ready task whose dependencies are already done."""
        ready = [
            t
            for t in self.data["tasks"]
            if t["status"] in ("backlog", "needs_revision") and self.dependencies_met(t)
        ]
        if not ready:
            return None
        return sorted(ready, key=lambda t: (t["priority"], t["created_at"]))[0]

    def cancel_task(self, task_id: str, reason: str = "") -> dict:
        """Drop a task from the queue. Does not touch files on disk."""
        task = self.get_task(task_id)
        if task["status"] == "done":
            raise ValueError(f"{task_id} is already done. Leave it.")
        note = reason.strip() or "Owner cancelled this task."
        if task["status"] != "cancelled":
            self.update_task(task_id, status="cancelled", assignee=None, note=note)
            self.add_decision("human", f"Cancelled {task_id}: {note}", task_id)
        for question in self.data["questions"]:
            if question.get("task_id") == task_id and question["status"] == "open":
                question["status"] = "withdrawn"
                question["answer"] = "Cancelled with the task."
                question["answered_at"] = _now()
        self.save()
        return self.get_task(task_id)

    def reopen_task(self, task_id: str) -> dict:
        """The owner wants one more attempt at a stopped task."""
        task = self.get_task(task_id)
        if task["status"] != "blocked":
            raise ValueError(
                f"{task_id} is {task['status']}. "
                "retry is only for a stopped task. "
                "cancel drops a task you do not want."
            )
        self.update_task(
            task_id,
            status="needs_revision",
            assignee=None,
            one_more_attempt=True,
            note="Owner asked for one more attempt.",
        )
        return self.get_task(task_id)

    def add_feedback(self, task_id: str, text: str) -> dict:
        """Remember what the owner saw, and send that task back once.

        Does not start a model run. The owner starts the attempt with run.
        """
        task = self.get_task(task_id)
        task_id = task["id"]
        if task["status"] == "cancelled":
            raise ValueError(
                f"{task_id} is cancelled. Plan a new task if you still want the work."
            )
        note_text = text.strip()
        if not note_text:
            raise ValueError("Say what you saw. Empty feedback is not saved.")
        self.data.setdefault("feedback", []).append(
            {"at": _now(), "task_id": task_id, "text": note_text}
        )
        self.add_decision("human", f"Feedback on {task_id}: {note_text}", task_id)
        note = f"Owner feedback: {note_text}"
        if task["status"] in ("done", "blocked", "needs_revision"):
            self.update_task(
                task_id,
                status="needs_revision",
                assignee=None,
                one_more_attempt=True,
                # So a misrouted note can put the task back exactly as it was.
                status_before_feedback=task.get("status_before_feedback") or task["status"],
                note=note,
            )
        else:
            self.update_task(task_id, note=note)
        return self.get_task(task_id)

    def latest_feedback(self, task_id: str) -> str:
        for item in reversed(self.data.get("feedback") or []):
            if item["task_id"] == task_id:
                return item["text"]
        return ""

    def retire_proposed_tasks(self) -> list[str]:
        """A new plan replaces an unapproved board. Approved work stays."""
        ids = [
            task["id"]
            for task in self.data["tasks"]
            if task["status"] == "proposed"
        ]
        for task_id in ids:
            self.update_task(
                task_id,
                status="cancelled",
                assignee=None,
                note="Replaced by a new plan.",
            )
        if ids:
            self.add_decision(
                "human",
                "New plan replaced unapproved tasks: " + ", ".join(ids),
                None,
            )
        return ids

    def withdraw_answer(self, question_id: str, reason: str = "") -> dict:
        """The owner takes back an answer. Later plans must not follow it."""
        question = self.get_question(question_id)
        if question["status"] == "open":
            raise ValueError(f"{question['id']} is still open. Answer it, or cancel its task.")
        if question["status"] != "withdrawn":
            question["status"] = "withdrawn"
            question["withdrawn_at"] = _now()
            note = reason.strip() or "Owner withdrew this answer."
            question["withdraw_reason"] = note
            self.add_decision(
                "human",
                f"Withdrew {question['id']}. Do not follow that answer. {note}",
                question.get("task_id"),
            )
            self.save()
        return question

    # -- record keeping ----------------------------------------------------

    def add_question(
        self,
        by: str,
        text: str,
        why: str,
        topic: str = "design",
        options: list[str] | None = None,
        task_id: str | None = None,
    ) -> dict:
        question = {
            "id": self._next_id("question", "Q"),
            "by": by,
            "text": text,
            "why": why,
            "topic": topic,
            "options": options or [],
            "task_id": task_id,
            "status": "open",
            "answer": None,
            "created_at": _now(),
            "answered_at": None,
        }
        self.data["questions"].append(question)
        self.save()
        return question

    def get_question(self, question_id: str) -> dict:
        from studio.owner import normalize_question_id

        wanted = normalize_question_id(question_id)
        for question in self.data["questions"]:
            if question["id"] == question_id or normalize_question_id(question["id"]) == wanted:
                return question
        known = ", ".join(q["id"] for q in self.data["questions"]) or "none"
        raise KeyError(f"No such question: {question_id}. Known: {known}")

    def open_questions(self, task_id: str | None = None) -> list[dict]:
        questions = [q for q in self.data["questions"] if q["status"] == "open"]
        if task_id is None:
            return questions
        return [q for q in questions if q["task_id"] == task_id]

    def answer_question(self, question_id: str, answer: str) -> dict:
        question = self.get_question(question_id)
        if question["status"] != "open":
            raise ValueError(f"{question_id} is already {question['status']}.")
        question["status"] = "answered"
        question["answer"] = answer
        question["answered_at"] = _now()
        self.add_decision("human", f"Q {question_id}: {question['text']} → {answer}",
                          question.get("task_id"))
        task_id = question.get("task_id")
        if task_id:
            try:
                task = self.get_task(task_id)
                if task["status"] == "blocked":
                    self.update_task(
                        task_id,
                        status="needs_revision",
                        note=f"Owner answered {question_id}",
                    )
            except KeyError:
                pass
        self.save()
        return question

    def add_decision(self, by: str, text: str, task_id: str | None = None) -> None:
        self.data["decisions"].append(
            {"at": _now(), "by": by, "text": text, "task_id": task_id}
        )
        self.save()

    def add_test_result(
        self, task_id: str | None, passed: bool, summary: str, *, game_digest: str | None = None,
    ) -> None:
        self.data["test_results"].append(
            {"at": _now(), "task_id": task_id, "passed": passed, "summary": summary,
             "game_digest": game_digest}
        )
        self.save()

    def log_message(self, sender: str, recipient: str, kind: str, body: str,
                    task_id: str | None = None) -> None:
        self.data["messages"].append(
            {
                "at": _now(),
                "from": sender,
                "to": recipient,
                "kind": kind,
                "task_id": task_id,
                "body": body[:4000],
            }
        )
        self.save()

    # -- spend -------------------------------------------------------------

    def record_spend(self, task_id: str | None, usd: float) -> None:
        today = date.today().isoformat()
        spend = self.data["spend"]
        spend["by_day"][today] = round(spend["by_day"].get(today, 0.0) + usd, 6)
        key = task_id or "_unassigned"
        spend["by_task"][key] = round(spend["by_task"].get(key, 0.0) + usd, 6)
        spend["calls_by_task"][key] = spend["calls_by_task"].get(key, 0) + 1
        self.save()

    def spend_today(self) -> float:
        return self.data["spend"]["by_day"].get(date.today().isoformat(), 0.0)

    def spend_for_task(self, task_id: str | None) -> float:
        return self.data["spend"]["by_task"].get(task_id or "_unassigned", 0.0)

    def calls_for_task(self, task_id: str | None) -> int:
        return self.data["spend"]["calls_by_task"].get(task_id or "_unassigned", 0)

    # -- summary -----------------------------------------------------------

    def summary(self) -> str:
        lines: list[str] = []
        statement = self.data.get("statement") or {}
        outcomes = statement.get("outcomes") or []
        if statement.get("status") == "signed" and outcomes:
            titles = "; ".join(
                str(item.get("title") or "") for item in outcomes if item.get("title")
            )
            if titles:
                lines.append(f"Signed statement: {titles}")
                lines.append(
                    "That statement may already be built. Read Places before planning it again."
                )
        lines.append(f"Goal: {self.goal or '(not set)'}")
        counts: dict[str, int] = {}
        for task in self.data["tasks"]:
            counts[task["status"]] = counts.get(task["status"], 0) + 1
        lines.append("Tasks: " + (", ".join(f"{k}={v}" for k, v in sorted(counts.items())) or "none"))
        open_q = self.open_questions()
        if open_q:
            lines.append(f"Open questions: {len(open_q)} (./studio.sh questions)")
        lines.append(f"Spend today: ${self.spend_today():.4f} of ${config.BUDGET.max_usd_per_day:.2f}")
        return "\n".join(lines)
