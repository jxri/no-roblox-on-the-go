#!/bin/sh
# Package the built .app into a distributable .dmg.
# Run scripts/build-app.sh first.
set -e

APP_NAME="no roblox on the go"
VERSION="1.0.0"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_DIR="dist/${APP_NAME}.app"
DMG_PATH="dist/${APP_NAME} ${VERSION}.dmg"
STAGING="dist/dmg-staging"

if [ ! -d "$APP_DIR" ]; then
    echo "error: $APP_DIR not found — run scripts/build-app.sh first." >&2
    exit 1
fi

echo "==> Staging DMG contents…"
rm -rf "$STAGING" "$DMG_PATH"
mkdir -p "$STAGING"
cp -R "$APP_DIR" "$STAGING/"
ln -s /Applications "$STAGING/Applications"   # drag-to-install target

echo "==> Creating $DMG_PATH…"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING" \
    -ov -format UDZO \
    "$DMG_PATH"

rm -rf "$STAGING"
echo "==> Done: $DMG_PATH"
