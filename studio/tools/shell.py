"""Shell execution, restricted to an allowlist and always run without a shell.

Commands execute with cwd pinned to the repo root and `shell=False`, so pipes,
redirects, globs, and variable expansion are not interpreted at all. The
allowlist and denylist in config.py are a second layer on top of that.
"""

from __future__ import annotations

import subprocess

from studio import config
from studio.sandbox import check_command
from studio.tools.registry import ToolContext, obj, tool

DEFAULT_TIMEOUT = 120
MAX_OUTPUT_CHARS = 20_000


def run_argv(argv: list[str], timeout: int = DEFAULT_TIMEOUT) -> tuple[int, str]:
    """Run a command and return (exit_code, combined_output)."""
    try:
        proc = subprocess.run(
            argv,
            cwd=str(config.REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=timeout,
            shell=False,
        )
    except FileNotFoundError:
        return 127, f"Executable not found: {argv[0]}"
    except subprocess.TimeoutExpired:
        return 124, f"Timed out after {timeout}s: {' '.join(argv)}"

    output = (proc.stdout or "") + (proc.stderr or "")
    if len(output) > MAX_OUTPUT_CHARS:
        head = output[: MAX_OUTPUT_CHARS // 2]
        tail = output[-MAX_OUTPUT_CHARS // 2 :]
        output = f"{head}\n... [output truncated] ...\n{tail}"
    return proc.returncode, output


def format_result(label: str, code: int, output: str) -> str:
    status = "OK" if code == 0 else f"FAILED (exit {code})"
    return f"$ {label}\n[{status}]\n{output.strip() or '(no output)'}"


@tool(
    "run_command",
    "Run an approved shell command from the repository root. Only these executables are "
    "permitted: ls, cat, head, tail, wc, find, grep, rg, python, python3, pytest, git, godot. "
    "Destructive commands are blocked.",
    obj(
        {
            "command": {"type": "string", "description": "The command to run, e.g. 'git status --short'."},
        }
    ),
)
def run_command(ctx: ToolContext, command: str) -> str:
    argv = check_command(command)  # raises SandboxError, surfaced to the agent
    code, output = run_argv(argv)
    return format_result(command, code, output)
