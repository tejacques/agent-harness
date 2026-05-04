#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/state.sh
. "$SCRIPT_DIR/lib/state.sh"
# shellcheck source=lib/config.sh
. "$SCRIPT_DIR/lib/config.sh"

input="$(cat)"
sid="$(echo "$input" | jq -r '.session_id // empty')"
tool_name="$(echo "$input" | jq -r '.tool_name // empty')"
[[ -n "$sid" ]] || exit 0
state_init "$sid"
harness_is_disabled "$sid" && exit 0

case "$tool_name" in
    Agent)
        subagent_type="$(echo "$input" | jq -r '.tool_input.subagent_type // empty')"
        marker_clear "$sid"
        if [[ "$subagent_type" == "harness-evaluator" ]]; then
            verdict_file="$(state_dir "$sid")/verdict.json"
            if [[ -f "$verdict_file" ]]; then
                verdict="$(jq -r '.verdict' "$verdict_file")"
                iter="$(state_get "$sid" '.iteration')"
                new_iter=$((iter + 1))
                max_iter="$(state_get "$sid" '.max_iterations')"
                [[ "$max_iter" =~ ^[0-9]+$ ]] || max_iter=20
                state_update "$sid" ".iteration = $new_iter"
                if [[ "$verdict" == "pass" ]]; then
                    state_update "$sid" '.phase = "passed"'
                elif [[ "$new_iter" -ge "$max_iter" ]]; then
                    state_update "$sid" '.phase = "cap-reached"'
                fi
                open_gaps="$(jq '[.criteria[]? | select(.status != "pass")] | length' "$verdict_file")"
                report_name="verdict-$(printf '%03d' "$new_iter").md"
                state_update "$sid" \
                    "(.history += [{iter: \$iter | tonumber, verdict: \$verdict, report: \$report, open_gaps: \$open_gaps | tonumber}])" \
                    --arg iter "$new_iter" \
                    --arg verdict "$verdict" \
                    --arg report "$report_name" \
                    --arg open_gaps "$open_gaps"
            fi
        fi
        ;;
    Edit|Write|MultiEdit)
        file_path="$(echo "$input" | jq -r '.tool_input.file_path // .tool_input.path // empty')"
        [[ -n "$file_path" ]] || exit 0
        root="$(state_project_root)"
        rel="${file_path#"$root/"}"
        if config_path_matches "$rel"; then
            state_update "$sid" \
                "if (.code_modified_paths | index(\$rel)) then . else .code_modified_paths += [\$rel] end" \
                --arg rel "$rel"
        fi
        ;;
esac
