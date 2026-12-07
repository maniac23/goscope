#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0

report() {
  local pattern="$1"
  local label="$2"
  local matches
  matches="$(grep -RInE "$pattern" Sources/GoScopeApp --include='*.swift' || true)"
  if [[ -n "$matches" ]]; then
    echo "lint-ui: $label" >&2
    echo "$matches" >&2
    fail=1
  fi
}

# DESIGN.md spacing and radius tokens live in Theme.swift. Call sites name the
# token so an off-scale value cannot slip in as a raw literal.
report 'spacing:[[:space:]]*[0-9]' 'use Spacing.* instead of a numeric spacing value'
report 'cornerRadius:[[:space:]]*[0-9]' 'use Radius.* instead of a numeric corner radius'
report 'radius:[[:space:]]*[0-9]' 'use Radius.* instead of a numeric border radius'
report '\.padding\([^)]*[0-9]' 'use Spacing.* instead of a numeric padding value'
report 'Palette\.[A-Za-z]+\.opacity\(' 'use a Palette token instead of applying opacity to a token colour'

# A constant sidebar-visibility binding compiles, but it leaves the native
# collapse control with nowhere to write. Keep the binding live.
report 'columnVisibility:[[:space:]]*\.constant\(' 'use a live binding for sidebar visibility'

# Font tokens live in Theme.swift; icon sizes use Font.gsIcon.
FONT_MATCHES="$(grep -RInE '\.font\(\.system|Font\.system' Sources/GoScopeApp --include='*.swift' \
  | grep -v '^Sources/GoScopeApp/Theme.swift:' || true)"
if [[ -n "$FONT_MATCHES" ]]; then
  echo "lint-ui: use a Font.gs* token instead of Font.system(...)" >&2
  echo "$FONT_MATCHES" >&2
  fail=1
fi

if (( fail )); then
  echo "lint-ui: see DESIGN.md spacing/rounded tokens and Theme.swift" >&2
  exit 1
fi

echo "lint-ui passed: no raw layout tokens, colour opacity, font literals, or inert sidebar visibility"
