"""Command-line entry point for the studio.

    python -m studio.cli status
    python -m studio.cli plan "Rebuild the first room as a village square"
    python -m studio.cli run --tasks 1
    python -m studio.cli task T001
    python -m studio.cli graph
    python -m studio.cli check
"""

from __future__ import annotations

import argparse
import json
import sys

from studio import board, config, guide, owner
from studio.budget import BudgetGuard
from studio.state import Store
from studio.task_quality import task_problems
from studio.tools.godot import godot_available
from studio.workflows import Router, Studio


def _print_open_questions(store: Store) -> None:
    questions = store.open_questions()
    if not questions:
        return
    print(f"\nOpen questions ({len(questions)}). Answer with:  ./studio.sh answer Q001 \"your answer\"")
    for question in questions:
        print(f"  {question['id']} [{question['topic']}] {question['text']}")
        if question.get("options"):
            print(f"       options: {' | '.join(question['options'])}")


def _wait(body: str) -> None:
    print(f"SIT TIGHT. {body}\n", flush=True)


def _your_turn(body: str) -> None:
    print(f"YOUR TURN. {body}\n", flush=True)


def cmd_guide(args: argparse.Namespace) -> int:
    """Where you are and the next safe command. Prompts for open questions."""
    store = Store()
    if store.open_questions():
        if owner.can_prompt():
            _your_turn("Agents asked you something. Type each answer here.")
            owner.prompt_open_questions(store)
        else:
            _your_turn("Agents asked you something. ./studio.sh answer   (or answer Q001 \"...\")")
    print(guide.render(store))
    return 0


def cmd_help(args: argparse.Namespace) -> int:
    """The playbook from the top of studio.sh."""
    print(guide.playbook())
    return 0


def cmd_status(args: argparse.Namespace) -> int:
    store = Store()
    guard = BudgetGuard(store)
    print(store.summary())
    print(guard.report())
    print()
    if store.data["milestones"]:
        print("Milestones:")
        for milestone in store.data["milestones"]:
            print(f"  {milestone['id']:<6} {milestone.get('status', '?'):<12} {milestone['title']}")
        print()
    if not store.data["tasks"]:
        print("No tasks yet. Run:  ./studio.sh plan \"your goal\"")
        _print_open_questions(store)
        return 0
    print(board.format_board(store))
    _print_open_questions(store)
    return 0


def _print_proposed_tasks(store: Store) -> None:
    proposed = [t for t in store.data["tasks"] if t["status"] == "proposed"]
    if not proposed:
        return
    print("Proposed tasks (not started). Read the order:")
    for task in sorted(proposed, key=lambda t: (t["priority"], t["id"])):
        print(board.format_task(store, task))
    print("\nIf this plan is right:  ./studio.sh approve-plan")
    print("If it is wrong: do not approve. Tighten the goal and plan again.")


def cmd_plan(args: argparse.Namespace) -> int:
    studio = Studio(approve_expensive=args.approve)
    goal = args.goal
    for attempt in range(1, 6):
        _wait(
            "The Director is reviewing the goal (Terra). This can take a minute. "
            "Lines like >> you --assign--> Director are status, not a prompt. "
            "Do not type until you see YOUR TURN or the shell prompt."
        )
        print(f"Goal: {goal}\n")
        print(studio.plan(goal, require_approval=not args.commit))
        print()
        if not studio.store.open_questions():
            break
        if owner.can_prompt():
            _your_turn("The Director needs a decision. Type it here; the plan will continue.")
            if not owner.prompt_open_questions(studio.store):
                break
            if attempt == 5:
                _your_turn(
                    "That answer is saved. The Director has not seen it yet.\n"
                    "  ./studio.sh plan \"the same goal\"   to continue."
                )
                break
            _wait("Re-planning with your answers.")
        else:
            _your_turn("Answer, then plan again:  ./studio.sh answer   then   ./studio.sh")
            break
    if (
        not args.commit
        and (studio.store.data.get("direction") or {}).get("status") == "pending"
        and owner.can_prompt()
        and not studio.store.open_questions()
        and not studio.store.data["tasks"]
    ):
        _your_turn("Type yes to turn this direction into tasks. Anything else stops here.")
        try:
            reply = input("> ").strip().lower()
        except EOFError:
            reply = ""
        if reply == "yes":
            _wait("The Director is recording the outcome as one task.")
            print(studio.approve_direction())
            print()
    if not args.commit:
        ready = studio.store.next_task()
        _print_proposed_tasks(studio.store)
        if ready is not None and ready["status"] == "backlog":
            print(f"Ready: {ready['id']}  {ready['title']}")
            print("  ./studio.sh run")
            _your_turn("The outcome is one task. The game has not been edited.")
        elif [t for t in studio.store.data["tasks"] if t["status"] == "proposed"]:
            _your_turn("Read the tasks above. Approve or plan again. The game has not been edited.")
        elif studio.store.open_questions():
            _your_turn("Questions are still open. ./studio.sh   will ask you.")
        else:
            _your_turn("Nothing is ready to build. ./studio.sh   to see the next step.")
    print(studio.guard.report())
    _print_open_questions(studio.store)
    return 0


