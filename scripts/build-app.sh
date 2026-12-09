#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

CONFIG="release"
INSTALL=0
OPEN=1

for arg in "$@"; do
  case "$arg" in
    --debug) CONFIG="debug" ;;
    --no-open) OPEN=0 ;;
    --install) INSTALL=1; OPEN=0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

APP="GoScope.app"
EXECUTABLE="GoScope"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

swift build -c "$CONFIG" --product "$EXECUTABLE"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"
BIN="$BIN_DIR/$EXECUTABLE"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/$EXECUTABLE"

xcrun actool Resources/AppIcon.icon \
  --compile "$APP/Contents/Resources" \
  --output-format human-readable-text --notices --warnings --errors \
  --output-partial-info-plist "$TMP_DIR/icon-partial.plist" \
  --app-icon AppIcon --include-all-app-icons \
  --enable-on-demand-resources NO --development-region en \
  --target-device mac --minimum-deployment-target 26.0 --platform macosx

# actool can exit 0 without writing anything when the icon set is unassigned.
[[ -f "$APP/Contents/Resources/Assets.car" ]] || {
  echo "actool did not write Contents/Resources/Assets.car" >&2
  exit 1
}

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>GoScope</string>
  <key>CFBundleIdentifier</key>
  <string>io.github.maniac23.goscope</string>
  <key>CFBundleIconName</key>
  <string>AppIcon</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>GoScope</string>
  <key>CFBundleDisplayName</key>
  <string>GoScope</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>NSHumanReadableCopyright</key>
  <string>Copyright © 2026 Mikhail Tukai.</string>
  <key>LSApplicationCategoryType</key>
  <string>public.app-category.developer-tools</string>
  <key>LSMinimumSystemVersion</key>
  <string>26.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --sign - --entitlements GoScope.entitlements --timestamp=none "$APP"
codesign --verify --strict --verbose=2 "$APP"

echo
echo "Built $APP"
codesign -dvv "$APP" 2>&1 | sed 's/^/  /'
echo "Entitlements:"
codesign -d --entitlements - "$APP" 2>/dev/null | sed 's/^/  /'

if [[ "$INSTALL" -eq 1 ]]; then
  rm -rf "/Applications/$APP"
  cp -R "$APP" "/Applications/$APP"
  echo "Installed /Applications/$APP"
fi

if [[ "$OPEN" -eq 1 ]]; then
  open "$APP"
fi
