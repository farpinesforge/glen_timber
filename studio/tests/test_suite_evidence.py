"""No model calls. Drive the real completion decision with controlled tool output."""
import pytest

from studio import config
from studio.agents.base import AgentResult
from studio.tools import godot
from studio.tools.registry import ToolContext
from studio.workflows import Studio

CHECKS = [
    "test_routes.gd::test_restored_world_has_a_route_to_every_exit",
    "test_routes.gd::test_physical_gates_hold_until_the_last_requirement",
    "test_routes.gd::test_closed_crossings_have_no_thin_bypass",
    "test_world_edges.gd::test_walk_off_center_through_each_open_lane",
    "test_world_edges.gd::test_perimeters_have_no_unguarded_lanes",
    "test_transitions.gd::test_main_scene_distinguishes_new_game_from_forest_return",
    "test_transitions.gd::test_arrival_footprints_and_visible_trigger_bounds",
    "test_transitions.gd::test_walk_from_each_forest_arrival_back_to_its_exit",
    "test_keeper.gd::test_yard_trunks_block_only_until_cut_and_stumps_stay_put",
]


def report(checks):
    return "".join(f"  PASS  {name}\n" for name in checks) + f"TESTS PASSED: {len(checks)} of {len(checks)} passed.\n"


@pytest.mark.parametrize("scenario", [
    "clean", "failed", "empty", "deleted_test", "after_edit", "other_task",
    "previous_attempt", "failed_retry", "failed_import", "truncated", "no_runner",
])
def test_only_current_success_can_close(store, tmp_path, monkeypatch, scenario):
    game = tmp_path / "game"
    runner = game / "tests/run_tests.gd"
    runner.parent.mkdir(parents=True)
    runner.touch()
    monkeypatch.setattr(config, "GAME_DIR", game)
    monkeypatch.setattr(godot, "godot_available", lambda: True)
    studio = Studio(store=store, verbose=False)
    task_id = store.add_task("Probe", "Check a route", ["run_tests passes"])["id"]
    context = ToolContext(store=store, agent="programmer", task_id=task_id)
    outputs = {
        "failed": (1, "TESTS FAILED"),
        "empty": (0, ""),
        "deleted_test": (0, report(CHECKS[1:])),
        "truncated": (0, report(CHECKS) + "... [output truncated] ..."),
    }

    def run(args, timeout):
        if "--import" in args:
            return (1 if scenario == "failed_import" else 0), ""
        return outputs.get(scenario, (0, report(CHECKS)))

    monkeypatch.setattr(godot, "_godot", run)
    if scenario == "previous_attempt":
        godot.run_tests(context)

    def programmer(instruction, task):
        if scenario == "other_task":
            context.task_id = "other"
        if scenario == "no_runner":
            runner.unlink(missing_ok=True)
        if scenario != "previous_attempt":
            godot.run_tests(context)
        if scenario == "after_edit":
            with (game / "scene.gd").open("a") as script:
                script.write("# changed after passing\n")
        if scenario == "failed_retry":
            store.add_test_result(task, False, "retry failed")
        return AgentResult("programmer", "SUITE: PASS", 1, 0, ["run_tests"])

    monkeypatch.setattr(studio.agents["programmer"], "run", programmer)
    outcome = studio.run_task(task_id)
    assert outcome.status == ("done" if scenario == "clean" else "blocked"), outcome.log
