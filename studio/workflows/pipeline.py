"""The work cycle: how a task travels through the studio and comes back.

    Studio Manager --assign--> Programming Lead --assign--> Programmer
                                      |                         |
                                      |<-------- report --------+
                                      |
                                      +--review--> QA Tester --report--> Lead
                                      |
    Studio Manager <---report---------+

Agents signal their judgement by ending a reply with a verdict line:

    VERDICT: APPROVE   the work meets the acceptance criteria
    VERDICT: REVISE    send it back down with the notes above
    VERDICT: BLOCKED   a human needs to decide something

Parsing one line is cruder than a second structured model call, but it is free,
deterministic, and easy to debug. Swap it for structured output later if the
agents prove unreliable at it.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field

from studio import config
from studio.agents import build_agent
from studio.budget import ApprovalRequired, BudgetExceeded, BudgetGuard
from studio.llm import LLMError
from studio.state import Store
from studio.workflows.router import Router

VERDICT_RE = re.compile(r"VERDICT:\s*(APPROVE|REVISE|BLOCKED)", re.IGNORECASE)


def parse_verdict(text: str, default: str = "revise") -> str:
    match = VERDICT_RE.search(text or "")
    return match.group(1).lower() if match else default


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
        """Ask the Studio Manager to turn a goal into milestones and tasks.

        When the milestone gate is on (the default), new work is left as
        `proposed` until the owner runs approve-plan. Tests pass
        require_approval=False so they can exercise the rest of the pipeline.
        """
        if require_approval is None:
            require_approval = config.GATES.get("milestone", True)

        before_tasks = {t["id"] for t in self.store.data["tasks"]}
        before_milestones = {m["id"] for m in self.store.data["milestones"]}

        self.store.set_goal(goal)
        self.router.send("human", "studio_manager", "assign", goal)
        from studio.owner import settled_block

        settled = settled_block(self.store)
        extra = ("\n\n" + settled) if settled else ""
        try:
            result = self.agents["studio_manager"].run(
                "Break this goal into one milestone and several tiny tasks a cheap "
                "model (Luna) can finish in one short pass each. Slice by MUST "
                "sentences: one outcome, 2–4 criteria, at most 4 files. Order them: "
                "first task priority 1; each later task priority 2, 3, … and "
                "depends_on the previous task id. A new scene, a door, and leaving "
                "again are three tasks, not one. Cite the game bible. If the bible "
                "leaves the goal open, ask_human. Use create_milestone and "
                "create_task. When finished, summarise the run order.\n\nGoal: " + goal
                + extra
            )
        except LLMError as exc:
            self._log(f"\n!! Plan stopped: {exc}")
            return f"Plan stopped. {exc}"
        self.router.send("studio_manager", "human", "report", result.text)

        if require_approval:
            for task in self.store.data["tasks"]:
                if task["id"] not in before_tasks and task["status"] == "backlog":
                    self.store.update_task(task["id"], status="proposed",
                                           note="Waiting on owner to approve the plan")
            for milestone in self.store.data["milestones"]:
                if milestone["id"] not in before_milestones:
                    milestone["status"] = "proposed"
            self.store.save()
            self._log(
                "\nPlan is proposed, not started. Review it, then:\n"
                "  ./studio.sh approve-plan"
            )
        return result.text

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

    # -- one task through the full cycle -----------------------------------

    def run_task(self, task_id: str) -> TaskOutcome:
        task = self.store.get_task(task_id)
        outcome = TaskOutcome(task_id=task_id, status=task["status"], cycles=0, usd=0.0)

        if task["status"] == "proposed":
            outcome.status = "proposed"
            outcome.log.append("Plan is not approved yet. ./studio.sh approve-plan")
            self._log(f"\n=== {task_id} is still a proposal. Approve the plan first. ===")
            return outcome

        self._log(f"\n=== {task_id}: {task['title']} ===")
        criteria = "\n".join(f"  - {c}" for c in task["acceptance_criteria"])

        self.store.update_task(task_id, status="assigned", assignee="programming_lead")
        self.router.send(
            "studio_manager", "programming_lead", "assign",
            f"{task['title']}\n\n{task['description']}\n\nDone when:\n{criteria}",
            task_id,
        )

        notes = ""  # revision notes carried down from the previous cycle

        try:
            for cycle in range(1, config.BUDGET.max_revision_cycles + 1):
                outcome.cycles = cycle
                self._log(f"\n--- cycle {cycle} of {config.BUDGET.max_revision_cycles} ---")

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
                    outcome.log.append(f"cycle {cycle}: Lead rejected the code")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note="Lead rejected during code review",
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
                qa = self.agents["qa_tester"].run(
                    "Verify the task against each acceptance criterion. Run the tests and "
                    "the Godot boot check. Report each criterion as MET or NOT MET with "
                    "evidence. End with VERDICT: APPROVE or VERDICT: REVISE.",
                    task_id,
                )
                outcome.usd += qa.usd
                if self._block_if_asking(qa, outcome, task_id):
                    return outcome
                self.router.send("qa_tester", "programming_lead", "report", qa.text, task_id)

                if parse_verdict(qa.text) == "revise":
                    notes = qa.text
                    outcome.log.append(f"cycle {cycle}: QA found problems")
                    self.store.update_task(
                        task_id, status="needs_revision",
                        revision_count=task["revision_count"] + cycle,
                        note="QA rejected",
                    )
                    self.router.send("programming_lead", "programmer", "reject", qa.text, task_id)
                    continue

                # 5. Lead reports up; the Manager makes the final call.
                self.router.send(
                    "programming_lead", "studio_manager", "report",
                    f"Programmer:\n{work.text}\n\nQA:\n{qa.text}", task_id,
                )
                verdict = self.agents["studio_manager"].run(
                    "The Programming Lead reports the task is complete. Check it against "
                    "every acceptance criterion. Approve only if all of them are met. "
                    "End with VERDICT: APPROVE or VERDICT: REVISE.\n\n"
                    f"Programmer:\n{work.text}\n\nQA:\n{qa.text}",
                    task_id,
                )
                outcome.usd += verdict.usd
                if self._block_if_asking(verdict, outcome, task_id):
                    return outcome

                if parse_verdict(verdict.text) == "approve":
                    self.store.update_task(task_id, status="done", assignee=None,
                                           note="Approved by Studio Manager")
                    outcome.status = "done"
                    outcome.log.append(f"cycle {cycle}: approved")
                    self._log(f"\n=== {task_id} DONE (${outcome.usd:.4f}) ===")
                    return outcome

                notes = verdict.text
                outcome.log.append(f"cycle {cycle}: Manager sent it back")
                self.store.update_task(task_id, status="needs_revision",
                                       note="Manager rejected")

            # Ran out of revision cycles.
            self.store.update_task(task_id, status="blocked",
                                   note="Exhausted revision cycles; needs a human")
            outcome.status = "blocked"
            self._log(f"\n=== {task_id} BLOCKED after {outcome.cycles} cycles ===")
            return outcome

        except (BudgetExceeded, ApprovalRequired) as exc:
            self.store.update_task(task_id, status="blocked", note=str(exc))
            outcome.status = "blocked"
            outcome.log.append(str(exc))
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
