#!/bin/sh
# Build no-roblox-on-the-go and assemble a signed macOS .app bundle in dist/,
# including the embedded privileged helper daemon (SMAppService).
#
# Usage:
#   scripts/build-app.sh                       # auto-detect Developer ID, else ad-hoc
#   scripts/build-app.sh --sign "Developer ID Application: Name (TEAMID)"
set -e

APP_NAME="no roblox on the go"
APP_EXE="NoRobloxOnTheGo"
HELPER_EXE="NoRobloxHelper"
BUNDLE_ID="com.norobloxonthego.app"
HELPER_LABEL="com.norobloxonthego.helper"
HELPER_ID="com.norobloxonthego.helper"
VERSION="1.0.0"
BUILD_NUMBER="1"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

SIGN_IDENTITY=""
if [ "$1" = "--sign" ]; then
    SIGN_IDENTITY="$2"
fi
# Auto-detect a Developer ID Application identity if none was supplied.
if [ -z "$SIGN_IDENTITY" ]; then
    SIGN_IDENTITY="$(security find-identity -p codesigning -v 2>/dev/null | awk -F\" '/Developer ID Application/{print $2; exit}')"
fi

echo "==> Building release binaries…"
swift build -c release --arch arm64 --arch x86_64 2>/dev/null || swift build -c release
BIN_PATH="$(swift build -c release --show-bin-path 2>/dev/null | tail -1)"

APP_DIR="dist/${APP_NAME}.app"
echo "==> Assembling ${APP_DIR}…"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" \
         "$APP_DIR/Contents/Resources" \
         "$APP_DIR/Contents/Library/LaunchDaemons"

cp "$BIN_PATH/$APP_EXE" "$APP_DIR/Contents/MacOS/$APP_EXE"
cp "$BIN_PATH/$HELPER_EXE" "$APP_DIR/Contents/MacOS/$HELPER_EXE"
cp "Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

# App Info.plist
cat > "$APP_DIR/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>            <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>     <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>      <string>${APP_EXE}</string>
    <key>CFBundleIdentifier</key>      <string>${BUNDLE_ID}</string>
    <key>CFBundlePackageType</key>     <string>APPL</string>
    <key>CFBundleShortVersionString</key> <string>${VERSION}</string>
    <key>CFBundleVersion</key>         <string>${BUILD_NUMBER}</string>
    <key>CFBundleIconFile</key>        <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>  <string>13.0</string>
    <key>LSUIElement</key>             <true/>
    <key>NSHumanReadableCopyright</key><string>MIT License</string>
</dict>
</plist>
EOF

# LaunchDaemon plist for the helper (read by SMAppService.daemon).
cat > "$APP_DIR/Contents/Library/LaunchDaemons/${HELPER_LABEL}.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>            <string>${HELPER_LABEL}</string>
    <key>BundleProgram</key>    <string>Contents/MacOS/${HELPER_EXE}</string>
    <key>MachServices</key>
    <dict>
        <key>${HELPER_LABEL}</key> <true/>
    </dict>
    <key>AssociatedBundleIdentifiers</key>
    <array>
        <string>${BUNDLE_ID}</string>
    </array>
    <key>RunAtLoad</key>  <true/>
    <key>KeepAlive</key>  <true/>
</dict>
</plist>
EOF

if [ -n "$SIGN_IDENTITY" ]; then
    echo "==> Signing with: $SIGN_IDENTITY"
    # Inside-out: sign the helper first, then the app bundle seals it.
    codesign --force --options runtime --timestamp \
        --identifier "$HELPER_ID" \
        --sign "$SIGN_IDENTITY" "$APP_DIR/Contents/MacOS/$HELPER_EXE"
    codesign --force --options runtime --timestamp \
        --identifier "$BUNDLE_ID" \
        --sign "$SIGN_IDENTITY" "$APP_DIR"
    echo "==> Verifying…"
    codesign --verify --strict --verbose=2 "$APP_DIR"
else
    echo "==> WARNING: no Developer ID found — ad-hoc signing."
    echo "    The SMAppService helper will NOT register without a real signature."
    codesign --force --sign - "$APP_DIR/Contents/MacOS/$HELPER_EXE" || true
    codesign --force --sign - "$APP_DIR" || true
fi

echo "==> Done: $APP_DIR"
