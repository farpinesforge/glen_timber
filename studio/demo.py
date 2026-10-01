"""A scripted, zero-cost run of the whole studio.

    python -m studio.cli demo

No API key, no network, no spend. The *models* are faked; the tools are real,
so the file edit below genuinely happens on disk and is genuinely cleaned up
afterwards. Use this to see the routing and the work cycle before you point
the studio at a real provider.

The end-to-end test imports the same scripted model from here, so what you see
in the demo is exactly what the test asserts.
"""

from __future__ import annotations

from studio import config, llm
from studio.llm import LLMResponse, ToolCall
from studio.state import Store
from studio.workflows import Studio

PROBE_PATH = "game/scripts/_demo_probe.gd"
PROBE_FILE = config.REPO_ROOT / PROBE_PATH

PROBE_BEFORE = """extends CharacterBody2D

## Scratch file used by the studio demo. Safe to delete.
@export var speed: float = 0.0
"""


class ScriptedStudio:
    """A fake model that plays each role.

    It works out who is asking from the role header in the system prompt, and
    what to say from how many times that role has already spoken. Crude, but
    deterministic and free.
    """

    ROLE_MARKERS = (
        ("# Role: Director", "director"),
        ("# Role: Planner", "planner"),
        ("# Role: Slicer", "slicer"),
        ("# Role: Programming Lead", "lead"),
        ("# Role: Programmer", "programmer"),
        ("# Role: QA Tester", "qa"),
    )

    COST_PER_CALL = 0.0001  # pretend spend, so budget accounting is exercised

    def __init__(self, probe_path: str = PROBE_PATH):
        self.probe_path = probe_path
        self.turns: dict[str, int] = {}
        self.calls: list[str] = []

    @classmethod
    def role_of(cls, messages: list[dict]) -> str:
        system = messages[0]["content"]
        for marker, role in cls.ROLE_MARKERS:
            if marker in system:
                return role
        raise AssertionError("Could not identify the agent from its system prompt.")

    def __call__(self, model: str, messages: list[dict], tools: list[dict]) -> LLMResponse:
        role = self.role_of(messages)
        self.turns[role] = self.turns.get(role, 0) + 1
        turn = self.turns[role]
        self.calls.append(f"{role}#{turn}")

        last_user = next((m["content"] for m in reversed(messages) if m["role"] == "user"), "")
        last_tool = next((m["content"] for m in reversed(messages) if m["role"] == "tool"), "")

        handler = getattr(self, f"_{role}")
        return handler(turn, last_user, last_tool)

    # -- roles -------------------------------------------------------------

    def _director(self, turn: int, last_user: str, last_tool: str) -> LLMResponse:
        if last_tool.startswith("Recorded"):
            return LLMResponse(text="Statement recorded.\nVERDICT: READY", usd=self.COST_PER_CALL)
        if "record_sow" in last_user and "record_sow" not in last_tool:
            return LLMResponse(
                tool_calls=[
                    ToolCall(
                        id="call_sow",
                        name="record_sow",
                        arguments={
                            "titles": ["Give the probe a usable movement speed"],
                            "done_when": ["speed defaults to 120.0"],
                            "out_of_scope": ["Do not change any file except the probe."],
                        },
                    )
                ],
                usd=self.COST_PER_CALL,
            )
        if "record_sow" in last_user:
            return LLMResponse(text="Statement recorded.\nVERDICT: READY", usd=self.COST_PER_CALL)
        return LLMResponse(
            text="BIBLE: you are the carpenter.\nCONFLICT: none\n"
                 "BRIEF: Give the probe a usable movement speed.\nVERDICT: READY",
            usd=self.COST_PER_CALL,
        )

    def _planner(self, turn: int, last_user: str, last_tool: str) -> LLMResponse:
        if "record_sow" not in last_tool and turn == 1:
            return LLMResponse(
                tool_calls=[
                    ToolCall(
                        id="call_sow",
                        name="record_sow",
                        arguments={
                            "titles": ["Give the probe a usable movement speed"],
                            "done_when": ["speed defaults to 120.0"],
                            "out_of_scope": ["Do not change any file except the probe."],
                        },
                    )
                ],
                usd=self.COST_PER_CALL,
            )
        return LLMResponse(text="Statement recorded.\nVERDICT: READY", usd=self.COST_PER_CALL)

    def _slicer(self, turn: int, last_user: str, last_tool: str) -> LLMResponse:
        if turn == 1:
            return LLMResponse(
                tool_calls=[
                    ToolCall(
                        id="call_task",
                        name="create_task",
                        arguments={
                            "title": "Give the probe a usable movement speed",
                            "description": f"Set the exported speed in {self.probe_path}.",
                            "acceptance_criteria": [
                                "speed is an @export variable",
                                "speed defaults to 120.0",
                            ],
                            "files_to_touch": [self.probe_path],
                            "out_of_scope": "Do not change any file except the probe.",
                            "how_to_verify": "read_file the probe and confirm speed defaults to 120.0",
                            "priority": 1,
                        },
                    )
                ],
                usd=self.COST_PER_CALL,
            )
        return LLMResponse(
            text="One task, priority 1.\nVERDICT: READY",
            usd=self.COST_PER_CALL,
        )

    def _lead(self, turn: int, last_user: str, last_tool: str) -> LLMResponse:
        # The Lead speaks twice per cycle: first to brief, then to review.
        if "Review" in last_user:
            return LLMResponse(
                text="Diff matches the brief and speed stays exported.\nVERDICT: APPROVE",
                usd=self.COST_PER_CALL,
            )
        return LLMResponse(
            text=(
                f"FILES: {self.probe_path}\n"
                "MUST: change the exported speed default to 120.0.\n"
                "MUST NOT: touch any other line.\n"
                "VERIFY: read_file and confirm the new default.\n"
                "NOTES: none."
            ),
            usd=self.COST_PER_CALL,
        )

    def _programmer(self, turn: int, last_user: str, last_tool: str) -> LLMResponse:
        if turn == 1:
            return LLMResponse(
                tool_calls=[
                    ToolCall(
                        id="call_edit",
                        name="edit_file",
                        arguments={
                            "path": self.probe_path,
                            "old_text": "@export var speed: float = 0.0",
                            "new_text": "@export var speed: float = 120.0",
                        },
                    )
                ],
                usd=self.COST_PER_CALL,
            )
        return LLMResponse(
            text=f"Changed {self.probe_path}: speed now defaults to 120.0.\nSUITE: PASS",
            usd=self.COST_PER_CALL,
        )

    def _qa(self, turn: int, last_user: str, last_tool: str) -> LLMResponse:
        if turn == 1:
            return LLMResponse(
                tool_calls=[
                    ToolCall(id="call_read", name="read_file", arguments={"path": self.probe_path})
                ],
                usd=self.COST_PER_CALL,
            )
        # Only approve if the file really does contain the new value.
        met = "120.0" in last_tool
        return LLMResponse(
            text=(
                f"- speed is an @export variable: {'MET' if met else 'NOT MET'}\n"
                f"- speed defaults to 120.0: {'MET' if met else 'NOT MET'}\n"
                f"VERDICT: {'APPROVE' if met else 'REVISE'}"
            ),
            usd=self.COST_PER_CALL,
        )


