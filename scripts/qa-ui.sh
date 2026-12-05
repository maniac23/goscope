#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

APP="GoScope.app"

if ! osascript -e 'tell application "System Events" to get UI elements enabled' 2>/dev/null | grep -q true; then
  echo "UI scripting is not enabled." >&2
  echo "Enable Accessibility for your terminal/OpenCode in System Settings > Privacy & Security > Accessibility." >&2
  exit 1
fi

./scripts/build-app.sh --no-open

pkill -x GoScope 2>/dev/null || true
for _ in {1..20}; do
  pgrep -x GoScope >/dev/null || break
  sleep 0.2
done
if pgrep -x GoScope >/dev/null; then
  echo "A GoScope instance did not quit." >&2
  exit 1
fi

open -n "$APP"

PID=""
for _ in {1..40}; do
  PID="$(pgrep -x GoScope | head -1 || true)"
  [[ -n "$PID" ]] && break
  sleep 0.25
done
if [[ -z "$PID" ]]; then
  echo "GoScope did not launch." >&2
  exit 1
fi

cleanup() {
  kill "$PID" 2>/dev/null || true
}
trap cleanup EXIT

for _ in {1..40}; do
  if osascript -e 'tell application "System Events" to exists process "GoScope"' 2>/dev/null | grep -q true; then
    break
  fi
  sleep 0.25
done

osascript scripts/qa-ui.applescript
