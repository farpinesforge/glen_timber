#!/usr/bin/env bash
# =============================================================================
# studio.sh — how you run the AI studio
# =============================================================================
#
# This script only finds the project and the virtualenv. The commands below
# are what you type. From any directory:
#
#   ~/Projects/ai-game-studio/studio.sh
#   ./studio.sh help
#
# -----------------------------------------------------------------------------
# When to sit tight, when to type
# -----------------------------------------------------------------------------
#
# plan, run, and task talk to models. They can sit on one line for a minute
# with no new output. That is the model thinking. Wait.
#
# When an agent needs a decision you will see YOUR TURN and a  >  prompt.
# Type the answer there. The same command then continues (re-plans, or
# resumes the parked task). Answers are saved in studio/state/studio_state.json
# and shown to agents on the next call. Q1, Q001, and Q0001 are the same id.
#
# If the command already finished,  ./studio.sh   or  ./studio.sh answer
# will ask you. Then plan again if there are still no tasks.
#
# Lines that look like this are status, not prompts:
#   >> you --assign--> Director
#   [Director] turn 1/6 — calling gpt-5.6-terra. Sit tight.
#
# -----------------------------------------------------------------------------
# Order (do not skip)
# -----------------------------------------------------------------------------
#
#   1. STUDIO_OFFLINE=1 ./studio.sh demo
#        First time only. Free. Sit tight. Proves the factory.
#
#   2. ./studio.sh check
#        Instant-ish. Read the report. Fix anything it flags.
#
#   3. ./studio.sh plan "one sentence, one outcome"
#        SIT TIGHT (paid, Terra). The Director reviews the goal. No tasks yet.
#        Example:  ./studio.sh plan "Keep the carpenter from walking off the dock"
#
#   4. Read the Director's brief.
#        YOUR TURN.
#        If it is right:   ./studio.sh approve-direction
#        If they pushed back and you still want it: same command (that is the override).
#        Then SIT TIGHT while the Planner and Slicer write the board.
#
#   5. Read the proposed tasks (order, files, "not", criteria).
#        YOUR TURN.
#        If they look right:   ./studio.sh approve-plan
#        If they look wrong:   do not approve. Tighten the goal and plan again.
#
#   6. ./studio.sh run
#        SIT TIGHT (paid). One task: Lead → Programmer → QA.
#        Watch the lines. Do not type.
#
#   7. ./studio.sh play
#        YOUR TURN. A window opens. You look. Close it when done.
#
#   8. Repeat 6–7 for the next approved task, or go back to 3 for a new goal.
#
# Lost?  ./studio.sh            (prints where you are and the next safe command)
#
# -----------------------------------------------------------------------------
# A realistic first session
# -----------------------------------------------------------------------------
#
#   ./studio.sh
#   STUDIO_OFFLINE=1 ./studio.sh demo
#   ./studio.sh check
#   ./studio.sh plan "Keep the carpenter from walking off the dock"
#   ./studio.sh approve-plan
#   ./studio.sh run
#   ./studio.sh play
#   ./studio.sh status
#
# Do not  ./studio.sh run --tasks 5  until one task came back clean.
#
# -----------------------------------------------------------------------------
# Every command: wait or you
# -----------------------------------------------------------------------------
#
#   (no args) / guide   YOU. Instant. Next safe command. Does not start work.
#   help                YOU. Instant. This playbook.
#   check               WAIT a few seconds if it lists OpenAI models.
#   demo                WAIT. Fake model. No money. Use STUDIO_OFFLINE=1.
#   plan "..."          WAIT. Paid. Then YOU read the tasks.
#   approve-plan        YOU. Instant. Turns proposals into ready work.
#   run                 WAIT. Paid. One task. Then YOU play.
#   task T001           WAIT. Paid. One named task.
#   play                YOU. Game window. Close it to stop.
#   edit                YOU. Godot editor.
#   test                WAIT. Godot tests + scene checks. No API calls.
#   status / show / graph   YOU. Instant. Read-only.
#   questions           YOU. Instant. Lists parked questions.
#   answer Q001 "..."   YOU. Instant. Unblocks a task.
#   withdraw Q002 "..." YOU. Instant. Later plans stop following that answer.
#   cancel T001         YOU. Instant. Drops a task. Does not undo files.
#   retry T001          YOU. Instant. One more attempt at a stopped task. Then run.
#   feedback T001 "..." YOU. Instant. What you saw in play. Sends that task back once. Then run.
#
# -----------------------------------------------------------------------------
# How to refuse work
# -----------------------------------------------------------------------------
#
#   Bad plan:  do not run approve-plan.
#   Stopped task, try once more:  ./studio.sh retry T001   then   ./studio.sh run
#   Play was not good enough:     ./studio.sh feedback T001 "what you saw"   then   ./studio.sh run
#   Stopped task, drop it:        ./studio.sh cancel T001
#   Answer you want forgotten:  ./studio.sh withdraw Q002
#   Bad run, no new commit:  git restore -- game/ docs/
#   Bad run, they committed on the tip:  git log  then  git reset --hard HEAD~1
#   Before plan/run: be on a commit you like with a clean  git status
#
# Agents cannot push, reset, or clean. A bad outcome stays on this machine.
#
# -----------------------------------------------------------------------------
# Keys and models
# -----------------------------------------------------------------------------
#
#   OPENAI_API_KEY lives in .env (gitignored). You do not export it.
#   Programmer, QA, and Slicer use Luna. Director, Planner, and Lead use Terra.
#
# =============================================================================

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PYTHON="$HERE/.venv/bin/python"
if [[ ! -x "$PYTHON" ]]; then
	echo "No virtualenv found at $HERE/.venv" >&2
	echo "Create it with:  python3 -m venv .venv && ./.venv/bin/python -m pip install -r requirements.txt" >&2
	exit 1
fi

cd "$HERE"
exec "$PYTHON" -m studio.cli "$@"
