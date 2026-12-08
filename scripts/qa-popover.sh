#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/qa-lib.sh

# Capture just the GoScope popover. The popover is a child window, so the window
# server does not list it for a window-scoped screencapture; its accessibility
# frame supplies the region instead.
#
# Usage:
#   ./scripts/qa-popover.sh [--keep-open] [output.png]
#
# Run ./scripts/build-app.sh --no-open first. Prints the output path.
# An exit status of 2 is an environment SKIP, not a product failure.

usage() {
  sed -n '9,16p' "$0" | sed 's/^# //; s/^#$//' >&2
}

keep_open=0
output=""

while (( $# )); do
  case "$1" in
    --keep-open)
      keep_open=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    -*)
      echo "qa-popover: unknown option $1" >&2
      usage
      exit 2
      ;;
    *)
      if [[ -n "$output" ]]; then
        echo "qa-popover: unexpected argument $1" >&2
        usage
        exit 2
      fi
      output="$1"
      shift
      ;;
  esac
done

if (( $# )); then
  echo "qa-popover: unexpected argument $1" >&2
  usage
  exit 2
fi

output="${output:-$(mktemp -t goscope-qa-popover).png}"

run_popover_script() {
  local action="$1" action_output exit_code
  for attempt in 1 2; do
    set +e
    action_output="$(osascript scripts/qa-popover.applescript "$action" 2>&1)"
    exit_code=$?
    set -e
    if (( exit_code == 0 )); then
      printf '%s\n' "$action_output"
      return 0
    fi
    if (( attempt == 1 )) && qa_status_item_failure "$action_output"; then
      sleep 1
      continue
    fi
    break
  done

  printf '%s\n' "$action_output" >&2
  if qa_status_item_failure "$action_output"; then
    echo "qa-popover: SKIP (environment): the status item was not reachable through System Events after a retry." >&2
    echo "qa-popover: the app is running; macOS did not expose its status menu bar." >&2
    exit 2
  fi
  exit "$exit_code"
}

if [[ ! -d GoScope.app ]]; then
  echo "qa-popover: GoScope.app is missing; run ./scripts/build-app.sh --no-open." >&2
  exit 1
fi

if ! pgrep -x GoScope >/dev/null; then
  open -n GoScope.app
  for _ in {1..40}; do
    pgrep -x GoScope >/dev/null && break
    sleep 0.25
  done
  if ! pgrep -x GoScope >/dev/null; then
    echo "qa-popover: GoScope did not launch." >&2
    exit 1
  fi
fi

for _ in {1..40}; do
  if osascript -e 'tell application "System Events" to exists process "GoScope"' 2>/dev/null | grep -q true; then
    break
  fi
  sleep 0.25
done

cleanup() {
  if (( ! keep_open )); then
    osascript scripts/qa-popover.applescript close >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

frame="$(run_popover_script open)"
IFS=, read -r popover_x popover_y popover_width popover_height <<< "$frame"
if [[ -z "$popover_x" || -z "$popover_y" || -z "$popover_width" || -z "$popover_height" ]]; then
  echo "qa-popover: the popover frame was not readable: $frame" >&2
  exit 1
fi

if ! screencapture -x -o -R"${popover_x},${popover_y},${popover_width},${popover_height}" "$output"; then
  echo "qa-popover: region capture failed; grant Screen Recording permission." >&2
  exit 1
fi

sips -Z 1200 "$output" >/dev/null

if [[ ! -s "$output" ]]; then
  echo "qa-popover: no image was written." >&2
  exit 1
fi

echo "$output"
