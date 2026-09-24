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

    def plan(self, goal: str) -> str:
        """Ask the Studio Manager to turn a goal into milestones and tasks."""
        self.store.set_goal(goal)
        self.router.send("human", "studio_manager", "assign", goal)
        result = self.agents["studio_manager"].run(
            "Break this goal into one milestone and the smallest set of tasks that "
            "delivers it. Every task needs acceptance criteria QA can objectively "
            "verify. Use create_milestone and create_task. When you are finished, "
            "summarise the plan in a few sentences.\n\nGoal: " + goal
        )
        self.router.send("studio_manager", "human", "report", result.text)
        return result.text

    # -- one task through the full cycle -----------------------------------

    def run_task(self, task_id: str) -> TaskOutcome:
        task = self.store.get_task(task_id)
        outcome = TaskOutcome(task_id=task_id, status=task["status"], cycles=0, usd=0.0)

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
                    "Brief the Programmer on this task. State exactly which files to "
                    "change and what the code must do. Be concrete and short."
                    + (f"\n\nThis is a revision. Previous feedback:\n{notes}" if notes else ""),
                    task_id,
                )
                outcome.usd += brief.usd
                self.router.send("programming_lead", "programmer", "assign", brief.text, task_id)

                # 2. Programmer implements.
                work = self.agents["programmer"].run(
                    f"{brief.text}\n\nImplement this now using your tools, then report "
                    "which files you changed and what you verified.",
                    task_id,
                )
                outcome.usd += work.usd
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
