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

phase="$(state_get "$sid" '.phase')"
modified_count="$(state_get "$sid" '.code_modified_paths | length')"

if [[ "$modified_count" -eq 0 ]]; then
    exit 0
fi
if [[ "$phase" == "passed" || "$phase" == "aborted" ]]; then
    exit 0
fi

if [[ "$phase" == "cap-reached" ]]; then
    iter="$(state_get "$sid" '.iteration')"
    max="$(state_get "$sid" '.max_iterations')"
    reason="Iteration cap reached ($iter / $max). The orchestrator must surface the cap-reached AskUserQuestion (extend by N | re-plan | abort) before exit is permitted."
    jq -n --arg r "$reason" '{decision: "block", reason: $r}'
    exit 0
fi

# Otherwise — code modified but verdict not yet pass
last_report="$(state_get "$sid" '.history | (last // {}) | .report // empty')"
last_summary=""
if [[ -n "$last_report" && "$last_report" != "empty" ]]; then
    rpt_path="$(state_dir "$sid")/$last_report"
    if [[ -f "$rpt_path" ]]; then
        last_summary="$(head -c 1500 "$rpt_path" | iconv -c -f UTF-8 -t UTF-8 2>/dev/null || true)"
    fi
fi
reason="Build is not yet accepted (phase=$phase). Code has been modified but the evaluator has not returned a pass verdict. Continue the orchestrator loop. Latest report excerpt: ${last_summary:-(none)}"
jq -n --arg r "$reason" '{decision: "block", reason: $r}'
