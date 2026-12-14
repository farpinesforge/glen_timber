"""The work cycle: how a task travels through the studio and comes back.

    Director records one outcome. The Programmer does that outcome.

The Programmer asks the owner directly when the bible does not settle a
decision. The test suite is the check. There is no slicer, no lead, and no
separate QA model.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field

from studio import config
from studio.agents import build_agent
from studio.budget import ApprovalRequired, BudgetExceeded, BudgetGuard
from studio.llm import LLMError
from studio.state import Store
from studio.task_quality import NOT_MET_LINE, scope_problems
from studio.tools.git import dirty_paths
from studio.tools.godot import game_digest
from studio.workflows.router import Router

VERDICT_RE = re.compile(
    r"VERDICT:\s*(APPROVE|REVISE|BLOCKED|READY|PUSHBACK|QUESTION|RESPLIT|MISROUTED)",
    re.IGNORECASE,
)


def parse_verdict(text: str, default: str = "revise") -> str:
    match = VERDICT_RE.search(text or "")
    return match.group(1).lower() if match else default


def _first_line(text: str) -> str:
    for line in (text or "").splitlines():
        stripped = line.strip()
        if stripped and not stripped.upper().startswith("VERDICT"):
            return stripped[:200]
    return "see the task history"


def _problem_line(text: str) -> str:
    """The line that says what failed. A passed check is not the problem."""
    for line in (text or "").splitlines():
        stripped = line.strip()
        if stripped and NOT_MET_LINE.search(stripped):
            return stripped[:200]
    return _first_line(text)


@dataclass
class TaskOutcome:
    task_id: str
    status: str
    cycles: int
    usd: float
    log: list[str] = field(default_factory=list)
    # Set when the Lead says the owner's feedback belongs to another task.
    misrouted: str = ""


class Studio:
    """Owns the agents, the router, and the task cycle."""

    def __init__(self, store: Store | None = None, verbose: bool = True,
                 approve_expensive: bool = False):
        self.store = store or Store()
        self.guard = BudgetGuard(self.store, approve_expensive=approve_expensive)
        self.router = Router(self.store, verbose=verbose)
        self.verbose = verbose
        self.agents = {
            name: build_agent(name, self.store, self.guard, verbose)
            for name in config.AGENTS
        }

    def _log(self, message: str) -> None:
        if self.verbose:
            print(message, flush=True)

    # -- planning ----------------------------------------------------------

    def plan(self, goal: str, require_approval: bool | None = None) -> str:
        """Director reviews a goal. No statement is written until the owner agrees.

        Tests pass require_approval=False so the rest of the pipeline can run
        in one call. The real CLI stops and waits for approve-direction.
        """
        if require_approval is None:
            require_approval = config.GATES.get("milestone", True)

        self.guard.begin_plan()
        self.store.retire_proposed_tasks()
        self.store.set_goal(goal)
        self.router.send("human", "director", "assign", goal)
        from studio.owner import feedback_block, settled_block

        settled = settled_block(self.store)
        heard = feedback_block(self.store)
        extra = ""
        if settled:
            extra += "\n\n" + settled
        if heard:
            extra += "\n\n" + heard
        try:
            result = self.agents["director"].run(
                "Review this goal. Cite the bible. If it fights the game, PUSHBACK or "
                "ask_human. If a build fact is missing, ask_human. If it fits, "
                "write a BRIEF for the outcome the owner named. When they say "
                "the change applies everywhere, the brief is that whole change. "
                "Do not cut it down to one doorway. End with VERDICT: READY. "
                "Do not record a statement or create tasks yet; the owner "
                "approves the brief first.\n\n"
                "Goal: " + goal + extra
            )
        except (LLMError, BudgetExceeded) as exc:
            self._log(f"\n!! Plan stopped: {exc}")
            return f"Plan stopped. {exc}"
        self.router.send("director", "human", "report", result.text)

        verdict = parse_verdict(result.text, default="pushback")
        asked = "ask_human" in result.tool_calls or verdict in ("question", "blocked")
        if asked or verdict == "pushback":
            self.store.set_direction(goal, result.text, "pushed_back" if verdict == "pushback" else "pending")
            if asked:
                self._log("\nThe Director needs an answer before any plan is written.")
            else:
                self._log(
                    "\nThe Director pushed back. Change the goal, or override with:\n"
                    "  ./studio.sh approve-direction"
                )
            return result.text

        self.store.set_direction(goal, result.text, "pending")
        if require_approval:
            self._log(
                "\nDirection is waiting for you. Nothing is planned yet.\n"
                "  ./studio.sh approve-direction"
            )
            return result.text
        return self.develop(require_approval=False) or result.text

    def approve_direction(self) -> str:
        """Owner accepts the Director's brief, or overrides a pushback, then we plan."""
        direction = self.store.data.get("direction") or {}
        status = direction.get("status")
        if status not in ("pending", "pushed_back"):
            return "No direction is waiting. ./studio.sh plan \"a goal\" first."
        if status == "pushed_back":
            self.store.add_decision(
                "human",
                "Owner overrode the Director's pushback and approved the goal.",
                None,
            )
        else:
            self.store.add_decision("human", "Owner approved the direction.", None)
        self.store.set_direction(direction.get("goal") or self.store.goal, direction.get("brief", ""), "approved")
        return self.develop(require_approval=True)

    def develop(self, require_approval: bool = True) -> str:
        """Director records one outcome. The studio turns it into one task.

        There is no slicer. Cutting a playable outcome into two-file tasks is
        what made a request like "do this everywhere" impossible.
        """
        self.guard.begin_plan()
        direction = self.store.data.get("direction") or {}
        brief = direction.get("brief") or self.store.goal
        notes = ""
        for attempt in range(1, 3):
            try:
                planned = self.agents["director"].run(
                    "Your brief was approved. Record the statement of work for it "
                    "by calling record_sow once. One outcome. A second only if the "
                    "first cannot be proven without it. Everything else goes in "
                    "out_of_scope, not more outcomes. No files. Stay inside the "
                    "brief. If the bible does not settle something you need, "
                    "ask_human and stop instead of guessing. When it is recorded, "
                    "end with VERDICT: READY.\n\nBrief:\n"
                    + brief
                    + (f"\n\n{notes}" if notes else "")
                )
            except (LLMError, BudgetExceeded) as exc:
                self._log(f"\n!! Planning stopped: {exc}")
                return f"Planning stopped. {exc}"
            self.router.send("director", "human", "report", planned.text)
            asked = "ask_human" in planned.tool_calls or self.store.open_questions()
            if asked or parse_verdict(planned.text, default="") == "question":
                self._log("\nThe Director is asking you. Answer, then approve-direction again.")
                return planned.text
            if self.store.data.get("statement", {}).get("outcomes"):
                self.store.data["statement"]["status"] = "signed"
                self.store.save()
                break
            notes = (
                "You did not record a statement. Call record_sow now with the "
                "outcome from your brief, or ask_human if something is missing."
            )
            self._log(f"\nNo statement was recorded (pass {attempt} of 2).")
        else:
            self._log("\nThe statement was not recorded. Nothing will run.")
            return "Statement was not recorded."

        created = self._tasks_from_statement()
        if not created:
            self._log("\nThe statement had no outcome, so no task was created.")
            return planned.text
        self._log(
            "\nThe outcome is ready. Nothing has been edited yet.\n"
            "  ./studio.sh run"
        )
        return planned.text

    def _tasks_from_statement(self) -> list[dict]:
        """One task per signed outcome. The owner already approved the brief."""
        outcomes = (self.store.data.get("statement") or {}).get("outcomes") or []
        if not outcomes:
            return []
        milestone = self.store.add_milestone(
            outcomes[0]["title"],
            [item["done_when"] for item in outcomes],
        )
        milestone["status"] = "approved"
        created: list[dict] = []
        previous: str | None = None
        for index, item in enumerate(outcomes, start=1):
            done = str(item["done_when"]).strip()
            task = self.store.add_task(
                title=str(item["title"]).strip(),
                description=done,
                acceptance_criteria=[done, "run_tests passes"],
                milestone_id=milestone["id"],
                priority=index,
                files_to_touch=[],
                out_of_scope=str(item.get("out_of_scope") or "").strip()
                or "Do not invent a feature the outcome did not name.",
                depends_on=[previous] if previous else [],
                how_to_verify="run_tests",
            )
            created.append(task)
            previous = task["id"]
        self.store.save()
        return created

    def approve_plan(self) -> list[str]:
        """Move every proposed task to the backlog so run can pick it up."""
        approved: list[str] = []
        for task in self.store.data["tasks"]:
            if task["status"] == "proposed":
                self.store.update_task(task["id"], status="backlog",
                                       note="Owner approved the plan")
                approved.append(task["id"])
        for milestone in self.store.data["milestones"]:
            if milestone.get("status") == "proposed":
                milestone["status"] = "approved"
        self.store.save()
        return approved

    def _block_if_asking(self, result, outcome: TaskOutcome, task_id: str) -> bool:
        """If the Programmer asked the owner something, park the task and stop."""
        asked = "ask_human" in result.tool_calls
        blocked = parse_verdict(result.text, default="") == "blocked"
        if not asked and not blocked:
            return False
        questions = self.store.open_questions(task_id) or self.store.open_questions()
        ids = ", ".join(q["id"] for q in questions) or "unnumbered"
        note = f"Waiting on owner: {ids}"
        self.store.update_task(task_id, status="blocked", note=note)
        outcome.status = "blocked"
        outcome.log.append(note)
        self._log(f"\n?? Question for you ({ids}). Task parked. ./studio.sh questions")
        return True

    def _suite_proved(self, result, task_id: str, first_result: int) -> bool:
        """Only the latest run for this task in this attempt can approve it."""
        if "run_tests" not in result.tool_calls:
            # Offline scripted demos simulate the suite without invoking tools.
            return bool(config.OFFLINE and "SUITE: PASS" in (result.text or ""))
        recent = self.store.data["test_results"][first_result:]
        latest = next((r for r in reversed(recent) if r["task_id"] == task_id), None)
        return bool(latest and latest["passed"] and latest.get("game_digest") == game_digest())

    # -- one outcome, one programmer ---------------------------------------

    def run_task(self, task_id: str) -> TaskOutcome:
        task = self.store.get_task(task_id)
        outcome = TaskOutcome(task_id=task_id, status=task["status"], cycles=0, usd=0.0)

        if task["status"] == "proposed":
            outcome.status = "proposed"
            outcome.log.append("Plan is not approved yet. ./studio.sh approve-plan")
            self._log(f"\n=== {task_id} is still a proposal. Approve the plan first. ===")
            return outcome

        if task["status"] == "cancelled":
            outcome.status = "cancelled"
            outcome.log.append("This task was cancelled. It will not run.")
            self._log(f"\n=== {task_id} was cancelled. It will not run. ===")
            return outcome

        if task["status"] == "blocked":
            outcome.status = "blocked"
            outcome.log.append(
                f"Stopped. One more try: ./studio.sh retry {task_id}. "
                f"Or drop it: ./studio.sh cancel {task_id}."
            )
            self._log(f"\n=== {task_id} is stopped. retry once, or cancel. ===")
            return outcome

        one_more = bool(task.get("one_more_attempt"))
        attempts = 1 if one_more else config.BUDGET.max_revision_cycles
        if one_more:
            self.store.update_task(task_id, one_more_attempt=False)

        self._log(f"\n=== {task_id}: {task['title']} ===")
        self._log(
            f"Up to {attempts} attempt(s). "
            "One attempt is the Programmer doing the outcome and running the suite."
        )
        criteria = "\n".join(f"  - {c}" for c in task["acceptance_criteria"])
        prior = self.store.latest_feedback(task_id)
        feedback = f"Owner feedback from play:\n{prior}\n\n" if prior else ""
        notes = ""

        self.store.update_task(task_id, status="in_progress", assignee="programmer")
        self.router.send(
            "director", "programmer", "assign",
            f"{task['title']}\n\n{task['description']}\n\nDone when:\n{criteria}",
            task_id,
        )

        try:
            for cycle in range(1, attempts + 1):
                outcome.cycles = cycle
                self._log(f"\n--- Attempt {cycle} of {attempts}: Programmer ---")
                instruction = (
                    "Do this outcome. If it applies in more than one place, "
                    "do it in every place that already has that pattern. "
                    "Read the Places list. Copy the pattern that already exists. "
                    "You may change files under game/, up to 24, including tests. "
                    "Do not invent a product, story, or scope decision. If the "
                    "bible does not settle something you need, ask_human and stop. "
                    "Before you report, run run_tests and fix failures that your "
                    "edit caused. If you changed a scene, also run check_scene on it. "
                    "Then report the files and the suite result.\n\n"
                    f"Outcome: {task['title']}\n{task['description']}\n\n"
                    f"Done when:\n{criteria}\n\n"
                    f"Out of scope: {task.get('out_of_scope') or 'none'}\n\n"
                    + feedback
                    + (f"Previous attempt:\n{notes}\n" if notes else "")
                )
                before_paths = dirty_paths()
                first_result = len(self.store.data["test_results"])
                work = self.agents["programmer"].run(instruction, task_id)
                outcome.usd += work.usd
                if self._block_if_asking(work, outcome, task_id):
                    return outcome
                self.router.send("programmer", "human", "report", work.text, task_id)

                if work.stopped_reason == "max_turns":
                    notes = (
                        "You used every turn and did not finish. "
                        "Finish the outcome, run run_tests, and report."
                    )
                    outcome.log.append(f"Attempt {cycle}: Programmer used every step and did not finish")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note=f"Attempt {cycle}: Programmer used every step and did not finish.",
                    )
                    self._log("\nProgrammer did not finish.")
                    continue

                after_paths = dirty_paths()
                if before_paths is not None and after_paths is not None:
                    problems = scope_problems(before_paths, after_paths)
                    if problems:
                        notes = "Stay inside game/, at most 24 files.\n" + "\n".join(problems)
                        outcome.log.append(f"Attempt {cycle}: {problems[0]}")
                        self.store.update_task(
                            task_id, status="needs_revision",
                            revision_count=task["revision_count"] + cycle,
                            note=f"Attempt {cycle}: {problems[0]}",
                        )
                        self._log("\nScope drift.")
                        continue

                if not self._suite_proved(work, task_id, first_result):
                    notes = (
                        "The suite must pass after your last edit. Call run_tests, fix failures "
                        "your edit caused, and report the result."
                    )
                    outcome.log.append(f"Attempt {cycle}: no passing suite for the current files")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note=f"Attempt {cycle}: no passing suite for the current files.",
                    )
                    self._log("\nNo passing suite for the current files.")
                    continue

                self.store.update_task(
                    task_id, status="done", assignee=None,
                    note="Programmer finished the outcome and ran the suite",
                )
                outcome.status = "done"
                outcome.log.append(f"Attempt {cycle}: approved")
                self._log(f"\n=== {task_id} DONE (${outcome.usd:.4f}) ===")
                return outcome

            problem = _first_line(notes) if notes else "the last attempt did not pass"
            self.store.update_task(
                task_id, status="blocked",
                note=f"Stopped after {outcome.cycles} attempts. Last problem: {problem}",
            )
            outcome.status = "blocked"
            outcome.log.append(
                f"Stopped after {outcome.cycles} attempts. Last problem: {problem}"
            )
            self._log(
                f"\n=== {task_id} stopped after {outcome.cycles} attempts. "
                f"./studio.sh retry {task_id}  or  ./studio.sh cancel {task_id} ==="
            )
            return outcome

        except (BudgetExceeded, ApprovalRequired) as exc:
            self.store.update_task(
                task_id,
                status="blocked",
                note=f"Stopped: {exc}",
            )
            outcome.status = "blocked"
            outcome.log.append(str(exc))
            outcome.log.append(
                f"One more try: ./studio.sh retry {task_id}. "
                f"Or drop it: ./studio.sh cancel {task_id}."
            )
            self._log(f"\n!! Stopped on budget: {exc}")
            return outcome
        except LLMError as exc:
            self.store.update_task(task_id, status="needs_revision", note=str(exc))
            outcome.status = "needs_revision"
            outcome.log.append(str(exc))
            self._log(f"\n!! Model call failed. Files on disk are kept. {exc}")
            return outcome

    # -- run several tasks -------------------------------------------------

    def run_next(self, limit: int = 1) -> list[TaskOutcome]:
        outcomes = []
        for _ in range(limit):
            task = self.store.next_task()
            if task is None:
                self._log("No tasks ready to work on.")
                break
            outcomes.append(self.run_task(task["id"]))
            if outcomes[-1].status == "blocked":
                self._log("Stopping: a task is blocked and needs your input.")
                break
        return outcomes
