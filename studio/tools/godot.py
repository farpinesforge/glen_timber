"""Running Godot from the command line.

Three capabilities agents need:
  - run_godot_check: does the project still boot without script or scene errors?
  - run_tests:       does the GDScript test suite pass?
  - check_scene:     is one named scene actually playable?

run_godot_check only boots the main scene, so a side scene can be broken and
still pass it. check_scene is what covers a scene the main scene links to.

Both run headless so they work over SSH, in CI, and while you are doing
something else. Godot reports many failures on stderr while still exiting 0,
so we scan the output for error markers rather than trusting the exit code.
"""

from __future__ import annotations

import hashlib
import re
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


# Outside game/ so an omitted or renamed regression cannot silently reduce
# coverage during a Programmer task. Update deliberately with the tests.
REQUIRED_CHECKS = {
    "test_routes.gd::test_restored_world_has_a_route_to_every_exit",
    "test_routes.gd::test_physical_gates_hold_until_the_last_requirement",
    "test_routes.gd::test_closed_crossings_have_no_thin_bypass",
    "test_world_edges.gd::test_walk_off_center_through_each_open_lane",
    "test_world_edges.gd::test_perimeters_have_no_unguarded_lanes",
    "test_transitions.gd::test_main_scene_distinguishes_new_game_from_forest_return",
    "test_transitions.gd::test_arrival_footprints_and_visible_trigger_bounds",
    "test_transitions.gd::test_walk_from_each_forest_arrival_back_to_its_exit",
    "test_keeper.gd::test_yard_trunks_block_only_until_cut_and_stumps_stay_put",
}


def game_digest() -> str:
    """Include untracked source, tests and assets. Exclude Godot's import cache."""
    digest = hashlib.sha256()
    for path in sorted(config.GAME_DIR.rglob("*")):
        relative = path.relative_to(config.GAME_DIR)
        if relative.parts[0] == ".godot" or not path.is_file():
            continue
        digest.update(relative.as_posix().encode() + b"\0")
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def suite_problems(code: int, output: str) -> list[str]:
    problems = real_errors(output)
    if code or "TESTS FAILED" in output or "[output truncated]" in output or re.search(r"(?m)^  FAIL  ", output):
        problems.append(f"Suite failed or incomplete (exit {code}).")
    rows = re.findall(r"(?m)^  PASS  (\S+)\s*$", output)
    expected = f"TESTS PASSED: {len(rows)} of {len(rows)} passed."
    summaries = [line.strip() for line in output.splitlines() if line.startswith("TESTS PASSED")]
    if summaries != [expected] or len(set(rows)) != len(rows):
        problems.append("Missing or inconsistent suite summary.")
    missing = REQUIRED_CHECKS.difference(rows)
    if missing:
        problems.append("Missing required world checks: " + ", ".join(sorted(missing)))
    return problems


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


SCENE_CHECKER = "res://tests/check_scene.gd"


@tool(
    "check_scene",
    "Load one scene headlessly and prove it is playable: a camera follows the "
    "player, the player starts inside the play area, triggers can detect the "
    "player, and every scene it loads exists. The boot check only covers the "
    "main scene, so use this on any scene you added or changed.",
    obj(
        {
            "path": {
                "type": "string",
                "description": "Scene to check, e.g. res://scenes/forest.tscn.",
            }
        },
        required=["path"],
    ),
)
def check_scene(ctx: ToolContext, path: str) -> str:
    if not godot_available():
        return f"ERROR: Godot not found at {config.GODOT_BIN}. Set GODOT_BIN to its path."

    checker = config.GAME_DIR / "tests" / "check_scene.gd"
    if not checker.exists():
        return "ERROR: no scene checker at game/tests/check_scene.gd."

    target = path.strip()
    if not target.startswith("res://"):
        target = "res://" + target.removeprefix("game/").lstrip("/")
    if not target.endswith(".tscn"):
        return f"ERROR: {target} is not a .tscn scene path."

    _godot(["--import"], timeout=180)
    code, output = _godot(["--script", SCENE_CHECKER, "--", target], timeout=180)

    signal = "\n".join(
        line for line in output.splitlines()
        if not any(benign in line for benign in BENIGN_PATTERNS) and not line.strip().startswith("at:")
    )
    passed = code == 0 and "SCENE CHECK FAILED" not in output
    return format_result(f"godot --script check_scene.gd -- {target}", 0 if passed else 1, signal)


@tool(
    "run_tests",
    "Run the GDScript test suite headlessly and report pass/fail with details.",
    obj({}, required=[]),
)
def run_tests(ctx: ToolContext) -> str:
    # Record an unsuccessful invocation too, so a failed retry cannot leave
    # an earlier pass as the most recent evidence.
    def reject(reason: str) -> str:
        ctx.store.add_test_result(ctx.task_id, False, reason)
        return "ERROR: " + reason

    if not godot_available():
        return reject(f"Godot not found at {config.GODOT_BIN}. Set GODOT_BIN to its path.")
    if not (config.GAME_DIR / "tests" / "run_tests.gd").is_file():
        return reject("no test runner at game/tests/run_tests.gd.")

    import_code, import_output = _godot(["--import"], timeout=180)
    if import_code:
        return reject(f"Godot import failed ({import_code}): {import_output[-1500:]}")
    before = game_digest()
    code, output = _godot(["--script", TEST_RUNNER], timeout=180)
    problems = suite_problems(code, output)
    if before != game_digest():
        problems.append("Game files changed while tests ran. Run the suite again.")
    passed = not problems

    # Strip the benign shutdown lines so the agent reads test results, not noise.
    signal = "\n".join(
        line for line in output.splitlines()
        if not any(benign in line for benign in BENIGN_PATTERNS) and not line.strip().startswith("at:")
    )

    if problems:
        signal += "\n" + "\n".join(problems)
    ctx.store.add_test_result(ctx.task_id, passed, signal[-2000:], game_digest=before)
    return format_result("godot --script res://tests/run_tests.gd", 0 if passed else 1, signal)
