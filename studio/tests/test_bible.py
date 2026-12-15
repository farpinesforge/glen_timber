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


@pytest.mark.parametrize("role", ["director.md", "programmer.md"])
def test_agents_receive_the_reusable_prop_rule(role):
    text = load_prompt(role)
    assert "Place reusable solid props" in text
    assert "clear the legacy collision stamps" in text
    assert "Pixel Tales palette" in text


def test_the_programmer_uses_the_strong_model():
    assert config.AGENTS["programmer"].model == config.STRONG_MODEL
    assert config.AGENTS["programmer"].reasoning_effort == "high"
    assert config.AGENTS["programmer"].max_turns == 24
    assert "qa_tester" not in config.AGENTS
    assert "slicer" not in config.AGENTS
    assert "programming_lead" not in config.AGENTS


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
        "programmer.md",
    ):
        text = load_prompt(filename)
        assert "Game bible" in text
        assert "Earthbound" in text
        assert "not a Zelda sword game" in text
        assert "ask_human" in text


def test_only_the_programmer_carries_the_godot_handbook():
    """The Director does not write GDScript. The handbook is not free."""
    text = load_prompt("programmer.md")
    assert "Godot agent handbook" in text
    assert "check_scene" in text
    assert "Godot agent handbook" not in load_prompt("director.md")


def test_a_new_place_is_planned_as_a_scene_change_with_a_way_back():
    director = load_prompt("director.md")
    assert "record_sow" in director
    assert "Planner" not in director
    assert "separate scene" in director
    assert "ask_human" in director
    assert "Wire the house" in director
    assert "where should they" in director
    assert "#7cb86a" in director
    assert "everywhere" in director
    programmer = load_prompt("programmer.md")
    assert "south exit" in programmer
    assert "pattern was new" in programmer
    assert "run_tests" in programmer
    assert "everywhere" in programmer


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
