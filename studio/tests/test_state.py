"""State has to survive restarts, so the important test is that a second Store
opened on the same file sees everything the first one wrote."""

from __future__ import annotations

import pytest

from studio.state import Store


def test_survives_a_restart(tmp_path):
    path = tmp_path / "state.json"
    first = Store(path)
    first.set_goal("Ship a playable room")
    task = first.add_task("Player movement", "Move in four directions", ["moves up"])

    reopened = Store(path)
    assert reopened.goal == "Ship a playable room"
    assert reopened.get_task(task["id"])["title"] == "Player movement"


def test_a_task_requires_acceptance_criteria(store):
    with pytest.raises(ValueError, match="acceptance criterion"):
        store.add_task("Vague task", "Make it good", [])


def test_task_ids_increment(store):
    first = store.add_task("A", "d", ["c"])
    second = store.add_task("B", "d", ["c"])
    assert (first["id"], second["id"]) == ("T001", "T002")


def test_status_changes_are_recorded_in_history(store):
    task = store.add_task("A", "d", ["c"])
    store.update_task(task["id"], status="in_progress", note="handed to programmer")
    history = store.get_task(task["id"])["history"]
    assert history[-1]["changes"]["status"] == "in_progress"
    assert history[-1]["note"] == "handed to programmer"


def test_invalid_status_is_rejected(store):
    task = store.add_task("A", "d", ["c"])
    with pytest.raises(ValueError, match="Invalid status"):
        store.update_task(task["id"], status="vibing")


def test_next_task_respects_priority(store):
    store.add_task("Low", "d", ["c"], priority=5)
    urgent = store.add_task("Urgent", "d", ["c"], priority=1)
    assert store.next_task()["id"] == urgent["id"]


def test_next_task_ignores_finished_work(store):
    task = store.add_task("Only task", "d", ["c"])
    store.update_task(task["id"], status="done")
    assert store.next_task() is None


def test_next_task_waits_for_dependencies(store):
    first = store.add_task("Interior boots", "d", ["scene exists", "tests pass"], priority=1)
    second = store.add_task(
        "Door enters interior",
        "d",
        ["door changes scene", "tests pass"],
        priority=2,
        depends_on=[first["id"]],
    )
    assert store.next_task()["id"] == first["id"]
    store.update_task(first["id"], status="done")
    assert store.next_task()["id"] == second["id"]


def test_missing_dependency_is_rejected(store):
    with pytest.raises(KeyError):
        store.add_task("Door", "d", ["c1", "c2"], depends_on=["T999"])


def test_next_task_picks_up_revisions(store):
    task = store.add_task("Only task", "d", ["c"])
    store.update_task(task["id"], status="needs_revision")
    assert store.next_task()["id"] == task["id"]


def test_cancel_drops_an_in_flight_task_from_the_queue(store):
    task = store.add_task("House", "Build it", ["room boots", "door works"])
    store.update_task(task["id"], status="in_progress")
    store.add_question("programmer", "Which door?", "bible is open", "scope", task_id=task["id"])
    store.cancel_task(task["id"], "Do not want this interior.")
    assert store.get_task(task["id"])["status"] == "cancelled"
    assert store.next_task() is None
    assert store.open_questions() == []
    finished = store.add_task("Fence", "Repair it", ["fence is whole", "tests pass"])
    store.update_task(finished["id"], status="done")
    with pytest.raises(ValueError):
        store.cancel_task(finished["id"])


def test_spend_accumulates_per_task_and_per_day(store):
    store.record_spend("T001", 0.01)
    store.record_spend("T001", 0.02)
    assert store.spend_for_task("T001") == pytest.approx(0.03)
    assert store.spend_today() == pytest.approx(0.03)
    assert store.calls_for_task("T001") == 2
