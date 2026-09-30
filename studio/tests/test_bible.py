"""The bible has to actually reach the agents, or it is just a document."""

from __future__ import annotations

import pytest

from studio import config
from studio.agents.base import load_prompt
from studio.sandbox import SandboxError, resolve_path
from studio.tools import run_tool
from studio.tools.registry import ToolContext


def test_shared_context_describes_the_game_that_exists():
    text = load_prompt("programmer.md")
    assert "village_v1.png" in text
    assert "player_facing.png" in text
    assert "Placeholder art only" not in text
    assert "Recently answered questions" in text or "settled" in text.lower()
    assert "Places that exist now" in text
    assert "SceneFade" in text
    assert "Camera2D" in text
    assert "a few pixels" in text
    assert "docs/decisions.md" in text


def test_the_programmer_and_qa_use_the_strong_model():
    assert config.AGENTS["programmer"].model == config.STRONG_MODEL
    assert config.AGENTS["qa_tester"].model == config.STRONG_MODEL


def test_every_role_sees_the_places_that_exist(store):
    from studio.agents.base import Agent
    from studio.budget import BudgetGuard

    agent = Agent(config.AGENTS["director"], store, BudgetGuard(store), verbose=False)
    text = agent.system_prompt(None)
    assert "Places that exist now" in text
    assert "forest" in text
    assert "village_green" in text
    assert "leaves toward" in text
    assert "unwired HouseDoorWest" in text


def test_every_role_prompt_includes_the_bible():
    for filename in (
        "director.md",
        "slicer.md",
        "programming_lead.md",
        "programmer.md",
        "qa_tester.md",
    ):
        text = load_prompt(filename)
        assert "Game bible" in text
        assert "Earthbound" in text
        assert "not a Zelda sword game" in text
        assert "ask_human" in text


def test_only_the_roles_that_touch_code_carry_the_godot_handbook():
    """Planning roles do not write GDScript; the handbook is not free."""
    for filename in ("programmer.md", "programming_lead.md", "qa_tester.md"):
        text = load_prompt(filename)
        assert "Godot agent handbook" in text, filename
        assert "check_scene" in text, filename
    for filename in ("director.md", "slicer.md"):
        assert "Godot agent handbook" not in load_prompt(filename), filename


def test_a_new_place_is_planned_as_a_scene_change_with_a_way_back():
    director = load_prompt("director.md")
    slicer = load_prompt("slicer.md")
    assert "record_sow" in director
    assert "Planner" not in director
    assert "separate scene" in director
    assert "smallest" in director
    assert "ask_human" in director
    assert "Wire the house" in director
    assert "where should they" in director
    assert "#7cb86a" in director
    assert "Do not leave the return unwired" in slicer
    assert "RESPLIT" in slicer
    assert "check_scene" in slicer
    programmer = load_prompt("programmer.md")
    qa = load_prompt("qa_tester.md")
    assert "south exit" in programmer
    assert "pattern was new" in programmer
    assert "test_transitions.gd" in qa


def test_the_handbook_tells_agents_what_each_check_cannot_prove():
    text = config.HANDBOOK_PATH.read_text(encoding="utf-8")
    assert "loads only the main scene" in text.lower()
    assert "call_deferred" in text
    assert "collision_mask = 2" in text
    # It must not hand a weak model an architecture for undecided scope.
    assert "ask, do not invent" in text.lower()


def test_agents_cannot_rewrite_the_handbook(store):
    """The build-and-verify rules are the owner's, like the bible."""
    with pytest.raises(SandboxError, match="owned by the human"):
        resolve_path("docs/godot-handbook.md", for_write=True)

    result = run_tool(
        "write_file",
        ToolContext(store=store, agent="programmer"),
        {"path": "docs/godot-handbook.md", "content": "We use Unity now."},
    )
    assert "ERROR" in result
    assert "Unity" not in config.HANDBOOK_PATH.read_text(encoding="utf-8")


def test_agents_cannot_rewrite_the_bible(store):
    with pytest.raises(SandboxError, match="owned by the human"):
        resolve_path("docs/game-bible.md", for_write=True)

    result = run_tool(
        "write_file",
        ToolContext(store=store, agent="programmer"),
        {"path": "docs/game-bible.md", "content": "I decided we are a racing game."},
    )
    assert "ERROR" in result
    assert "not a Zelda sword game" in config.BIBLE_PATH.read_text(encoding="utf-8")
