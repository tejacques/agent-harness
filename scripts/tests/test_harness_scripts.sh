#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-scripts-$$"
TEST_STATE="$REPO_ROOT/.harness/state/$SID"
TRANSCRIPT="$(mktemp)"
trap 'rm -rf "$TEST_STATE" "$TRANSCRIPT"' EXIT

# Fake CLAUDE_TRANSCRIPT_PATH to point detection at our test SID
jq -n --arg sid "$SID" '{session_id: $sid}' > "$TRANSCRIPT"
export CLAUDE_TRANSCRIPT_PATH="$TRANSCRIPT"

state_init "$SID"

# 1. status.sh
out="$(bash "$PLUGIN_ROOT/scripts/harness/status.sh")"
echo "$out" | grep -q "phase" || { echo "FAIL: status.sh did not include phase"; exit 1; }
echo "$out" | grep -q "$SID" || { echo "FAIL: status.sh did not include session id"; exit 1; }
echo "PASS: status.sh shows session info"

# 2. disable / enable
bash "$PLUGIN_ROOT/scripts/harness/disable.sh" > /dev/null
[[ -f "$TEST_STATE/harness_disabled" ]] || { echo "FAIL: disable.sh did not set marker"; exit 1; }
bash "$PLUGIN_ROOT/scripts/harness/enable.sh" > /dev/null
[[ ! -f "$TEST_STATE/harness_disabled" ]] || { echo "FAIL: enable.sh did not clear marker"; exit 1; }
echo "PASS: disable.sh / enable.sh round-trip"

# 3. abort.sh
bash "$PLUGIN_ROOT/scripts/harness/abort.sh" > /dev/null
[[ "$(state_get "$SID" '.phase')" == "aborted" ]] || { echo "FAIL: abort.sh did not set phase"; exit 1; }
echo "PASS: abort.sh sets phase=aborted"

# 4. extend.sh
bash "$PLUGIN_ROOT/scripts/harness/extend.sh" 5 > /dev/null
new_max="$(state_get "$SID" '.max_iterations')"
[[ "$new_max" == "25" ]] || { echo "FAIL: extend.sh — max_iterations=$new_max, expected 25"; exit 1; }
[[ "$(state_get "$SID" '.phase')" == "evaluating" ]] || { echo "FAIL: extend.sh did not reset phase"; exit 1; }
echo "PASS: extend.sh increments max_iterations and resets phase"

# 5. replan.sh
bash "$PLUGIN_ROOT/scripts/harness/replan.sh" > /dev/null
[[ "$(state_get "$SID" '.iteration')" == "0" ]] || { echo "FAIL: replan iter"; exit 1; }
[[ "$(state_get "$SID" '.max_iterations')" == "20" ]] || { echo "FAIL: replan max"; exit 1; }
[[ "$(state_get "$SID" '.phase')" == "planning" ]] || { echo "FAIL: replan phase"; exit 1; }
echo "PASS: replan.sh resets iter/max/phase"

# 6. get_result.sh
echo '{"verdict":"pass","summary":"test"}' > "$TEST_STATE/verdict.json"
out="$(bash "$PLUGIN_ROOT/scripts/harness/get_result.sh" evaluator)"
echo "$out" | grep -q '"verdict": "pass"' || { echo "FAIL: get_result evaluator"; exit 1; }
echo "PASS: get_result.sh reads result file"

echo "All harness script tests passed."
