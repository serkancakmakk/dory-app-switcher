#!/bin/bash
#
# Builds SwapApp and wraps the SPM executable into a proper .app bundle so that
# Accessibility permissions and "launch at login" (SMAppService) work correctly.
#
# Usage: ./build-app.sh [debug|release]
#
set -euo pipefail

CONFIG="${1:-release}"
APP_NAME="SwapApp"
ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$ROOT/.build/$CONFIG"
APP_BUNDLE="$ROOT/build/$APP_NAME.app"

echo "▶ Building ($CONFIG)…"
swift build -c "$CONFIG"

echo "▶ Assembling $APP_NAME.app…"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"

# Sign with a stable identifier. Prefer a self-signed identity named "SwapApp Dev"
# if present (keeps Accessibility permission across rebuilds); otherwise ad-hoc.
SIGN_ID="-"
if security find-identity -v -p codesigning 2>/dev/null | grep -q "SwapApp Dev"; then
    SIGN_ID="SwapApp Dev"
    echo "▶ Signing with identity: $SIGN_ID"
fi
codesign --force --deep \
    --identifier "com.swapapp.SwapApp" \
    --sign "$SIGN_ID" "$APP_BUNDLE" 2>/dev/null || \
    echo "⚠ codesign skipped (no signing identity)."

echo "✓ Built: $APP_BUNDLE"
echo "  Run with: open \"$APP_BUNDLE\""
