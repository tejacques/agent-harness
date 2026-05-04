#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-pre-$$"
TEST_STATE="$REPO_ROOT/.harness/state/$SID"
trap 'rm -rf "$TEST_STATE"' EXIT

state_init "$SID"

run_hook() {
    bash "$PLUGIN_ROOT/scripts/hook_pre_tool_use.sh" <<<"$1"
}

assert_block() {
    local out="$1" label="$2"
    local decision
    decision="$(echo "$out" | jq -r '.decision // empty')"
    [[ "$decision" == "block" ]] || { echo "FAIL: $label — expected block, got: $out"; exit 1; }
    echo "PASS: $label"
}

assert_no_block() {
    local out="$1" label="$2"
    if [[ -n "$out" ]] && echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
        echo "FAIL: $label — unexpected block: $out"; exit 1
    fi
    echo "PASS: $label"
}

# 1. Edit from main agent (no marker) → block
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Edit", tool_input: {file_path: "src/scribe/foo.py"}}')
out="$(run_hook "$input")"
assert_block "$out" "Edit blocked when marker absent"

# 2. Agent dispatch for harness-builder sets marker, sets phase
state_update "$SID" '.branch_name = null'  # no branch check yet
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Agent", tool_input: {subagent_type: "harness-builder"}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Agent dispatch (no branch set) does not block"
marker_present "$SID" || { echo "FAIL: marker should be set after Agent dispatch"; exit 1; }
echo "PASS: marker set after Agent dispatch"
phase=$(state_get "$SID" '.phase')
[[ "$phase" == "building" ]] || { echo "FAIL: phase=$phase, expected building"; exit 1; }
echo "PASS: phase=building after harness-builder dispatch"

# 3. Edit while marker present → no block
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Edit", tool_input: {file_path: "src/scribe/foo.py"}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Edit allowed when marker present"

# 4. Branch mismatch → block
marker_clear "$SID"
state_update "$SID" '.branch_name = "plan/2026-05-01-nonexistent-branch"'
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Agent", tool_input: {subagent_type: "harness-builder"}}')
out="$(run_hook "$input")"
assert_block "$out" "Builder dispatch blocked when branch mismatches"
marker_present "$SID" && { echo "FAIL: marker should not persist after blocked dispatch"; exit 1; }
echo "PASS: marker rolled back after blocked dispatch"

# Per-subagent write enforcement: harness-evaluator can write to .harness/...
state_update "$SID" '.branch_name = null'
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Agent", tool_input: {subagent_type: "harness-evaluator"}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Evaluator dispatch with no branch set passes"

# Verify marker now records the subagent type
typed="$(. "$PLUGIN_ROOT/scripts/lib/state.sh"; marker_subagent "$SID")"
[[ "$typed" == "harness-evaluator" ]] || { echo "FAIL: marker should contain harness-evaluator, got '$typed'"; exit 1; }
echo "PASS: marker records subagent type"

# Evaluator: write inside .harness/state/... → allowed
input=$(jq -n --arg sid "$SID" --arg fp "$REPO_ROOT/.harness/state/$SID/verdict.json" \
    '{session_id: $sid, tool_name: "Write", tool_input: {file_path: $fp}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Evaluator Write inside .harness/ allowed"

# Evaluator: write to src/ → blocked
input=$(jq -n --arg sid "$SID" --arg fp "$REPO_ROOT/src/scribe/foo.py" \
    '{session_id: $sid, tool_name: "Write", tool_input: {file_path: $fp}}')
out="$(run_hook "$input")"
assert_block "$out" "Evaluator Write outside .harness/ (src/) blocked"

# Evaluator: write to docs/ → blocked
input=$(jq -n --arg sid "$SID" --arg fp "$REPO_ROOT/docs/something.md" \
    '{session_id: $sid, tool_name: "Write", tool_input: {file_path: $fp}}')
out="$(run_hook "$input")"
assert_block "$out" "Evaluator Write outside .harness/ (docs/) blocked"

# Evaluator: Edit a verdict file inside .harness/ → allowed
input=$(jq -n --arg sid "$SID" --arg fp "$REPO_ROOT/.harness/state/$SID/verdict-001.md" \
    '{session_id: $sid, tool_name: "Edit", tool_input: {file_path: $fp}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Evaluator Edit inside .harness/ allowed"

# Builder: write to src/ → allowed (no restriction beyond marker presence)
marker_clear "$SID"  # reset
input=$(jq -n --arg sid "$SID" --arg subagent "harness-builder" \
    '{session_id: $sid, tool_name: "Agent", tool_input: {subagent_type: $subagent}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Builder dispatch passes"
input=$(jq -n --arg sid "$SID" --arg fp "$REPO_ROOT/src/scribe/foo.py" \
    '{session_id: $sid, tool_name: "Write", tool_input: {file_path: $fp}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Builder Write to src/ allowed (no path restriction)"

# --- Bash heredoc / tee blocks for planner & evaluator --------------------

# Planner Bash heredoc → blocked
marker_clear "$SID"
marker_set "$SID" "harness-planner"
input=$(jq -n --arg sid "$SID" --arg cmd "cat > /tmp/foo <<EOF
hello
EOF" '{session_id: $sid, tool_name: "Bash", tool_input: {command: $cmd}}')
out="$(run_hook "$input")"
assert_block "$out" "Planner Bash heredoc blocked"

# Evaluator Bash heredoc with quoted delimiter → blocked
marker_clear "$SID"
marker_set "$SID" "harness-evaluator"
input=$(jq -n --arg sid "$SID" --arg cmd "cat > /tmp/bar <<'MDEOF'
content
MDEOF" '{session_id: $sid, tool_name: "Bash", tool_input: {command: $cmd}}')
out="$(run_hook "$input")"
assert_block "$out" "Evaluator Bash heredoc (quoted delimiter) blocked"

# Planner tee → blocked
marker_clear "$SID"
marker_set "$SID" "harness-planner"
input=$(jq -n --arg sid "$SID" --arg cmd "echo hi | tee /tmp/foo.txt" \
    '{session_id: $sid, tool_name: "Bash", tool_input: {command: $cmd}}')
out="$(run_hook "$input")"
assert_block "$out" "Planner tee blocked"

# Builder Bash heredoc → allowed (builder is exempt from the planner/evaluator block)
marker_clear "$SID"
marker_set "$SID" "harness-builder"
input=$(jq -n --arg sid "$SID" --arg cmd "cat > /tmp/foo <<EOF
hello
EOF" '{session_id: $sid, tool_name: "Bash", tool_input: {command: $cmd}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Builder Bash heredoc allowed"

# Planner non-heredoc Bash → allowed
marker_clear "$SID"
marker_set "$SID" "harness-planner"
input=$(jq -n --arg sid "$SID" --arg cmd "grep -r foo /tmp" \
    '{session_id: $sid, tool_name: "Bash", tool_input: {command: $cmd}}')
out="$(run_hook "$input")"
assert_no_block "$out" "Planner non-heredoc Bash allowed"

echo "All pre_tool_use hook tests passed."
