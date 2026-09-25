"""Hard checks on tasks the Studio Manager creates.

A cheap model (Luna) can do one small, named change. These checks reject a
brief that would make the Programmer churn. Store.add_task itself is not
gated — only create_task and approve-plan are.
"""

from __future__ import annotations

import re

VAGUE = re.compile(
    r"\b(feel(?:s|ing)?|fun|polish(?:ed)?|nice|juicy|awesome|better)\b",
    re.IGNORECASE,
)
COMPOUND = re.compile(
    r"\b(and also|as well as|and then|plus also|along with)\b",
    re.IGNORECASE,
)

MAX_FILES = 4
MAX_CRITERIA = 4


def task_problems(
    *,
    acceptance_criteria: list[str],
    files_to_touch: list[str] | None,
    out_of_scope: str | None,
    title: str = "",
    description: str = "",
) -> list[str]:
    issues: list[str] = []
    criteria = [c.strip() for c in acceptance_criteria if str(c).strip()]
    if len(criteria) < 2:
        issues.append("Need at least two acceptance criteria QA can check separately.")
    if len(criteria) > MAX_CRITERIA:
        issues.append(
            f"At most {MAX_CRITERIA} criteria. Extra checks mean this is two tasks."
        )
    for criterion in criteria:
        if VAGUE.search(criterion):
            issues.append(f"Criterion is about feel, not evidence: {criterion!r}")
    files = [f.strip() for f in (files_to_touch or []) if str(f).strip()]
    if not files:
        issues.append("Name the files this task may change (files_to_touch).")
    elif len(files) > MAX_FILES:
        issues.append(
            f"At most {MAX_FILES} files. A Luna pass cannot take a whole feature; split it."
        )
    if not (out_of_scope or "").strip():
        issues.append("Say what this task must not do (out_of_scope).")
    blob = f"{title} {description}".strip()
    if blob and COMPOUND.search(blob):
        issues.append(
            "Title/description names more than one job. Split it "
            "(e.g. 'and then', 'as well as')."
        )
    return issues
