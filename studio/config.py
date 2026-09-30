"""Central configuration: who the agents are, what they cost, and who may talk to whom.

Everything that defines the shape of the studio lives here so that changing the
org chart or swapping models is a config edit, not a code change.
"""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

REPO_ROOT = Path(__file__).resolve().parent.parent
GAME_DIR = REPO_ROOT / "game"
DOCS_DIR = REPO_ROOT / "docs"
STATE_DIR = REPO_ROOT / "studio" / "state"
STATE_FILE = STATE_DIR / "studio_state.json"


def load_dotenv(path: Path | None = None) -> None:
    """Load KEY=value pairs from .env into os.environ if they are not already set.

    Existing environment variables win, so `export OPENAI_API_KEY=...` still
    overrides the file. Values are never logged.
    """
    env_path = path or (REPO_ROOT / ".env")
    if not env_path.is_file():
        return
    for raw in env_path.read_text().splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        key = key.strip()
        if key.startswith("export "):
            key = key[len("export ") :].strip()
        value = value.strip().strip("'").strip('"')
        if key and key not in os.environ:
            os.environ[key] = value


load_dotenv()

# Agents may read anything in the repo, but may only create/modify files inside
# these subtrees. This is what stops a confused Programmer from rewriting its
# own orchestration code or your shell profile.
WRITE_ALLOWED_DIRS = ["game", "docs"]

# Never readable by agents, even though they sit inside the repo.
READ_DENIED_NAMES = {".env", ".env.local", "secrets.json"}

# Agents may read the bible and the handbook; they may rewrite neither. The
# creative brief and the build-and-verify rules are the owner's, not theirs.
WRITE_DENIED_NAMES = {"game-bible.md", "godot-handbook.md"}

BIBLE_PATH = DOCS_DIR / "game-bible.md"
# How to implement and verify. Only the roles that touch code get it; the
# planning roles do not write GDScript and would only pay for the tokens.
HANDBOOK_PATH = DOCS_DIR / "godot-handbook.md"
HANDBOOK_ROLES = ("programmer.md", "programming_lead.md", "qa_tester.md")

# Product/feel decisions the owner must approve before work proceeds.
# Technical choices (node types, file layout, tests) are not gated.
GATES = {
    "milestone": True,  # a new plan does not become work until approve-plan
    "design": True,     # new mechanics
    "visual": True,     # anything that changes how the game looks
    "scope": True,      # anything past the current milestone
}

# When an agent asks a question: log it, block that task, do not sit and wait.
# The owner answers later with `studio.sh answer`.
QUESTION_MODE = "queue"

# ---------------------------------------------------------------------------
# Models
# ---------------------------------------------------------------------------
# Model strings are passed straight to LiteLLM, which routes by prefix:
#   "gpt-5.6-luna"              -> OpenAI
#   "anthropic/claude-sonnet-4" -> Anthropic
#   "gemini/gemini-2.5-flash"   -> Google
# Run `./studio.sh check` to verify these exist on your account.

CHEAP_MODEL = os.environ.get("STUDIO_CHEAP_MODEL", "gpt-5.6-luna")
STRONG_MODEL = os.environ.get("STUDIO_STRONG_MODEL", "gpt-5.6-terra")

# Set STUDIO_OFFLINE=1 to run the whole studio against a scripted fake model.
# Costs nothing, makes no network calls, and is what the test suite uses.
OFFLINE = os.environ.get("STUDIO_OFFLINE", "") == "1"


# ---------------------------------------------------------------------------
# Agent roles
# ---------------------------------------------------------------------------


@dataclass(frozen=True)
class AgentSpec:
    """Static definition of one agent."""

    name: str
    title: str
    model: str
    prompt_file: str
    tools: list[str] = field(default_factory=list)
    # Hard ceiling on tool-use turns in one activation. Keep this low: if a
    # role needs more, the task is too big or the model is stuck.
    max_turns: int = 8


