#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
ROOT="$(state_project_root)"
BASE="$(state_get "$SID" '.base_branch')"
if [[ -z "$BASE" || "$BASE" == "null" ]]; then
    echo "ERROR: state.json#base_branch is not set; cannot compute diff." >&2
    exit 1
fi
git -C "$ROOT" diff "$BASE"...HEAD
