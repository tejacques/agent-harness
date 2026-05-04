#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-sas-$$"
trap 'rm -rf "$REPO_ROOT/.harness/state/$SID"' EXIT

state_init "$SID"
marker_set "$SID"
input=$(jq -n --arg sid "$SID" '{session_id: $sid, hook_event_name: "SubagentStop"}')
bash "$PLUGIN_ROOT/scripts/hook_subagent_stop.sh" <<<"$input" >/dev/null
marker_present "$SID" && { echo "FAIL: marker should be cleared"; exit 1; }
echo "PASS: SubagentStop clears marker"
