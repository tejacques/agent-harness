#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

ROOT="$(state_project_root)"
SDIR="$(state_dir "$SID")"
SF="$(state_file "$SID")"

# When re-planning, plan_path/spec_path are already set and a verdict exists.
PLAN_PATH="$(state_get "$SID" '.plan_path')"
SPEC_PATH="$(state_get "$SID" '.spec_path')"
ITER="$(state_get "$SID" '.iteration')"
HISTORY_LEN="$(state_get "$SID" '.history | length')"

# Find latest verdict-NNN.md if any (for re-plan context).
LATEST_VERDICT_REPORT="null"
if [[ -d "$SDIR" ]]; then
    LATEST="$(ls -1 "$SDIR"/verdict-*.md 2>/dev/null | sort | tail -1 || true)"
    [[ -n "$LATEST" ]] && LATEST_VERDICT_REPORT="\"$LATEST\""
fi

IS_REPLAN="false"
if [[ "$PLAN_PATH" != "null" && "$HISTORY_LEN" != "0" ]]; then
    IS_REPLAN="true"
fi

cat <<EOF
{
  "session_id": "$SID",
  "state_dir": "$SDIR",
  "result_file": "$SDIR/planner-result.json",
  "is_replan": $IS_REPLAN,
  "plan_path": $(jq -n --arg v "$PLAN_PATH" 'if $v == "null" then null else $v end'),
  "spec_path": $(jq -n --arg v "$SPEC_PATH" 'if $v == "null" then null else $v end'),
  "latest_verdict_report": $LATEST_VERDICT_REPORT,
  "iteration": $ITER,
  "branch_name": $(jq -n --arg v "$(state_get "$SID" '.branch_name')" 'if $v == "null" then null else $v end')
}
EOF
