#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

swift test -q
./scripts/lint-design-tokens.sh
./scripts/lint-design-docs.sh
./scripts/lint-tests.sh
./scripts/lint-ui.sh
./scripts/build-app.sh --no-open

codesign --verify --strict --verbose=2 GoScope.app

SIGNATURE="$(codesign -dvv GoScope.app 2>&1)"
grep -q 'Identifier=io.github.maniac23.goscope' <<< "$SIGNATURE"
grep -q 'flags=0x2(adhoc)' <<< "$SIGNATURE"

ENTITLEMENTS="$(codesign -d --entitlements - GoScope.app 2>/dev/null)"
grep -q 'com.apple.security.app-sandbox' <<< "$ENTITLEMENTS"
grep -q 'com.apple.security.network.client' <<< "$ENTITLEMENTS"

LSUIELEMENT="$(plutil -extract LSUIElement raw GoScope.app/Contents/Info.plist)"
[[ "$LSUIELEMENT" == "true" ]]

MINIMUM_SYSTEM="$(plutil -extract LSMinimumSystemVersion raw GoScope.app/Contents/Info.plist)"
[[ "$MINIMUM_SYSTEM" == "26.0" ]]

[[ -f GoScope.app/Contents/Resources/Assets.car ]]
ICON_NAME="$(plutil -extract CFBundleIconName raw GoScope.app/Contents/Info.plist)"
[[ "$ICON_NAME" == "AppIcon" ]]

echo "check passed: tests, design tokens, test seams, UI tokens, build, ad-hoc signature, sandbox, network client, LSUIElement, macOS 26 minimum, compiled app icon"
