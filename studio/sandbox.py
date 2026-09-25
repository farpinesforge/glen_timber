"""The safety boundary between agents and your computer.

Two jobs:
  1. Every filesystem path an agent touches must resolve to somewhere inside
     this repository (and writes are narrowed further to WRITE_ALLOWED_DIRS).
  2. Every shell command must use an allowlisted executable and must not match
     a destructive pattern.

Symlinks are resolved before checking, so an agent cannot create a link that
points outside the repo and then follow it.
"""

from __future__ import annotations

import shlex
from pathlib import Path

from studio import config


class SandboxError(Exception):
    """Raised when an agent attempts something outside its permitted bounds."""


def _repo_root() -> Path:
    return config.REPO_ROOT.resolve()


def resolve_path(user_path: str, *, for_write: bool = False) -> Path:
    """Turn an agent-supplied path into a safe absolute path, or raise.

    Relative paths are interpreted against the repo root, which is how agents
    are told to refer to files ("game/scripts/player.gd").
    """
    if not user_path or not user_path.strip():
        raise SandboxError("Empty path.")

    root = _repo_root()
    candidate = Path(user_path.strip())
    if not candidate.is_absolute():
        candidate = root / candidate

    # Resolve symlinks and "..". strict=False so we can also validate paths for
    # files that do not exist yet (needed for create).
    resolved = candidate.resolve()

    if resolved != root and root not in resolved.parents:
        raise SandboxError(f"Path escapes the repository sandbox: {user_path}")

    if ".git" in resolved.parts:
        raise SandboxError("Direct access to .git internals is not allowed; use the git tools.")

    if resolved.name in config.READ_DENIED_NAMES:
        raise SandboxError(f"Access to {resolved.name} is not allowed.")

    if for_write:
        rel_parts = resolved.relative_to(root).parts
        if not rel_parts:
            raise SandboxError("Cannot write to the repository root itself.")
        if rel_parts[0] not in config.WRITE_ALLOWED_DIRS:
            allowed = ", ".join(config.WRITE_ALLOWED_DIRS)
            raise SandboxError(
                f"Writes are restricted to: {allowed}. Refused: {user_path}"
            )
        if resolved.name in config.WRITE_DENIED_NAMES:
            raise SandboxError(
                f"{resolved.name} is owned by the human. Propose a change with "
                "ask_human; do not edit it yourself."
            )

    return resolved


def relative(path: Path) -> str:
    """Repo-relative string form, for showing paths back to agents and humans."""
    try:
        return str(path.resolve().relative_to(_repo_root()))
    except ValueError:
        return str(path)


def check_command(command: str) -> list[str]:
    """Validate a shell command string and return it split into argv.

    Commands are run without a shell, so there is no pipe/redirect/expansion
    surface to abuse; this check is a second layer on top of that.
    """
    if not command or not command.strip():
        raise SandboxError("Empty command.")

    lowered = command.lower()
    for pattern in config.SHELL_DENIED_PATTERNS:
        if pattern in lowered:
            raise SandboxError(f"Command blocked by safety rule {pattern!r}: {command}")

    try:
        argv = shlex.split(command)
    except ValueError as exc:
        raise SandboxError(f"Could not parse command: {exc}") from exc

    if not argv:
        raise SandboxError("Empty command.")

    executable = Path(argv[0]).name
    if executable not in config.SHELL_ALLOWED_COMMANDS:
        allowed = ", ".join(sorted(config.SHELL_ALLOWED_COMMANDS))
        raise SandboxError(
            f"Executable {executable!r} is not allowed. Permitted: {allowed}"
        )

    return argv