def cmd_approve_direction(args: argparse.Namespace) -> int:
    studio = Studio(approve_expensive=args.approve)
    _wait("The Director is recording the outcome as one task.")
    print(studio.approve_direction())
    print()
    task = studio.store.next_task()
    if task is not None:
        print(f"Ready: {task['id']}  {task['title']}")
        print("  ./studio.sh run")
        _your_turn("The outcome is one task. Start it when you are ready. The game has not been edited.")
    else:
        _print_proposed_tasks(studio.store)
        _your_turn("No task was created. ./studio.sh   to see why.")
    return 0


def cmd_approve_plan(args: argparse.Namespace) -> int:
    studio = Studio(approve_expensive=args.approve, verbose=False)
    proposed = [t for t in studio.store.data["tasks"] if t["status"] == "proposed"]
    order_issues = board.plan_order_problems(proposed)
    if order_issues:
        print("This plan has no run order. Plan again:")
        for issue in order_issues:
            print(f"       - {issue}")
        return 1
    rejected = []
    for task in proposed:
        issues = task_problems(
            acceptance_criteria=task.get("acceptance_criteria") or [],
            files_to_touch=task.get("files_to_touch"),
            out_of_scope=task.get("out_of_scope"),
            title=task.get("title", ""),
            description=task.get("description", ""),
            how_to_verify=task.get("how_to_verify") or "",
        )
        if issues:
            rejected.append((task, issues))
    if rejected:
        print("These proposed tasks are too big or vague to start. Plan again:")
        for task, issues in rejected:
            print(f"  {task['id']}  {task['title']}")
            for issue in issues:
                print(f"       - {issue}")
        return 1
    approved = studio.approve_plan()
    if not approved:
        print("Nothing waiting for approval.")
        return 0
    print("Approved:")
    print(board.format_board(studio.store))
    print("\nRun the first unblocked task:  ./studio.sh run")
    _your_turn("The plan is approved. Start one task when you are ready.")
    return 0


def cmd_questions(args: argparse.Namespace) -> int:
    store = Store()
    questions = store.data.get("questions", [])
    if args.all:
        shown = questions
    else:
        shown = [q for q in questions if q["status"] == "open"]
    if not shown:
        print("No open questions." if not args.all else "No questions logged.")
        return 0
    for question in shown:
        print(f"{question['id']}  [{question['status']}]  [{question['topic']}]  by {question['by']}")
        print(f"    {question['text']}")
        print(f"    why: {question['why']}")
        if question.get("options"):
            print(f"    options: {' | '.join(question['options'])}")
        if question.get("task_id"):
            print(f"    task: {question['task_id']}")
        if question.get("answer"):
            print(f"    answer: {question['answer']}")
        print()
    if any(q["status"] == "open" for q in shown):
        print("Answer with:  ./studio.sh answer Q001 \"your answer\"")
    return 0


