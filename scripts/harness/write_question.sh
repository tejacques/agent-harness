#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"

JSON="${1:-}"
if [[ -z "$JSON" ]]; then
    echo "Usage: write_question.sh '<json-string>'" >&2
    echo 'JSON shape: {"question":"...","options":[...],"recommended":"...","context":"..."}' >&2
    exit 1
fi
echo "$JSON" | jq -e . > /dev/null 2>&1 || { echo "Invalid JSON" >&2; exit 1; }
SID="$(detect_session_id)" || exit 1
SDIR="$(state_dir "$SID")"
mkdir -p "$SDIR"
echo "$JSON" > "$SDIR/question.json"
echo "Question written to $SDIR/question.json"
