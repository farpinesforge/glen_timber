"""Questions are how the studio stays on the rails the owner set.

An agent that does not know something must park the work, not invent an answer.
"""

from __future__ import annotations

from studio import llm
from studio.demo import ScriptedStudio
from studio.llm import LLMResponse, ToolCall
from studio.tools import run_tool
from studio.tools.registry import ToolContext
from studio.workflows import Studio


def test_ask_human_logs_a_question(store):
    ctx = ToolContext(store=store, agent="studio_manager", task_id="T001")
    result = run_tool(
        "ask_human",
        ctx,
        {
            "question": "Discrete stages or one overworld?",
            "why": "The bible leaves structure open.",
            "topic": "scope",
            "options": ["stages", "overworld"],
        },
    )
    assert "Q001" in result
    question = store.get_question("Q001")
    assert question["text"].startswith("Discrete")
    assert question["status"] == "open"


def test_question_ids_q1_q001_and_q0001_are_the_same(store):
    store.add_question("studio_manager", "Inside or stay outside?", "bible is open", "scope")
    from studio.owner import normalize_question_id

    assert normalize_question_id("Q0001") == "Q001"
    store.answer_question("Q0001", "Open a new interior.")
    assert store.get_question("Q1")["answer"] == "Open a new interior."


def test_prompt_records_an_answer_without_a_second_command(store):
    store.add_question("studio_manager", "Inside or stay outside?", "bible is open", "scope")
    from studio.owner import prompt_open_questions

    replies = iter(["Open a new interior."])
    recorded = prompt_open_questions(store, input_fn=lambda _p: next(replies), print_fn=lambda _t: None)
    assert recorded[0]["id"] == "Q001"
    assert store.get_question("Q001")["status"] == "answered"


def test_after_a_plan_time_answer_the_next_step_is_plan_again(store):
    store.set_goal("Enter the house on the right")
    store.add_question("studio_manager", "New interior?", "bible is open", "scope")
    store.answer_question("Q001", "Yes, a single-screen interior.")
    step = __import__("studio.guide", fromlist=["next_step"]).next_step(store)
    assert "plan" in step.next_command
    assert "Enter the house" in step.next_command


def test_answering_unblocks_the_task(store):
    store.add_task("Decide structure", "Need a call", ["owner answered"])
    store.update_task("T001", status="blocked")
    store.add_question("studio_manager", "Stages or world?", "bible is open", "scope",
                       task_id="T001")
    store.answer_question("Q001", "Build another room before we decide.")
    assert store.get_question("Q001")["status"] == "answered"
    assert store.get_task("T001")["status"] == "needs_revision"


def test_pipeline_parks_a_task_when_the_lead_asks(store):
    class AskingLead(ScriptedStudio):
        def _lead(self, turn, last_user, last_tool):
            if turn == 1:
                return LLMResponse(
                    tool_calls=[
                        ToolCall(
                            id="q",
                            name="ask_human",
                            arguments={
                                "question": "Should the sword stun or only deal damage?",
                                "why": "The bible does not specify hit effects.",
                                "topic": "design",
                            },
                        )
                    ],
                    usd=0.0001,
                )
            return LLMResponse(text="Waiting.\nVERDICT: BLOCKED", usd=0.0001)

    llm.set_fake_handler(AskingLead())
    studio = Studio(store=store, verbose=False)
    task = store.add_task("Sword feel", "Decide stun", ["owner answered"])
    outcome = studio.run_task(task["id"])
    assert outcome.status == "blocked"
    assert store.open_questions()
    assert ("programmer", "programming_lead") not in [
        (m["from"], m["to"]) for m in store.data["messages"]
    ], "the Programmer must not be briefed after the Lead asked a question"


def test_a_blocked_task_is_not_started_again(store):
    task = store.add_task("Stuck", "d", ["one check", "two check"])
    store.update_task(task["id"], status="blocked")
    studio = Studio(store=store, verbose=False)
    outcome = studio.run_task(task["id"])
    assert outcome.status == "blocked"
    assert "will not run again" in outcome.log[0]
    assert store.get_task(task["id"])["status"] == "blocked"


def test_plan_drops_an_old_unapproved_board(store):
    old = store.add_task("Old board", "d", ["one check", "two check"])
    store.update_task(old["id"], status="proposed")
    kept = store.add_task("Already approved", "d", ["one check", "two check"])
    llm.set_fake_handler(ScriptedStudio())
    studio = Studio(store=store, verbose=False)
    studio.plan("A different goal", require_approval=True)
    assert store.get_task(old["id"])["status"] == "cancelled"
    assert store.get_task(kept["id"])["status"] == "backlog"
    assert store.data["direction"]["status"] == "pending"


def test_plan_waits_for_direction_then_proposes_tasks(store):
    llm.set_fake_handler(ScriptedStudio())
    studio = Studio(store=store, verbose=False)
    studio.plan("A tiny goal", require_approval=True)
    assert store.data["tasks"] == []
    assert store.data["direction"]["status"] == "pending"
    studio.approve_direction()
    assert store.data["tasks"][0]["status"] == "proposed"
    assert store.next_task() is None
    approved = studio.approve_plan()
    assert approved == ["T001"]
    assert store.next_task()["id"] == "T001"
