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


def test_plan_is_proposed_until_the_owner_approves(store):
    llm.set_fake_handler(ScriptedStudio())
    studio = Studio(store=store, verbose=False)
    studio.plan("A tiny goal", require_approval=True)
    assert store.data["tasks"][0]["status"] == "proposed"
    assert store.next_task() is None
    approved = studio.approve_plan()
    assert approved == ["T001"]
    assert store.next_task()["id"] == "T001"
