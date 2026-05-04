#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"

SID="test-sst-$$"
TEST_STATE="$REPO_ROOT/.harness/state/$SID"
trap 'rm -rf "$TEST_STATE"' EXIT

INPUT=$(jq -n --arg sid "$SID" '{session_id: $sid, hook_event_name: "SessionStart"}')

bash "$PLUGIN_ROOT/scripts/hook_session_start.sh" <<<"$INPUT" >/dev/null

[[ -f "$TEST_STATE/state.json" ]] || { echo "FAIL: state.json not created"; exit 1; }
phase=$(jq -r '.phase' "$TEST_STATE/state.json")
[[ "$phase" == "idle" ]] || { echo "FAIL: phase=$phase, expected idle"; exit 1; }
echo "PASS: SessionStart hook initializes state.json with phase=idle"
