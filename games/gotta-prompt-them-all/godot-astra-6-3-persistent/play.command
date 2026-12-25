#!/bin/sh
# Double-click on macOS or run ./play.command from the project on macOS/Linux.
set -eu
cd "$(dirname "$0")"

if [ -n "${GODOT:-}" ]; then
    engine="$GODOT"
elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
    engine=/Applications/Godot.app/Contents/MacOS/Godot
elif command -v godot4 >/dev/null 2>&1; then
    engine=godot4
elif command -v godot >/dev/null 2>&1; then
    engine=godot
else
    echo "Install Godot 4.7.2 or set GODOT to its executable path." >&2
    exit 1
fi

"$engine" --headless --quiet --path . --import
exec "$engine" --path . "$@"
