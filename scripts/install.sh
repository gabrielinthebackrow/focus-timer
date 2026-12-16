#!/usr/bin/env bash
set -euo pipefail

if [ ! -d build/FocusTimer.app ]; then
    echo "build/FocusTimer.app not found. Run scripts/build.sh first." >&2
    exit 1
fi

APP="/Applications/FocusTimer.app"
STAGE="/Applications/FocusTimer.app.staging.$$"
BACKUP="/Applications/FocusTimer.app.backup.$$"
OPENED=0

cleanup() {
    local status=$?
    trap - EXIT INT TERM HUP
    rm -rf "$STAGE"
    if [ -d "$BACKUP" ]; then
        if [ "$OPENED" -eq 1 ]; then
            rm -rf "$BACKUP"
        else
            rm -rf "$APP"
            mv "$BACKUP" "$APP" || true
        fi
    fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

if ! ditto build/FocusTimer.app "$STAGE"; then
    echo "Failed to stage replacement." >&2
    exit 1
fi

if [ ! -x "$STAGE/Contents/MacOS/FocusTimer" ] || [ ! -f "$STAGE/Contents/Info.plist" ]; then
    echo "Staged replacement is incomplete." >&2
    exit 1
fi

if ! codesign --verify --deep --strict "$STAGE"; then
    echo "Staged replacement failed signature verification." >&2
    exit 1
fi

pkill -x FocusTimer || true

if [ -d "$APP" ]; then
    mv "$APP" "$BACKUP"
fi

if ! mv "$STAGE" "$APP"; then
    echo "Failed to install replacement." >&2
    exit 1
fi

if ! open "$APP"; then
    echo "Failed to open replacement." >&2
    exit 1
fi
OPENED=1
