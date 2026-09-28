"""The work cycle: how a task travels through the studio and comes back.

    Director -> Planner -> Slicer -> Programming Lead -> Programmer
                                      |                      |
                                      |<------- report ------+
                                      |
                                      +--review--> QA -> report --> Lead

Agents signal their judgement by ending a reply with a verdict line:

    VERDICT: APPROVE   the work meets the acceptance criteria
    VERDICT: REVISE    send it back down with the notes above
    VERDICT: BLOCKED   a human needs to decide something

Parsing one line is cruder than a second structured model call, but it is free,
deterministic, and easy to debug. Swap it for structured output later if the
agents prove unreliable at it.
"""

from __future__ import annotations

import json
import re
from dataclasses import dataclass, field

from studio import config
from studio.agents import build_agent
from studio.budget import ApprovalRequired, BudgetExceeded, BudgetGuard
from studio.llm import LLMError
from studio.state import Store
from studio.task_quality import NOT_MET_LINE, drifted_paths, qa_report_problems, slice_problems
from studio.tools.git import dirty_paths
from studio.workflows.router import Router

VERDICT_RE = re.compile(
    r"VERDICT:\s*(APPROVE|REVISE|BLOCKED|READY|PUSHBACK|QUESTION|RESPLIT)",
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
        """Director reviews a goal. The Planner does not run until the owner agrees.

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
                "Review this goal. Cite the bible. If it is unclear or it fights "
                "the game, PUSHBACK or ask_human. If it fits, write a BRIEF the "
                "Planner can follow and end with VERDICT: READY. Do not create tasks.\n\n"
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
                "Owner overrode the Director and sent the goal to the Planner.",
                None,
            )
        else:
            self.store.add_decision("human", "Owner approved the direction.", None)
        self.store.set_direction(direction.get("goal") or self.store.goal, direction.get("brief", ""), "approved")
        return self.develop(require_approval=True)

    def develop(self, require_approval: bool = True) -> str:
        """Planner writes the statement, Director signs it, Slicer cuts tasks."""
        self.guard.begin_plan()
        direction = self.store.data.get("direction") or {}
        brief = direction.get("brief") or self.store.goal
        notes = ""
        signed = False
        for attempt in range(1, 3):
            try:
                planned = self.agents["planner"].run(
                    "Write a statement of work for this brief. Call record_sow. "
                    "One outcome. A second only if the first cannot be proven without it. "
                    "Everything else goes in out_of_scope, not more outcomes. "
                    "No files. If you cannot proceed, end with VERDICT: QUESTION.\n\nBrief:\n"
                    + brief
                    + (f"\n\nDirector's notes:\n{notes}" if notes else "")
                )
            except (LLMError, BudgetExceeded) as exc:
                self._log(f"\n!! Planning stopped: {exc}")
                return f"Planning stopped. {exc}"
            self.router.send("planner", "director", "report", planned.text)
            if parse_verdict(planned.text, default="") == "question" or not self.store.data.get("statement", {}).get("outcomes"):
                question = planned.text or "The Planner could not write a statement."
                try:
                    self.agents["director"].run(
                        "The Planner is blocked. Either answer from the bible in your reply, "
                        "or call ask_human and stop. Do not invent the missing decision.\n\n"
                        + question
                    )
                except (LLMError, BudgetExceeded) as exc:
                    self._log(f"\n!! Planning stopped: {exc}")
                    return f"Planning stopped. {exc}"
                if self.store.open_questions():
                    self._log("\nThe Director is asking you. Answer, then approve-direction again.")
                    return planned.text
                notes = "State the outcomes again, using the Director's last reply."
                continue

            try:
                review = self.agents["director"].run(
                    "Sign this statement of work, or send it back. Do not add outcomes. "
                    "End with VERDICT: APPROVE or VERDICT: REVISE.\n\n"
                    + json.dumps(self.store.data["statement"]["outcomes"], indent=2)
                )
            except (LLMError, BudgetExceeded) as exc:
                self._log(f"\n!! Planning stopped: {exc}")
                return f"Planning stopped. {exc}"
            self.router.send("director", "planner", "review", review.text)
            if parse_verdict(review.text, default="revise") == "approve":
                self.store.data["statement"]["status"] = "signed"
                self.store.save()
                signed = True
                break
            notes = review.text
            self._log(f"\nDirector sent the statement back (pass {attempt} of 2).")

        if not signed:
            self._log("\nThe statement was not signed. It will not be sliced.")
            return "Statement was not signed."

        before_tasks = {t["id"] for t in self.store.data["tasks"]}
        before_milestones = {m["id"] for m in self.store.data["milestones"]}
        self.router.send("director", "slicer", "assign", "Slice the signed statement.")
        try:
            sliced = self.agents["slicer"].run(
                "Cut each outcome into the smallest tasks a weak model can finish. "
                "One edit per task: exactly 2 criteria, at most 2 files, out_of_scope, "
                "and how_to_verify naming run_tests, run_godot_check, or read_file. "
                "A map-edge change, a marker, and a walk check are three tasks, ordered. "
                "At most 3 tasks per outcome. First task priority 1 and no depends_on. "
                "Each later task depends_on the previous id. Do not merge outcomes. "
                "If it still will not fit, VERDICT: RESPLIT.\n\n"
                + json.dumps(self.store.data["statement"]["outcomes"], indent=2)
            )
        except (LLMError, BudgetExceeded) as exc:
            self._hold_for_approval(before_tasks, require_approval)
            self._log(f"\n!! Slicing stopped: {exc}")
            return f"Slicing stopped. {exc}"

        new_tasks = [t for t in self.store.data["tasks"] if t["id"] not in before_tasks]
        expected = len((self.store.data.get("statement") or {}).get("outcomes") or [])
        too_wide = bool(slice_problems(len(new_tasks), expected))
        unfinished = sliced.stopped_reason == "max_turns"
        if parse_verdict(sliced.text, default="") == "resplit" or too_wide or unfinished:
            drop_ids = {t["id"] for t in new_tasks}
            self.store.data["tasks"] = [t for t in self.store.data["tasks"] if t["id"] not in drop_ids]
            self.store.data["milestones"] = [
                m for m in self.store.data["milestones"] if m["id"] in before_milestones
            ]
            statement = self.store.data.get("statement") or {}
            statement["status"] = "needs_resplit"
            self.store.data["statement"] = statement
            self.store.save()
            self._log(
                "\nThe slice is not a complete board, so nothing was proposed. "
                "Shrink the goal and plan again."
            )
            return sliced.text
        if require_approval:
            for task in new_tasks:
                if task["status"] == "backlog":
                    self.store.update_task(task["id"], status="proposed",
                                           note="Waiting on owner to approve the plan")
            for milestone in self.store.data["milestones"]:
                if milestone["id"] not in before_milestones:
                    milestone["status"] = "proposed"
            self.store.save()
            self._log(
                "\nTasks are proposed, not started. Read the board, then:\n"
                "  ./studio.sh approve-plan"
            )
        if not new_tasks:
            self._log("\nThe Slicer did not create any tasks.")
        return sliced.text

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

    def _hold_for_approval(self, before_tasks: set[str], require_approval: bool) -> None:
        """A slice that dies mid-call must not become runnable work."""
        if not require_approval:
            return
        for task in self.store.data["tasks"]:
            if task["id"] not in before_tasks and task["status"] == "backlog":
                self.store.update_task(
                    task["id"],
                    status="proposed",
                    note="Slicing stopped. Read this before you approve it.",
                )

    def _block_if_asking(self, result, outcome: TaskOutcome, task_id: str) -> bool:
        """If the agent asked the owner something, park the task and stop."""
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

    def _qa_needs_another_look(self, text: str, criteria: list[str]) -> bool:
        """Approve was claimed without a failed criterion and without enough MET lines."""
        if parse_verdict(text, default="") == "revise":
            return False
        problems = qa_report_problems(text, criteria)
        if not problems:
            return False
        return not any("NOT MET" in problem for problem in problems)

    def _qa_verdict_contradicts(self, text: str, criteria: list[str]) -> bool:
        """Every criterion is MET, but the verdict says REVISE. The lines win."""
        return (
            parse_verdict(text, default="") == "revise"
            and not qa_report_problems(text, criteria)
        )

    def _qa_code_failed(self, text: str, criteria: list[str]) -> bool:
        problems = qa_report_problems(text, criteria)
        if any("NOT MET" in problem for problem in problems):
            return True
        return parse_verdict(text, default="") == "revise" and bool(problems)

    def _qa_proved(self, text: str, criteria: list[str]) -> bool:
        return (
            parse_verdict(text, default="") == "approve"
            and not qa_report_problems(text, criteria)
        )

    # -- one task through the full cycle -----------------------------------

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
            "One attempt is a brief, an edit, and a check."
        )
        criteria = "\n".join(f"  - {c}" for c in task["acceptance_criteria"])

        self.store.update_task(task_id, status="assigned", assignee="programming_lead")
        self.router.send(
            "slicer", "programming_lead", "assign",
            f"{task['title']}\n\n{task['description']}\n\nDone when:\n{criteria}",
            task_id,
        )

        prior = self.store.latest_feedback(task_id)
        notes = f"Owner feedback: {prior}" if prior else ""

        try:
            for cycle in range(1, attempts + 1):
                outcome.cycles = cycle
                self._log(
                    f"\n--- Attempt {cycle} of {attempts}: "
                    "Lead writes the brief, Programmer edits, Lead checks ---"
                )

                # 1. Lead briefs the Programmer.
                self.store.update_task(task_id, status="in_progress", assignee="programmer")
                brief = self.agents["programming_lead"].run(
                    "Brief the Programmer using exactly this shape:\n"
                    "FILES:\nMUST:\nMUST NOT:\nVERIFY:\nNOTES:\n"
                    "Stay inside the task's files_to_touch and out_of_scope. "
                    "Do not grow the job. If it is too big for Luna, ask_human to split it. "
                    "If the brief would invent a product decision the bible leaves "
                    "open, ask_human instead."
                    + (f"\n\nThis is a revision. Previous feedback:\n{notes}" if notes else ""),
                    task_id,
                )
                outcome.usd += brief.usd
                if self._block_if_asking(brief, outcome, task_id):
                    return outcome
                self.router.send("programming_lead", "programmer", "assign", brief.text, task_id)

                # 2. Programmer implements.
                before_paths = dirty_paths()
                work = self.agents["programmer"].run(
                    f"{brief.text}\n\nImplement this now using your tools, then report "
                    "which files you changed and what you verified. If you hit a "
                    "product decision the bible does not cover, ask_human and stop.",
                    task_id,
                )
                outcome.usd += work.usd
                if self._block_if_asking(work, outcome, task_id):
                    return outcome
                self.router.send("programmer", "programming_lead", "report", work.text, task_id)

                if work.stopped_reason == "max_turns":
                    notes = (
                        "You used every turn and did not finish. "
                        "Do the one edit in the brief, run the check, and report. "
                        "Do not explore."
                    )
                    outcome.log.append(f"Attempt {cycle}: Programmer used every step and did not finish")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note=f"Attempt {cycle}: Programmer used every step and did not finish.",
                    )
                    self.router.send("programming_lead", "programmer", "reject", notes, task_id)
                    self._log("\nProgrammer did not finish. Not sending an unfinished diff to review.")
                    continue

                after_paths = dirty_paths()
                if before_paths is not None and after_paths is not None:
                    drift = drifted_paths(
                        before_paths, after_paths, task.get("files_to_touch") or []
                    )
                    if drift:
                        notes = (
                            "You changed files outside files_to_touch. Revert them. "
                            "Stay inside the list:\n"
                            + "\n".join(f"- {path}" for path in drift)
                        )
                        outcome.log.append(f"Attempt {cycle}: changed a file that was not in the task")
                        self.store.update_task(
                            task_id, status="needs_revision",
                            revision_count=task["revision_count"] + cycle,
                            note=f"Attempt {cycle}: changed a file that was not in the task.",
                        )
                        self.router.send(
                            "programming_lead", "programmer", "reject", notes, task_id
                        )
                        self._log("\nScope drift. Not sending this to review.")
                        continue

                # 3. Lead reviews the code.
                self.store.update_task(task_id, status="in_review", assignee="programming_lead")
                review = self.agents["programming_lead"].run(
                    "The Programmer reports the following. Review the actual diff, not "
                    "just the claim. End with VERDICT: APPROVE or VERDICT: REVISE.\n\n"
                    + work.text,
                    task_id,
                )
                outcome.usd += review.usd
                if self._block_if_asking(review, outcome, task_id):
                    return outcome

                if parse_verdict(review.text) == "revise":
                    notes = review.text
                    reason = _first_line(review.text)
                    outcome.log.append(f"Attempt {cycle}: Lead sent it back — {reason}")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note=f"Attempt {cycle}: Lead sent it back. {reason}",
                    )
                    self.router.send("programming_lead", "programmer", "reject", review.text, task_id)
                    continue

                # 4. Lead hands off to QA.
                self.store.update_task(task_id, status="in_qa", assignee="qa_tester")
                self.router.send(
                    "programming_lead", "qa_tester", "review",
                    f"Verify this work against the acceptance criteria:\n{criteria}\n\n"
                    f"What the Programmer changed:\n{work.text}",
                    task_id,
                )
                verify = task.get("how_to_verify") or "run_tests and run_godot_check"
                qa = self.agents["qa_tester"].run(
                    "Verify every acceptance criterion. Do this check: "
                    + verify
                    + "\n\nWrite one line per criterion, exactly:\n"
                    "  <criterion>: MET (what you observed)\n"
                    "  <criterion>: NOT MET (what you observed)\n"
                    "APPROVE only when every line is MET. "
                    "Do not suggest a fix. End with VERDICT: APPROVE or VERDICT: REVISE.",
                    task_id,
                )
                outcome.usd += qa.usd
                if self._block_if_asking(qa, outcome, task_id):
                    return outcome
                self.router.send("qa_tester", "programming_lead", "report", qa.text, task_id)

                followup = ""
                if self._qa_verdict_contradicts(qa.text, task["acceptance_criteria"]):
                    followup = (
                        "Every criterion is already marked MET, and the verdict says REVISE. "
                        "Those cannot both be true. If a test or the boot check failed, "
                        "add a NOT MET line naming it. If the criteria are met, "
                        "end with VERDICT: APPROVE. Do not suggest a fix.\n\n"
                        + criteria
                    )
                elif self._qa_needs_another_look(qa.text, task["acceptance_criteria"]):
                    followup = (
                        "The last report cannot close the task. For each criterion, "
                        "one line: MET or NOT MET, plus what you observed. "
                        "APPROVE only if every line is MET. Do not suggest a fix.\n\n"
                        + criteria
                    )
                if followup:
                    qa = self.agents["qa_tester"].run(followup, task_id)
                    outcome.usd += qa.usd
                    if self._block_if_asking(qa, outcome, task_id):
                        return outcome
                    self.router.send("qa_tester", "programming_lead", "report", qa.text, task_id)

                contradicted = self._qa_verdict_contradicts(qa.text, task["acceptance_criteria"])
                if self._qa_code_failed(qa.text, task["acceptance_criteria"]):
                    notes = qa.text
                    outcome.log.append(f"Attempt {cycle}: QA found a problem — {_problem_line(qa.text)}")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note=f"Attempt {cycle}: QA found a problem. {_problem_line(qa.text)}",
                    )
                    self.router.send("programming_lead", "programmer", "reject", qa.text, task_id)
                    continue

                if not contradicted and not self._qa_proved(qa.text, task["acceptance_criteria"]):
                    note = (
                        "QA could not prove every criterion. The code was left as-is. "
                        f"One more try: ./studio.sh retry {task_id}. "
                        f"Or drop it: ./studio.sh cancel {task_id}."
                    )
                    self.store.update_task(task_id, status="blocked", note=note)
                    outcome.status = "blocked"
                    outcome.log.append(note)
                    self._log(f"\n=== {task_id} BLOCKED — QA did not prove it ===")
                    return outcome

                # Lead already approved the diff. QA approved the criteria.
                # That closes the task. A third model call would only wobble.
                self.store.update_task(task_id, status="done", assignee=None,
                                       note="Lead accepted the diff and QA approved")
                outcome.status = "done"
                outcome.log.append(f"Attempt {cycle}: approved")
                self._log(f"\n=== {task_id} DONE (${outcome.usd:.4f}) ===")
                return outcome

            # Ran out of attempts.
            problem = _problem_line(notes) if notes else "the last attempt did not pass"
            self.store.update_task(
                task_id, status="blocked",
                note=(
                    f"Stopped after {outcome.cycles} attempts. Last problem: {problem}"
                ),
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
