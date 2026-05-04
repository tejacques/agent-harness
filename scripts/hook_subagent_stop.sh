#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/state.sh
. "$SCRIPT_DIR/lib/state.sh"

input="$(cat)"
sid="$(echo "$input" | jq -r '.session_id // empty')"
[[ -n "$sid" ]] || exit 0
state_init "$sid"
harness_is_disabled "$sid" && exit 0
marker_clear "$sid"
