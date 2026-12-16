#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

APP=build/FocusTimer.app
if [ ! -d "$APP" ]; then
    echo "$APP not found. Run scripts/build.sh first." >&2
    exit 1
fi

pkill -x FocusTimer || true
rm -rf /Applications/FocusTimer.app
ditto "$APP" /Applications/FocusTimer.app
open /Applications/FocusTimer.app
