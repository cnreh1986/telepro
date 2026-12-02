#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST_APP="${PROMPTPILOT_APP_PATH:-$ROOT/dist/TelePro.app}"
APPLICATIONS_APP="/Applications/TelePro.app"
OUTPUT_APP="${OUTPUT_APP:-${HOME}/Desktop/TelePro Toggle.app}"
MODE="${TOGGLE_MODE:-local}" # local | portable
ICON_SRC="$ROOT/Resources/AppIcon.icns"
TMP_SCRIPT="$(mktemp -t telepro-toggle).applescript"

cleanup() {
  rm -f "$TMP_SCRIPT"
}
trap cleanup EXIT

if [[ "$MODE" != "portable" && ! -d "$DIST_APP" && ! -d "$APPLICATIONS_APP" ]]; then
  echo "error: TelePro.app not found in /Applications or $DIST_APP" >&2
  echo "Run ./build.sh first." >&2
  exit 1
fi

escape_as() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

DIST_ESCAPED="$(escape_as "$DIST_APP")"
APPS_ESCAPED="$(escape_as "$APPLICATIONS_APP")"

if [[ "$MODE" == "portable" ]]; then
  cat > "$TMP_SCRIPT" <<'EOF'
on run
  set isRunning to false
  try
    tell application "System Events"
      if (exists process "PromptPilot") then set isRunning to true
    end tell
  end try

  if isRunning then
    try
      tell application id "com.promptpilot.app" to quit
    end try
    delay 0.4
    do shell script "pkill -x PromptPilot || true"
    return
  end if

  set mePOSIX to POSIX path of (path to me)
  set launchCmd to "ME=" & quoted form of mePOSIX & "; DIR=$(dirname \"$ME\"); if [ -d \"$DIR/TelePro.app\" ]; then open \"$DIR/TelePro.app\"; elif [ -d /Applications/TelePro.app ]; then open -b com.promptpilot.app || open /Applications/TelePro.app; else exit 1; fi"

  try
    do shell script launchCmd
  on error
    display alert "TelePro not found" message "Keep TelePro Toggle.app in the same folder as TelePro.app, or install TelePro.app to /Applications." as critical
  end try
end run
EOF
else
  cat > "$TMP_SCRIPT" <<EOF
on run
  set isRunning to false
  try
    tell application "System Events"
      if (exists process "PromptPilot") then set isRunning to true
    end tell
  end try

  if isRunning then
    try
      tell application id "com.promptpilot.app" to quit
    end try
    delay 0.4
    do shell script "pkill -x PromptPilot || true"
    return
  end if

  set appsPath to "$APPS_ESCAPED"
  set distPath to "$DIST_ESCAPED"
  set launchCmd to "if [ -d " & quoted form of appsPath & " ]; then open -b com.promptpilot.app || open " & quoted form of appsPath & "; elif [ -d " & quoted form of distPath & " ]; then open " & quoted form of distPath & "; else exit 1; fi"

  try
    do shell script launchCmd
  on error
    display alert "TelePro not found" message "Install TelePro.app to /Applications or rebuild with ./build.sh." as critical
  end try
end run
EOF
fi

rm -rf "$OUTPUT_APP"
osacompile -o "$OUTPUT_APP" "$TMP_SCRIPT"

PLIST="$OUTPUT_APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleName TelePro Toggle" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleName string TelePro Toggle" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName TelePro Toggle" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string TelePro Toggle" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.promptpilot.toggle" "$PLIST" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string com.promptpilot.toggle" "$PLIST"

if [[ -f "$ICON_SRC" ]]; then
  mkdir -p "$OUTPUT_APP/Contents/Resources"
  cp "$ICON_SRC" "$OUTPUT_APP/Contents/Resources/AppIcon.icns"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$PLIST" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$PLIST"
  rm -f "$OUTPUT_APP/Contents/Resources/applet.icns"
fi

codesign --force --deep --sign - "$OUTPUT_APP" >/dev/null
xattr -cr "$OUTPUT_APP" 2>/dev/null || true
touch "$OUTPUT_APP"

echo "Created: $OUTPUT_APP"
echo "Mode: $MODE — double-click to start TelePro; double-click again to stop it."