def cmd_answer(args: argparse.Namespace) -> int:
    store = Store()
    if not args.question_id or not args.answer:
        if not store.open_questions():
            print("No open questions.")
            print(guide.render(store))
            return 0
        if args.question_id and not args.answer:
            print("Give the answer as the second argument, or run   ./studio.sh answer")
            return 1
        _your_turn("Type each answer here.")
        owner.prompt_open_questions(store)
        print(guide.render(store))
        return 0
    try:
        question = store.answer_question(args.question_id, args.answer)
    except (KeyError, ValueError) as exc:
        print(exc)
        return 1
    print(f"Recorded answer to {question['id']}.")
    print("This is also in the decision log. If it should live in the bible,")
    print("copy it into docs/game-bible.md so future runs keep it.")
    if question.get("task_id"):
        print(f"\nUnblocked {question['task_id']}. Resume with:  ./studio.sh task {question['task_id']}")
    else:
        print(guide.render(store))
    return 0


def _still_unwired(store, outcomes) -> str:
    """A done task whose follow-up is still waiting will not show up in play."""
    done_ids = {outcome.task_id for outcome in outcomes if outcome.status == "done"}
    waiting = [
        task
        for task in store.data["tasks"]
        if task["status"] in ("backlog", "needs_revision", "proposed")
        and any(dep in done_ids for dep in (task.get("depends_on") or []))
    ]
    if not waiting:
        return ""
    task = sorted(waiting, key=lambda item: (item["priority"], item["id"]))[0]
    return f"{task['id']}  {task['title']}"


def _after_outcomes(outcomes, store=None) -> None:
    if not outcomes:
        _your_turn("Nothing ran. ./studio.sh   to see why.")
        return
    misrouted = next((o for o in outcomes if o.misrouted), None)
    if misrouted is not None:
        _your_turn(
            f"Your feedback on {misrouted.task_id} is about something that task did not build.\n"
            f"  The Lead says: {misrouted.misrouted}\n"
            f"  {misrouted.task_id} is back to {misrouted.status}. No files changed.\n"
            "  Give the feedback to the task that owns that file:\n"
            '    ./studio.sh feedback T00N "what you saw"\n'
            "  Or, if no task owns it, plan one:\n"
            '    ./studio.sh plan "one sentence, one outcome"'
        )
        return
    if any(o.status == "blocked" for o in outcomes):
        blocked = next(outcome for outcome in outcomes if outcome.status == "blocked")
        reason = next((line for line in reversed(blocked.log) if line), "It hit its limit.")
        _your_turn(
            f"{blocked.task_id} stopped. The game files stay as they are.\n"
            f"  Why: {reason}\n"
            "  Try once more, then run:\n"
            f"    ./studio.sh retry {blocked.task_id}\n"
            "    ./studio.sh run\n"
            "  Or say what you saw, then run:\n"
            f"    ./studio.sh feedback {blocked.task_id} \"what you saw\"\n"
            "    ./studio.sh run\n"
            "  Or drop it:\n"
            f"    ./studio.sh cancel {blocked.task_id}"
        )
        return
    if all(o.status == "done" for o in outcomes):
        later = _still_unwired(store, outcomes) if store is not None else ""
        if later:
            _your_turn(
                "This task is saved. Play will look the same until the next one lands.\n"
                f"  next: {later}\n"
                "  ./studio.sh run"
            )
        else:
            task_id = outcomes[-1].task_id
            task = store.get_task(task_id) if store is not None else None
            detail = guide.look_for(task) if task else "Look at the game."
            _your_turn(f"{detail}\n  ./studio.sh play")
        return
    if any(o.status == "needs_revision" for o in outcomes):
        _your_turn("The task is still ready.  ./studio.sh run   to continue.")
        return
    if any(o.status == "proposed" for o in outcomes):
        _your_turn("Approve the plan first.  ./studio.sh approve-plan")
        return
    _your_turn("Read the summary.  ./studio.sh status")


