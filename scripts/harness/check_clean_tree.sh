#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

ROOT="$(state_project_root)"
if [[ -n "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ]]; then
    echo "Working tree is not clean. Please commit or stash before starting a new harness build:"
    git -C "$ROOT" status --short
    exit 1
fi
echo "Working tree is clean."
