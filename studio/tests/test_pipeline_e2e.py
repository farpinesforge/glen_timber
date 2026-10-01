"""End-to-end proof that one approved outcome reaches the Programmer.

The models are faked, so this costs nothing. The tools are real: the file
edit below genuinely happens on disk.
"""

from __future__ import annotations

import pytest

from studio import config, llm
from studio.demo import PROBE_BEFORE, ScriptedStudio
from studio.llm import LLMResponse, ToolCall
from studio.workflows import Studio

PROBE_PATH = "game/scripts/_e2e_probe.gd"
PROBE_FILE = config.REPO_ROOT / PROBE_PATH


@pytest.fixture
def probe_file():
    """A real file under game/ for the Programmer to edit, cleaned up after."""
    PROBE_FILE.parent.mkdir(parents=True, exist_ok=True)
    PROBE_FILE.write_text(PROBE_BEFORE, encoding="utf-8")
    yield PROBE_FILE
    PROBE_FILE.unlink(missing_ok=True)


def test_a_task_flows_through_the_whole_studio(store, probe_file):
    scripted = ScriptedStudio(probe_path=PROBE_PATH)
    llm.set_fake_handler(scripted)

    studio = Studio(store=store, verbose=False)
    studio.plan("Give the probe script a usable movement speed", require_approval=False)
    assert len(store.data["tasks"]) == 1
    task = store.data["tasks"][0]
    assert task["status"] == "backlog"
    assert task["acceptance_criteria"]

    outcome = studio.run_task(task["id"])

    assert outcome.status == "done", f"task did not complete: {outcome.log}"
    assert outcome.cycles == 1, "a clean task should not need a revision cycle"
    assert store.get_task(task["id"])["status"] == "done"
    assert "@export var speed: float = 120.0" in probe_file.read_text(encoding="utf-8")

    hops = [(m["from"], m["to"]) for m in store.data["messages"]]
    assert ("human", "director") in hops
    assert ("director", "programmer") in hops
    assert ("programmer", "human") in hops
    assert not any(role in {sender, recipient} for sender, recipient in hops for role in ("slicer", "programming_lead", "qa_tester"))
    assert store.spend_for_task(task["id"]) > 0


def test_a_plan_is_one_task_for_the_outcome(store):
    llm.set_fake_handler(ScriptedStudio(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    studio.plan("Give the probe script a usable movement speed", require_approval=False)

    tasks = studio.store.data["tasks"]
    assert len(tasks) == 1
    assert tasks[0]["title"] == "Give the probe a usable movement speed"
    assert tasks[0]["how_to_verify"] == "run_tests"
    assert studio.store.data["statement"]["status"] == "signed"
    assert studio.store.next_task()["id"] == tasks[0]["id"]


def test_a_report_without_the_suite_does_not_close_the_task(store, probe_file):
    class NoSuite(ScriptedStudio):
        def _programmer(self, turn, last_user, last_tool):
            return LLMResponse(text="I changed the speed.", usd=self.COST_PER_CALL)

    llm.set_fake_handler(NoSuite(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    task = store.add_task("Probe speed", "Set it", ["speed defaults to 120.0", "run_tests passes"])
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    assert outcome.cycles == config.BUDGET.max_revision_cycles
    assert "suite" in (store.get_task(task["id"])["history"][-1].get("note") or "").lower()


def test_a_programmer_who_never_finishes_is_stopped(store, probe_file):
    class Spins(ScriptedStudio):
        def _programmer(self, turn, last_user, last_tool):
            return LLMResponse(
                tool_calls=[
                    ToolCall(id="c", name="read_file", arguments={"path": self.probe_path})
                ],
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(Spins(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is exported", "speed defaults to 120.0"],
        out_of_scope="Do not change any other file.",
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    assert outcome.cycles == config.BUDGET.max_revision_cycles


def test_a_runaway_loop_is_stopped_by_the_budget(store, probe_file):
    """A model that only ever asks for more tool calls must be cut off."""

    def greedy(model, messages, tools):
        return LLMResponse(
            tool_calls=[
                ToolCall(id="c", name="read_file", arguments={"path": "game/project.godot"})
            ],
            usd=0.25,
        )

    llm.set_fake_handler(greedy)
    studio = Studio(store=store, verbose=False)
    task = store.add_task("Runaway", "Loop forever", ["never satisfied", "run_tests passes"])
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    assert store.spend_for_task(task["id"]) <= config.BUDGET.max_usd_per_task + 0.25


def test_owner_feedback_reaches_the_programmer(store, probe_file):
    class Remembers(ScriptedStudio):
        def _programmer(self, turn, last_user, last_tool):
            self.heard = last_user
            return LLMResponse(text="SUITE: PASS", usd=self.COST_PER_CALL)

    scripted = Remembers(probe_path=PROBE_PATH)
    llm.set_fake_handler(scripted)
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed defaults to 120.0", "run_tests passes"],
    )
    store.update_task(task["id"], status="done")
    store.add_feedback(task["id"], "The screen was grey and he stood in the middle.")
    outcome = studio.run_task(task["id"])

    assert outcome.status == "done", outcome.log
    assert "grey" in scripted.heard


def test_demo_is_runnable_and_self_cleaning():
    """The demo is the first thing a new user runs, so it gets a test."""
    from studio.demo import PROBE_FILE as demo_probe
    from studio.demo import run_demo

    assert run_demo() == 0
    assert not demo_probe.exists(), "the demo must clean up its scratch file"
