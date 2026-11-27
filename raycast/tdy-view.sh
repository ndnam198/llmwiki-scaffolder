#!/bin/bash
# @raycast.schemaVersion 1
# @raycast.title Open Today's Note
# @raycast.packageName tdy
# @raycast.mode silent
# @raycast.icon 📅

# Raycast runs with a minimal PATH; prefer Homebrew python3 over /usr/bin's
export PATH="/opt/homebrew/bin:$PATH"
"$(dirname "${BASH_SOURCE[0]}")/../bin/today" view
