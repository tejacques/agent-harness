#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

state_update "$SID" '.iteration = 0 | .max_iterations = 20 | .phase = "planning"'
echo "Reset to planning phase: iteration=0, max_iterations=20. Orchestrator should dispatch harness-planner with prior plan + verdict for context."
