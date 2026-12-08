#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/qa-lib.sh

# Capture just the GoScope dashboard window. A window-scoped capture avoids the
# wrong-display and wrong-app noise of a full-screen screenshot, and keeps the
# image small enough to inspect without flooding an agent's context.
#
# Usage:
#   ./scripts/qa-window.sh [--keep-open] [--destination NAME] [--size WxH] [--position X,Y] [output.png]
#
# --destination selects a dashboard page before capture:
#   overview | usageHistory | models | forecasts
#
# --size and --position make the capture reproducible across displays. When
# --size is given without --position, the window moves to 80,80 so a restored
# frame on another display cannot affect the image.
#
# Run ./scripts/build-app.sh --no-open first. Prints the output path.

usage() {
  sed -n '9,20p' "$0" | sed 's/^# //; s/^#$//' >&2
}

keep_open=0
destination=""
size=""
position=""
output=""

while (( $# )); do
  case "$1" in
    --keep-open)
      keep_open=1
      shift
      ;;
    --destination)
      (( $# >= 2 )) || { usage; exit 2; }
      destination="$2"
      shift 2
      ;;
    --size)
      (( $# >= 2 )) || { usage; exit 2; }
      size="$2"
      shift 2
      ;;
    --position)
      (( $# >= 2 )) || { usage; exit 2; }
      position="$2"
      shift 2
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
      echo "qa-window: unknown option $1" >&2
      usage
      exit 2
      ;;
    *)
      if [[ -n "$output" ]]; then
        echo "qa-window: unexpected argument $1" >&2
        usage
        exit 2
      fi
      output="$1"
      shift
      ;;
  esac
done

while (( $# )); do
  if [[ -n "$output" ]]; then
    echo "qa-window: unexpected argument $1" >&2
    usage
    exit 2
  fi
  output="$1"
  shift
done

case "$destination" in
  ""|overview|usageHistory|models|forecasts) ;;
  *)
    echo "qa-window: unknown destination $destination (use overview, usageHistory, models, or forecasts)" >&2
    exit 2
    ;;
esac

width=""
height=""
if [[ -n "$size" ]]; then
  if [[ ! "$size" =~ '^[0-9]+x[0-9]+$' ]]; then
    echo "qa-window: --size must look like 1200x800" >&2
    exit 2
  fi
  width="${size%x*}"
  height="${size#*x}"
  if (( width < 980 || height < 700 )); then
    echo "qa-window: --size must be at least 980x700 (the dashboard minimum)" >&2
    exit 2
  fi
fi

origin_x=""
origin_y=""
if [[ -n "$position" ]]; then
  if [[ ! "$position" =~ '^-?[0-9]+,-?[0-9]+$' ]]; then
    echo "qa-window: --position must look like 80,80" >&2
    exit 2
  fi
  origin_x="${position%%,*}"
  origin_y="${position#*,}"
elif [[ -n "$size" ]]; then
  origin_x=80
  origin_y=80
fi

output="${output:-$(mktemp -t goscope-qa-window).png}"

run_window_script() {
  local action="$1" action_output exit_code
  shift
  for attempt in 1 2; do
    set +e
    action_output="$(osascript scripts/qa-window.applescript "$action" "$@" 2>&1)"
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

run_window_script open "$destination" "$width" "$height" "$origin_x" "$origin_y"

# The dashboard is a standard NSWindow and does not expose AXWindowNumber.
# Match it from the window server instead, so a second display or a different
# saved frame does not change the capture. The minimum area filters out
# transient menus, tooltips, and other small layer-0 windows.
window_id="$(swift scripts/window-id.swift GoScope GoScope 200000)" || {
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
