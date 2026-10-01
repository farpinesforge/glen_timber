"""Tasks the Manager creates have to be small enough to succeed."""

from __future__ import annotations

from studio.board import plan_order_problems
from studio.task_quality import (
    brief_problems,
    drifted_paths,
    files_for_attempt,
    qa_report_problems,
    slice_problems,
    sow_problems,
    task_problems,
)
from studio.tools import run_tool
from studio.tools.registry import ToolContext


def _ctx(store):
    return ToolContext(store=store, agent="studio_manager", task_id=None)


def test_feel_words_are_rejected():
    issues = task_problems(
        acceptance_criteria=["movement feels good", "tests pass"],
        files_to_touch=["game/scripts/player.gd"],
        out_of_scope="Do not restyle the carpenter.",
    )
    assert any("feel" in issue for issue in issues)


def test_a_tight_brief_has_no_problems():
    assert not task_problems(
        acceptance_criteria=["speed is an @export variable", "speed defaults to 120.0"],
        files_to_touch=["game/scripts/_demo_probe.gd"],
        out_of_scope="Do not change player.gd.",
    )


def test_a_play_note_may_also_touch_the_paired_scene():
    files = files_for_attempt(["game/scripts/forest.gd"], revising=True)
    assert files == ["game/scripts/forest.gd", "game/scenes/forest.tscn"]
    assert files_for_attempt(["game/scripts/forest.gd"], revising=False) == [
        "game/scripts/forest.gd"
    ]
    assert files_for_attempt(["game/scripts/_demo_probe.gd"], revising=True) == [
        "game/scripts/_demo_probe.gd"
    ]


def test_a_brief_may_name_the_paired_scene_during_a_revision():
    allowed = files_for_attempt(["game/scripts/forest.gd"], revising=True)
    brief = (
        "FILES: game/scripts/forest.gd game/scenes/forest.tscn\n"
        "MUST: stand the player just inside the north exit\n"
        "MUST NOT: change any other scene\n"
        "VERIFY: check_scene res://scenes/forest.tscn\n"
        "NOTES: copy the existing return\n"
    )
    assert not brief_problems(brief, allowed)


def test_a_pass_may_edit_the_game_and_not_the_studio():
    from studio.task_quality import scope_problems

    assert scope_problems(set(), {"game/scripts/forest.gd"}) == []
    assert scope_problems(set(), {"game/scripts/forest.gd.uid"}) == []
    outside = scope_problems(set(), {"studio/config.py"})
    assert outside and "outside game/" in outside[0]
    too_many = {f"game/scripts/file_{index}.gd" for index in range(25)}
    assert any("limit is 24" in issue for issue in scope_problems(set(), too_many))
    issues = task_problems(
        acceptance_criteria=["scene boots", "tests pass"],
        files_to_touch=[f"game/scripts/file_{index}.gd" for index in range(25)],
        out_of_scope="Do not restyle the carpenter.",
    )
    assert any("At most 24 files" in issue for issue in issues)


def test_compound_title_is_rejected():
    issues = task_problems(
        acceptance_criteria=["door works", "tests pass"],
        files_to_touch=["game/scripts/village.gd"],
        out_of_scope="Do not restyle the carpenter.",
        title="Add a door and then an interior",
        description="Wire the door as well as the new room.",
    )
    assert any("more than one job" in issue for issue in issues)


def test_unordered_plan_is_rejected():
    tasks = [
        {"status": "proposed", "priority": 3, "depends_on": []},
        {"status": "proposed", "priority": 3, "depends_on": []},
    ]
    assert plan_order_problems(tasks)


def test_ordered_plan_has_no_order_problems():
    tasks = [
        {"status": "proposed", "priority": 1, "depends_on": []},
        {"status": "proposed", "priority": 2, "depends_on": ["T001"]},
    ]
    assert not plan_order_problems(tasks)


def test_create_task_tool_rejects_a_vague_brief(store):
    result = run_tool(
        "create_task",
        _ctx(store),
        {
            "title": "Polish walking",
            "description": "Make it nice",
            "acceptance_criteria": ["it feels better"],
            "files_to_touch": [],
            "out_of_scope": "",
        },
    )
    assert result.startswith("ERROR")
    assert store.data["tasks"] == []


