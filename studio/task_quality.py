"""Hard checks on a statement and on leftover proposed tasks.

One approved outcome is one task. These checks reject a vague brief.
Store.add_task itself is not gated — only create_task and approve-plan are.
"""

from __future__ import annotations

import re
from pathlib import Path

from studio import config

VAGUE = re.compile(
    r"\b(feel(?:s|ing)?|fun|polish(?:ed)?|nice|juicy|awesome|better)\b",
    re.IGNORECASE,
)
COMPOUND = re.compile(
    r"\b(and also|as well as|and then|plus also|along with)\b",
    re.IGNORECASE,
)

MAX_FILES = 24
MAX_CRITERIA = 4
MAX_TASKS_PER_OUTCOME = 1
MAX_OUTCOMES = 2
MAX_TITLE_WORDS = 12
MAX_DONE_WORDS = 24
MAX_CRITERION_WORDS = 18
VERIFY_HINT = re.compile(r"run_tests|run_godot_check|check_scene|read_file", re.IGNORECASE)
MET_LINE = re.compile(r"(?<!NOT )MET\b")
NOT_MET_LINE = re.compile(r"\bNOT MET\b", re.IGNORECASE)


def _words(text: str) -> int:
    return len(text.split())


def sow_problems(
    titles: list[str],
    done_when: list[str],
    out_of_scope: list[str],
) -> list[str]:
    """A statement is one proveable slice, or two only if the second cannot wait."""
    if not titles or not (len(titles) == len(done_when) == len(out_of_scope)):
        return ["titles, done_when, and out_of_scope must be the same non-empty length."]
    if len(titles) > MAX_OUTCOMES:
        return [
            f"At most {MAX_OUTCOMES} outcomes. Record only the first slice you can prove. "
            "Put everything else in that outcome's out_of_scope."
        ]
    issues: list[str] = []
    for index, (title, done, scope) in enumerate(zip(titles, done_when, out_of_scope), start=1):
        title, done, scope = title.strip(), done.strip(), scope.strip()
        if not title or not done or not scope:
            issues.append(f"Outcome {index} is missing a title, done_when, or out_of_scope.")
            continue
        if VAGUE.search(done) or VAGUE.search(title):
            issues.append(f"Outcome {index} is about feel, not evidence: {title!r}")
        if COMPOUND.search(title) or COMPOUND.search(done):
            issues.append(f"Outcome {index} is more than one job: {title!r}")
        if _words(title) > MAX_TITLE_WORDS:
            issues.append(
                f"Outcome {index} title is {_words(title)} words. Keep it under {MAX_TITLE_WORDS}."
            )
        if _words(done) > MAX_DONE_WORDS:
            issues.append(
                f"Outcome {index} done_when is a paragraph. One observable sentence."
            )
    return issues


def slice_problems(task_count: int, outcome_count: int) -> list[str]:
    """One outcome may become several tiny tasks. Fewer than one each is incomplete."""
    if outcome_count < 1:
        return ["No outcomes to slice."]
    if task_count < outcome_count:
        return ["Each outcome needs at least one task."]
    if task_count > outcome_count * MAX_TASKS_PER_OUTCOME:
        return [
            f"At most {MAX_TASKS_PER_OUTCOME} tasks per outcome. "
            "This slice is still a feature list."
        ]
    return []


def drifted_paths(before: set[str], after: set[str], allowed: list[str]) -> list[str]:
    """Paths that appeared during a pass and were not on the task's file list.

    A sibling .uid is allowed. Godot writes those next to scenes and scripts.
    """
    ok: set[str] = set()
    for path in allowed:
        path = path.strip()
        if not path:
            continue
        ok.add(path)
        ok.add(path + ".uid")
    return sorted(path for path in (after - before) if path not in ok)


def _tokens(text: str) -> set[str]:
    return {word for word in re.findall(r"[a-z0-9]+", text.lower()) if len(word) >= 4}