AGENTS: dict[str, AgentSpec] = {
    "director": AgentSpec(
        name="director",
        title="Director",
        # Vision, the only planning voice to the owner, and after the owner
        # approves the brief, the statement of work too. A separate Planner
        # used to restate the brief and the Director signed the restatement.
        # Terra.
        model=STRONG_MODEL,
        prompt_file="director.md",
        tools=[
            "read_file",
            "search_files",
            "list_files",
            "state_read",
            "record_sow",
            "record_decision",
            "ask_human",
        ],
        max_turns=6,
    ),
    "slicer": AgentSpec(
        name="slicer",
        title="Slicer",
        # Cuts a signed statement into short tasks. This role decides the
        # shape of every task and how each one gets verified. On the cheap
        # model it twice asked the boot check to prove a scene the boot check
        # never loads. Terra. Twelve turns: the last real plan spent the first
        # half reading, and eight left no room for one rejected create_task.
        model=STRONG_MODEL,
        prompt_file="slicer.md",
        tools=[
            "read_file",
            "list_files",
            "state_read",
            "create_milestone",
            "create_task",
        ],
        max_turns=12,
    ),
    "programming_lead": AgentSpec(
        name="programming_lead",
        title="Programming Lead",
        # Brief, review, and the final yes after QA. Terra.
        model=STRONG_MODEL,
        prompt_file="programming_lead.md",
        tools=[
            "read_file",
            "search_files",
            "list_files",
            "git_status",
            "git_diff",
            "state_read",
            "record_decision",
            "ask_human",
        ],
        max_turns=4,
    ),
    "programmer": AgentSpec(
        name="programmer",
        title="Programmer",
        # Writes the game. The cheap model shipped scenes the owner could not
        # play. Terra, same budget caps. Do not point this back at Luna.
        # A task may touch two files. Read both, edit both, check, fix once,
        # check again, report: eight. Six had no margin, and the first real
        # two-file task ran out of turns doing exactly what its brief said.
        model=STRONG_MODEL,
        prompt_file="programmer.md",
        tools=[
            "read_file",
            "search_files",
            "list_files",
            "write_file",
            "edit_file",
            "run_tests",
            "run_godot_check",
            "check_scene",
            "run_command",
            "git_status",
            "git_diff",
            "ask_human",
        ],
        max_turns=8,
    ),
    "qa_tester": AgentSpec(
        name="qa_tester",
        title="QA Tester",
        # Checks the diff. Luna approved work that rendered as an empty screen.
        model=STRONG_MODEL,
        prompt_file="qa_tester.md",
        tools=[
            "read_file",
            "search_files",
            "list_files",
            "run_tests",
            "run_godot_check",
            "check_scene",
            "git_diff",
            "ask_human",
        ],
        max_turns=4,
    ),
}


# ---------------------------------------------------------------------------
# Communication graph
# ---------------------------------------------------------------------------
# A message may only be sent along an edge listed here. Adding a Designer or a
# second Programmer later means appending rows, not refactoring the router.

ALLOWED_EDGES: list[tuple[str, str]] = [
    ("human", "director"),
    ("director", "human"),
    ("director", "slicer"),
    ("slicer", "programming_lead"),
    ("programming_lead", "programmer"),
    ("programmer", "programming_lead"),
    ("programming_lead", "qa_tester"),
    ("qa_tester", "programming_lead"),
]

# Deliberately absent: ("programmer", "qa_tester") and ("qa_tester", "programmer").
# Programmer and QA coordinate through the Lead so that one agent always owns
# the decision about whether work passes or goes back for revision.


# ---------------------------------------------------------------------------
# Budget
# ---------------------------------------------------------------------------


@dataclass(frozen=True)
class BudgetLimits:
    max_usd_per_task: float = 1.00
    max_usd_per_day: float = 5.00
    max_usd_per_plan: float = 1.00
    # Three attempts. Each activation may spend its turn cap and then one
    # tool-free report: Lead 5 + Programmer 9 + Lead 5 + QA 5 = 24. One
    # re-brief if the Lead's first brief was too big adds 5. Three attempts
    # plus one extra QA look (5) is 82. The cap sits above that path so it
    # cannot fire in the middle of a pass the turn limits allow.
    # Planning stays lower: the Director's brief and statement, plus the Slicer.
    max_model_calls_per_task: int = 84
    max_model_calls_per_plan: int = 40
    # Three attempts, then stop. One can miss, one can correct, one can
    # correct again. The owner can ask for a single extra try after that.
    max_revision_cycles: int = 3
    # Any single model call projected above this needs explicit human approval.
    escalation_approval_usd: float = 0.25


BUDGET = BudgetLimits(
    max_usd_per_task=float(os.environ.get("STUDIO_MAX_USD_PER_TASK", 1.00)),
    max_usd_per_day=float(os.environ.get("STUDIO_MAX_USD_PER_DAY", 5.00)),
    max_usd_per_plan=float(os.environ.get("STUDIO_MAX_USD_PER_PLAN", 1.00)),
    max_model_calls_per_task=int(os.environ.get("STUDIO_MAX_CALLS_PER_TASK", 84)),
    max_model_calls_per_plan=int(os.environ.get("STUDIO_MAX_CALLS_PER_PLAN", 40)),
    max_revision_cycles=int(os.environ.get("STUDIO_MAX_REVISION_CYCLES", 3)),
    escalation_approval_usd=float(os.environ.get("STUDIO_ESCALATION_USD", 0.25)),
)


# ---------------------------------------------------------------------------
# Shell safety
# ---------------------------------------------------------------------------

# Only these executables may be invoked, and only through the shell tool.
SHELL_ALLOWED_COMMANDS = {
    "ls", "cat", "head", "tail", "wc", "find", "grep", "rg",
    "python", "python3", "pytest",
    "git", "godot",
}

# Substrings that abort a command outright, even if the executable is allowed.
SHELL_DENIED_PATTERNS = [
    "rm -rf", "rm -f", "sudo", "chmod 777", "mkfs", "dd if=", "shutdown",
    "reboot", ":(){", "curl", "wget", "nc ", "ssh ", "scp ",
    "git push", "git reset --hard", "git clean", "force",
    ">/dev/", "> /dev/", "~", "$(", "`",
]

GODOT_BIN = os.environ.get("GODOT_BIN", "/Applications/Godot.app/Contents/MacOS/Godot")
