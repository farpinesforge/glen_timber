"""Tests for the tools themselves, exercised the way an agent would call them."""

from __future__ import annotations

from studio import config
from studio.tools import REGISTRY, run_tool
from studio.tools.registry import ToolContext


def ctx(store) -> ToolContext:
    return ToolContext(store=store, agent="programmer", task_id="T001")


def test_every_configured_tool_actually_exists():
    """Catches a typo in config.AGENTS before it costs a model call."""
    for name, spec in config.AGENTS.items():
        missing = [t for t in spec.tools if t not in REGISTRY]
        assert not missing, f"{name} lists unknown tools: {missing}"


def test_state_read_hides_a_milestone_whose_tasks_were_all_cancelled(store):
    milestone = store.add_milestone("Northern farm", ["a farmer home is visible", "tests pass"])
    task = store.add_task(
        "Farm strip",
        "green rectangle",
        ["color rect exists", "map taller"],
        milestone_id=milestone["id"],
    )
    store.cancel_task(task["id"])
    raw = run_tool("state_read", ctx(store), {})
    assert "Northern farm" not in raw
    assert "farmer home" not in raw


def test_state_read_hides_cancelled_work_and_withdrawn_answers(store):
    task = store.add_task(
        "Farm strip",
        "green rectangle",
        ["color rect exists", "map taller"],
    )
    store.cancel_task(task["id"])
    question = store.add_question("director", "Which edge?", "why", "scope")
    store.answer_question(question["id"], "A farmer home.")
    store.withdraw_answer(question["id"])
    raw = run_tool("state_read", ctx(store), {})
    assert "Farm strip" not in raw
    assert task["id"] in raw
    assert "farmer home" not in raw
    assert question["id"] in raw


def test_read_file_returns_numbered_lines(store):
    result = run_tool("read_file", ctx(store), {"path": "game/project.godot"})
    assert "config/name" in result
    assert "   1| " in result


def test_read_file_reports_a_missing_file_instead_of_crashing(store):
    result = run_tool("read_file", ctx(store), {"path": "game/nope.gd"})
    assert "does not exist" in result


def test_sandbox_violations_come_back_as_readable_errors(store):
    """Tool errors are returned, not raised, so the agent can read and recover."""
    result = run_tool("read_file", ctx(store), {"path": "../../etc/passwd"})
    assert "ERROR" in result and "escapes" in result


def test_write_outside_the_allowed_dirs_is_refused(store):
    result = run_tool(
        "write_file", ctx(store), {"path": "studio/evil.py", "content": "print(1)"}
    )
    assert "ERROR" in result and "restricted" in result
    assert not (config.REPO_ROOT / "studio" / "evil.py").exists()


def test_write_then_edit_then_read_round_trip(store):
    path = "docs/_tool_test.md"
    target = config.REPO_ROOT / path
    try:
        assert "Created" in run_tool(
            "write_file", ctx(store), {"path": path, "content": "alpha\nbravo\n"}
        )
        assert "Edited" in run_tool(
            "edit_file",
            ctx(store),
            {"path": path, "old_text": "bravo", "new_text": "charlie"},
        )
        assert "charlie" in target.read_text(encoding="utf-8")
    finally:
        target.unlink(missing_ok=True)


def test_edit_refuses_an_ambiguous_match(store):
    path = "docs/_tool_test_dup.md"
    target = config.REPO_ROOT / path
    try:
        run_tool("write_file", ctx(store), {"path": path, "content": "same\nsame\n"})
        result = run_tool(
            "edit_file", ctx(store), {"path": path, "old_text": "same", "new_text": "other"}
        )
        assert "appears 2 times" in result
        assert target.read_text(encoding="utf-8") == "same\nsame\n", "file must be untouched"
    finally:
        target.unlink(missing_ok=True)


def test_search_files_finds_a_known_string(store):
    result = run_tool(
        "search_files", ctx(store), {"query": "get_move_vector", "pattern": "*.gd"}
    )
    assert "input_source.gd" in result


def test_list_files_can_filter_by_glob(store):
    result = run_tool("list_files", ctx(store), {"path": "game", "pattern": "*.gd"})
    assert "game/scripts/input_source.gd" in result
    assert "project.godot" not in result


def test_run_command_rejects_a_disallowed_executable(store):
    result = run_tool("run_command", ctx(store), {"command": "brew list"})
    assert "ERROR" in result and "not allowed" in result


def test_run_command_executes_an_allowed_one(store):
    result = run_tool("run_command", ctx(store), {"command": "git status --short"})
    assert "$ git status --short" in result


def test_git_status_works(store):
    assert "git status" in run_tool("git_status", ctx(store), {})


def test_commit_refuses_blanket_staging(store):
    assert "ERROR" in run_tool(
        "git_commit", ctx(store), {"message": "everything", "paths": []}
    )


def test_unknown_tool_is_reported_not_raised(store):
    assert "no such tool" in run_tool("delete_everything", ctx(store), {})
