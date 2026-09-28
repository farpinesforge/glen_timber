"""Budget limits are the difference between an experiment and a surprise bill.

The key property tested here: check() refuses *before* a call is made, so an
exceeded limit costs nothing.
"""

from __future__ import annotations

import pytest

from studio.budget import ApprovalRequired, BudgetExceeded, BudgetGuard
from studio.config import BudgetLimits

TIGHT = BudgetLimits(
    max_usd_per_task=0.10,
    max_usd_per_day=0.20,
    max_model_calls_per_task=3,
    max_revision_cycles=2,
    escalation_approval_usd=0.05,
)


def test_allows_calls_within_limits(store):
    BudgetGuard(store, TIGHT).check("T001")  # does not raise


def test_stops_at_the_task_budget(store):
    guard = BudgetGuard(store, TIGHT)
    guard.record("T001", 0.10)
    with pytest.raises(BudgetExceeded, match="budget"):
        guard.check("T001")


def test_stops_at_the_daily_budget(store):
    guard = BudgetGuard(store, TIGHT)
    for task_id in ("T001", "T002"):
        guard.record(task_id, 0.10)
    with pytest.raises(BudgetExceeded, match="Daily limit"):
        guard.check("T003")


def test_stops_at_the_call_limit_even_when_calls_are_free(store):
    guard = BudgetGuard(store, TIGHT)
    for _ in range(3):
        guard.record("T001", 0.0)
    with pytest.raises(BudgetExceeded, match="call limit"):
        guard.check("T001")


def test_expensive_calls_need_approval(store):
    guard = BudgetGuard(store, TIGHT, approve_expensive=False)
    with pytest.raises(ApprovalRequired, match="approval threshold"):
        guard.check("T001", projected_usd=0.20)


def test_approval_flag_permits_expensive_calls(store):
    BudgetGuard(store, TIGHT, approve_expensive=True).check("T001", projected_usd=0.20)


def test_planning_calls_do_not_use_up_a_task_allowance(store):
    guard = BudgetGuard(store, TIGHT)
    for _ in range(3):
        guard.record(None, 0.0)
    guard.check("T001")
    guard.check(None)


def test_planning_stops_at_its_own_call_limit(store):
    limits = BudgetLimits(
        max_usd_per_task=1,
        max_usd_per_day=5,
        max_usd_per_plan=1,
        max_model_calls_per_task=24,
        max_model_calls_per_plan=2,
        max_revision_cycles=2,
        escalation_approval_usd=1,
    )
    guard = BudgetGuard(store, limits)
    guard.begin_plan()
    guard.record(None, 0.0)
    guard.record(None, 0.0)
    with pytest.raises(BudgetExceeded, match="Planning hit its call limit"):
        guard.check(None)
    guard.begin_plan()
    guard.check(None)


def test_one_task_overspending_does_not_block_another(store):
    guard = BudgetGuard(store, TIGHT)
    guard.record("T001", 0.10)
    with pytest.raises(BudgetExceeded):
        guard.check("T001")
    guard.check("T002")  # a different task still has its own budget
