"""Running Godot from the command line.

Two capabilities agents need:
  - run_godot_check: does the project still boot without script or scene errors?
  - run_tests:       does the GDScript test suite pass?

Both run headless so they work over SSH, in CI, and while you are doing
something else. Godot reports many failures on stderr while still exiting 0,
so we scan the output for error markers rather than trusting the exit code.
"""

from __future__ import annotations

from pathlib import Path

from studio import config
from studio.tools.registry import ToolContext, obj, tool
from studio.tools.shell import format_result, run_argv

# Godot prints these when a script fails to parse or a scene fails to load.
ERROR_MARKERS = (
    "SCRIPT ERROR",
    "ERROR: ",
    "Parse Error",
    "Failed to load script",
    "Cannot open file",
)

# Godot also prints ERROR-prefixed lines during normal shutdown and when the
# editor config directory is unwritable. Treating these as failures would make
# every clean run look broken, so they are filtered out. Verified by hand
# against Godot 4.7.2 output.
BENIGN_PATTERNS = (
    "ObjectDB instances were leaked",
    "resources still in use at exit",
    "editor settings",
    "editor_settings-",
    "app_userdata",
    "ensure_user_data_dir",
    "user://logs",
    "Failed to open log file",
    "rotate_file",
    "were leaked",
    "RID allocations",
)

TEST_RUNNER = "res://tests/run_tests.gd"


def godot_available() -> bool:
    return Path(config.GODOT_BIN).exists()


def _godot(args: list[str], timeout: int = 180) -> tuple[int, str]:
    return run_argv([config.GODOT_BIN, "--headless", "--path", "game", *args], timeout=timeout)


def real_errors(output: str) -> list[str]:
    """Error lines in Godot's output, with the benign shutdown noise removed."""
    problems = []
    for line in output.splitlines():
        if not any(marker in line for marker in ERROR_MARKERS):
            continue
        if any(benign in line for benign in BENIGN_PATTERNS):
            continue
        problems.append(line.strip())
    return problems


def _has_errors(output: str) -> bool:
    return bool(real_errors(output))


@tool(
    "run_godot_check",
    "Boot the Godot project headlessly and report any script or scene errors. "
    "Use this after changing .gd or .tscn files to confirm nothing is broken.",
    obj({}, required=[]),
)
def run_godot_check(ctx: ToolContext) -> str:
    if not godot_available():
        return f"ERROR: Godot not found at {config.GODOT_BIN}. Set GODOT_BIN to its path."

    # Importing first builds the .godot cache; without it a clean checkout
    # reports spurious missing-resource errors.
    _godot(["--import"], timeout=180)
    code, output = _godot(["--quit-after", "20"], timeout=120)

    problems = real_errors(output)
    if problems:
        detail = "Errors found:\n" + "\n".join(f"  {p}" for p in problems[:20])
        return format_result("godot --headless (boot check)", 1, f"{detail}\n\nFull output:\n{output}")
    return format_result("godot --headless (boot check)", code, "Project booted cleanly.")


@tool(
    "run_tests",
    "Run the GDScript test suite headlessly and report pass/fail with details.",
    obj({}, required=[]),
)
def run_tests(ctx: ToolContext) -> str:
    if not godot_available():
        return f"ERROR: Godot not found at {config.GODOT_BIN}. Set GODOT_BIN to its path."

    runner = config.GAME_DIR / "tests" / "run_tests.gd"
    if not runner.exists():
        return "ERROR: no test runner at game/tests/run_tests.gd."

    _godot(["--import"], timeout=180)
    code, output = _godot(["--script", TEST_RUNNER], timeout=180)

    problems = real_errors(output)
    passed = code == 0 and "TESTS FAILED" not in output and not problems

    # Strip the benign shutdown lines so the agent reads test results, not noise.
    signal = "\n".join(
        line for line in output.splitlines()
        if not any(benign in line for benign in BENIGN_PATTERNS) and not line.strip().startswith("at:")
    )

    ctx.store.add_test_result(ctx.task_id, passed, signal[-2000:])
    return format_result("godot --script res://tests/run_tests.gd", 0 if passed else 1, signal)
