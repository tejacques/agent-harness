#!/usr/bin/env bash
# Resolve the live Claude Code session_id. Caller must have already sourced lib/state.sh
# (so state_project_root is available).
#
# Strategy:
# 1. Prefer CLAUDE_TRANSCRIPT_PATH — its filename or its first line's session_id field.
# 2. Fallback: pick the .harness/state/*/state.json whose session_id field matches the
#    most recent last_update among existing dirs.
# 3. If none found, error to stderr and return 1.

detect_session_id() {
    local sid

    # 1. From CLAUDE_TRANSCRIPT_PATH (jq if present)
    if [[ -n "${CLAUDE_TRANSCRIPT_PATH:-}" && -f "$CLAUDE_TRANSCRIPT_PATH" ]]; then
        sid="$(jq -r 'if type=="object" then .session_id // empty else empty end' \
               "$CLAUDE_TRANSCRIPT_PATH" 2>/dev/null | head -1)"
        if [[ -n "$sid" && "$sid" != "null" ]]; then
            echo "$sid"
            return 0
        fi
    fi

    # 2. Fallback: most recently updated state.json
    local root state_dir best_dir best_update
    root="$(state_project_root 2>/dev/null)" || return 1
    state_dir="$root/.harness/state"
    [[ -d "$state_dir" ]] || { echo "ERROR: no state dir" >&2; return 1; }

    best_update=""
    best_dir=""
    for d in "$state_dir"/*/; do
        [[ -f "$d/state.json" ]] || continue
        local upd
        upd="$(jq -r '.last_update // empty' "$d/state.json" 2>/dev/null)"
        [[ -n "$upd" ]] || continue
        if [[ -z "$best_update" || "$upd" > "$best_update" ]]; then
            best_update="$upd"
            best_dir="$d"
        fi
    done

    if [[ -n "$best_dir" ]]; then
        jq -r '.session_id' "$best_dir/state.json"
        return 0
    fi

    echo "ERROR: could not detect session_id" >&2
    return 1
}
