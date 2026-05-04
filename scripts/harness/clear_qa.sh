#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
SDIR="$(state_dir "$SID")"
rm -f "$SDIR/question.json" "$SDIR/answer.json"
echo "Cleared question.json and answer.json"
