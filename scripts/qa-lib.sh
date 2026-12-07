#!/bin/zsh
# Shared helpers for the System Events QA scripts.

# True when an AppleScript failed because GoScope's status item was not
# reachable through System Events. This is the known transient accessibility
# handoff failure; it is environmental, not a product failure.
qa_status_item_failure() {
  local output="${1:-}"
  [[ "$output" == *"status menu bar not found"* \
    || "$output" == *"status item with AXIdentifier status-item not found"* ]]
}
