#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

# Capture the screen, optionally crop to the menu bar, and downscale so the
# image stays small enough to inspect without flooding an agent's context.
#
# Usage:
#   ./scripts/qa-screenshot.sh [--menu-bar] [output.png]
#
# Prints the output path.

mode="full"
if [[ "${1:-}" == "--menu-bar" ]]; then
  mode="menu-bar"
  shift
fi

output="${1:-$(mktemp -t goscope-qa).png}"
raw="$(mktemp -t goscope-qa-raw).png"
trap 'rm -f "$raw"' EXIT

if ! screencapture -x "$raw"; then
  echo "qa-screenshot: screen capture failed; grant Screen Recording permission." >&2
  exit 1
fi

if [[ "$mode" == "menu-bar" ]]; then
  width="$(sips -g pixelWidth "$raw" | awk '/pixelWidth/ {print $2}')"
  sips -c 80 "$width" --cropOffset 0 0 "$raw" --out "$output" >/dev/null
else
  cp "$raw" "$output"
fi

sips -Z 1600 "$output" >/dev/null

if [[ ! -s "$output" ]]; then
  echo "qa-screenshot: no image was written." >&2
  exit 1
fi

echo "$output"
