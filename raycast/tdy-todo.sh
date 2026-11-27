#!/bin/bash
# @raycast.schemaVersion 1
# @raycast.title Todo
# @raycast.packageName tdy
# @raycast.mode silent
# @raycast.icon ✅
# @raycast.argument1 { "type": "text", "placeholder": "todo" }
# @raycast.argument2 { "type": "dropdown", "placeholder": "priority", "optional": true, "data": [{"title": "P1", "value": "P1"}, {"title": "P2", "value": "P2"}, {"title": "P3", "value": "P3"}] }

# Raycast runs with a minimal PATH; prefer Homebrew python3 over /usr/bin's
export PATH="/opt/homebrew/bin:$PATH"
priority="${2:-P3}"
"$(dirname "${BASH_SOURCE[0]}")/../bin/today" todo -p "$priority" "$1" >/dev/null && echo "Todo added ($priority)"
