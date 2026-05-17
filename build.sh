#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="$ROOT_DIR/dist/剪贴板记录.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
MODULE_CACHE="${CLANG_MODULE_CACHE_PATH:-/private/tmp/clang-module-cache}"
ICON_BUILDER="/private/tmp/clipboard-journal-generate-icon"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$MODULE_CACHE"

swiftc \
  -framework AppKit \
  -Xcc -fmodules-cache-path="$MODULE_CACHE" \
  "$ROOT_DIR/Tools/GenerateIcon.swift" \
  -o "$ICON_BUILDER"
"$ICON_BUILDER" "$ROOT_DIR"

cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ROOT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"

swiftc \
  -parse-as-library \
  -O \
  -framework AppKit \
  -framework SwiftUI \
  -framework UserNotifications \
  -Xcc -fmodules-cache-path="$MODULE_CACHE" \
  "$ROOT_DIR"/Sources/*.swift \
  -o "$MACOS_DIR/ClipboardJournal"

chmod +x "$MACOS_DIR/ClipboardJournal"
codesign --force --deep --sign - "$APP_DIR" >/dev/null

echo "$APP_DIR"
