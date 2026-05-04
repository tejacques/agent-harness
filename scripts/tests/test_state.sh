#!/usr/bin/env bash
# Unit-ish tests for state.sh. Run from repo root.
set -euo pipefail

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"

# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-session-$$"
TEST_STATE_DIR="$REPO_ROOT/.harness/state/$SID"
trap 'rm -rf "$TEST_STATE_DIR"' EXIT

assert_eq() {
    local expected="$1" actual="$2" label="$3"
    if [[ "$expected" != "$actual" ]]; then
        echo "FAIL: $label — expected '$expected', got '$actual'" >&2
        exit 1
    fi
    echo "PASS: $label"
}

# state_init creates state.json with phase=idle, iteration=0
state_init "$SID"
[[ -f "$TEST_STATE_DIR/state.json" ]] || { echo "FAIL: state.json not created"; exit 1; }
assert_eq "idle" "$(state_get "$SID" '.phase')" "initial phase=idle"
assert_eq "0"    "$(state_get "$SID" '.iteration')" "initial iteration=0"
assert_eq "20"   "$(state_get "$SID" '.max_iterations')" "default max_iterations=20"

# state_update mutates fields
state_update "$SID" '.phase = "building"'
assert_eq "building" "$(state_get "$SID" '.phase')" "phase update to building"

# Marker presence
marker_present "$SID" && { echo "FAIL: marker should be absent initially"; exit 1; }
marker_set "$SID"
marker_present "$SID" || { echo "FAIL: marker should be present after set"; exit 1; }
marker_clear "$SID"
marker_present "$SID" && { echo "FAIL: marker should be absent after clear"; exit 1; }
echo "PASS: marker lifecycle"

echo "All state.sh tests passed."
