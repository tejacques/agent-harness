#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/state.sh
. "$SCRIPT_DIR/lib/state.sh"

input="$(cat)"
sid="$(echo "$input" | jq -r '.session_id // empty')"
[[ -n "$sid" ]] || { echo "ERROR: session_id missing in hook input" >&2; exit 1; }

state_init "$sid"
prune_old_state

# Record CLAUDE_PLUGIN_ROOT so slash commands and the init flow can find the
# plugin's installed location. The variable is reliably set in hook context but
# unreliable elsewhere (issue #9354), so we persist it once per session.
if [[ -n "${CLAUDE_PLUGIN_ROOT:-}" ]]; then
    root="$(state_project_root)"
    mkdir -p "$root/.harness"
    echo "$CLAUDE_PLUGIN_ROOT" > "$root/.harness/.plugin_root"
fi
