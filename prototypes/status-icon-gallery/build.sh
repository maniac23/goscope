#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

APP="Status Icon Gallery.app"
EXECUTABLE="StatusIconGallery"
ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macos14.0"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

xcrun swiftc \
  -swift-version 5 \
  -O \
  -target "$TARGET" \
  -sdk "$SDK" \
  -o "$APP/Contents/MacOS/$EXECUTABLE" \
  main.swift \
  -framework AppKit

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>StatusIconGallery</string>
  <key>CFBundleIdentifier</key>
  <string>io.github.maniac23.goscope.status-icon-gallery</string>
  <key>CFBundleName</key>
  <string>Status Icon Gallery</string>
  <key>CFBundleDisplayName</key>
  <string>Status Icon Gallery</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP" >/dev/null 2>&1 || true

if [[ "${1:-}" == "--export" ]]; then
  ./"$APP/Contents/MacOS/$EXECUTABLE" --export "$(pwd)/captures"
else
  open "$APP"
fi
