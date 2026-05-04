#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

NEW_SLUG="${1:-}"
[[ -n "$NEW_SLUG" ]] || { echo "Usage: branch_rename.sh <new-slug>"; exit 1; }
ROOT="$(state_project_root)"
NEW_BRANCH="plan/$NEW_SLUG"
OLD_BRANCH="$(state_get "$SID" '.branch_name')"

if [[ "$OLD_BRANCH" == "$NEW_BRANCH" || "$OLD_BRANCH" == "null" ]]; then
    echo "No rename needed (current: $OLD_BRANCH, requested: $NEW_BRANCH)."
    exit 0
fi

git -C "$ROOT" branch -m "$OLD_BRANCH" "$NEW_BRANCH"
state_update "$SID" '.slug = $slug | .branch_name = $branch' \
    --arg slug "$NEW_SLUG" --arg branch "$NEW_BRANCH"
echo "Renamed branch $OLD_BRANCH -> $NEW_BRANCH. State updated."