def test_create_task_tool_accepts_a_tight_brief(store):
    result = run_tool(
        "create_task",
        _ctx(store),
        {
            "title": "Export probe speed",
            "description": "Set the probe's default speed.",
            "acceptance_criteria": [
                "speed is an @export variable",
                "speed defaults to 120.0",
            ],
            "files_to_touch": ["game/scripts/_demo_probe.gd"],
            "out_of_scope": "Do not change player.gd.",
            "how_to_verify": "read_file the probe and confirm the default is 120.0",
        },
    )
    assert result.startswith("Created task")
    task = store.data["tasks"][0]
    assert task["how_to_verify"].startswith("read_file")
    assert task["files_to_touch"] == ["game/scripts/_demo_probe.gd"]
    assert "player.gd" in task["out_of_scope"]


def test_a_statement_of_three_outcomes_is_rejected(store):
    result = run_tool(
        "record_sow",
        _ctx(store),
        {
            "titles": ["Open the door", "Show the room", "Walk back out"],
            "done_when": ["door exists", "room boots", "exit exists"],
            "out_of_scope": ["no art", "no art", "no art"],
        },
    )
    assert result.startswith("ERROR")
    assert "At most 2" in result
    assert sow_problems(["One slice"], ["the file contains 120"], ["no art"]) == []


def test_one_outcome_is_one_task():
    assert slice_problems(1, 1) == []
    assert slice_problems(0, 1)
    assert slice_problems(2, 1)


def test_five_criteria_is_more_than_one_outcome():
    issues = task_problems(
        acceptance_criteria=["one", "two", "three", "four", "five"],
        files_to_touch=["game/scripts/village.gd"],
        out_of_scope="Do not add a marker in this pass.",
        how_to_verify="read_file village.gd",
    )
    assert any("At most 4 criteria" in issue for issue in issues)


def test_scope_drift_ignores_allowed_files_and_godot_uids():
    before = {"game/scripts/village.gd"}
    after = before | {
        "game/scripts/player.gd",
        "game/scripts/player.gd.uid",
        "game/scenes/extra.tscn",
    }
    assert drifted_paths(before, after, ["game/scripts/player.gd"]) == ["game/scenes/extra.tscn"]


def test_qa_cannot_pass_without_one_met_per_criterion():
    text = "- speed is exported: MET (read_file)\nVERDICT: APPROVE"
    issues = qa_report_problems(text, ["speed is exported", "speed defaults to 120.0"])
    assert issues
    assert not qa_report_problems(
        "- speed is exported: MET (read_file)\n- speed defaults to 120.0: MET (read_file)\n",
        ["speed is exported", "speed defaults to 120.0"],
    )


def test_the_boot_check_cannot_be_asked_to_prove_a_named_scene():
    """T007 shipped unverified because its how_to_verify asked the boot check
    to load forest.tscn, which it never opens."""
    issues = task_problems(
        acceptance_criteria=["forest.tscn exists", "it has a north trigger"],
        files_to_touch=["game/scenes/forest.tscn"],
        out_of_scope="Do not wire the village.",
        how_to_verify="run_godot_check: the project parses and loads game/scenes/forest.tscn.",
    )
    assert any("check_scene" in issue for issue in issues)

    assert not any(
        "check_scene" in issue
        for issue in task_problems(
            acceptance_criteria=["forest.tscn exists", "it has a north trigger"],
            files_to_touch=["game/scenes/forest.tscn"],
            out_of_scope="Do not wire the village.",
            how_to_verify="check_scene res://scenes/forest.tscn: it is playable.",
        )
    )


def test_an_unrelated_failing_test_is_not_a_failed_criterion():
    criteria = [
        "village.tscn contains a named south exit trigger",
        "Entering the south trigger changes the scene to forest.tscn",
    ]
    text = (
        "- village.tscn contains a named south exit trigger: MET (SouthExitTrigger)\n"
        "- Entering the south trigger changes the scene to forest.tscn: MET "
        "(change_scene_to_file forest.tscn)\n"
        "- test suite passes: NOT MET (test_northern_route_is_walkable failed)\n"
        "VERDICT: REVISE\n"
    )
    assert not qa_report_problems(text, criteria)


