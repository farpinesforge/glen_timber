"""Spending guard rails.

Every model call passes through `BudgetGuard.check()` *before* any money is
spent. If a limit would be crossed, the call raises instead of proceeding, so
the worst case of a runaway loop is a stopped run, not a surprise invoice.
"""

from __future__ import annotations

from studio import config
from studio.state import Store


class BudgetExceeded(Exception):
    """Raised before a model call that would breach a configured limit."""


class ApprovalRequired(Exception):
    """Raised when a call is expensive enough to need a human to say yes."""


class BudgetGuard:
    def __init__(self, store: Store, limits: config.BudgetLimits | None = None,
                 approve_expensive: bool = False):
        self.store = store
        self.limits = limits or config.BUDGET
        # When False, any call projected over escalation_approval_usd stops the
        # run rather than silently spending. The CLI flips this with --approve.
        self.approve_expensive = approve_expensive
        self._plan_calls = 0
        self._plan_usd = 0.0

    def begin_plan(self) -> None:
        """Start a fresh planning allowance. Earlier plans do not eat this one."""
        self._plan_calls = 0
        self._plan_usd = 0.0

    def check(self, task_id: str | None, projected_usd: float = 0.0) -> None:
        spent_today = self.store.spend_today()
        if spent_today >= self.limits.max_usd_per_day:
            raise BudgetExceeded(
                f"Daily limit reached: ${spent_today:.4f} of "
                f"${self.limits.max_usd_per_day:.2f} already spent today."
            )

        if task_id is None:
            if self._plan_calls >= self.limits.max_model_calls_per_plan:
                raise BudgetExceeded(
                    f"Planning hit its call limit: {self._plan_calls} of "
                    f"{self.limits.max_model_calls_per_plan} model calls."
                )
            if self._plan_usd >= self.limits.max_usd_per_plan:
                raise BudgetExceeded(
                    f"Planning hit its budget: ${self._plan_usd:.4f} of "
                    f"${self.limits.max_usd_per_plan:.2f}."
                )
        else:
            task_spend = self.store.spend_for_task(task_id)
            if task_spend >= self.limits.max_usd_per_task:
                raise BudgetExceeded(
                    f"Task {task_id} hit its budget: ${task_spend:.4f} of "
                    f"${self.limits.max_usd_per_task:.2f}."
                )

            calls = self.store.calls_for_task(task_id)
            if calls >= self.limits.max_model_calls_per_task:
                raise BudgetExceeded(
                    f"Task {task_id} hit its call limit: {calls} of "
                    f"{self.limits.max_model_calls_per_task} model calls."
                )

        if projected_usd > self.limits.escalation_approval_usd and not self.approve_expensive:
            raise ApprovalRequired(
                f"A call projected at ${projected_usd:.4f} exceeds the "
                f"${self.limits.escalation_approval_usd:.2f} approval threshold. "
                "Re-run with --approve to allow it."
            )

    def record(self, task_id: str | None, usd: float) -> None:
        self.store.record_spend(task_id, usd)
        if task_id is None:
            self._plan_calls += 1
            self._plan_usd += usd

    def remaining_today(self) -> float:
        return max(0.0, self.limits.max_usd_per_day - self.store.spend_today())

    def report(self) -> str:
        return (
            f"Spent today ${self.store.spend_today():.4f} / "
            f"${self.limits.max_usd_per_day:.2f} "
            f"(${self.remaining_today():.4f} remaining)"
        )
