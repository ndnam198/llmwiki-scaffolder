#!/bin/bash
# @raycast.schemaVersion 1
# @raycast.title Log
# @raycast.packageName tdy
# @raycast.mode silent
# @raycast.icon 📝
# @raycast.argument1 { "type": "text", "placeholder": "what did you do?" }

# Raycast runs with a minimal PATH; prefer Homebrew python3 over /usr/bin's
export PATH="/opt/homebrew/bin:$PATH"
"$(dirname "${BASH_SOURCE[0]}")/../bin/today" log "$1" >/dev/null && echo "Logged"
