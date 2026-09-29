"""End-to-end proof that the studio actually works.

This is the test the whole foundation exists to pass. It runs one task through
every agent and asserts that:

  1. the Director, Planner, and Slicer create a task with acceptance criteria
  2. the Programming Lead receives it and briefs the Programmer
  3. the Programmer modifies a real file on disk
  4. QA inspects the result and verifies it against the criteria
  5. the Lead's earlier approval plus QA's approval closes the task
  6. the routing rules were respected at every hop

The models are faked (see studio/demo.py), so this costs nothing and needs no
API key. The tools are real: the file edit below genuinely happens on disk.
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

    # 1. Direction, statement, then one sliced task.
    studio.plan("Give the probe script a usable movement speed", require_approval=False)
    assert len(store.data["tasks"]) == 1
    task = store.data["tasks"][0]
    assert task["status"] == "backlog"
    assert task["acceptance_criteria"], "the Slicer must define done-ness"

    # 2-5. Down through the Lead to the Programmer and QA, then back up.
    outcome = studio.run_task(task["id"])

    assert outcome.status == "done", f"task did not complete: {outcome.log}"
    assert outcome.cycles == 1, "a clean task should not need a revision cycle"
    assert store.get_task(task["id"])["status"] == "done"

    # 3. The Programmer really changed the file on disk.
    assert "@export var speed: float = 120.0" in probe_file.read_text(encoding="utf-8")

    # 4. QA actually ran: it read the file, then judged it.
    assert "qa#1" in scripted.calls and "qa#2" in scripted.calls

    # 6. Every hop was a permitted edge, and the chain of command held.
    hops = [(m["from"], m["to"]) for m in store.data["messages"]]
    for required in [
        ("human", "director"),
        ("director", "slicer"),
        ("slicer", "programming_lead"),
        ("programming_lead", "programmer"),
        ("programmer", "programming_lead"),
        ("programming_lead", "qa_tester"),
        ("qa_tester", "programming_lead"),
    ]:
        assert required in hops, f"missing hop {required} in {hops}"

    # The Programmer and QA never spoke to each other directly.
    assert ("programmer", "qa_tester") not in hops
    assert ("qa_tester", "programmer") not in hops

    # Spend was tracked against the task.
    assert store.spend_for_task(task["id"]) > 0
    assert ("programming_lead", "director") not in hops


def test_an_unrelated_failing_test_does_not_block_finished_work(store, probe_file):
    """The T008 failure: QA proved every criterion, then failed the task for a
    test in a file it never touched. Those MET lines close the task."""

    class NoisyQA(ScriptedStudio):
        def _qa(self, turn, last_user, last_tool):
            return LLMResponse(
                text=(
                    "- speed is an @export variable: MET (read_file)\n"
                    "- speed defaults to 120.0: MET (read_file)\n"
                    "- test suite passes: NOT MET (test_northern_route_is_walkable failed)\n"
                    "VERDICT: REVISE"
                ),
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(NoisyQA(probe_path=PROBE_PATH))

    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is an @export variable", "speed defaults to 120.0"],
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "done", f"a proved task was blocked anyway: {outcome.log}"


def test_qa_cannot_hide_a_real_failure_behind_a_short_line(store, probe_file):
    """The safety net for the test above: a criterion with no MET line fails,
    however tersely QA worded it."""

    class TerseQA(ScriptedStudio):
        def _qa(self, turn, last_user, last_tool):
            return LLMResponse(
                text=(
                    "- speed is an @export variable: MET (read_file)\n"
                    "- defaults: NOT MET (it is still 0.0)\n"
                    "VERDICT: REVISE"
                ),
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(TerseQA(probe_path=PROBE_PATH))

    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is an @export variable", "speed defaults to 120.0"],
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked", "an unproved criterion must not close"


def test_qa_rejection_sends_work_back_down(store, probe_file):
    """When QA fails the work it must loop and then block, never quietly pass."""

    class AlwaysFailQA(ScriptedStudio):
        def _qa(self, turn, last_user, last_tool):
            return LLMResponse(
                text="- speed defaults to 120.0: NOT MET\nVERDICT: REVISE",
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(AlwaysFailQA(probe_path=PROBE_PATH))

    studio = Studio(store=store, verbose=False)
    task = store.add_task("Probe speed", "Set it", ["speed defaults to 120.0"])
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked", "failing work must not be marked done"
    assert outcome.cycles == config.BUDGET.max_revision_cycles
    assert store.get_task(task["id"])["status"] == "blocked"

    # Each failed cycle was routed back down through the Lead, not around it.
    rejections = [m for m in store.data["messages"] if m["kind"] == "reject"]
    assert len(rejections) == config.BUDGET.max_revision_cycles
    assert all(m["from"] == "programming_lead" for m in rejections)


def test_lead_rejection_never_reaches_qa(store, probe_file):
    """If the Lead fails a code review, QA should not be invoked at all."""

    class AlwaysFailReview(ScriptedStudio):
        def _lead(self, turn, last_user, last_tool):
            if "Review" in last_user:
                return LLMResponse(
                    text="speed is still hardcoded.\nVERDICT: REVISE", usd=self.COST_PER_CALL
                )
            return super()._lead(turn, last_user, last_tool)

    scripted = AlwaysFailReview(probe_path=PROBE_PATH)
    llm.set_fake_handler(scripted)

    studio = Studio(store=store, verbose=False)
    task = store.add_task("Probe speed", "Set it", ["speed defaults to 120.0"])
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    assert not any(c.startswith("qa") for c in scripted.calls), "QA was called on rejected code"


def test_a_programmer_who_never_finishes_is_not_reviewed(store, probe_file):
    class Spins(ScriptedStudio):
        def _programmer(self, turn, last_user, last_tool):
            return LLMResponse(
                tool_calls=[
                    ToolCall(id="c", name="read_file", arguments={"path": self.probe_path})
                ],
                usd=self.COST_PER_CALL,
            )

    scripted = Spins(probe_path=PROBE_PATH)
    llm.set_fake_handler(scripted)
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is exported", "speed defaults to 120.0"],
        files_to_touch=[PROBE_PATH],
        out_of_scope="Do not change any other file.",
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    assert len([call for call in scripted.calls if call.startswith("lead")]) == (
        config.BUDGET.max_revision_cycles
    )
    assert not any(call.startswith("qa") for call in scripted.calls)


def test_a_runaway_loop_is_stopped_by_the_budget(store, probe_file):
    """A model that only ever asks for more tool calls must be cut off rather
    than looping forever. This is the safeguard that protects your bill."""

    def greedy(model, messages, tools):
        return LLMResponse(
            tool_calls=[
                ToolCall(id="c", name="read_file", arguments={"path": "game/project.godot"})
            ],
            usd=0.02,
        )

    llm.set_fake_handler(greedy)
    studio = Studio(store=store, verbose=False)
    task = store.add_task("Runaway", "Loop forever", ["never satisfied"])
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    # The per-task cap stopped it; overshoot is at most one call's cost.
    assert store.spend_for_task(task["id"]) <= config.BUDGET.max_usd_per_task + 0.02


def test_qa_approve_without_evidence_does_not_close_the_task(store, probe_file):
    class BareApprove(ScriptedStudio):
        def _qa(self, turn, last_user, last_tool):
            return LLMResponse(text="Looks fine.\nVERDICT: APPROVE", usd=self.COST_PER_CALL)

    llm.set_fake_handler(BareApprove(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is an @export variable", "speed defaults to 120.0"],
        files_to_touch=[PROBE_PATH],
        out_of_scope="Do not change any other file.",
        how_to_verify="read_file the probe",
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "blocked"
    assert store.get_task(task["id"])["status"] == "blocked"
    assert "prove" in (store.get_task(task["id"])["history"][-1].get("note") or "")


def test_qa_revise_with_every_line_met_does_not_burn_another_cycle(store, probe_file):
    class ContradictsThenApproves(ScriptedStudio):
        def _qa(self, turn, last_user, last_tool):
            if "cannot both be true" in last_user:
                return LLMResponse(
                    text="- speed is exported: MET (read_file)\n"
                    "- speed defaults to 120.0: MET (read_file)\n"
                    "VERDICT: APPROVE",
                    usd=self.COST_PER_CALL,
                )
            if turn == 1:
                return LLMResponse(
                    tool_calls=[
                        ToolCall(id="q", name="read_file", arguments={"path": self.probe_path})
                    ],
                    usd=self.COST_PER_CALL,
                )
            return LLMResponse(
                text="- speed is exported: MET (read_file)\n"
                "- speed defaults to 120.0: MET (read_file)\n"
                "VERDICT: REVISE",
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(ContradictsThenApproves(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is exported", "speed defaults to 120.0"],
        files_to_touch=[PROBE_PATH],
        out_of_scope="Do not change any other file.",
        how_to_verify="read_file the probe",
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "done"
    assert outcome.cycles == 1


def test_a_feature_sized_brief_is_sent_back_once(store, probe_file):
    """T008 attempt 1: the Slicer sized the task right, then the Lead briefed
    five edits for a Programmer with six turns. The brief is now checked."""

    big = (
        f"FILES: {PROBE_PATH}\n"
        "MUST: add an Area2D named SouthExitTrigger under the root and give it a "
        "CollisionShape2D with a RectangleShape2D sized to the gap, then connect "
        "body_entered to a new handler in the script that changes scene to the "
        "forest, and then shrink the south wall so the player can reach the gap, "
        "and also export the speed and set it to 120.0 as well as leaving the "
        "camera limits where they are so nothing else moves in the village scene "
        "while the exit is being added, and then run the boot check to confirm.\n"
        "MUST NOT: touch the forest.\nVERIFY: run_godot_check.\nNOTES: none."
    )

    class BigBrief(ScriptedStudio):
        def _lead(self, turn, last_user, last_tool):
            if "Review" in last_user:
                return super()._lead(turn, last_user, last_tool)
            if "will not fit" in last_user:
                return super()._lead(turn, last_user, last_tool)
            return LLMResponse(text=big, usd=self.COST_PER_CALL)

    scripted = BigBrief(probe_path=PROBE_PATH)
    llm.set_fake_handler(scripted)
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is an @export variable", "speed defaults to 120.0"],
        files_to_touch=[PROBE_PATH],
        out_of_scope="Do not change any other file.",
        how_to_verify="read_file the probe",
    )
    outcome = studio.run_task(task["id"])

    assert outcome.status == "done", outcome.log
    assert outcome.cycles == 1
    briefs = [
        m for m in store.data["messages"] if m["kind"] == "assign" and m["to"] == "programmer"
    ]
    assert len(briefs) == 1, "only the shrunk brief reaches the Programmer"
    assert "MUST: change the exported speed default" in briefs[0]["body"]


def test_feedback_about_another_task_is_bounced_not_built(store, probe_file):
    """T008 attempt 4: the owner's forest feedback was pinned to the village
    task. The Lead said 'out of scope' and the pipeline ran the Programmer and
    QA anyway. Now the Lead can send it back, and the task keeps its status."""

    class Bounces(ScriptedStudio):
        def _lead(self, turn, last_user, last_tool):
            if "Previous feedback" in last_user:
                return LLMResponse(
                    text="That grey screen is game/scenes/forest.tscn, which this task "
                    "never touched. It belongs to the forest task.\nVERDICT: MISROUTED",
                    usd=self.COST_PER_CALL,
                )
            return super()._lead(turn, last_user, last_tool)

    scripted = Bounces(probe_path=PROBE_PATH)
    llm.set_fake_handler(scripted)
    studio = Studio(store=store, verbose=False)
    task = store.add_task(
        "Probe speed",
        "Set it",
        ["speed is an @export variable", "speed defaults to 120.0"],
        files_to_touch=[PROBE_PATH],
        out_of_scope="Do not change any other file.",
        how_to_verify="read_file the probe",
    )
    store.update_task(task["id"], status="done")
    store.add_feedback(task["id"], "The next scene is a blank grey screen.")
    assert store.get_task(task["id"])["status"] == "needs_revision"

    outcome = studio.run_task(task["id"])

    assert outcome.misrouted.startswith("That grey screen is game/scenes/forest.tscn")
    assert outcome.status == "done"
    assert store.get_task(task["id"])["status"] == "done"
    assert not store.get_task(task["id"]).get("one_more_attempt")
    assert not any(c.startswith(("prog", "qa")) for c in scripted.calls), scripted.calls
    assert probe_file.read_text(encoding="utf-8") == PROBE_BEFORE


def test_one_outcome_can_be_cut_into_ordered_tasks(store):
    class TwoTasks(ScriptedStudio):
        def _slicer(self, turn, last_user, last_tool):
            if turn == 1:
                return LLMResponse(
                    tool_calls=[
                        ToolCall(
                            id="t1",
                            name="create_task",
                            arguments={
                                "title": "Move the north map edge",
                                "description": "Raise the village map origin.",
                                "acceptance_criteria": [
                                    "MAP origin y is -192",
                                    "camera limits include that origin",
                                ],
                                "files_to_touch": ["game/scripts/village.gd"],
                                "out_of_scope": "Do not add a marker or a route.",
                                "how_to_verify": "read_file village.gd for the origin",
                                "priority": 1,
                            },
                        )
                    ],
                    usd=self.COST_PER_CALL,
                )
            if "T001" in last_tool and turn == 2:
                return LLMResponse(
                    tool_calls=[
                        ToolCall(
                            id="t2",
                            name="create_task",
                            arguments={
                                "title": "Cover the new north edge",
                                "description": "Assert the new origin in the village test.",
                                "acceptance_criteria": [
                                    "test reads the new origin",
                                    "test still loads village.tscn",
                                ],
                                "files_to_touch": ["game/tests/test_village.gd"],
                                "out_of_scope": "Do not add a marker.",
                                "how_to_verify": "run_tests for the village suite",
                                "priority": 2,
                                "depends_on": ["T001"],
                            },
                        )
                    ],
                    usd=self.COST_PER_CALL,
                )
            return LLMResponse(text="Two edits, ordered.\nVERDICT: READY", usd=self.COST_PER_CALL)

    llm.set_fake_handler(TwoTasks(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    studio.plan("Move the north edge of the village map", require_approval=False)

    tasks = studio.store.data["tasks"]
    assert [task["title"] for task in tasks] == [
        "Move the north map edge",
        "Cover the new north edge",
    ]
    assert tasks[1]["depends_on"] == ["T001"]
    assert studio.store.data["statement"]["status"] == "signed"


def test_a_slicer_that_runs_out_of_turns_keeps_a_legal_board(store):
    """The last real plan used every slicer turn on reading. An empty final
    report must not throw away tasks that were already created."""

    class CreatesThenSpins(ScriptedStudio):
        def _slicer(self, turn, last_user, last_tool):
            if turn == 1:
                return LLMResponse(
                    tool_calls=[
                        ToolCall(
                            id="call_task",
                            name="create_task",
                            arguments={
                                "title": "Give the probe a usable movement speed",
                                "description": f"Set the exported speed in {self.probe_path}.",
                                "acceptance_criteria": [
                                    "speed is an @export variable",
                                    "speed defaults to 120.0",
                                ],
                                "files_to_touch": [self.probe_path],
                                "out_of_scope": "Do not change any file except the probe.",
                                "how_to_verify": "read_file the probe and confirm speed defaults to 120.0",
                                "priority": 1,
                            },
                        )
                    ],
                    usd=self.COST_PER_CALL,
                )
            return LLMResponse(
                tool_calls=[
                    ToolCall(id="c", name="read_file", arguments={"path": self.probe_path})
                ],
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(CreatesThenSpins(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    studio.plan("Give the probe a usable movement speed", require_approval=False)

    assert len(store.data["tasks"]) == 1
    assert store.data["statement"]["status"] == "signed"


def test_an_incomplete_slice_is_not_offered_for_approval(store):
    class Resplit(ScriptedStudio):
        def _slicer(self, turn, last_user, last_tool):
            return LLMResponse(
                text="That outcome needs a scene and a door. VERDICT: RESPLIT",
                usd=self.COST_PER_CALL,
            )

    llm.set_fake_handler(Resplit(probe_path=PROBE_PATH))
    studio = Studio(store=store, verbose=False)
    studio.plan("Give the probe a usable movement speed", require_approval=False)

    assert store.data["tasks"] == []
    assert store.data["statement"]["status"] == "needs_resplit"


def test_demo_is_runnable_and_self_cleaning():
    """The demo is the first thing a new user runs, so it gets a test."""
    from studio.demo import PROBE_FILE as demo_probe
    from studio.demo import run_demo

    assert run_demo() == 0
    assert not demo_probe.exists(), "the demo must clean up its scratch file"
