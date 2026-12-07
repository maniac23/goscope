#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

# Print the local history state without touching the key or request bodies:
# export timestamps, stored usage rows, and recent export log lines.
#
# Usage: ./scripts/qa-history.sh

APP="GoScope.app"
BUNDLE_ID="io.github.maniac23.goscope"
if [[ -f "$APP/Contents/Info.plist" ]]; then
  BUNDLE_ID="$(plutil -extract CFBundleIdentifier raw "$APP/Contents/Info.plist")"
fi

DATA="$HOME/Library/Containers/$BUNDLE_ID/Data"
PREFS="$DATA/Library/Preferences/$BUNDLE_ID.plist"
STORE="$DATA/Library/Application Support/GoScope.store"

echo "GoScope history diagnostic"
echo "bundle: $BUNDLE_ID"

if pgrep -x GoScope >/dev/null; then
  echo "process: running (pid $(pgrep -x GoScope | head -1))"
else
  echo "process: not running"
fi

echo
echo "preferences:"
if [[ -f "$PREFS" ]]; then
  for key in goscope.lastExportAt goscope.exportPausedUntil goscope.lastCheckAt goscope.lastCheckOutcome; do
    value="$(/usr/libexec/PlistBuddy -c "Print :$key" "$PREFS" 2>/dev/null || true)"
    echo "  ${key#goscope.}: ${value:-none}"
  done
else
  echo "  not found at $PREFS"
fi

echo
echo "stored usage:"
if [[ -f "$STORE" ]]; then
  echo "  database: $STORE"

  totals="$(sqlite3 -separator '|' "$STORE" "
    SELECT COUNT(*),
           COALESCE(SUM(ZREQUESTS), 0),
           COALESCE(SUM(ZINPUTTOKENS + ZOUTPUTTOKENS + ZCACHEREADTOKENS
                        + ZCACHEWRITE5MTOKENS + ZCACHEWRITE1HTOKENS), 0),
           COALESCE(SUM(ZCOSTUSD), 0)
    FROM ZUSAGERECORDENTITY;
  " 2>/dev/null || true)"
  if [[ -n "$totals" ]]; then
    IFS='|' read -r records requests tokens cost <<< "$totals"
    echo "  records: ${records:-0}"
    echo "  requests: ${requests:-0}"
    echo "  tokens: ${tokens:-0}"
    printf '  list price: $%.2f\n' "${cost:-0}"
  else
    echo "  usage table not found"
  fi

  days="$(sqlite3 -separator '|' "$STORE" "
    SELECT datetime(MIN(ZUTCDAY) + 978307200, 'unixepoch'),
           datetime(MAX(ZUTCDAY) + 978307200, 'unixepoch')
    FROM ZUSAGERECORDENTITY;
  " 2>/dev/null || true)"
  if [[ -n "$days" ]]; then
    IFS='|' read -r firstDay lastDay <<< "$days"
    echo "  UTC days: ${firstDay:-none} to ${lastDay:-none}"
  fi
else
  echo "  not found at $STORE"
fi

echo
echo "recent export log:"
log_lines="$(/usr/bin/log show --info --style compact --last 2h \
  --predicate 'subsystem == "io.github.maniac23.goscope" AND category == "meter"' \
  2>/dev/null | grep -F 'export:' | tail -10 || true)"
if [[ -n "$log_lines" ]]; then
  printf '%s\n' "$log_lines" | sed 's/^/  /'
else
  echo "  no export log lines in the last 2 hours"
fi
