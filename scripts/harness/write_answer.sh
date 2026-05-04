#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"

ANSWER="${1:-}"
if [[ -z "$ANSWER" ]]; then
    echo "Usage: write_answer.sh <answer-string>" >&2
    exit 1
fi

SID="$(detect_session_id)" || exit 1
SDIR="$(state_dir "$SID")"
mkdir -p "$SDIR"
jq -n --arg ans "$ANSWER" '{answer: $ans, answered_at: now | todate}' > "$SDIR/answer.json"
echo "Answer written to $SDIR/answer.json: $ANSWER"
