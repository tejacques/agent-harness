#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-context-$$"
TEST_STATE="$REPO_ROOT/.harness/state/$SID"
TRANSCRIPT="$(mktemp)"
trap 'rm -rf "$TEST_STATE" "$TRANSCRIPT"' EXIT

jq -n --arg sid "$SID" '{session_id: $sid}' > "$TRANSCRIPT"
export CLAUDE_TRANSCRIPT_PATH="$TRANSCRIPT"

state_init "$SID"

assert_jq_eq() {
    local script="$1" jq_filter="$2" expected="$3" label="$4"
    local out got
    out="$(bash "$PLUGIN_ROOT/scripts/harness/$script")"
    got="$(echo "$out" | jq -r "$jq_filter")"
    [[ "$got" == "$expected" ]] || { echo "FAIL: $label — expected '$expected', got '$got'"; exit 1; }
    echo "PASS: $label"
}

# get_session_id.sh just prints the sid
got="$(bash "$PLUGIN_ROOT/scripts/harness/get_session_id.sh")"
[[ "$got" == "$SID" ]] || { echo "FAIL: get_session_id — got '$got'"; exit 1; }
echo "PASS: get_session_id.sh prints session id"

# state_dir.sh prints the state dir absolute path
got="$(bash "$PLUGIN_ROOT/scripts/harness/state_dir.sh")"
[[ "$got" == "$TEST_STATE" ]] || { echo "FAIL: state_dir — got '$got'"; exit 1; }
echo "PASS: state_dir.sh prints absolute state dir"

# get_planner_context.sh emits valid JSON with expected keys
out="$(bash "$PLUGIN_ROOT/scripts/harness/get_planner_context.sh")"
echo "$out" | jq -e 'has("session_id") and has("state_dir") and has("result_file") and has("is_replan") and has("iteration")' > /dev/null \
    || { echo "FAIL: get_planner_context missing keys: $out"; exit 1; }
echo "PASS: get_planner_context.sh emits expected keys"
assert_jq_eq get_planner_context.sh '.is_replan' "false" "planner is_replan=false on first plan"

# get_builder_context.sh emits required_commands array
out="$(bash "$PLUGIN_ROOT/scripts/harness/get_builder_context.sh")"
echo "$out" | jq -e '.required_commands | type == "array"' > /dev/null \
    || { echo "FAIL: get_builder_context required_commands not array"; exit 1; }
echo "PASS: get_builder_context.sh required_commands is array"

# get_evaluator_context.sh has next_iteration = iteration + 1
out="$(bash "$PLUGIN_ROOT/scripts/harness/get_evaluator_context.sh")"
ni="$(echo "$out" | jq -r '.next_iteration')"
i="$(echo "$out" | jq -r '.iteration')"
[[ "$ni" == "$((i+1))" ]] || { echo "FAIL: next_iteration arithmetic"; exit 1; }
echo "PASS: get_evaluator_context.sh next_iteration = iteration+1"

# list_checks.sh returns at least one enabled check
n="$(bash "$PLUGIN_ROOT/scripts/harness/list_checks.sh" | wc -l)"
[[ "$n" -ge 1 ]] || { echo "FAIL: list_checks returned no enabled checks"; exit 1; }
echo "PASS: list_checks.sh returns enabled checks (n=$n)"

# Q&A protocol scripts ----------------------------------------------------

# check_question.sh outputs nothing when no question.json exists
rm -f "$TEST_STATE/question.json" "$TEST_STATE/answer.json"
out="$(bash "$PLUGIN_ROOT/scripts/harness/check_question.sh")"
[[ -z "$out" ]] || { echo "FAIL: check_question.sh should be empty when no question — got '$out'"; exit 1; }
echo "PASS: check_question.sh emits nothing when no question pending"

