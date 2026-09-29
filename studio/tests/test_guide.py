"""The no-args coach has to point at the real next command, not a generic menu."""

from __future__ import annotations

from studio import guide, llm
from studio.board import format_task
from studio.agents.base import build_agent
from studio.budget import BudgetGuard
from studio.cli import build_parser
from studio.llm import LLMResponse, ToolCall


def test_goal_with_no_tasks_replans_using_saved_answers(store):
    store.set_goal("Enter the house on the right")
    step = guide.next_step(store)
    assert "plan" in step.next_command
    assert "Enter the house" in step.next_command


def test_empty_store_starts_with_the_free_demo(store):
    step = guide.next_step(store)
    assert "demo" in step.next_command
    assert "plan" in step.body


def test_open_question_is_answered_before_anything_else(store):
    store.add_question("studio_manager", "Fence or plot?", "bible is open", "design")
    step = guide.next_step(store)
    assert "answer Q001" in step.next_command


def test_proposed_plan_waits_for_approval(store):
    task = store.add_task(
        "Edge walls",
        "Keep the carpenter on the map.",
        ["player cannot leave the map", "tests pass"],
        files_to_touch=["game/scripts/village.gd"],
        out_of_scope="Do not restyle the carpenter.",
    )
    store.update_task(task["id"], status="proposed")
    step = guide.next_step(store)
    assert step.next_command == "./studio.sh approve-plan"
    assert "village.gd" in step.body


def test_a_mid_flight_task_can_be_cancelled(store):
    task = store.add_task(
        "House interior",
        "Build it",
        ["room boots", "door works"],
        files_to_touch=["game/scenes/house_interior.tscn"],
        out_of_scope="Do not restyle the carpenter.",
    )
    store.update_task(task["id"], status="in_progress")
    step = guide.next_step(store)
    assert f"cancel {task['id']}" in step.body


def test_a_blocked_task_offers_one_more_try_or_cancel(store):
    task = store.add_task("House", "Build it", ["room boots", "door works"])
    store.update_task(task["id"], status="blocked", note="Stopped after 3 attempts. Last problem: mask is 1")
    step = guide.next_step(store)
    assert step.next_command == f"./studio.sh retry {task['id']}"
    assert "./studio.sh run" in step.body
    assert f"feedback {task['id']}" in step.body
    assert f"cancel {task['id']}" in step.body
    assert "mask is 1" in step.body


def test_blocked_work_does_not_hide_a_ready_task(store):
    blocked = store.add_task("Old", "d", ["one check", "two check"], priority=1)
    store.update_task(blocked["id"], status="blocked")
    ready = store.add_task("New", "d", ["one check", "two check"], priority=2)
    step = guide.next_step(store)
    assert step.next_command == "./studio.sh run"
    assert ready["id"] in step.body


def test_a_task_waiting_on_cancelled_work_is_not_run(store):
    first = store.add_task("Map edge", "d", ["one check", "two check"])
    second = store.add_task(
        "Marker",
        "d",
        ["one check", "two check"],
        depends_on=[first["id"]],
    )
    store.cancel_task(first["id"])
    step = guide.next_step(store)
    assert step.next_command == f"./studio.sh cancel {second['id']}"


def test_a_leftover_task_says_the_earlier_one_is_already_done(store):
    done = store.add_task("Forest scene", "Build the destination.", ["scene exists", "camera follows"])
    store.update_task(done["id"], status="done")
    follow = store.add_task(
        "Wire the return",
        "Walking north in the forest loads the village.",
        ["the return starts", "the scene change is deferred"],
        files_to_touch=["game/scripts/forest.gd"],
        depends_on=[done["id"]],
    )
    step = guide.next_step(store)
    assert step.next_command == "./studio.sh run"
    assert follow["id"] in step.body
    assert "already finished" in step.body
    assert "Do not plan this again" in step.body
    assert "Play only after" in step.body
    store.update_task(follow["id"], status="done")
    store.add_feedback(follow["id"], "The forest was a blank gray screen.")
    again = guide.next_step(store)
    assert "Your note: The forest was a blank gray screen." in again.body
    assert "going back once" in again.body
    board_text = format_task(store, follow)
    assert "already done" in board_text
    assert "after:" not in board_text


