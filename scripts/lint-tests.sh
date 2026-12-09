#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

# HTTP test responses are built by HTTPStub so status, headers, and version do
# not drift between suites. TestSupport owns the one direct construction.
matches="$(grep -RIn 'HTTPURLResponse(' Tests --include='*.swift' || true)"
if [[ -n "$matches" ]]; then
  echo "lint-tests: use HTTPStub.response(for:status:headers:) instead of constructing HTTPURLResponse in tests" >&2
  echo "$matches" >&2
  exit 1
fi

# Endpoint routing belongs to GoScopeTestSupport too. A test-local transport
# factory copied into a new suite drifts from the meter/export/catalog fixture.
matches="$(grep -RInE \
  'func[[:space:]]+[A-Za-z0-9_]+[[:space:]]*\([^)]*\)[^{]*->[[:space:]]*StubHTTPTransport' \
  Tests --include='*.swift' || true)"
if [[ -n "$matches" ]]; then
  echo "lint-tests: use StubHTTPTransport.fixtureService() or a shared helper in GoScopeTestSupport instead of a test-local transport factory" >&2
  echo "$matches" >&2
  exit 1
fi

echo "lint-tests passed: tests use the shared HTTP response and transport seams"
