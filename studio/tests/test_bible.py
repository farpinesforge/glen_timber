"""The bible has to actually reach the agents, or it is just a document."""

from __future__ import annotations

import pytest

from studio import config
from studio.agents.base import load_prompt
from studio.sandbox import SandboxError, resolve_path
from studio.tools import run_tool
from studio.tools.registry import ToolContext


def test_every_role_prompt_includes_the_bible():
    for filename in (
        "studio_manager.md",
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
