"""Routing rules exist so a message can only travel an allowed edge.

The Programmer reports to the owner. There is no Lead and no QA model in between.
"""

from __future__ import annotations

import pytest

from studio.workflows import Router, RoutingError


def test_the_director_can_hand_work_to_the_programmer(store):
    Router(store, verbose=False).send("director", "programmer", "assign", "do this")


def test_the_programmer_reports_to_the_owner(store):
    Router(store, verbose=False).send("programmer", "human", "report", "done")


def test_messages_are_persisted_for_later_inspection(store):
    Router(store, verbose=False).send(
        "director", "programmer", "assign", "build it", task_id="T001"
    )
    logged = store.data["messages"][-1]
    assert (logged["from"], logged["to"], logged["task_id"]) == (
        "director", "programmer", "T001",
    )


def test_the_graph_can_be_rewired_without_code_changes(store):
    """Proves the routing rules are data, not logic."""
    flat = Router(store, edges=[("programmer", "human")], verbose=False)
    flat.send("programmer", "human", "report", "done")
    with pytest.raises(RoutingError):
        flat.send("director", "programmer", "assign", "do this")
