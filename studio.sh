#!/usr/bin/env bash
# Launcher for the studio CLI. Works from any directory.
#
#   ./studio.sh              # where you are, next safe command
#   ./studio.sh check
#   ./studio.sh test
#
# Resolves its own location, so neither your shell's working directory nor an
# activated virtualenv matters.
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
