#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
ROOT="$(state_project_root)"
CHECKS_DIR="$ROOT/.claude/agent-harness/checks"
[[ -d "$CHECKS_DIR" ]] || { echo "ERROR: checks dir not found at $CHECKS_DIR" >&2; exit 1; }
for f in "$CHECKS_DIR"/*.md; do
    [[ -f "$f" ]] || continue
    if grep -q '^enabled: true' "$f"; then
        # Extract id and required from frontmatter
        id="$(grep '^id: ' "$f" | head -1 | sed 's/^id: //')"
        required="$(grep '^required: ' "$f" | head -1 | sed 's/^required: //')"
        printf '%s\t%s\t%s\n' "$id" "$required" "$f"
    fi
done
