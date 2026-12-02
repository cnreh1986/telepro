#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

SKIP_TESTS=0
for arg in "$@"; do
  case "$arg" in
    --skip-tests) SKIP_TESTS=1 ;;
  esac
done

BUNDLE_DIR="$ROOT/deploymentBundle"
APP_DIR="$BUNDLE_DIR/TelePro.app"
CONTENTS="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"
ZIP_PATH="$BUNDLE_DIR/TelePro-macOS.zip"
HOWTO="$BUNDLE_DIR/HOW_TO_RUN.txt"

echo "==> Packaging portable deploymentBundle (TelePro)"

if [[ "$SKIP_TESTS" -eq 0 ]]; then
  echo "==> Running tests"
  swift test
else
  echo "==> Skipping tests (--skip-tests)"
fi

echo "==> Building universal release (arm64 + x86_64)"
swift build -c release --arch arm64 --arch x86_64

# Prefer the universal product path; fall back to show-bin-path.
BIN=""
for candidate in \
  "$ROOT/.build/apple/Products/Release/PromptPilot" \
  "$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/PromptPilot"
do
  if [[ -f "$candidate" ]]; then
    BIN="$candidate"
    break
  fi
done

if [[ -z "$BIN" || ! -f "$BIN" ]]; then
  echo "error: universal PromptPilot binary not found" >&2
  exit 1
fi

echo "==> Using binary: $BIN"
ARCHS="$(lipo -archs "$BIN" 2>/dev/null || true)"
echo "    archs: $ARCHS"
if [[ "$ARCHS" != *"arm64"* || "$ARCHS" != *"x86_64"* ]]; then
  echo "error: expected universal binary with arm64 and x86_64, got: $ARCHS" >&2
  exit 1
fi

echo "==> Assembling $APP_DIR"
rm -rf "$BUNDLE_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

# Executable name matches CFBundleExecutable in Info.plist.
cp "$BIN" "$MACOS_DIR/PromptPilot"
chmod +x "$MACOS_DIR/PromptPilot"
cp "$ROOT/PromptPilot/Info.plist" "$CONTENTS/Info.plist"

if [[ -f "$ROOT/Resources/AppIcon.icns" ]]; then
  cp "$ROOT/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$CONTENTS/Info.plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$CONTENTS/Info.plist"
fi
if [[ -f "$ROOT/Resources/MenuBarIcon.png" ]]; then
  cp "$ROOT/Resources/MenuBarIcon.png" "$RESOURCES_DIR/MenuBarIcon.png"
fi
if [[ -f "$ROOT/image/TelePro_logo.png" ]]; then
  cp "$ROOT/image/TelePro_logo.png" "$RESOURCES_DIR/TelePro_logo.png"
fi

# Also refresh local dist/ for developers.
DIST_APP="$ROOT/dist/TelePro.app"
rm -rf "$ROOT/dist/PromptPilot.app" "$DIST_APP"
mkdir -p "$DIST_APP/Contents/MacOS" "$DIST_APP/Contents/Resources"
cp "$MACOS_DIR/PromptPilot" "$DIST_APP/Contents/MacOS/PromptPilot"
cp "$CONTENTS/Info.plist" "$DIST_APP/Contents/Info.plist"
if [[ -f "$RESOURCES_DIR/AppIcon.icns" ]]; then
  cp "$RESOURCES_DIR/AppIcon.icns" "$DIST_APP/Contents/Resources/AppIcon.icns"
fi
if [[ -f "$RESOURCES_DIR/MenuBarIcon.png" ]]; then
  cp "$RESOURCES_DIR/MenuBarIcon.png" "$DIST_APP/Contents/Resources/MenuBarIcon.png"
fi
if [[ -f "$RESOURCES_DIR/TelePro_logo.png" ]]; then
  cp "$RESOURCES_DIR/TelePro_logo.png" "$DIST_APP/Contents/Resources/TelePro_logo.png"
fi

echo "==> Codesigning"
codesign --force --deep --options runtime --sign - "$APP_DIR"
codesign --force --deep --options runtime --sign - "$DIST_APP"
xattr -cr "$APP_DIR" 2>/dev/null || true
xattr -cr "$DIST_APP" 2>/dev/null || true

echo "==> Portable toggle"
OUTPUT_APP="$BUNDLE_DIR/TelePro Toggle.app" \
TOGGLE_MODE=portable \
"$ROOT/scripts/create-desktop-toggle.sh"

# Keep desktop toggle for local convenience (local mode).
OUTPUT_APP="${HOME}/Desktop/TelePro Toggle.app" \
TOGGLE_MODE=local \
PROMPTPILOT_APP_PATH="$DIST_APP" \
"$ROOT/scripts/create-desktop-toggle.sh" >/dev/null
rm -rf "${HOME}/Desktop/PromptPilot Toggle.app" 2>/dev/null || true

echo "==> Writing Open TelePro.command"
cp "$ROOT/scripts/Open-TelePro.command" "$BUNDLE_DIR/Open TelePro.command"
chmod +x "$BUNDLE_DIR/Open TelePro.command"

echo "==> Writing HOW_TO_RUN.txt"
cat > "$HOWTO" <<'EOF'
TelePro — portable macOS bundle
===============================

Requirements
- macOS 14 Sonoma or later
- Apple Silicon (M1/M2/M3/M4) or Intel Mac

What's in this folder
- Open TelePro.command  Double-click this first on a new Mac (clears Gatekeeper block)
- TelePro.app           Main menu-bar teleprompter
- TelePro Toggle.app    Double-click to start/stop TelePro later
- HOW_TO_RUN.txt        This file

First launch on another Mac (important)
macOS may show: Apple could not verify “TelePro” is free of malware…
That is normal for this portable build (ad-hoc signed, not notarized). Fix once:

1. Copy this whole folder to the other Mac (AirDrop, USB, shared drive).
2. Double-click Open TelePro.command
   - If macOS asks about Terminal/script, choose Open.
3. TelePro launches; look for the TelePro icon in the menu bar.

Alternatives if you prefer not to use the .command file
Option A:
  - Right-click TelePro.app → Open → Open
Option B (Terminal):
  xattr -cr "/path/to/this/folder/TelePro.app"
  xattr -cr "/path/to/this/folder/TelePro Toggle.app"
  Then double-click TelePro.app.

Optional
- Drag TelePro.app into /Applications
- Keep TelePro Toggle.app next to TelePro.app (or on the Desktop after installing to /Applications)

Notes
- No Xcode or network account is required on the destination Mac.
- This build is ad-hoc signed (no Apple Developer ID notarization).
- The Gatekeeper step is usually needed only once per Mac after copy.
EOF

echo "==> Creating zip"
rm -f "$ZIP_PATH"
(
  cd "$BUNDLE_DIR"
  zip -ry "TelePro-macOS.zip" "TelePro.app" "TelePro Toggle.app" "Open TelePro.command" "HOW_TO_RUN.txt"
)

echo ""
echo "==> Verification"
echo "App:     $APP_DIR"
echo "Archs:   $(lipo -archs "$MACOS_DIR/PromptPilot")"
echo "Sign:    $(codesign -dv "$APP_DIR" 2>&1 | rg -m1 'Signature=|Identifier=' || true)"
codesign --verify --deep --strict "$APP_DIR"
echo "Zip:     $ZIP_PATH ($(du -h "$ZIP_PATH" | awk '{print $1}'))"
echo "Bundle:  $BUNDLE_DIR"
echo ""
echo "Share deploymentBundle/ or TelePro-macOS.zip with other MacBooks."