def test_the_owner_facing_problem_is_the_failed_line_not_a_pass():
    from studio.workflows.pipeline import _problem_line

    text = (
        "- south exit trigger: MET (the node exists)\n"
        "- test suite passes: NOT MET (northern route failed)\n"
        "VERDICT: REVISE\n"
    )
    assert "northern route failed" in _problem_line(text)


def test_a_named_criterion_that_is_not_met_still_fails():
    text = "- Entering the south trigger changes the scene to forest.tscn: NOT MET (no call)\n"
    issues = qa_report_problems(
        text,
        ["Entering the south trigger changes the scene to forest.tscn", "trigger is named"],
    )
    assert any("NOT MET" in issue for issue in issues)


def test_a_one_edit_brief_passes():
    brief = (
        "FILES: game/scenes/village.tscn\n"
        "MUST: set SouthExitTrigger collision_mask to 2.\n"
        "MUST NOT: move any node.\n"
        "VERIFY: check_scene game/scenes/village.tscn.\n"
        "NOTES: the player is on layer 2."
    )
    assert brief_problems(brief, ["game/scenes/village.tscn"]) == []


def test_a_feature_brief_is_caught():
    must = " ".join(["add a node and wire it"] * 25)
    brief = f"FILES: game/scenes/village.tscn\nMUST: {must}\nMUST NOT: x\nVERIFY: y\nNOTES: z"
    problems = brief_problems(brief, ["game/scenes/village.tscn"])
    assert any("feature" in p for p in problems)


def test_a_chained_brief_is_caught():
    brief = (
        "FILES: game/scenes/village.tscn\n"
        "MUST: add the trigger and then write the handler.\n"
        "MUST NOT: x\nVERIFY: y\nNOTES: z"
    )
    assert any("One edit" in p for p in brief_problems(brief, ["game/scenes/village.tscn"]))


def test_a_brief_naming_a_stranger_file_is_caught():
    brief = (
        "FILES: game/scenes/village.tscn, game/scripts/forest.gd\n"
        "MUST: set the mask to 2.\nMUST NOT: x\nVERIFY: y\nNOTES: z"
    )
    problems = brief_problems(brief, ["game/scenes/village.tscn"])
    assert any("game/scripts/forest.gd" in p for p in problems)


def test_a_brief_with_no_must_is_caught():
    assert brief_problems("Edit the file and make it work.", ["game/x.gd"])


def test_an_invented_ground_colour_is_rejected():
    problems = task_problems(
        acceptance_criteria=[
            "forest.tscn has a ColorRect ground in colour #123456",
            "the player node keeps its camera",
        ],
        files_to_touch=["game/scenes/forest.tscn"],
        out_of_scope="Do not add props.",
        how_to_verify="check_scene res://scenes/forest.tscn",
    )
    assert any("#123456" in problem for problem in problems)


def test_the_trigger_colour_from_the_handbook_is_allowed():
    problems = task_problems(
        acceptance_criteria=[
            "Visible is #e0c36a",
            "the rectangle matches the collision shape",
        ],
        files_to_touch=["game/scenes/forest.tscn"],
        out_of_scope="Do not add props.",
        how_to_verify="check_scene res://scenes/forest.tscn",
    )
    assert problems == []


def test_a_second_task_cannot_take_an_open_tasks_files(store):
    first = run_tool(
        "create_task",
        _ctx(store),
        {
            "title": "Wire the forest north return",
            "description": "Connect the north trigger.",
            "acceptance_criteria": [
                "the north trigger defers a scene change",
                "Visible stays #e0c36a",
            ],
            "files_to_touch": ["game/scenes/forest.tscn", "game/scripts/forest.gd"],
            "out_of_scope": "Do not add a ground.",
            "how_to_verify": "check_scene res://scenes/forest.tscn",
        },
    )
    assert first.startswith("Created task")
    second = run_tool(
        "create_task",
        _ctx(store),
        {
            "title": "Wire the forest north return again",
            "description": "Connect the north trigger.",
            "acceptance_criteria": [
                "the north trigger defers a scene change",
                "Visible stays #e0c36a",
            ],
            "files_to_touch": ["game/scripts/forest.gd", "game/scenes/forest.tscn"],
            "out_of_scope": "Do not add a ground.",
            "how_to_verify": "check_scene res://scenes/forest.tscn",
        },
    )
    assert second.startswith("ERROR")
    assert len(store.data["tasks"]) == 1
