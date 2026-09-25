"""Hard checks on tasks the Studio Manager creates.

A cheap model will happily write "make movement feel good". These checks
reject that before a Programmer is briefed. Tests that build tasks through
Store.add_task are not subject to this — only the create_task tool is.
"""

from __future__ import annotations

import re

VAGUE = re.compile(
    r"\b(feel(?:s|ing)?|fun|polish(?:ed)?|nice|juicy|awesome|better)\b",
    re.IGNORECASE,
)


def task_problems(
    *,
    acceptance_criteria: list[str],
    files_to_touch: list[str] | None,
    out_of_scope: str | None,
) -> list[str]:
    issues: list[str] = []
    if len(acceptance_criteria) < 2:
        issues.append("Need at least two acceptance criteria QA can check separately.")
    for criterion in acceptance_criteria:
        if VAGUE.search(criterion):
            issues.append(f"Criterion is about feel, not evidence: {criterion!r}")
    if not files_to_touch:
        issues.append("Name the files this task may change (files_to_touch).")
    if not (out_of_scope or "").strip():
        issues.append("Say what this task must not do (out_of_scope).")
    return issues
