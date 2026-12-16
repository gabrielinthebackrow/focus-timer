#!/usr/bin/env bash
set -euo pipefail

if [ ! -d build/FocusTimer.app ]; then
    echo "build/FocusTimer.app not found. Run scripts/build.sh first." >&2
    exit 1
fi

pkill -x FocusTimer || true
rm -rf /Applications/FocusTimer.app
ditto build/FocusTimer.app /Applications/FocusTimer.app
open /Applications/FocusTimer.app
