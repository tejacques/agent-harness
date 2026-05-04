#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

SDIR="$(state_dir "$SID")"
ITER="$(state_get "$SID" '.iteration')"
NEXT_ITER=$((ITER + 1))
REPORT_NAME="verdict-$(printf '%03d' "$NEXT_ITER").md"

cat <<EOF
{
  "session_id": "$SID",
  "state_dir": "$SDIR",
  "verdict_file": "$SDIR/verdict.json",
  "report_file": "$SDIR/$REPORT_NAME",
  "plan_path": $(jq -n --arg v "$(state_get "$SID" '.plan_path')" 'if $v == "null" then null else $v end'),
  "spec_path": $(jq -n --arg v "$(state_get "$SID" '.spec_path')" 'if $v == "null" then null else $v end'),
  "builder_report": "$SDIR/builder-report.json",
  "branch_name": $(jq -n --arg v "$(state_get "$SID" '.branch_name')" 'if $v == "null" then null else $v end'),
  "base_branch": $(jq -n --arg v "$(state_get "$SID" '.base_branch')" 'if $v == "null" then null else $v end'),
  "iteration": $ITER,
  "next_iteration": $NEXT_ITER,
  "checks_dir": "$(state_project_root)/.claude/agent-harness/checks"
}
EOF
