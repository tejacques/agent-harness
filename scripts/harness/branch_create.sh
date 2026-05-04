#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

SLUG="${1:-}"
[[ -n "$SLUG" ]] || { echo "Usage: branch_create.sh <slug>"; exit 1; }
ROOT="$(state_project_root)"
BRANCH="plan/$SLUG"

# Verify clean
if [[ -n "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ]]; then
    echo "Cannot create plan branch — working tree is dirty. Commit or stash first."
    exit 1
fi

BASE="$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)"
git -C "$ROOT" checkout -b "$BRANCH"
state_update "$SID" '.slug = $slug | .branch_name = $branch | .base_branch = $base' \
    --arg slug "$SLUG" --arg branch "$BRANCH" --arg base "$BASE"
echo "Created and switched to branch $BRANCH (from $BASE). State updated."
