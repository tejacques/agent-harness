#!/usr/bin/env bash
# Test runner: executes every test_*.sh in this directory, reports pass/fail
# counts, and exits non-zero if any test fails.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

pass=0
fail=0
failed_tests=()

for t in "$SCRIPT_DIR"/test_*.sh; do
    [[ -f "$t" ]] || continue
    echo "=== $(basename "$t") ==="
    if bash "$t"; then
        pass=$((pass + 1))
    else
        fail=$((fail + 1))
        failed_tests+=("$(basename "$t")")
    fi
    echo ""
done

echo "================================"
echo "TOTAL: $pass passed, $fail failed"
if (( fail > 0 )); then
    echo "Failed tests:"
    for ft in "${failed_tests[@]}"; do
        echo "  - $ft"
    done
    exit 1
fi
exit 0
