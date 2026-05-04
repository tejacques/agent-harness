#!/usr/bin/env bash
# Shared state helpers for orchestrator hooks. Source this file from hook scripts.
# Requires: jq, bash 4+. Caller should set: set -euo pipefail.

state_project_root() {
    if [[ -n "${CLAUDE_PROJECT_DIR:-}" && -d "$CLAUDE_PROJECT_DIR/.claude" ]]; then
        echo "$CLAUDE_PROJECT_DIR"
        return
    fi
    local dir
    dir="$(pwd)"
    while [[ "$dir" != "/" && ! -d "$dir/.claude" ]]; do
        dir="$(dirname "$dir")"
    done
    if [[ ! -d "$dir/.claude" ]]; then
        echo "ERROR: state.sh: could not locate .claude/ from $(pwd)" >&2
        return 1
    fi
    echo "$dir"
}

state_dir() {
    local sid="$1"
    echo "$(state_project_root)/.harness/state/$sid"
}

state_file() {
    local sid="$1"
    echo "$(state_dir "$sid")/state.json"
}

state_marker() {
    local sid="$1"
    echo "$(state_dir "$sid")/in_subagent"
}

state_init() {
    local sid="$1"
    local dir
    dir="$(state_dir "$sid")"
    mkdir -p "$dir"
    if [[ ! -f "$dir/state.json" ]]; then
        local now
        now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
        cat > "$dir/state.json" <<EOF
{
  "session_id": "$sid",
  "phase": "idle",
  "iteration": 0,
  "max_iterations": 20,
  "plan_path": null,
  "spec_path": null,
  "slug": null,
  "branch_name": null,
  "base_branch": null,
  "history": [],
  "code_modified_paths": [],
  "started_at": "$now",
  "last_update": "$now"
}
EOF
    fi
}

state_get() {
    local sid="$1"
    local jq_path="$2"
    jq -r "$jq_path" "$(state_file "$sid")"
}

state_update() {
    local sid="$1"
    local jq_filter="$2"
    shift 2
    # Remaining args are passed through to jq as additional options
    # (e.g. --arg key value pairs).
    local file
    file="$(state_file "$sid")"
    local tmp
    tmp="$(mktemp "${file}.XXXXXX")"
    local now
    now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    jq --arg now "$now" "$@" "$jq_filter | .last_update = \$now" "$file" > "$tmp"
    mv "$tmp" "$file"
}

marker_set() {
    local sid="$1"
    local subagent_type="${2:-}"
    state_init "$sid"
    if [[ -n "$subagent_type" ]]; then
        echo "$subagent_type" > "$(state_marker "$sid")"
    else
        # Legacy: presence-only marker
        : > "$(state_marker "$sid")"
    fi
}

marker_clear() {
    local sid="$1"
    rm -f "$(state_marker "$sid")"
}

marker_present() {
    local sid="$1"
    [[ -f "$(state_marker "$sid")" ]]
}

marker_subagent() {
    local sid="$1"
    local f
    f="$(state_marker "$sid")"
    if [[ -f "$f" ]]; then
        # Trim whitespace; empty file means "presence-only" (no type recorded)
        head -c 200 "$f" | tr -d '[:space:]'
    fi
}

harness_disabled_marker() {
    local sid="$1"
    echo "$(state_dir "$sid")/harness_disabled"
}

harness_disable() {
    local sid="$1"
    state_init "$sid"
    touch "$(harness_disabled_marker "$sid")"
}

harness_enable() {
    local sid="$1"
    rm -f "$(harness_disabled_marker "$sid")"
}

harness_is_disabled() {
    local sid="$1"
    [[ -f "$(harness_disabled_marker "$sid")" ]]
}

prune_old_state() {
    local root
    root="$(state_project_root)/.harness/state"
    [[ -d "$root" ]] || return 0
    find "$root" -maxdepth 1 -mindepth 1 -type d -mtime +7 -exec rm -rf {} + 2>/dev/null || true
}
