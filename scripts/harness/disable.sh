#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

harness_disable "$SID"
echo "agent-harness DISABLED for session $SID."
echo "Hooks will not enforce edits, branch checks, or exit-blocking until you run /agent-harness-on or start a fresh session."