def cmd_run(args: argparse.Namespace) -> int:
    studio = Studio(approve_expensive=args.approve)
    outcomes = []
    remaining = args.tasks
    upcoming = studio.store.next_task()
    if upcoming is not None:
        print(f"Running {upcoming['id']}: {upcoming['title']}")
        for criterion in (upcoming.get("acceptance_criteria") or [])[:2]:
            print(f"  - {criterion}")
        print("When this finishes, YOUR TURN will say whether to play or what stopped.\n")
    for _ in range(4):
        _wait(
            "The Programmer is doing the outcome and will run the tests. "
            "Watch the lines. Do not type until you see YOUR TURN or the summary."
        )
        batch = studio.run_next(limit=remaining)
        outcomes.extend(batch)
        if not (batch and batch[-1].status == "blocked" and studio.store.open_questions()):
            break
        if not owner.can_prompt():
            break
        _your_turn("A task is parked on a question. Type the answer here; work will resume.")
        if not owner.prompt_open_questions(studio.store):
            break
        remaining = 1
    print("\n--- summary ---")
    for outcome in outcomes:
        print(
            f"{outcome.task_id}: {outcome.status} after {outcome.cycles} "
            f"attempt(s), ${outcome.usd:.4f}"
        )
        for line in outcome.log:
            print(f"    {line}")
    print(studio.guard.report())
    _print_open_questions(studio.store)
    _after_outcomes(outcomes, studio.store)
    return 0 if outcomes and all(o.status == "done" for o in outcomes) else 1


def cmd_retry(args: argparse.Namespace) -> int:
    store = Store()
    try:
        task = store.reopen_task(args.task_id)
    except (KeyError, ValueError) as exc:
        print(exc)
        return 1
    _note_task_typo(args.task_id, task)
    print(f"{task['id']} can run once more: {task['title']}")
    print("This is one attempt, not a new plan. Files on disk stay as they are.")
    print(f"\nStart it:  ./studio.sh run")
    return 0


def cmd_withdraw(args: argparse.Namespace) -> int:
    store = Store()
    try:
        question = store.withdraw_answer(args.question_id, " ".join(args.reason))
    except (KeyError, ValueError) as exc:
        print(exc)
        return 1
    print(f"Withdrew {question['id']}. Later plans will not follow that answer.")
    print("Game files were not changed.")
    return 0


def cmd_cancel(args: argparse.Namespace) -> int:
    studio = Studio(approve_expensive=args.approve, verbose=False)
    try:
        task = studio.store.cancel_task(args.task_id, " ".join(args.reason))
    except KeyError as exc:
        print(exc)
        return 1
    except ValueError as exc:
        print(exc)
        return 1
    _note_task_typo(args.task_id, task)
    print(f"Cancelled {task['id']}: {task['title']}")
    print("The game files were left as they are. git restore undoes code you do not want.")
    waiting = [
        other["id"]
        for other in studio.store.data["tasks"]
        if task["id"] in (other.get("depends_on") or []) and other["status"] not in ("done", "cancelled")
    ]
    if waiting:
        print("Still waiting on it: " + ", ".join(waiting))
    return 0


def cmd_task(args: argparse.Namespace) -> int:
    studio = Studio(approve_expensive=args.approve)
    try:
        task = studio.store.get_task(args.task_id)
    except KeyError as exc:
        print(exc)
        return 1
    _note_task_typo(args.task_id, task)
    _wait(
        f"Running {task['id']} through the studio. Watch the lines. "
        "Do not type until you see YOUR TURN or it finishes."
    )
    outcome = studio.run_task(task["id"])
    if outcome.status == "blocked" and studio.store.open_questions() and owner.can_prompt():
        _your_turn("This task is parked on a question. Type the answer here; it will resume.")
        if owner.prompt_open_questions(studio.store):
            _wait(f"Resuming {args.task_id} with your answer.")
            outcome = studio.run_task(args.task_id)
    print(
        f"\n{outcome.task_id}: {outcome.status} after {outcome.cycles} "
        f"attempt(s), ${outcome.usd:.4f}"
    )
    for line in outcome.log:
        print(f"    {line}")
    _after_outcomes([outcome], studio.store)
    return 0 if outcome.status == "done" else 1


def _godot_or_fail() -> str | None:
    if not godot_available():
        print(f"Godot not found at {config.GODOT_BIN}. Set GODOT_BIN to its path.")
        return None
    return config.GODOT_BIN


