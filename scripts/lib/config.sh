#!/usr/bin/env bash
# Read fields from .claude/agent-harness/config.toml via python tomllib.
# Requires: python3 ≥ 3.11.

config_file_path() {
    local root
    root="$(state_project_root)"
    echo "$root/.claude/agent-harness/config.toml"
}

# config_get <dotted.path> [default]
# Returns the value at the given dotted path, or default (or empty) if missing.
config_get() {
    local path="$1"
    local default="${2:-}"
    local file
    file="$(config_file_path)"
    if [[ ! -f "$file" ]]; then
        echo "$default"
        return
    fi
    python3 - "$file" "$path" "$default" <<'PY'
import sys, tomllib
file, path, default = sys.argv[1], sys.argv[2], sys.argv[3]
with open(file, "rb") as f:
    data = tomllib.load(f)
cur = data
for part in path.split("."):
    if isinstance(cur, dict) and part in cur:
        cur = cur[part]
    else:
        print(default)
        sys.exit(0)
if isinstance(cur, list):
    for item in cur:
        print(item)
elif isinstance(cur, bool):
    print("true" if cur else "false")
else:
    print(cur)
PY
}

# config_path_matches <relative_file_path>
# Returns 0 if the path matches any tracking.code_paths glob, else 1.
config_path_matches() {
    local rel="$1"
    local file
    file="$(config_file_path)"
    [[ -f "$file" ]] || return 1
    python3 - "$file" "$rel" <<'PY'
import fnmatch, sys, tomllib
file, rel = sys.argv[1], sys.argv[2]
with open(file, "rb") as f:
    data = tomllib.load(f)
patterns = data.get("tracking", {}).get("code_paths", [])
def matches(rel, pat):
    if fnmatch.fnmatch(rel, pat):
        return True
    if "**/" in pat and fnmatch.fnmatch(rel, pat.replace("**/", "")):
        return True
    if pat.endswith("/**") and rel.startswith(pat[:-3]):
        return True
    return False
for p in patterns:
    if matches(rel, p):
        sys.exit(0)
sys.exit(1)
PY
}