def _line_names_criterion(line: str, criterion: str) -> bool:
    needed = _tokens(criterion)
    if not needed:
        return False
    return len(needed & _tokens(line)) >= min(3, len(needed))


def qa_report_problems(text: str, criteria: list[str]) -> list[str]:
    """An APPROVE with a missing or failed criterion is not a pass.

    A NOT MET line that does not name one of this task's criteria is ignored.
    An old failing test is not a new criterion.
    """
    needed = [c.strip() for c in criteria if str(c).strip()]
    issues: list[str] = []
    for line in (text or "").splitlines():
        stripped = line.strip()
        if not stripped or not NOT_MET_LINE.search(stripped):
            continue
        if any(_line_names_criterion(stripped, criterion) for criterion in needed):
            issues.append(stripped[:200])
            break
    met = len(MET_LINE.findall(text or ""))
    if met < len(needed):
        issues.append(
            f"QA marked {met} criterion MET; the task has {len(needed)}. "
            "Every criterion needs its own MET line and the evidence for it."
        )
    return issues


MAX_BRIEF_MUST_WORDS = 90


def _section(text: str, name: str, until: tuple[str, ...]) -> str:
    """The body of one heading in a FILES/MUST/MUST NOT/VERIFY/NOTES brief."""
    pattern = re.compile(
        rf"^\s*\**{name}\**:\s*(.*?)(?=^\s*\**(?:{'|'.join(until)})\**:|\Z)",
        re.IGNORECASE | re.DOTALL | re.MULTILINE,
    )
    match = pattern.search(text or "")
    return match.group(1).strip() if match else ""


def brief_problems(brief: str, files_to_touch: list[str]) -> list[str]:
    """A brief that fits in the Programmer's turns, or nothing.

    Task size is enforced when the Slicer creates a task. Nothing enforced the
    Lead's brief, and the first real two-file task died there: the brief named
    five edits for a Programmer with six turns.
    """
    issues: list[str] = []
    must = _section(brief, "MUST", ("MUST NOT", "VERIFY", "NOTES"))
    if not must:
        issues.append("The brief has no MUST section. Say the one edit.")
        return issues
    if _words(must) > MAX_BRIEF_MUST_WORDS:
        issues.append(
            f"MUST is {_words(must)} words. That is a feature, not an edit. "
            "Say the one change, and put everything else in NOTES or leave it "
            "for the next task."
        )
    if COMPOUND.search(must):
        issues.append(
            "MUST chains jobs together ('and then', 'as well as'). "
            "One edit per brief."
        )
    allowed = {f.strip() for f in files_to_touch if str(f).strip()}
    named = set(re.findall(r"game/[\w./-]+\.\w+", brief or ""))
    strangers = sorted(path for path in named if path not in allowed)
    if strangers:
        issues.append(
            "The brief names files outside the task: "
            + ", ".join(strangers)
            + ". The Programmer may only touch "
            + ", ".join(sorted(allowed))
            + "."
        )
    return issues


_HEX_COLOUR = re.compile(r"#[0-9a-fA-F]{6}")


def _allowed_colours() -> set[str]:
    """Colours the owner or the handbook already named. Anything else is invented."""
    blobs: list[str] = []
    for path in (
        config.BIBLE_PATH,
        config.HANDBOOK_PATH,
        config.REPO_ROOT / "studio" / "prompts" / "_shared_context.md",
    ):
        if path.exists():
            blobs.append(path.read_text(encoding="utf-8"))
    return {colour.lower() for colour in _HEX_COLOUR.findall("\n".join(blobs))}


def unknown_colours(*parts: str) -> list[str]:
    allowed = _allowed_colours()
    found: list[str] = []
    for part in parts:
        for colour in _HEX_COLOUR.findall(part or ""):
            lowered = colour.lower()
            if lowered not in allowed and lowered not in found:
                found.append(lowered)
    return found


