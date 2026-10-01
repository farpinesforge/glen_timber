"""Tests that actually invoke Godot.

These are slower than the rest of the suite and are skipped if Godot is not
installed, so the suite still runs on a machine without it.
"""

from __future__ import annotations

import pytest

from studio.tools import run_tool
from studio.tools.godot import godot_available, real_errors
from studio.tools.registry import ToolContext

pytestmark = pytest.mark.skipif(not godot_available(), reason="Godot is not installed")


def ctx(store) -> ToolContext:
    return ToolContext(store=store, agent="programmer", task_id="T001")


def test_shutdown_noise_is_not_treated_as_a_failure():
    """Godot prints ERROR lines during a perfectly normal exit. If we counted
    those, every clean run would look broken."""
    noise = (
        "WARNING: 7 ObjectDB instances were leaked at exit.\n"
        "ERROR: 1 resources still in use at exit.\n"
        "ERROR: Could not create directory: 'user://logs'.\n"
    )
    assert real_errors(noise) == []


def test_a_genuine_script_error_is_detected():
    output = "SCRIPT ERROR: Parse Error: Identifier \"foo\" not declared.\n"
    assert real_errors(output)


def test_the_project_boots_cleanly(store):
    result = run_tool("run_godot_check", ctx(store), {})
    assert "[OK]" in result, f"project failed to boot:\n{result}"


def test_check_scene_proves_a_side_scene_is_playable(store):
    """run_godot_check only loads the main scene, so a new scene needs this."""
    result = run_tool("check_scene", ctx(store), {"path": "res://scenes/forest.tscn"})
    assert "[OK]" in result, f"the forest scene is not playable:\n{result}"
    assert "a camera follows the player" in result


def test_check_scene_catches_a_scene_with_no_camera(store, tmp_path):
    from studio import config

    broken = config.GAME_DIR / "scenes" / "_probe_no_camera.tscn"
    broken.write_text(
        '[gd_scene load_steps=2 format=3]\n\n'
        '[ext_resource type="PackedScene" path="res://scenes/player.tscn" id="1_p"]\n\n'
        '[node name="Probe" type="Node2D"]\n'
        'metadata/area_size = Vector2(960, 1440)\n\n'
        '[node name="Player" parent="." instance=ExtResource("1_p")]\n'
        "position = Vector2(480, 720)\n",
        encoding="utf-8",
    )
    try:
        result = run_tool("check_scene", ctx(store), {"path": "res://scenes/_probe_no_camera.tscn"})
    finally:
        broken.unlink()
    assert "[FAILED" in result
    assert "empty background" in result


def test_the_gdscript_suite_passes(store):
    result = run_tool("run_tests", ctx(store), {})
    assert "TESTS PASSED" in result, f"GDScript tests failed:\n{result}"
    assert "[OK]" in result

    # The result is persisted so the Manager can see it on a later run.
    assert store.data["test_results"][-1]["passed"] is True
