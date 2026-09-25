"""Local .env is how the owner supplies keys. It must load without overriding."""

from __future__ import annotations

import os

from studio.config import load_dotenv


def test_load_dotenv_sets_missing_keys(tmp_path, monkeypatch):
    monkeypatch.delenv("STUDIO_DOTENV_PROBE", raising=False)
    env_file = tmp_path / ".env"
    env_file.write_text("STUDIO_DOTENV_PROBE=from-file\n# comment\n")
    load_dotenv(env_file)
    assert os.environ["STUDIO_DOTENV_PROBE"] == "from-file"
    monkeypatch.delenv("STUDIO_DOTENV_PROBE", raising=False)


def test_load_dotenv_does_not_override_the_real_environment(tmp_path, monkeypatch):
    monkeypatch.setenv("STUDIO_DOTENV_PROBE", "from-shell")
    env_file = tmp_path / ".env"
    env_file.write_text("STUDIO_DOTENV_PROBE=from-file\n")
    load_dotenv(env_file)
    assert os.environ["STUDIO_DOTENV_PROBE"] == "from-shell"


def test_gitignore_lists_env_files():
    from studio.config import REPO_ROOT

    ignored = (REPO_ROOT / ".gitignore").read_text()
    assert ".env\n" in ignored
    assert ".env.local\n" in ignored