def run_demo() -> int:
    if not config.OFFLINE:
        print("The demo only runs in offline mode. Use: STUDIO_OFFLINE=1 python -m studio.cli demo")
        return 1

    print(__doc__.strip())
    print("\n" + "=" * 70)

    PROBE_FILE.parent.mkdir(parents=True, exist_ok=True)
    PROBE_FILE.write_text(PROBE_BEFORE, encoding="utf-8")

    scripted = ScriptedStudio()
    llm.set_fake_handler(scripted)

    # A throwaway state file, so the demo never disturbs your real project.
    demo_state = config.STATE_DIR / "demo_state.json"
    demo_state.unlink(missing_ok=True)
    studio = Studio(store=Store(demo_state), verbose=True)

    try:
        print("\n--- Director records the outcome, then the Programmer does it ---")
        studio.plan("Give the demo probe script a usable movement speed", require_approval=False)

        task_id = studio.store.data["tasks"][0]["id"]
        outcome = studio.run_task(task_id)

        print("\n" + "=" * 70)
        print(f"Result: {task_id} is {outcome.status} after {outcome.cycles} cycle(s).")
        print(f"Simulated spend: ${outcome.usd:.4f}")
        print(f"Model calls: {len(scripted.calls)} -> {', '.join(scripted.calls)}")

        content = PROBE_FILE.read_text(encoding="utf-8")
        changed = "@export var speed: float = 120.0" in content
        print(f"\nFile on disk really changed: {changed}")
        print(f"  {PROBE_PATH}:")
        for line in content.splitlines():
            print(f"    {line}")

        return 0 if outcome.status == "done" and changed else 1
    finally:
        PROBE_FILE.unlink(missing_ok=True)
        demo_state.unlink(missing_ok=True)
        llm.set_fake_handler(None)
        print("\n(Cleaned up the scratch file and demo state.)")


if __name__ == "__main__":
    raise SystemExit(run_demo())
