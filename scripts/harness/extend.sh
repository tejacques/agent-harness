#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

N="${1:-20}"
[[ "$N" =~ ^[0-9]+$ ]] || { echo "Usage: extend.sh <positive-integer>"; exit 1; }
state_update "$SID" '.max_iterations += $n | .phase = "evaluating"' --argjson n "$N"
NEW="$(state_get "$SID" '.max_iterations')"
echo "Extended max_iterations by $N -> $NEW. Phase reset to evaluating; orchestrator may dispatch builder again."
