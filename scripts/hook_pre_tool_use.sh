#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/state.sh
. "$SCRIPT_DIR/lib/state.sh"

input="$(cat)"
sid="$(echo "$input" | jq -r '.session_id // empty')"
tool_name="$(echo "$input" | jq -r '.tool_name // empty')"
[[ -n "$sid" ]] || exit 0
state_init "$sid"
harness_is_disabled "$sid" && exit 0

emit_block() {
    local reason="$1"
    jq -n --arg r "$reason" '{decision: "block", reason: $r}'
    exit 0
}

case "$tool_name" in
    Agent)
        subagent_type="$(echo "$input" | jq -r '.tool_input.subagent_type // empty')"
        marker_set "$sid" "$subagent_type"
        case "$subagent_type" in
            harness-planner)  state_update "$sid" '.phase = "planning"' ;;
            harness-builder)  state_update "$sid" '.phase = "building"' ;;
            harness-evaluator) state_update "$sid" '.phase = "evaluating"' ;;
        esac
        case "$subagent_type" in
            harness-planner|harness-builder|harness-evaluator)
                expected="$(state_get "$sid" '.branch_name // empty')"
                if [[ -n "$expected" && "$expected" != "null" ]]; then
                    current="$(git -C "$(state_project_root)" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '(detached)')"
                    if [[ "$current" != "$expected" ]]; then
                        marker_clear "$sid"
                        emit_block "Subagent dispatch blocked: current branch is '$current' but plan branch is '$expected'. The orchestrator must check out the correct branch before dispatching $subagent_type."
                    fi
                fi
                ;;
        esac
        ;;
    Edit|Write|MultiEdit|NotebookEdit)
        if ! marker_present "$sid"; then
            emit_block "Code edits must be performed by the harness-builder subagent. $tool_name from main agent context is blocked. Dispatch via the Agent tool with subagent_type=\"harness-builder\"."
        fi

        # Per-subagent path restrictions
        active_subagent="$(marker_subagent "$sid")"
        if [[ "$active_subagent" == "harness-evaluator" ]]; then
            target_path="$(echo "$input" | jq -r '.tool_input.file_path // .tool_input.path // empty')"
            if [[ -n "$target_path" ]]; then
                ROOT="$(state_project_root)"
                rel="${target_path#"$ROOT/"}"
                # Allow only if path is inside .harness/
                if [[ "$rel" != .harness/* && "$target_path" != "$ROOT/.harness/"* ]]; then
                    emit_block "harness-evaluator may only write inside .harness/. Attempted: $rel. The evaluator's contract is read-only on src/, tests/, docs/, and pyproject.toml; only verdict.json and verdict-NNN.md (under .harness/state/<session_id>/) should be written."
                fi
            fi
        fi
        ;;
    Bash)
        active_subagent="$(marker_subagent "$sid")"
        if [[ "$active_subagent" == "harness-planner" || "$active_subagent" == "harness-evaluator" ]]; then
            cmd="$(echo "$input" | jq -r '.tool_input.command // empty')"
            # Heredoc patterns: cat > file <<EOF, cat > file <<'EOF', etc.
            heredoc_re='<<[[:space:]]*['"'"'"]?[A-Za-z_]'
            if echo "$cmd" | grep -qE "$heredoc_re"; then
                emit_block "$active_subagent may not use bash heredoc patterns (cat > file <<EOF) to write files. Use the Write tool with the same content. Heredocs trigger Claude Code's expansion-obfuscation warning and break autonomous flow."
            fi
            # tee writing to a file
            tee_re='(^|[[:space:]]|\|)tee[[:space:]]+[^[:space:]]+'
            if echo "$cmd" | grep -qE "$tee_re"; then
                emit_block "$active_subagent may not use tee to write files. Use the Write tool."
            fi
        fi
        ;;
esac