def paired_scene_or_script(path: str) -> str | None:
    """The scene for a script, or the script for a scene, when that file exists.

    Owner feedback names what they saw. The task often owns only the script,
    or only the scene. The other half of that pair is the same place.
    """
    raw = path.strip()
    if not raw.startswith("game/"):
        return None
    file = Path(raw)
    if file.suffix == ".gd" and file.parent.as_posix().endswith("scripts"):
        other = Path("game/scenes") / f"{file.stem}.tscn"
    elif file.suffix == ".tscn" and file.parent.as_posix().endswith("scenes"):
        other = Path("game/scripts") / f"{file.stem}.gd"
    else:
        return None
    if (config.REPO_ROOT / other).is_file():
        return other.as_posix()
    return None


def files_for_attempt(files_to_touch: list[str], *, revising: bool) -> list[str]:
    """Files a pass may change. A play note may also touch the paired scene or script."""
    files = [path.strip() for path in files_to_touch if str(path).strip()]
    if not revising:
        return files
    seen = set(files)
    for path in list(files):
        pair = paired_scene_or_script(path)
        if pair and pair not in seen:
            files.append(pair)
            seen.add(pair)
    return files


def scope_problems(before: set[str], after: set[str], limit: int = MAX_FILES) -> list[str]:
    """A pass may change files under game/, up to the cap. Nowhere else."""
    changed = after - before
    outside = sorted(path for path in changed if not path.startswith("game/"))
    game_files = [
        path for path in changed if path.startswith("game/") and not path.endswith(".uid")
    ]
    issues: list[str] = []
    if outside:
        issues.append("Changed files outside game/: " + ", ".join(outside))
    if len(game_files) > limit:
        issues.append(
            f"Changed {len(game_files)} files under game/. The limit is {limit}."
        )
    return issues


def same_files_as_open_task(tasks: list[dict], files_to_touch: list[str]) -> str:
    """An open task that already owns this exact file list, or ""."""
    wanted = {path.strip() for path in files_to_touch if str(path).strip()}
    if not wanted:
        return ""
    for task in tasks:
        if task.get("status") in ("done", "cancelled"):
            continue
        existing = {
            path.strip()
            for path in (task.get("files_to_touch") or [])
            if str(path).strip()
        }
        if existing == wanted:
            return str(task.get("id") or "")
    return ""


def _asks_the_boot_check_about_a_scene(how_to_verify: str) -> bool:
    """The check that wasted two tasks: 'run_godot_check: forest.tscn loads'."""
    text = how_to_verify.lower()
    if "run_godot_check" not in text or "check_scene" in text:
        return False
    return bool(re.search(r"[\w/]+\.tscn", text))


def task_problems(
    *,
    acceptance_criteria: list[str],
    files_to_touch: list[str] | None,
    out_of_scope: str | None,
    title: str = "",
    description: str = "",
    how_to_verify: str | None = None,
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
        elif _words(criterion) > MAX_CRITERION_WORDS:
            issues.append(f"Criterion is too long to check: {criterion!r}")
    if how_to_verify is not None and not VERIFY_HINT.search(how_to_verify):
        issues.append(
            "how_to_verify must name run_tests, run_godot_check, check_scene, "
            "or read_file."
        )
    if how_to_verify and _asks_the_boot_check_about_a_scene(how_to_verify):
        issues.append(
            "run_godot_check only loads the main scene, so it cannot prove "
            "anything about a named .tscn. Use check_scene for that scene."
        )
    invented = unknown_colours(title, description, " ".join(criteria), how_to_verify or "")
    if invented:
        issues.append(
            "Colour "
            + ", ".join(invented)
            + " is not in the bible or the handbook. Do not invent a ground "
            "colour. An unpainted scene stays unpainted."
        )
    files = [f.strip() for f in (files_to_touch or []) if str(f).strip()]
    if not files:
        issues.append("Name the files this task may change (files_to_touch).")
    elif len(files) > MAX_FILES:
        issues.append(
            f"At most {MAX_FILES} files under game/. Split only if this is two outcomes."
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
