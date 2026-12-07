#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

APP="GoScope Usage History Prototype.app"
EXECUTABLE="UsageHistoryPrototype"
ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macos26.0"
SDK="$(xcrun --sdk macosx --show-sdk-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

xcrun swiftc \
  -parse-as-library \
  -O \
  -target "$TARGET" \
  -sdk "$SDK" \
  -o "$APP/Contents/MacOS/$EXECUTABLE" \
  PrototypeTheme.swift \
  PrototypeData.swift \
  PrototypeComponents.swift \
  PrototypeChart.swift \
  Variations.swift \
  MidnightInstrumentApp.swift \
  -framework SwiftUI -framework AppKit

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>UsageHistoryPrototype</string>
  <key>CFBundleIdentifier</key>
  <string>dev.goscope.usage-history-prototype</string>
  <key>CFBundleName</key>
  <string>GoScope Usage History Prototype</string>
  <key>CFBundleDisplayName</key>
  <string>GoScope Usage History Prototype</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>26.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

echo "Built $APP"
if [[ "${1:-}" != "--no-open" ]]; then
  open "$APP"
fi
