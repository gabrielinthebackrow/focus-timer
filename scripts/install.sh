#!/usr/bin/env bash
set -euo pipefail

if [ ! -d build/FocusTimer.app ]; then
    echo "build/FocusTimer.app not found. Run scripts/build.sh first." >&2
    exit 1
fi

pkill -x FocusTimer || true

APP="/Applications/FocusTimer.app"
STAGE="/Applications/FocusTimer.app.staging.$$"
BACKUP="/Applications/FocusTimer.app.backup.$$"

if ! ditto build/FocusTimer.app "$STAGE"; then
    rm -rf "$STAGE"
    echo "Failed to stage replacement." >&2
    exit 1
fi

if [ ! -x "$STAGE/Contents/MacOS/FocusTimer" ]; then
    rm -rf "$STAGE"
    echo "Staged replacement is incomplete." >&2
    exit 1
fi

if [ -d "$APP" ]; then
    mv "$APP" "$BACKUP"
fi

if ! mv "$STAGE" "$APP"; then
    rm -rf "$STAGE"
    if [ -d "$BACKUP" ]; then
        mv "$BACKUP" "$APP"
    fi
    echo "Failed to install replacement." >&2
    exit 1
fi
rm -rf "$BACKUP"
open "$APP"
