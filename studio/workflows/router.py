"""Message routing.

Every message between agents passes through here, and every message is checked
against the edge list in config.ALLOWED_EDGES. A Programmer that tries to hand
work straight to QA gets a RoutingError, not a shortcut.

Changing the org chart is a matter of editing that edge list. Adding a
Designer, giving the Lead a second Programmer, or letting QA talk directly to
the Manager are all one-line changes with no effect on this module.
"""

from __future__ import annotations

from dataclasses import dataclass

from studio import config
from studio.state import Store


def _label(name: str) -> str:
    if name == "human":
        return "you"
    spec = config.AGENTS.get(name)
    return spec.title if spec else name


class RoutingError(Exception):
    """Raised when a message is sent along an edge that is not permitted."""


@dataclass
class Message:
    sender: str
    recipient: str
    kind: str  # assign | report | review | reject | question | answer
    body: str
    task_id: str | None = None


class Router:
    def __init__(self, store: Store, edges: list[tuple[str, str]] | None = None,
                 verbose: bool = True):
        self.store = store
        self.edges = set(edges if edges is not None else config.ALLOWED_EDGES)
        self.verbose = verbose

    def can_send(self, sender: str, recipient: str) -> bool:
        return (sender, recipient) in self.edges

    def send(self, sender: str, recipient: str, kind: str, body: str,
             task_id: str | None = None) -> Message:
        if not self.can_send(sender, recipient):
            raise RoutingError(
                f"{sender} is not allowed to send messages to {recipient}. "
                f"Permitted recipients: {sorted(r for s, r in self.edges if s == sender)}"
            )
        message = Message(sender, recipient, kind, body, task_id)
        self.store.log_message(sender, recipient, kind, body, task_id)
        if self.verbose:
            tag = f" [{task_id}]" if task_id else ""
            print(
                f"\n>> {_label(sender)} --{kind}--> {_label(recipient)}{tag}",
                flush=True,
            )
        return message

    def recipients_for(self, sender: str) -> list[str]:
        return sorted(r for s, r in self.edges if s == sender)

    def describe(self) -> str:
        lines = ["Allowed communication paths:"]
        for sender in sorted({s for s, _ in self.edges}):
            lines.append(f"  {sender} -> {', '.join(self.recipients_for(sender))}")
        return "\n".join(lines)
