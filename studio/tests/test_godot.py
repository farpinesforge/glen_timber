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
    return ToolContext(store=store, agent="qa_tester", task_id="T001")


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


def test_the_gdscript_suite_passes(store):
    result = run_tool("run_tests", ctx(store), {})
    assert "TESTS PASSED" in result, f"GDScript tests failed:\n{result}"
    assert "[OK]" in result

    # The result is persisted so the Manager can see it on a later run.
    assert store.data["test_results"][-1]["passed"] is True
