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


def test_a_letter_o_in_the_task_id_is_the_digit_zero(store):
    task = store.add_task("Return", "Walk back", ["the scene changes"])
    assert store.get_task("TO01")["id"] == task["id"]
    assert store.get_task("t1")["id"] == task["id"]
    store.add_feedback("TO01", "The forest was gray.")
    assert store.latest_feedback(task["id"]) == "The forest was gray."


def test_an_unknown_task_names_the_ids_that_exist(store):
    store.add_task("Return", "Walk back", ["the scene changes"])
    with pytest.raises(KeyError, match="digit zero") as caught:
        store.get_task("nope")
    assert "T001" in str(caught.value)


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


def test_withdraw_stops_an_answer_from_being_followed(store):
    from studio.owner import settled_block

    question = store.add_question("director", "Which edge?", "bible is open", "scope")
    store.answer_question(question["id"], "North, with a farm.")
    assert "farm" in settled_block(store)
    store.withdraw_answer(question["id"], "Not a farming sim.")
    assert "farm" not in settled_block(store)
    assert store.get_question(question["id"])["status"] == "withdrawn"
    with pytest.raises(ValueError):
        store.withdraw_answer(
            store.add_question("director", "Still open?", "why", "scope")["id"]
        )


def test_cancel_does_not_turn_its_question_into_a_settled_answer(store):
    from studio.owner import settled_block

    task = store.add_task("House", "Build it", ["room boots", "door works"])
    store.add_question("programmer", "Which door?", "bible is open", "scope", task_id=task["id"])
    store.cancel_task(task["id"])
    assert "Which door" not in settled_block(store)


def test_a_new_plan_replaces_only_unapproved_tasks(store):
    old = store.add_task("Old board", "d", ["one check", "two check"])
    store.update_task(old["id"], status="proposed")
    kept = store.add_task("Already approved", "d", ["one check", "two check"])
    replaced = store.retire_proposed_tasks()
    assert replaced == [old["id"]]
    assert store.get_task(old["id"])["status"] == "cancelled"
    assert store.get_task(kept["id"])["status"] == "backlog"


def test_feedback_sends_a_finished_task_back_once(store):
    from studio.owner import feedback_block

    task = store.add_task("Exit", "Wire it", ["trigger exists", "scene changes"])
    store.update_task(task["id"], status="done")
    store.add_feedback(task["id"], "the exit never fired")
    again = store.get_task(task["id"])
    assert again["status"] == "needs_revision"
    assert again["one_more_attempt"] is True
    assert store.latest_feedback(task["id"]) == "the exit never fired"
    assert "the exit never fired" in feedback_block(store)


def test_feedback_on_waiting_work_is_remembered_without_a_short_attempt(store):
    task = store.add_task("Exit", "Wire it", ["trigger exists", "scene changes"])
    store.add_feedback(task["id"], "make the box gold")
    kept = store.get_task(task["id"])
    assert kept["status"] == "backlog"
    assert not kept.get("one_more_attempt")


def test_feedback_refuses_a_cancelled_task(store):
    task = store.add_task("Exit", "Wire it", ["trigger exists", "scene changes"])
    store.cancel_task(task["id"])
    with pytest.raises(ValueError):
        store.add_feedback(task["id"], "still broken")


def test_retry_reopens_only_a_stopped_task(store):
    task = store.add_task("Exit", "Wire it", ["trigger exists", "scene changes"])
    store.update_task(task["id"], status="blocked", note="Stopped after 3 attempts.")
    store.reopen_task(task["id"])
    reopened = store.get_task(task["id"])
    assert reopened["status"] == "needs_revision"
    assert reopened["one_more_attempt"] is True
    with pytest.raises(ValueError):
        store.reopen_task(task["id"])


def test_show_history_keeps_notes_and_drops_status_dicts(store):
    from studio.board import format_history

    task = store.add_task("Exit", "Wire it", ["trigger exists", "scene changes"])
    store.update_task(task["id"], status="in_progress", assignee="programmer")
    store.update_task(task["id"], status="blocked", note="Stopped after 3 attempts. Last problem: mask is 1")
    text = format_history(store.get_task(task["id"]))
    assert "mask is 1" in text
    assert "assignee" not in text
    assert "{" not in text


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


def test_a_signed_statement_is_labelled_as_maybe_already_built(store):
    store.set_goal("add a forest south of town")
    store.set_statement(
        [
            {
                "title": "Village south exit reaches forest",
                "done_when": "The south trigger loads the forest.",
                "out_of_scope": "Props.",
            }
        ],
        status="signed",
    )
    text = store.summary()
    assert "Signed statement: Village south exit reaches forest" in text
    assert "may already be built" in text
    assert "Goal: add a forest south of town" in text


def test_spend_accumulates_per_task_and_per_day(store):
    store.record_spend("T001", 0.01)
    store.record_spend("T001", 0.02)
    assert store.spend_for_task("T001") == pytest.approx(0.03)
    assert store.spend_today() == pytest.approx(0.03)
    assert store.calls_for_task("T001") == 2