def _godot_argv(extra: list[str]) -> list[str]:
    """Godot's --path is relative to the current working directory, which is an
    easy way to get "Invalid project path specified". Passing the absolute
    GAME_DIR means these commands work from anywhere."""
    return [config.GODOT_BIN, "--path", str(config.GAME_DIR), *extra]


def _godot_interactive(extra: list[str]) -> int:
    """Run Godot with its output going straight to the terminal."""
    import subprocess

    if _godot_or_fail() is None:
        return 1
    return subprocess.run(_godot_argv(extra)).returncode


def _godot_captured(extra: list[str]) -> tuple[int, str]:
    import subprocess

    proc = subprocess.run(_godot_argv(extra), capture_output=True, text=True)
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def playable_scenes() -> list[str]:
    """Scenes a player can be in. Reusable pieces are checked through them."""
    parts = {"player.tscn", "enemy.tscn"}
    return sorted(
        f"res://scenes/{path.name}"
        for path in (config.GAME_DIR / "scenes").glob("*.tscn")
        if path.name not in parts
    )


def _print_godot_output(output: str) -> None:
    from studio.tools.godot import BENIGN_PATTERNS

    for line in output.splitlines():
        if any(benign in line for benign in BENIGN_PATTERNS) or line.strip().startswith("at:"):
            continue
        print(line)


def cmd_test(args: argparse.Namespace) -> int:
    """Run the GDScript tests, then prove every playable scene still works."""
    from studio.tools.godot import suite_problems

    _wait("Godot is running the GDScript tests. No API calls. Do not type.")
    if _godot_or_fail() is None:
        return 1

    import_code, import_output = _godot_captured(["--headless", "--import"])
    if import_code:
        _print_godot_output(import_output)
        return 1
    code, output = _godot_captured(["--headless", "--script", "res://tests/run_tests.gd"])
    _print_godot_output(output)

    problems = suite_problems(code, output)
    if problems:
        print("\nGodot reported errors:")
        for problem in problems:
            print(f"  {problem}")

    passed = not problems

    scenes = playable_scenes()
    if scenes:
        print("\nScene checks (a scene that boots is not a scene that works):")
        scene_code, scene_output = _godot_captured(
            ["--headless", "--script", "res://tests/check_scene.gd", "--", *scenes]
        )
        _print_godot_output(scene_output)
        if scene_code != 0 or "SCENE CHECK FAILED" in scene_output:
            passed = False

    return 0 if passed else 1


def cmd_play(args: argparse.Namespace) -> int:
    """Open the game in a window. Close the window to stop."""
    store = Store()
    done = guide.latest_to_play(store)
    if done is not None:
        print(guide.look_for(done))
        print()
    _your_turn("A game window will open. You are playing. Close the window to stop.")
    return _godot_interactive([])


def _note_task_typo(typed: str, task: dict) -> None:
    from studio.owner import normalize_task_id

    if typed.strip() != task["id"] and normalize_task_id(typed) == task["id"]:
        print(f"{typed.strip()} is {task['id']}. That id is the digit zero, not the letter O.")


def cmd_feedback(args: argparse.Namespace) -> int:
    text = " ".join(args.text).strip()
    if not text:
        print('Say what you saw:  ./studio.sh feedback T001 "the exit never fired"')
        return 1
    store = Store()
    try:
        task = store.add_feedback(args.task_id, text)
    except (KeyError, ValueError) as exc:
        print(exc)
        return 1
    _note_task_typo(args.task_id, task)
    print(f"Saved. Later work will follow this on {task['id']}.")
    if task.get("one_more_attempt"):
        print("This task will be tried once more with that note. Files stay as they are.")
        print("\nStart it:  ./studio.sh run")
    else:
        print(f"It is still {task['status']}. Files were not changed.")
    return 0


def cmd_edit(args: argparse.Namespace) -> int:
    """Open the project in the Godot editor."""
    _your_turn("The Godot editor will open. You are in charge. Close it when done.")
    return _godot_interactive(["--editor"])


