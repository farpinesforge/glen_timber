"""Git tools.

Read-only inspection is freely available to agents. Committing is allowed but
narrow: it stages only the paths given, and only paths the sandbox would let
that agent write. Nothing here can push, rebase, reset, or delete history —
those verbs are blocked in config.SHELL_DENIED_PATTERNS and are not exposed.

Branching is intentionally not implemented yet. When we want per-programmer
branches, the place to add it is here, as `git_worktree_add`, without touching
any other module.
"""

from __future__ import annotations

from studio.sandbox import relative, resolve_path
from studio.tools.registry import ToolContext, obj, tool
from studio.tools.shell import format_result, run_argv


def dirty_paths() -> set[str] | None:
    """Repo-relative paths that are modified or untracked. None if git failed."""
    code, output = run_argv(["git", "status", "--porcelain", "--untracked-files=all"])
    if code != 0:
        return None
    paths: set[str] = set()
    for line in output.splitlines():
        if len(line) < 4:
            continue
        body = line[3:]
        if " -> " in body:
            body = body.split(" -> ", 1)[1]
        paths.add(body.strip().strip('"'))
    return paths


@tool(
    "git_status",
    "Show which files have been added, modified, or deleted in the working tree.",
    obj({}, required=[]),
)
def git_status(ctx: ToolContext) -> str:
    code, output = run_argv(["git", "status", "--short", "--branch"])
    return format_result("git status --short --branch", code, output)


@tool(
    "git_diff",
    "Show the diff of uncommitted changes, optionally limited to one file.",
    obj(
        {"path": {"type": "string", "description": "Optional repo-relative file to diff."}},
        required=[],
    ),
)
def git_diff(ctx: ToolContext, path: str = "") -> str:
    argv = ["git", "diff", "--stat", "-p"]
    label = "git diff"
    if path:
        safe = resolve_path(path)
        argv += ["--", relative(safe)]
        label = f"git diff -- {relative(safe)}"
    code, output = run_argv(argv)
    return format_result(label, code, output or "(no uncommitted changes)")


@tool(
    "git_commit",
    "Stage the named files and create a commit. Only files under game/ and docs/ may be "
    "committed, and only files you actually changed. Write a short, specific message.",
    obj(
        {
            "message": {"type": "string", "description": "Commit message, imperative mood."},
            "paths": {
                "type": "array",
                "items": {"type": "string"},
                "description": "Repo-relative paths to stage.",
            },
        }
    ),
)
def git_commit(ctx: ToolContext, message: str, paths: list[str]) -> str:
    if not paths:
        return "ERROR: name the files to commit; blanket staging is not allowed."
    if not message.strip():
        return "ERROR: a commit message is required."

    safe_paths = [relative(resolve_path(p, for_write=True)) for p in paths]

    code, output = run_argv(["git", "add", "--", *safe_paths])
    if code != 0:
        return format_result("git add", code, output)

    code, output = run_argv(["git", "diff", "--cached", "--name-only"])
    if not output.strip():
        return "Nothing to commit; those files match the last commit."

    full_message = f"{message.strip()}\n\nAuthored by: {ctx.agent}" + (
        f" (task {ctx.task_id})" if ctx.task_id else ""
    )
    code, output = run_argv(["git", "commit", "-m", full_message])
    return format_result(f"git commit -m {message!r}", code, output)
