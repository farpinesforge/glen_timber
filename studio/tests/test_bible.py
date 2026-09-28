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


def test_every_role_prompt_includes_the_bible():
    for filename in (
        "director.md",
        "planner.md",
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
