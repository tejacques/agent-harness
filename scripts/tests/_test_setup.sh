#!/usr/bin/env bash
# Common test setup sourced by every test_*.sh.
#
# Sets up:
#   PLUGIN_ROOT  — the agent-harness checkout (the plugin under test).
#   TEST_ROOT    — a fresh tmpdir treated as the consuming project for this test.
#   REPO_ROOT    — alias for TEST_ROOT (backward-compat with the original tests).
#   CLAUDE_PROJECT_DIR — exported so the lib's state_project_root() resolves.
#
# Populates TEST_ROOT/.claude/agent-harness/ with a copy of the plugin's
# checks/ so list_checks.sh and the evaluator-context script find rubrics.
#
# Registers a trap that wipes TEST_ROOT on EXIT.

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TEST_ROOT="$(mktemp -d)"
mkdir -p "$TEST_ROOT/.claude/agent-harness"
if [[ -d "$PLUGIN_ROOT/checks" ]]; then
    cp -r "$PLUGIN_ROOT/checks" "$TEST_ROOT/.claude/agent-harness/checks"
fi
export CLAUDE_PROJECT_DIR="$TEST_ROOT"
REPO_ROOT="$TEST_ROOT"
cd "$TEST_ROOT"
trap 'rm -rf "$TEST_ROOT"' EXIT
