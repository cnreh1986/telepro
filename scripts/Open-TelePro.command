#!/bin/bash
# First-run helper for other Macs: clears Gatekeeper quarantine, then launches TelePro.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/TelePro.app"
TOGGLE="$DIR/TelePro Toggle.app"

if [[ ! -d "$APP" ]]; then
  osascript -e 'display alert "TelePro.app not found" message "Keep Open TelePro.command in the same folder as TelePro.app." as critical'
  exit 1
fi

xattr -cr "$APP" 2>/dev/null || true
if [[ -d "$TOGGLE" ]]; then
  xattr -cr "$TOGGLE" 2>/dev/null || true
fi

open "$APP"

osascript -e 'display notification "TelePro should appear in the menu bar." with title "TelePro"'
exit 0
