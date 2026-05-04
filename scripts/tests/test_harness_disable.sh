#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-disable-$$"
TEST_STATE="$REPO_ROOT/.harness/state/$SID"
trap 'rm -rf "$TEST_STATE"' EXIT

state_init "$SID"

# 1. Helpers work
harness_is_disabled "$SID" && { echo "FAIL: should not be disabled initially"; exit 1; }
harness_disable "$SID"
harness_is_disabled "$SID" || { echo "FAIL: should be disabled after harness_disable"; exit 1; }
harness_enable "$SID"
harness_is_disabled "$SID" && { echo "FAIL: should not be disabled after harness_enable"; exit 1; }
echo "PASS: harness_disable/enable/is_disabled lifecycle"

# 2. PreToolUse Edit-block is bypassed when disabled
harness_disable "$SID"
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Edit", tool_input: {file_path: "src/scribe/foo.py"}}')
out="$(bash "$PLUGIN_ROOT/scripts/hook_pre_tool_use.sh" <<<"$input")"
if [[ -n "$out" ]] && echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
    echo "FAIL: PreToolUse should not block Edit when harness disabled: $out"; exit 1
fi
echo "PASS: PreToolUse Edit-block bypassed when disabled"

# 3. PreToolUse branch-check is bypassed when disabled
state_update "$SID" '.branch_name = "plan/2026-05-02-fake-branch"'
input=$(jq -n --arg sid "$SID" '{session_id: $sid, tool_name: "Agent", tool_input: {subagent_type: "harness-builder"}}')
out="$(bash "$PLUGIN_ROOT/scripts/hook_pre_tool_use.sh" <<<"$input")"
if [[ -n "$out" ]] && echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
    echo "FAIL: PreToolUse should not block branch mismatch when harness disabled: $out"; exit 1
fi
echo "PASS: PreToolUse branch-check bypassed when disabled"

# 4. Stop hook is bypassed when disabled (even with code_modified_paths and phase!=passed)
state_update "$SID" '.phase = "evaluating" | .code_modified_paths = ["src/scribe/foo.py"]'
input=$(jq -n --arg sid "$SID" '{session_id: $sid, hook_event_name: "Stop"}')
out="$(bash "$PLUGIN_ROOT/scripts/hook_stop.sh" <<<"$input")"
if [[ -n "$out" ]] && echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
    echo "FAIL: Stop should not block when harness disabled: $out"; exit 1
fi
echo "PASS: Stop bypassed when disabled"

# 5. Re-enabling restores enforcement
harness_enable "$SID"
out="$(bash "$PLUGIN_ROOT/scripts/hook_stop.sh" <<<"$input")"
echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 || { echo "FAIL: Stop should block again when re-enabled: $out"; exit 1; }
echo "PASS: enforcement restored after harness_enable"

echo "All harness disable/enable tests passed."