def cmd_demo(args: argparse.Namespace) -> int:
    from studio.demo import run_demo

    _wait("Offline demo with a fake model. No money. Watch it; do not type.")
    return run_demo()


def cmd_graph(args: argparse.Namespace) -> int:
    print(Router(Store(), verbose=False).describe())
    print("\nAgents and their models:")
    for name, spec in config.AGENTS.items():
        print(f"  {spec.title:<18} {spec.model:<18} tools: {len(spec.tools)}")
    return 0


def cmd_show(args: argparse.Namespace) -> int:
    store = Store()
    try:
        task = store.get_task(args.task_id)
    except KeyError as exc:
        print(exc)
        return 1
    _note_task_typo(args.task_id, task)
    print(board.format_task(store, task))
    print()
    print(board.format_history(task))
    if task["status"] == "blocked":
        print(board.stopped_help(task))
    return 0


def cmd_check(args: argparse.Namespace) -> int:
    """Verify the environment before spending any money."""
    import os
    import shutil

    _wait("Checking Godot, keys, and models. A few seconds if it lists OpenAI models.")
    ok = True
    print("Environment check\n")

    print(f"  Godot binary        {config.GODOT_BIN}")
    if godot_available():
        print("                      found")
    else:
        print("                      NOT FOUND - set GODOT_BIN")
        ok = False

    print(f"  git                 {'found' if shutil.which('git') else 'NOT FOUND'}")
    print(f"  offline mode        {'ON (no API calls, no cost)' if config.OFFLINE else 'off'}")
    print(f"  model               {config.STRONG_MODEL} (every role)")

    if not config.OFFLINE:
        keys = {
            "OPENAI_API_KEY": "OpenAI",
            "ANTHROPIC_API_KEY": "Anthropic",
            "GEMINI_API_KEY": "Google",
        }
        present = [label for var, label in keys.items() if os.environ.get(var)]
        if present:
            print(f"  API keys            {', '.join(present)}")
        else:
            print("  API keys            NONE SET - add OPENAI_API_KEY to .env, or use STUDIO_OFFLINE=1")
            ok = False

        if os.environ.get("OPENAI_API_KEY"):
            ok = _verify_openai_models() and ok

    print(f"\n  budget              ${config.BUDGET.max_usd_per_task:.2f}/task, "
          f"${config.BUDGET.max_usd_per_plan:.2f}/plan, "
          f"${config.BUDGET.max_usd_per_day:.2f}/day, "
          f"{config.BUDGET.max_model_calls_per_task} calls/task, "
          f"{config.BUDGET.max_model_calls_per_plan} calls/plan, "
          f"{config.BUDGET.max_revision_cycles} attempts per task")
    print(f"  writable by agents  {', '.join(config.WRITE_ALLOWED_DIRS)}")

    print("\nOK" if ok else "\nProblems found above.")
    return 0 if ok else 1


