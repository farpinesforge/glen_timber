"""Routing rules exist so that one agent always owns the pass/fail decision.

The interesting cases are the edges that are deliberately *missing*.
"""

from __future__ import annotations

import pytest

from studio.workflows import Router, RoutingError


def test_manager_can_delegate_to_the_lead(store):
    Router(store, verbose=False).send("studio_manager", "programming_lead", "assign", "do this")


def test_lead_can_assign_to_the_programmer(store):
    Router(store, verbose=False).send("programming_lead", "programmer", "assign", "do this")


def test_programmer_reports_back_to_the_lead(store):
    Router(store, verbose=False).send("programmer", "programming_lead", "report", "done")


def test_programmer_cannot_bypass_the_lead_to_reach_qa(store):
    with pytest.raises(RoutingError, match="not allowed"):
        Router(store, verbose=False).send("programmer", "qa_tester", "review", "check this")


def test_qa_cannot_reach_the_programmer_directly(store):
    with pytest.raises(RoutingError, match="not allowed"):
        Router(store, verbose=False).send("qa_tester", "programmer", "reject", "broken")


def test_programmer_cannot_report_straight_to_the_manager(store):
    with pytest.raises(RoutingError, match="not allowed"):
        Router(store, verbose=False).send("programmer", "studio_manager", "report", "done")


def test_messages_are_persisted_for_later_inspection(store):
    Router(store, verbose=False).send(
        "studio_manager", "programming_lead", "assign", "build it", task_id="T001"
    )
    logged = store.data["messages"][-1]
    assert (logged["from"], logged["to"], logged["task_id"]) == (
        "studio_manager", "programming_lead", "T001",
    )


def test_the_graph_can_be_rewired_without_code_changes(store):
    """Proves the routing rules are data, not logic. This is what lets us add a
    Designer or a second Programmer later by editing one list."""
    flat = Router(store, edges=[("programmer", "qa_tester")], verbose=False)
    flat.send("programmer", "qa_tester", "review", "check this")
    with pytest.raises(RoutingError):
        flat.send("studio_manager", "programming_lead", "assign", "do this")
