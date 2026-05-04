#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

TYPE="${1:-}"
case "$TYPE" in
    planner)   FILE="planner-result.json" ;;
    builder)   FILE="builder-report.json" ;;
    evaluator) FILE="verdict.json" ;;
    *) echo "Usage: get_result.sh <planner|builder|evaluator>"; exit 1 ;;
esac
PATH_TO="$(state_dir "$SID")/$FILE"
if [[ ! -f "$PATH_TO" ]]; then
    echo "No $TYPE result file at $PATH_TO. Did the subagent run successfully?"
    exit 1
fi
echo "=== $TYPE result ($PATH_TO) ==="
jq '.' "$PATH_TO"
