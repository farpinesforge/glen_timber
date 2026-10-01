"""The agent loop.

One agent activation is: send the conversation to a model, run whatever tools
it asks for, append the results, repeat until it answers in plain text or hits
its turn limit. That is the whole idea; everything else in this project is
safety rails and bookkeeping around it.
"""

from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path

from studio import config, llm
from studio.budget import BudgetGuard
from studio.state import Store
from studio.tools import get_tools, run_tool
from studio.tools.registry import ToolContext
from studio.world import world_brief

PROMPT_DIR = Path(__file__).resolve().parent.parent / "prompts"


@dataclass
class AgentResult:
    agent: str
    text: str
    turns: int
    usd: float
    tool_calls: list[str] = field(default_factory=list)
    stopped_reason: str = "completed"


def load_prompt(filename: str) -> str:
    """Bible, studio rules, the Godot handbook, then the role-specific prompt.

    The bible goes first on purpose: it is the thing agents are most likely
    to ignore if it is buried under operating instructions. The handbook goes
    only to the roles that write or verify code.
    """
    path = PROMPT_DIR / filename
    if not path.exists():
        raise FileNotFoundError(f"Missing prompt file: {path}")

    parts: list[str] = []
    if config.BIBLE_PATH.exists():
        parts.append(
            "# Game bible (source of creative truth)\n\n"
            + config.BIBLE_PATH.read_text(encoding="utf-8")
        )
    shared = PROMPT_DIR / "_shared_context.md"
    if shared.exists():
        parts.append(shared.read_text(encoding="utf-8"))
    if filename in config.HANDBOOK_ROLES and config.HANDBOOK_PATH.exists():
        parts.append(config.HANDBOOK_PATH.read_text(encoding="utf-8"))
    parts.append(path.read_text(encoding="utf-8"))
    return "\n\n".join(parts)


class Agent:
    def __init__(
        self,
        spec: config.AgentSpec,
        store: Store,
        guard: BudgetGuard,
        verbose: bool = True,
    ):
        self.spec = spec
        self.store = store
        self.guard = guard
        self.verbose = verbose
        self.tools = get_tools(spec.tools)
        self.tool_schemas = [t.schema() for t in self.tools]

    def _log(self, message: str) -> None:
        if self.verbose:
            print(f"  [{self.spec.title}] {message}", flush=True)

    def system_prompt(self, task_id: str | None) -> str:
        base = load_prompt(self.spec.prompt_file)
        context = [
            base,
            "\n" + world_brief(),
            "\n## Current project state\n",
            self.store.summary(),
        ]
        open_q = self.store.open_questions()
        if open_q:
            context.append("\n## Open questions waiting on the owner\n")
            context.append(json.dumps(open_q, indent=2))
        answered = [q for q in self.store.data.get("questions", []) if q["status"] == "answered"]
        if answered:
            context.append("\n## Recently answered questions\n")
            context.append(json.dumps(answered[-8:], indent=2))
        from studio.owner import feedback_block

        heard = feedback_block(self.store)
        if heard:
            context.append("\n## Owner feedback from play\n")
            context.append(heard)
        if task_id:
            task = self.store.get_task(task_id)
            context.append(
                "\n## Your current task\n"
                + json.dumps(
                    {
                        "id": task["id"],
                        "title": task["title"],
                        "description": task["description"],
                        "acceptance_criteria": task["acceptance_criteria"],
                        "files_to_touch": task.get("files_to_touch", []),
                        "out_of_scope": task.get("out_of_scope", ""),
                        "how_to_verify": task.get("how_to_verify", ""),
                        "depends_on": task.get("depends_on", []),
                        "status": task["status"],
                        "revision_count": task["revision_count"],
                    },
                    indent=2,
                )
            )
        return "\n".join(context)

    def run(self, instruction: str, task_id: str | None = None) -> AgentResult:
        """Activate this agent on one instruction and return its final answer."""
        ctx = ToolContext(store=self.store, agent=self.spec.name, task_id=task_id)
        messages: list[dict] = [
            {"role": "system", "content": self.system_prompt(task_id)},
            {"role": "user", "content": instruction},
        ]

        spent = 0.0
        used_tools: list[str] = []

        for turn in range(1, self.spec.max_turns + 1):
            # Budget is checked before the call, so an exceeded limit costs nothing.
            self.guard.check(task_id)
            self._log(f"step {turn} of {self.spec.max_turns}. Sit tight.")

            response = llm.complete(
                self.spec.model,
                messages,
                self.tool_schemas,
                reasoning_effort=self.spec.reasoning_effort,
            )
            self.guard.record(task_id, response.usd)
            spent += response.usd

            if not response.tool_calls:
                text = response.text.strip()
                self._log(f"done after {turn} turn(s), ${spent:.4f}")
                return AgentResult(self.spec.name, text, turn, spent, used_tools)

            messages.append(
                {
                    "role": "assistant",
                    "content": response.text or None,
                    "tool_calls": [
                        {
                            "id": call.id,
                            "type": "function",
                            "function": {
                                "name": call.name,
                                "arguments": json.dumps(call.arguments),
                            },
                        }
                        for call in response.tool_calls
                    ],
                }
            )

            for call in response.tool_calls:
                self._log(f"{call.name}({_brief(call.arguments)})")
                result = run_tool(call.name, ctx, call.arguments)
                used_tools.append(call.name)
                messages.append(
                    {"role": "tool", "tool_call_id": call.id, "content": result}
                )

        # The last turn already ran its tools. One report, with no tools,
        # so a finished edit is not thrown away as "did not finish."
        self._log("last turn used a tool; one report, no more tools")
        messages.append(
            {
                "role": "user",
                "content": (
                    "Stop. Do not call any tools. Report what you changed and "
                    "what you verified. If you did not finish, say what is left."
                ),
            }
        )
        self.guard.check(task_id)
        response = llm.complete(
            self.spec.model,
            messages,
            tools=[],
            reasoning_effort=self.spec.reasoning_effort,
        )
        self.guard.record(task_id, response.usd)
        spent += response.usd
        text = response.text.strip()
        if text:
            self._log(f"done after {self.spec.max_turns} turn(s) plus a report, ${spent:.4f}")
            return AgentResult(
                self.spec.name, text, self.spec.max_turns, spent, used_tools
            )

        self._log(f"hit its {self.spec.max_turns}-turn limit")
        return AgentResult(
            self.spec.name,
            text or "Stopped: reached the maximum number of turns without finishing.",
            self.spec.max_turns,
            spent,
            used_tools,
            stopped_reason="max_turns",
        )


def _brief(arguments: dict) -> str:
    """Compact one-line rendering of tool arguments for the console log."""
    parts = []
    for key, value in arguments.items():
        text = str(value).replace("\n", " ")
        if len(text) > 50:
            text = text[:50] + "..."
        parts.append(f"{key}={text}")
    return ", ".join(parts)


def build_agent(name: str, store: Store, guard: BudgetGuard, verbose: bool = True) -> Agent:
    if name not in config.AGENTS:
        raise KeyError(f"Unknown agent: {name}")
    return Agent(config.AGENTS[name], store, guard, verbose)
