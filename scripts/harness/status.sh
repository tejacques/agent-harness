#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

echo "Session: $SID"
jq '{phase, iteration, max_iterations, plan_path, branch_name, base_branch, code_modified_count: (.code_modified_paths | length), history, last_update}' "$(state_file "$SID")"
