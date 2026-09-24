"""Filesystem tools. Every path goes through the sandbox first."""

from __future__ import annotations

import fnmatch

from studio import config
from studio.sandbox import resolve_path, relative
from studio.tools.registry import ToolContext, obj, tool

MAX_READ_CHARS = 60_000
MAX_RESULTS = 100


@tool(
    "read_file",
    "Read a UTF-8 text file from the repository. Paths are relative to the repo root, "
    "for example 'game/scripts/player.gd'.",
    obj({"path": {"type": "string", "description": "Repo-relative file path."}}),
)
def read_file(ctx: ToolContext, path: str) -> str:
    target = resolve_path(path)
    if not target.exists():
        return f"ERROR: file does not exist: {path}"
    if target.is_dir():
        return f"ERROR: {path} is a directory; use list_files."
    text = target.read_text(encoding="utf-8", errors="replace")
    if len(text) > MAX_READ_CHARS:
        text = text[:MAX_READ_CHARS] + f"\n... [truncated at {MAX_READ_CHARS} characters]"
    numbered = "\n".join(f"{i:4d}| {line}" for i, line in enumerate(text.splitlines(), 1))
    return f"--- {relative(target)} ---\n{numbered}"


@tool(
    "list_files",
    "List files under a repo-relative directory, optionally filtered by a glob such as '*.gd'.",
    obj(
        {
            "path": {"type": "string", "description": "Repo-relative directory. Use '.' for the root."},
            "pattern": {"type": "string", "description": "Optional glob filter, e.g. '*.gd'."},
        },
        required=["path"],
    ),
)
def list_files(ctx: ToolContext, path: str = ".", pattern: str = "*") -> str:
    target = resolve_path(path)
    if not target.is_dir():
        return f"ERROR: not a directory: {path}"

    found: list[str] = []
    for entry in sorted(target.rglob("*")):
        if any(part in {".git", ".venv", "__pycache__", ".godot", ".import"} for part in entry.parts):
            continue
        if entry.is_dir():
            continue
        if not fnmatch.fnmatch(entry.name, pattern):
            continue
        found.append(relative(entry))
        if len(found) >= MAX_RESULTS:
            found.append(f"... [stopped at {MAX_RESULTS} files]")
            break

    return "\n".join(found) if found else f"(no files matching {pattern!r} under {path})"


@tool(
    "search_files",
    "Search file contents for a literal string across the repository. "
    "Returns matching lines with their file and line number.",
    obj(
        {
            "query": {"type": "string", "description": "Literal text to search for."},
            "path": {"type": "string", "description": "Repo-relative directory to search. Default '.'."},
            "pattern": {"type": "string", "description": "Optional filename glob, e.g. '*.gd'."},
        },
        required=["query"],
    ),
)
def search_files(ctx: ToolContext, query: str, path: str = ".", pattern: str = "*") -> str:
    target = resolve_path(path)
    hits: list[str] = []
    for entry in sorted(target.rglob("*")):
        if any(p in {".git", ".venv", "__pycache__", ".godot", ".import"} for p in entry.parts):
            continue
        if not entry.is_file() or not fnmatch.fnmatch(entry.name, pattern):
            continue
        if entry.name in config.READ_DENIED_NAMES:
            continue
        try:
            for lineno, line in enumerate(
                entry.read_text(encoding="utf-8", errors="replace").splitlines(), 1
            ):
                if query in line:
                    hits.append(f"{relative(entry)}:{lineno}: {line.strip()[:200]}")
                    if len(hits) >= MAX_RESULTS:
                        return "\n".join(hits) + f"\n... [stopped at {MAX_RESULTS} matches]"
        except (OSError, UnicodeDecodeError):
            continue
    return "\n".join(hits) if hits else f"(no matches for {query!r})"


@tool(
    "write_file",
    "Create a file or completely replace its contents. Only allowed under game/ and docs/. "
    "Prefer edit_file for small changes to an existing file.",
    obj(
        {
            "path": {"type": "string", "description": "Repo-relative file path."},
            "content": {"type": "string", "description": "Full file contents to write."},
        }
    ),
)
def write_file(ctx: ToolContext, path: str, content: str) -> str:
    target = resolve_path(path, for_write=True)
    existed = target.exists()
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(content, encoding="utf-8")
    action = "Overwrote" if existed else "Created"
    return f"{action} {relative(target)} ({len(content.splitlines())} lines)."


@tool(
    "edit_file",
    "Replace an exact string in a file with new text. The old_text must appear exactly once. "
    "This is the safest way to make a targeted change.",
    obj(
        {
            "path": {"type": "string", "description": "Repo-relative file path."},
            "old_text": {"type": "string", "description": "Exact text to find. Must be unique in the file."},
            "new_text": {"type": "string", "description": "Replacement text."},
        }
    ),
)
def edit_file(ctx: ToolContext, path: str, old_text: str, new_text: str) -> str:
    target = resolve_path(path, for_write=True)
    if not target.exists():
        return f"ERROR: file does not exist: {path}"

    original = target.read_text(encoding="utf-8")
    occurrences = original.count(old_text)
    if occurrences == 0:
        return f"ERROR: old_text not found in {path}. Read the file again and match it exactly."
    if occurrences > 1:
        return (
            f"ERROR: old_text appears {occurrences} times in {path}. "
            "Include more surrounding context so it is unique."
        )

    target.write_text(original.replace(old_text, new_text, 1), encoding="utf-8")
    return f"Edited {relative(target)}."
