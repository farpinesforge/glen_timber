"""How the owner answers parked questions.

Answers live in the state file (questions + the decision log) and are injected
into every later agent prompt. A plan-time question has no task; answering it
does not start work — the next plan must see the answer and continue.
"""

from __future__ import annotations

import sys
from collections.abc import Callable
from typing import TextIO

from studio.state import Store


def normalize_question_id(question_id: str) -> str:
    """Q1, Q001, and Q0001 are the same question."""
    text = question_id.strip()
    if text.upper().startswith("Q") and text[1:].isdigit():
        return f"Q{int(text[1:]):03d}"
    return text


def normalize_task_id(task_id: str) -> str:
    """T9, T009, and TO09 are the same task. The letter O is a mistyped zero."""
    text = task_id.strip().upper().replace("O", "0")
    if text.startswith("T") and text[1:].isdigit():
        return f"T{int(text[1:]):03d}"
    return text


def settled_answers(store: Store) -> list[dict]:
    return [q for q in store.data.get("questions", []) if q["status"] == "answered"]


def settled_block(store: Store) -> str:
    """Text every later plan must treat as already decided."""
    answered = settled_answers(store)
    if not answered:
        return ""
    lines = [
        "The owner has already settled these questions. Do not ask them again. "
        "Follow the answers even if they are not yet copied into the bible. "
        "Withdrawn answers are not in this list. Do not follow them."
    ]
    for question in answered[-12:]:
        lines.append(f"- {question['id']}: {question['text']} → {question['answer']}")
    return "\n".join(lines)


def feedback_block(store: Store) -> str:
    """What the owner said after playing. Later plans and attempts must follow it."""
    items = store.data.get("feedback") or []
    if not items:
        return ""
    lines = [
        "The owner played the game and sent this feedback. Follow it on the "
        "task it names. If it contradicts the bible, ask before doing either."
    ]
    for item in items[-8:]:
        lines.append(f"- {item['task_id']}: {item['text']}")
    return "\n".join(lines)


def can_prompt(stream: TextIO | None = None) -> bool:
    stream = stream or sys.stdin
    return bool(getattr(stream, "isatty", lambda: False)())


def prompt_open_questions(
    store: Store,
    *,
    input_fn: Callable[[str], str] | None = None,
    print_fn: Callable[[str], None] | None = None,
) -> list[dict]:
    """Ask the owner each open question. No-op unless interactive or input_fn is given."""
    write = print_fn or (lambda text: print(text, flush=True))
    if input_fn is None and not can_prompt():
        return []
    ask = input_fn or input
    recorded: list[dict] = []
    for question in list(store.open_questions()):
        write("")
        write(f"YOUR TURN. {question['id']}  [{question['topic']}]  {question['text']}")
        if question.get("why"):
            write(f"  why: {question['why']}")
        if question.get("options"):
            write(f"  options: {' | '.join(question['options'])}")
        write("  Type your answer and press return. Empty skips.")
        try:
            reply = ask("> ").strip()
        except EOFError:
            break
        if not reply:
            continue
        recorded.append(store.answer_question(question["id"], reply))
        write(f"  Recorded {question['id']}.")
    return recorded