# write_answer.sh writes a valid JSON answer with the given string
bash "$PLUGIN_ROOT/scripts/harness/write_answer.sh" "Option A" > /dev/null
[[ -f "$TEST_STATE/answer.json" ]] || { echo "FAIL: write_answer.sh did not create answer.json"; exit 1; }
got="$(jq -r '.answer' "$TEST_STATE/answer.json")"
[[ "$got" == "Option A" ]] || { echo "FAIL: answer.json mismatched — got '$got'"; exit 1; }
jq -e 'has("answered_at")' "$TEST_STATE/answer.json" > /dev/null \
    || { echo "FAIL: answer.json missing answered_at"; exit 1; }
echo "PASS: write_answer.sh writes valid JSON answer"

# write_answer.sh fails with no argument
if bash "$PLUGIN_ROOT/scripts/harness/write_answer.sh" 2>/dev/null; then
    echo "FAIL: write_answer.sh should have failed with no argument"; exit 1
fi
echo "PASS: write_answer.sh rejects missing argument"

# check_question.sh outputs the JSON when a question.json is placed
jq -n '{question: "Pick one?", options: ["A","B"], recommended: "A", context: "test"}' \
    > "$TEST_STATE/question.json"
out="$(bash "$PLUGIN_ROOT/scripts/harness/check_question.sh")"
[[ -n "$out" ]] || { echo "FAIL: check_question.sh empty when question present"; exit 1; }
got="$(echo "$out" | jq -r '.recommended')"
[[ "$got" == "A" ]] || { echo "FAIL: check_question.sh JSON mismatch — got '$got'"; exit 1; }
echo "PASS: check_question.sh prints question.json when present"

# clear_qa.sh removes both files
bash "$PLUGIN_ROOT/scripts/harness/clear_qa.sh" > /dev/null
[[ ! -f "$TEST_STATE/question.json" ]] || { echo "FAIL: clear_qa.sh did not remove question.json"; exit 1; }
[[ ! -f "$TEST_STATE/answer.json" ]] || { echo "FAIL: clear_qa.sh did not remove answer.json"; exit 1; }
echo "PASS: clear_qa.sh removes question.json and answer.json"

# write_question.sh -------------------------------------------------------

# write_question.sh with valid JSON → file created with that JSON
rm -f "$TEST_STATE/question.json"
VALID_Q='{"question":"Pick one?","options":["A","B"],"recommended":"A","context":"why"}'
bash "$PLUGIN_ROOT/scripts/harness/write_question.sh" "$VALID_Q" > /dev/null
[[ -f "$TEST_STATE/question.json" ]] || { echo "FAIL: write_question.sh did not create question.json"; exit 1; }
got="$(jq -r '.recommended' "$TEST_STATE/question.json")"
[[ "$got" == "A" ]] || { echo "FAIL: write_question.sh content mismatch — got '$got'"; exit 1; }
echo "PASS: write_question.sh writes valid JSON question"

# write_question.sh with invalid JSON → exits non-zero, no file
rm -f "$TEST_STATE/question.json"
if bash "$PLUGIN_ROOT/scripts/harness/write_question.sh" "not valid json" 2>/dev/null; then
    echo "FAIL: write_question.sh should have failed on invalid JSON"; exit 1
fi
[[ ! -f "$TEST_STATE/question.json" ]] || { echo "FAIL: write_question.sh wrote file despite invalid JSON"; exit 1; }
echo "PASS: write_question.sh rejects invalid JSON"

# write_question.sh with missing arg → exits non-zero with usage
out="$(bash "$PLUGIN_ROOT/scripts/harness/write_question.sh" 2>&1 1>/dev/null)" && rc=0 || rc=$?
[[ "$rc" -ne 0 ]] || { echo "FAIL: write_question.sh should have failed with missing arg"; exit 1; }
echo "$out" | grep -qi "usage" || { echo "FAIL: write_question.sh usage missing — got '$out'"; exit 1; }
echo "PASS: write_question.sh rejects missing argument with usage"

echo "All subagent context script tests passed."