def _verify_openai_models() -> bool:
    """Confirm the configured OpenAI models exist on this account.

    Model names change often, and a wrong one fails with a confusing error part
    way through a run. Listing models is free, so check up front.
    """
    wanted = {spec.model for spec in config.AGENTS.values() if "/" not in spec.model}
    if not wanted:
        return True

    try:
        from openai import OpenAI

        available = {m.id for m in OpenAI().models.list()}
    except Exception as exc:
        print(f"  model check         skipped ({type(exc).__name__})")
        return True

    missing = sorted(wanted - available)
    if not missing:
        print(f"  model check         {', '.join(sorted(wanted))} available")
        return True

    print(f"  model check         NOT AVAILABLE: {', '.join(missing)}")
    suggestions = sorted(
        m for m in available if m.startswith(("gpt-6", "gpt-5", "gpt-4.1", "gpt-4o", "o4"))
    )
    if suggestions:
        print(f"                      try one of: {', '.join(suggestions[:8])}")
    print("                      set STUDIO_STRONG_MODEL")
    return False


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="studio",
        description="Run the AI game studio. With no command, prints where you are "
        "and the next safe step. It will not start a plan or a paid run for you.",
    )
    parser.add_argument(
        "--approve",
        action="store_true",
        help="Allow individual model calls above the escalation cost threshold.",
    )
    parser.set_defaults(func=cmd_guide)
    sub = parser.add_subparsers(dest="command", required=False)

    sub.add_parser("guide", help="Where you are and the next safe command. Same as no args.").set_defaults(
        func=cmd_guide
    )
    sub.add_parser("help", help="How to use studio.sh: order, wait vs you, sample commands.").set_defaults(
        func=cmd_help
    )
    sub.add_parser("status", help="Show the plan, task statuses, and spend.").set_defaults(func=cmd_status)
    sub.add_parser("graph", help="Show who may talk to whom.").set_defaults(func=cmd_graph)
    sub.add_parser("check", help="Verify tooling, keys, and limits.").set_defaults(func=cmd_check)
    sub.add_parser(
        "demo", help="Run the whole pipeline with a fake model. Free, no API key needed."
    ).set_defaults(func=cmd_demo)
    sub.add_parser("test", help="Run the GDScript test suite headlessly.").set_defaults(func=cmd_test)
    sub.add_parser("play", help="Open the game in a window.").set_defaults(func=cmd_play)
    sub.add_parser("edit", help="Open the project in the Godot editor.").set_defaults(func=cmd_edit)

    p_plan = sub.add_parser("plan", help="Propose a milestone and tasks. Does not start work.")
    p_plan.add_argument("goal")
    p_plan.add_argument(
        "--commit",
        action="store_true",
        help="Create tasks as ready work, skipping owner approval. Default is propose-only.",
    )
    p_plan.set_defaults(func=cmd_plan)

    sub.add_parser(
        "approve-direction",
        help="Turn the approved brief into tasks. Overrides a pushback if you mean to.",
    ).set_defaults(func=cmd_approve_direction)
    sub.add_parser("approve-plan", help="Turn proposed tasks into ready work.").set_defaults(
        func=cmd_approve_plan
    )

    p_questions = sub.add_parser("questions", help="Show questions agents asked you.")
    p_questions.add_argument("--all", action="store_true", help="Include already-answered ones.")
    p_questions.set_defaults(func=cmd_questions)

    p_answer = sub.add_parser(
        "answer",
        help="Answer a parked question. With no args, asks you in this terminal.",
    )
    p_answer.add_argument("question_id", nargs="?")
    p_answer.add_argument("answer", nargs="?")
    p_answer.set_defaults(func=cmd_answer)

    p_run = sub.add_parser("run", help="Work the next ready task through the studio (one by default).")
    p_run.add_argument("--tasks", type=int, default=1, help="How many tasks to attempt. Default 1.")
    p_run.set_defaults(func=cmd_run)

    p_task = sub.add_parser("task", help="Run one specific task by id.")
    p_task.add_argument("task_id")
    p_task.set_defaults(func=cmd_task)

    p_cancel = sub.add_parser(
        "cancel",
        help="Drop a task from the queue. Does not undo files.",
    )
    p_cancel.add_argument("task_id")
    p_cancel.add_argument("reason", nargs="*", help="Optional note stored on the task.")
    p_cancel.set_defaults(func=cmd_cancel)

    p_retry = sub.add_parser(
        "retry",
        help="Give a stopped task one more attempt.",
    )
    p_retry.add_argument("task_id")
    p_retry.set_defaults(func=cmd_retry)

    p_feedback = sub.add_parser(
        "feedback",
        help="Say what you saw in play. Saves it and sends that task back once.",
    )
    p_feedback.add_argument("task_id")
    p_feedback.add_argument("text", nargs="+")
    p_feedback.set_defaults(func=cmd_feedback)

    p_withdraw = sub.add_parser(
        "withdraw",
        help="Take back an answer so later plans do not follow it.",
    )
    p_withdraw.add_argument("question_id")
    p_withdraw.add_argument("reason", nargs="*", help="Optional note stored with the withdrawal.")
    p_withdraw.set_defaults(func=cmd_withdraw)

    p_show = sub.add_parser("show", help="Print one task as JSON, including its history.")
    p_show.add_argument("task_id")
    p_show.set_defaults(func=cmd_show)

    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
