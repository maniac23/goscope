#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

APP="GoScope.app"

frontmost_process() {
  osascript -e 'tell application "System Events" to get name of first process whose frontmost is true' 2>/dev/null || true
}

require_interactive_desktop() {
  local frontmost
  frontmost="$(frontmost_process)"
  if [[ "$frontmost" == "SecurityAgent" || "$frontmost" == "loginwindow" ]]; then
    echo "qa-ui: the desktop is locked or a security prompt is in front ($frontmost)." >&2
    echo "qa-ui: unlock the Mac, approve or dismiss the prompt, then rerun." >&2
    exit 2
  fi
}

if ! osascript -e 'tell application "System Events" to get UI elements enabled' 2>/dev/null | grep -q true; then
  echo "UI scripting is not enabled." >&2
  echo "Enable Accessibility for your terminal/OpenCode in System Settings > Privacy & Security > Accessibility." >&2
  exit 1
fi

require_interactive_desktop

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

require_interactive_desktop

menu_bar_count=0
for _ in {1..40}; do
  menu_bar_count="$(osascript \
    -e 'tell application "System Events" to tell process "GoScope" to set frontmost to true' \
    -e 'tell application "System Events" to tell process "GoScope" to get count of menu bars' 2>/dev/null || echo 0)"
  case "$menu_bar_count" in
    ""|*[!0-9]*) menu_bar_count=0 ;;
  esac
  (( menu_bar_count >= 2 )) && break
  sleep 0.25
done
if (( menu_bar_count < 2 )); then
  echo "qa-ui: GoScope exposes $menu_bar_count menu bar(s) to System Events." >&2
  echo "qa-ui: the LSUIElement status item is not reachable in this session." >&2
  echo "qa-ui: run on an unlocked interactive desktop, or use docs/manual-qa.md." >&2
  exit 2
fi

osascript scripts/qa-ui.applescript