def test_ready_work_runs_one_task(store):
    store.add_task(
        "Edge walls",
        "Keep the carpenter on the map.",
        ["player cannot leave the map", "tests pass"],
        files_to_touch=["game/scripts/village.gd"],
        out_of_scope="Do not restyle the carpenter.",
    )
    step = guide.next_step(store)
    assert step.next_command == "./studio.sh run"
    assert "--tasks 5" in step.body


def test_no_args_is_the_coach_not_a_required_subcommand():
    args = build_parser().parse_args([])
    assert args.func.__name__ == "cmd_guide"


def test_help_prints_the_studio_sh_playbook():
    text = guide.playbook()
    assert "When to sit tight, when to type" in text
    assert "./studio.sh plan" in text
    assert "SIT TIGHT" in text
    assert "YOUR TURN" in text
    assert "feedback" in text
    args = build_parser().parse_args(["help"])
    assert args.func.__name__ == "cmd_help"


def test_play_describes_the_task_just_run_even_if_it_stopped(store):
    done = store.add_task("Forest scene", "d", ["scene exists", "trigger exists"])
    store.update_task(done["id"], status="done")
    stopped = store.add_task("South exit", "Wire it", ["gold box at the south edge", "scene changes"])
    store.update_task(stopped["id"], status="blocked", note="Stopped after 1 attempts.")
    store.get_task(stopped["id"])["updated_at"] = "2099-01-01T00:00:00+00:00"
    task = guide.latest_to_play(store)
    assert task["id"] == stopped["id"]
    assert "gold box" in guide.look_for(task)


def test_a_finished_task_says_what_to_check_before_play(store):
    task = store.add_task(
        "South exit",
        "Wire it",
        ["gold box at the south edge", "scene changes"],
    )
    store.update_task(task["id"], status="done")
    step = guide.next_step(store)
    assert step.next_command == "./studio.sh play"
    assert "gold box at the south edge" in step.body
    assert f'feedback {task["id"]}' in step.body


def test_a_done_task_with_a_follow_up_is_not_ready_to_play(store):
    from studio.cli import _still_unwired
    from studio.workflows.pipeline import TaskOutcome

    done = store.add_task("Forest scene", "d", ["scene exists", "trigger exists"])
    store.update_task(done["id"], status="done")
    follow = store.add_task(
        "Wire the exit",
        "d",
        ["trigger exists", "scene changes"],
        depends_on=[done["id"]],
    )
    waiting = _still_unwired(store, [TaskOutcome(done["id"], "done", 1, 0.0)])
    assert follow["id"] in waiting


def test_a_tool_call_on_the_last_turn_still_gets_a_report(store):
    calls = {"n": 0}

    def handler(model, messages, tools):
        calls["n"] += 1
        if tools:
            return LLMResponse(
                tool_calls=[
                    ToolCall(id="c", name="read_file", arguments={"path": "game/project.godot"})
                ]
            )
        return LLMResponse(text="Changed the exit. run_godot_check: clean.")

    llm.set_fake_handler(handler)
    agent = build_agent("programmer", store, BudgetGuard(store), verbose=False)
    result = agent.run("add the exit")
    assert result.stopped_reason == "completed"
    assert "run_godot_check" in result.text
    assert calls["n"] == agent.spec.max_turns + 1


def test_agent_says_sit_tight_before_calling_the_model(store, capsys):
    llm.set_fake_handler(lambda model, messages, tools: LLMResponse(text="ok", model=model))
    agent = build_agent("programmer", store, BudgetGuard(store), verbose=True)
    agent.run("do nothing")
    out = capsys.readouterr().out
    assert "Sit tight" in out
    assert f"step 1 of {agent.spec.max_turns}" in out


def test_render_includes_the_next_command(store):
    text = guide.render(store)
    assert "Studio coach" in text
    assert "Next command:" in text
    assert "demo" in text
