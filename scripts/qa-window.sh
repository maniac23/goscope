#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/qa-lib.sh

# Capture just the GoScope dashboard window. A window-scoped capture avoids the
# wrong-display and wrong-app noise of a full-screen screenshot, and keeps the
# image small enough to inspect without flooding an agent's context.
#
# Usage:
#   ./scripts/qa-window.sh [--keep-open] [output.png]
#
# Run ./scripts/build-app.sh --no-open first. Prints the output path.

keep_open=0
if [[ "${1:-}" == "--keep-open" ]]; then
  keep_open=1
  shift
fi

output="${1:-$(mktemp -t goscope-qa-window).png}"

run_window_script() {
  local action="$1" action_output exit_code
  for attempt in 1 2; do
    set +e
    action_output="$(osascript scripts/qa-window.applescript "$action" 2>&1)"
    exit_code=$?
    set -e
    (( exit_code == 0 )) && return 0
    if (( attempt == 1 )) && qa_status_item_failure "$action_output"; then
      sleep 1
      continue
    fi
    break
  done

  printf '%s\n' "$action_output" >&2
  if qa_status_item_failure "$action_output"; then
    echo "qa-window: SKIP (environment): the status item was not reachable through System Events after a retry." >&2
    echo "qa-window: the app is running; macOS did not expose its status menu bar." >&2
    exit 2
  fi
  exit "$exit_code"
}

if [[ ! -d GoScope.app ]]; then
  echo "qa-window: GoScope.app is missing; run ./scripts/build-app.sh --no-open." >&2
  exit 1
fi

if ! pgrep -x GoScope >/dev/null; then
  open -n GoScope.app
  for _ in {1..40}; do
    pgrep -x GoScope >/dev/null && break
    sleep 0.25
  done
  if ! pgrep -x GoScope >/dev/null; then
    echo "qa-window: GoScope did not launch." >&2
    exit 1
  fi
fi

cleanup() {
  if (( ! keep_open )); then
    osascript scripts/qa-window.applescript close >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

run_window_script open

# The dashboard is a standard NSWindow and does not expose AXWindowNumber.
# Match it from the window server instead, so a second display or a different
# saved frame does not change the capture.
window_id="$(swift scripts/window-id.swift GoScope GoScope)" || {
  echo "qa-window: the dashboard window was not found on screen; grant Screen Recording permission and confirm it is not hidden." >&2
  exit 1
}

if ! screencapture -x -o -l "$window_id" "$output"; then
  echo "qa-window: window capture failed; grant Screen Recording permission." >&2
  exit 1
fi

sips -Z 1600 "$output" >/dev/null

if [[ ! -s "$output" ]]; then
  echo "qa-window: no image was written." >&2
  exit 1
fi

echo "$output"
