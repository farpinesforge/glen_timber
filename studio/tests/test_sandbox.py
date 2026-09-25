"""The sandbox is the only thing standing between a confused agent and your
home directory, so it gets tested first and hardest."""

from __future__ import annotations

import pytest

from studio import config
from studio.sandbox import SandboxError, check_command, resolve_path


class TestPaths:
    def test_allows_a_repo_relative_path(self):
        assert resolve_path("game/project.godot").is_absolute()

    def test_blocks_parent_directory_escape(self):
        with pytest.raises(SandboxError, match="escapes"):
            resolve_path("../../etc/passwd")

    def test_blocks_absolute_paths_outside_the_repo(self):
        with pytest.raises(SandboxError, match="escapes"):
            resolve_path("/etc/passwd")

    def test_blocks_home_directory(self):
        with pytest.raises(SandboxError, match="escapes"):
            resolve_path(str(config.REPO_ROOT.parent))

    def test_blocks_git_internals(self):
        with pytest.raises(SandboxError, match=".git"):
            resolve_path(".git/config")

    def test_blocks_reading_env_files(self):
        with pytest.raises(SandboxError, match="not allowed"):
            resolve_path(".env")

    def test_blocks_empty_path(self):
        with pytest.raises(SandboxError):
            resolve_path("   ")


class TestWriteRestrictions:
    def test_allows_writing_under_game(self):
        assert resolve_path("game/scripts/new.gd", for_write=True)

    def test_allows_writing_under_docs(self):
        assert resolve_path("docs/note.md", for_write=True)

    def test_blocks_rewriting_the_game_bible(self):
        with pytest.raises(SandboxError, match="owned by the human"):
            resolve_path("docs/game-bible.md", for_write=True)

    def test_blocks_agents_editing_their_own_code(self):
        with pytest.raises(SandboxError, match="restricted"):
            resolve_path("studio/config.py", for_write=True)

    def test_blocks_writing_to_the_repo_root(self):
        with pytest.raises(SandboxError):
            resolve_path("README.md", for_write=True)

    def test_a_path_can_be_readable_but_not_writable(self):
        resolve_path("studio/config.py")  # reading is fine
        with pytest.raises(SandboxError):
            resolve_path("studio/config.py", for_write=True)


class TestCommands:
    def test_allows_an_approved_command(self):
        assert check_command("git status --short") == ["git", "status", "--short"]

    def test_blocks_an_unapproved_executable(self):
        with pytest.raises(SandboxError, match="not allowed"):
            check_command("brew install something")

    def test_blocks_recursive_delete(self):
        with pytest.raises(SandboxError, match="safety rule"):
            check_command("rm -rf game")

    def test_blocks_sudo(self):
        with pytest.raises(SandboxError, match="safety rule"):
            check_command("sudo git status")

    def test_blocks_pushing_to_a_remote(self):
        with pytest.raises(SandboxError, match="safety rule"):
            check_command("git push origin main")

    def test_blocks_discarding_work(self):
        with pytest.raises(SandboxError, match="safety rule"):
            check_command("git reset --hard HEAD~5")

    def test_blocks_network_fetches(self):
        with pytest.raises(SandboxError, match="safety rule"):
            check_command("curl http://example.com")

    def test_blocks_command_substitution(self):
        with pytest.raises(SandboxError, match="safety rule"):
            check_command("git log $(whoami)")
