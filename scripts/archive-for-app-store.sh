#!/usr/bin/env bash
# Build a Mac App Store–ready preview (always) and, when APPLE_TEAM_ID is set,
# archive + export a .pkg for TestFlight / App Store Connect upload.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_STORE_DIR="$ROOT/appStore"
PREVIEW_APP="$APP_STORE_DIR/TelePro.app"
ARCHIVE_PATH="$APP_STORE_DIR/TelePro.xcarchive"
EXPORT_DIR="$APP_STORE_DIR/export"
EXPORT_OPTIONS="$APP_STORE_DIR/ExportOptions.plist"
DERIVED_DATA="$APP_STORE_DIR/DerivedData"
SIGNING_ENV="$APP_STORE_DIR/signing.env"
SCHEME="PromptPilot"
PROJECT="PromptPilot.xcodeproj"

if [[ -f "$SIGNING_ENV" ]]; then
  # shellcheck disable=SC1090
  source "$SIGNING_ENV"
fi

APPLE_TEAM_ID="${APPLE_TEAM_ID:-}"

mkdir -p "$APP_STORE_DIR" "$EXPORT_DIR"

echo "==> Building sandboxed Release preview → $PREVIEW_APP"
rm -rf "$PREVIEW_APP" "$DERIVED_DATA"
mkdir -p "$DERIVED_DATA"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=YES \
  CODE_SIGNING_ALLOWED=YES \
  DEVELOPMENT_TEAM="" \
  build

BUILT_APP="$(find "$DERIVED_DATA/Build/Products/Release" -maxdepth 1 -name '*.app' -print -quit)"
if [[ -z "$BUILT_APP" || ! -d "$BUILT_APP" ]]; then
  echo "error: Release .app not found under $DERIVED_DATA/Build/Products/Release" >&2
  exit 1
fi

rm -rf "$PREVIEW_APP"
ditto "$BUILT_APP" "$PREVIEW_APP"

# Prefer TelePro display naming for the preview folder product.
if [[ "$(basename "$PREVIEW_APP")" != "TelePro.app" ]]; then
  :
fi

echo "==> Preview entitlements:"
codesign -d --entitlements :- "$PREVIEW_APP" 2>/dev/null | plutil -p - || true

if [[ -z "$APPLE_TEAM_ID" ]]; then
  cat <<EOF

==> Sandbox preview ready: $PREVIEW_APP
    No APPLE_TEAM_ID set — skipping archive/export for App Store Connect.
    After you enroll in the Apple Developer Program:
      1. Copy appStore/signing.env.example → appStore/signing.env
      2. Set APPLE_TEAM_ID=XXXXXXXXXX
      3. Re-run ./scripts/archive-for-app-store.sh
    See appStore/MAC_APP_STORE.md for the full TestFlight → release path.
EOF
  exit 0
fi

echo "==> Archiving for team $APPLE_TEAM_ID"
rm -rf "$ARCHIVE_PATH"

# Write ExportOptions with the real team ID.
EXPORT_OPTIONS_RUNTIME="$APP_STORE_DIR/ExportOptions.runtime.plist"
/usr/libexec/PlistBuddy -c "Clear dict" "$EXPORT_OPTIONS_RUNTIME" 2>/dev/null || true
cp "$EXPORT_OPTIONS" "$EXPORT_OPTIONS_RUNTIME"
/usr/libexec/PlistBuddy -c "Set :teamID $APPLE_TEAM_ID" "$EXPORT_OPTIONS_RUNTIME"

xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -archivePath "$ARCHIVE_PATH" \
  -derivedDataPath "$DERIVED_DATA" \
  DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  archive

echo "==> Exporting App Store Connect package → $EXPORT_DIR"
rm -rf "$EXPORT_DIR"
mkdir -p "$EXPORT_DIR"

xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_OPTIONS_RUNTIME"

echo "==> Export complete. Upload the .pkg under $EXPORT_DIR with Transporter or Xcode Organizer."
ls -la "$EXPORT_DIR"
