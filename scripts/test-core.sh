#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

# Fast test loop for Core work. `swift test` also compiles the App target, so a
# half-finished view edit blocks engine tests. This builds the test bundles (and
# their dependencies) without the App, then runs the already-built tests.
#
# Usage:
#   ./scripts/test-core.sh [swift test options]
#
# Examples:
#   ./scripts/test-core.sh --filter MonthlyForecastTests
#   ./scripts/test-core.sh
#
# Use `swift test -q` or ./scripts/check.sh before calling the work done.

usage() {
  sed -n '8,17p' "$0" | sed 's/^# //; s/^#$//' >&2
}

case "${1:-}" in
  -h|--help)
    usage
    exit 0
    ;;
esac

swift build --build-tests
swift test --skip-build "$@"
