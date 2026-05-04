#!/usr/bin/env bash
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_test_setup.sh"
# shellcheck source=/dev/null
. "$PLUGIN_ROOT/scripts/lib/state.sh"

SID="test-stop-$$"
trap 'rm -rf "$REPO_ROOT/.harness/state/$SID"' EXIT

run() {
    bash "$PLUGIN_ROOT/scripts/hook_stop.sh" <<<"$1"
}

state_init "$SID"
input=$(jq -n --arg sid "$SID" '{session_id: $sid, hook_event_name: "Stop"}')

# 1. No code modified, phase=idle → no block
out="$(run "$input")"
if echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
    echo "FAIL: should not block when no code modified"; exit 1
fi
echo "PASS: Stop does not block on idle session"

# 2. Code modified + phase=evaluating → block
state_update "$SID" '.phase = "evaluating" | .code_modified_paths = ["src/scribe/foo.py"]'
out="$(run "$input")"
echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 || { echo "FAIL: should block: $out"; exit 1; }
echo "PASS: Stop blocks when code modified and phase != passed"

# 3. phase=passed → no block
state_update "$SID" '.phase = "passed"'
out="$(run "$input")"
if echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
    echo "FAIL: should not block on phase=passed: $out"; exit 1
fi
echo "PASS: Stop allows when phase=passed"

# 4. phase=aborted → no block
state_update "$SID" '.phase = "aborted"'
out="$(run "$input")"
if echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1; then
    echo "FAIL: should not block on phase=aborted: $out"; exit 1
fi
echo "PASS: Stop allows when phase=aborted"

# 5. phase=cap-reached → block with cap message
state_update "$SID" '.phase = "cap-reached"'
out="$(run "$input")"
echo "$out" | jq -e '.decision == "block"' >/dev/null 2>&1 || { echo "FAIL: should block on cap-reached"; exit 1; }
echo "$out" | jq -e '.reason | contains("cap")' >/dev/null 2>&1 || { echo "FAIL: cap-reached reason should mention cap"; exit 1; }
echo "PASS: Stop blocks with cap message on phase=cap-reached"

# 6. UTF-8 truncation: a long report with multibyte characters near the cut
#    should produce valid UTF-8 in the reason field.
mkdir -p "$REPO_ROOT/.harness/state/$SID"
# 1499 bytes of ASCII pad + a 3-byte UTF-8 character (€ = E2 82 AC)
printf 'X%.0s' $(seq 1499) > "$REPO_ROOT/.harness/state/$SID/verdict-001.md"
printf '\xe2\x82\xac' >> "$REPO_ROOT/.harness/state/$SID/verdict-001.md"
state_update "$SID" '.phase = "evaluating" | .code_modified_paths = ["src/scribe/foo.py"] | .history = [{iter: 1, verdict: "fail", report: "verdict-001.md", open_gaps: 1}]'
out="$(run "$input")"
reason="$(echo "$out" | jq -r '.reason')"
# The reason field should be valid UTF-8 (no orphan bytes / no replacement chars from corruption).
# We test by re-encoding with iconv -c and comparing length: if there were invalid bytes, the
# round-trip output would differ.
roundtrip="$(echo "$reason" | iconv -c -f UTF-8 -t UTF-8)"
[[ "$reason" == "$roundtrip" ]] || { echo "FAIL: reason has invalid UTF-8 (orphan bytes after truncation)"; exit 1; }
echo "PASS: Stop hook truncation does not produce invalid UTF-8"

echo "All stop hook tests passed."
