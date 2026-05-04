#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-post-$$"
TEST_STATE="$REPO_ROOT/.harness/state/$SID"
trap 'rm -rf "$TEST_STATE"' EXIT

state_init "$SID"
state_update "$SID" '.phase = "evaluating"'
marker_set "$SID"

# 1. Evaluator return with verdict=fail → iteration becomes 1, phase stays evaluating
cat > "$TEST_STATE/verdict.json" <<EOF
{"verdict": "fail", "criteria": [{"check_id": "x", "criterion_id": "1", "status": "fail", "evidence": "", "gap": "g"}], "summary": "test"}
EOF
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Agent", tool_input: {subagent_type: "harness-evaluator"}}')
bash "$PLUGIN_ROOT/scripts/hook_post_tool_use.sh" <<<"$input" >/dev/null
iter=$(state_get "$SID" '.iteration')
phase=$(state_get "$SID" '.phase')
[[ "$iter" == "1" ]] || { echo "FAIL: iter=$iter, expected 1 after fail"; exit 1; }
[[ "$phase" == "evaluating" ]] || { echo "FAIL: phase=$phase, expected evaluating after fail (iter < max)"; exit 1; }
marker_present "$SID" && { echo "FAIL: marker should be cleared"; exit 1; }
echo "PASS: evaluator fail return: iter=1, phase=evaluating, marker cleared"

# 2. Evaluator return with verdict=pass → phase=passed
marker_set "$SID"
cat > "$TEST_STATE/verdict.json" <<EOF
{"verdict": "pass", "criteria": [], "summary": "all good"}
EOF
bash "$PLUGIN_ROOT/scripts/hook_post_tool_use.sh" <<<"$input" >/dev/null
phase=$(state_get "$SID" '.phase')
[[ "$phase" == "passed" ]] || { echo "FAIL: phase=$phase, expected passed"; exit 1; }
echo "PASS: evaluator pass return: phase=passed"

# 3. Cap-reached: iteration == max-1, then fail → cap-reached
state_update "$SID" '.iteration = 19 | .max_iterations = 20 | .phase = "evaluating"'
marker_set "$SID"
cat > "$TEST_STATE/verdict.json" <<EOF
{"verdict": "fail", "criteria": [], "summary": "still failing"}
EOF
bash "$PLUGIN_ROOT/scripts/hook_post_tool_use.sh" <<<"$input" >/dev/null
phase=$(state_get "$SID" '.phase')
iter=$(state_get "$SID" '.iteration')
[[ "$iter" == "20" ]] || { echo "FAIL: iter=$iter, expected 20"; exit 1; }
[[ "$phase" == "cap-reached" ]] || { echo "FAIL: phase=$phase, expected cap-reached"; exit 1; }
echo "PASS: cap-reached on iter==max with fail"

# 4. Edit return on tracked path → code_modified_paths appended
# (config.toml needs to exist for tracking; create a minimal one for the test)
mkdir -p "$REPO_ROOT/.claude/agent-harness"
TEST_CONFIG="$REPO_ROOT/.claude/agent-harness/config.toml"
RESTORE_CONFIG=0
if [[ -f "$TEST_CONFIG" ]]; then
    cp "$TEST_CONFIG" "$TEST_CONFIG.bak"
    RESTORE_CONFIG=1
fi
cat > "$TEST_CONFIG" <<EOF
[tracking]
code_paths = ["src/**", "tests/**", "pyproject.toml"]
EOF
input=$(jq -n --arg sid "$SID" --arg fp "$REPO_ROOT/src/scribe/foo.py" \
    '{session_id: $sid, tool_name: "Edit", tool_input: {file_path: $fp}}')
bash "$PLUGIN_ROOT/scripts/hook_post_tool_use.sh" <<<"$input" >/dev/null
modified=$(state_get "$SID" '.code_modified_paths | length')
[[ "$modified" == "1" ]] || { echo "FAIL: code_modified_paths length=$modified, expected 1"; exit 1; }
echo "PASS: Edit on tracked path appended to code_modified_paths"

if [[ $RESTORE_CONFIG -eq 1 ]]; then
    mv "$TEST_CONFIG.bak" "$TEST_CONFIG"
else
    rm -f "$TEST_CONFIG"
fi

echo "All post_tool_use hook tests passed."
