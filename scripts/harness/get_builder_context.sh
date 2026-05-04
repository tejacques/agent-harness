#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/../lib/state.sh"
. "$SCRIPT_DIR/../lib/session.sh"
. "$SCRIPT_DIR/../lib/config.sh"
SID="$(detect_session_id)" || exit 1
state_init "$SID"

SDIR="$(state_dir "$SID")"
ITER="$(state_get "$SID" '.iteration')"

# Required commands array from config.toml
REQ_CMDS_JSON="$(python3 -c "
import json, tomllib, pathlib, sys
p = pathlib.Path('$(config_file_path)')
if not p.exists():
    print('[]'); sys.exit(0)
with p.open('rb') as f:
    d = tomllib.load(f)
print(json.dumps(d.get('builder', {}).get('required_commands', [])))
")"

# Prior verdict (only relevant for iteration > 1)
PRIOR_VERDICT="null"
if [[ -f "$SDIR/verdict.json" ]]; then
    PRIOR_VERDICT="\"$SDIR/verdict.json\""
fi

cat <<EOF
{
  "session_id": "$SID",
  "state_dir": "$SDIR",
  "result_file": "$SDIR/builder-report.json",
  "plan_path": $(jq -n --arg v "$(state_get "$SID" '.plan_path')" 'if $v == "null" then null else $v end'),
  "spec_path": $(jq -n --arg v "$(state_get "$SID" '.spec_path')" 'if $v == "null" then null else $v end'),
  "branch_name": $(jq -n --arg v "$(state_get "$SID" '.branch_name')" 'if $v == "null" then null else $v end'),
  "iteration": $ITER,
  "prior_verdict": $PRIOR_VERDICT,
  "required_commands": $REQ_CMDS_JSON
}
EOF
