"""Shared test fixtures.

Every test runs in offline mode so the suite never makes a network call or
costs anything.
"""

from __future__ import annotations

import os

os.environ["STUDIO_OFFLINE"] = "1"

import pytest  # noqa: E402

from studio import config, llm  # noqa: E402
from studio.state import Store  # noqa: E402

config.OFFLINE = True


@pytest.fixture
def store(tmp_path):
    """A Store backed by a throwaway file, so tests never touch real state."""
    return Store(tmp_path / "state.json")


@pytest.fixture(autouse=True)
def clear_fake_handler():
    """Make sure one test's scripted model cannot leak into another."""
    llm.set_fake_handler(None)
    yield
    llm.set_fake_handler(None)
