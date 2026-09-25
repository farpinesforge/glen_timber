"""Tasks the Manager creates have to be small enough to succeed."""

from __future__ import annotations

from studio.task_quality import task_problems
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
        },
    )
    assert result.startswith("Created task")
    task = store.data["tasks"][0]
    assert task["files_to_touch"] == ["game/scripts/_demo_probe.gd"]
    assert "player.gd" in task["out_of_scope"]
