#!/usr/bin/env bash
# Bootstrap a project with the agent-harness.
#
# Idempotent: safe to re-run. Existing user-edited files (config.toml,
# project-context.md, .gitignore, settings.json) are preserved; only
# scripts/, checks/, and missing entries are touched.
#
# Run from the consuming project's root via:
#   bash "$(cat .harness/.plugin_root)/scripts/install/init.sh"

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"

if [[ ! -d "$PROJECT_ROOT" ]]; then
    echo "ERROR: project root not found: $PROJECT_ROOT" >&2
    exit 1
fi

cd "$PROJECT_ROOT"

# 1. Create destination directories ---------------------------------------
DEST=".claude/agent-harness"
mkdir -p "$DEST/scripts" "$DEST/checks" ".claude/commands" ".harness"

# 2. Copy plugin scripts (always overwrite — these are the live runtime) --
#    This keeps the project copy in sync with the plugin version on every init.
rm -rf "$DEST/scripts/lib" "$DEST/scripts/harness"
cp -r "$PLUGIN_ROOT/scripts/lib" "$DEST/scripts/lib"
cp -r "$PLUGIN_ROOT/scripts/harness" "$DEST/scripts/harness"

# 3. Copy check rubrics (always overwrite — controlled by plugin) ---------
rm -rf "$DEST/checks"
cp -r "$PLUGIN_ROOT/checks" "$DEST/checks"

# 4. Instantiate config.toml from template (only if missing) --------------
if [[ ! -f "$DEST/config.toml" ]]; then
    cp "$PLUGIN_ROOT/templates/config.toml" "$DEST/config.toml"
    echo "Created $DEST/config.toml from template — review and edit code_paths and required_commands."
fi

# 5. Instantiate project-context.md from template (only if missing) -------
if [[ ! -f "$DEST/project-context.md" ]]; then
    cp "$PLUGIN_ROOT/templates/project-context.md" "$DEST/project-context.md"
    echo "Created $DEST/project-context.md from template — fill in project-specific guidance for the subagents."
fi

# 6. Plugin-version stamp -------------------------------------------------
PLUGIN_VERSION="$(jq -r '.version // "unknown"' "$PLUGIN_ROOT/.claude-plugin/plugin.json" 2>/dev/null || echo unknown)"
echo "$PLUGIN_VERSION" > "$DEST/.plugin-version"

# 7. Add .harness/ to .gitignore (idempotent) ----------------------------
if [[ -f .gitignore ]]; then
    if ! grep -qE '^\.harness/?$' .gitignore; then
        printf '\n# agent-harness state (per-session)\n.harness/\n' >> .gitignore
        echo "Added .harness/ to .gitignore."
    fi
else
    printf '# agent-harness state (per-session)\n.harness/\n' > .gitignore
    echo "Created .gitignore with .harness/."
fi

# 8. Merge allowlist entries into .claude/settings.json -------------------
SETTINGS=".claude/settings.json"
SNIPPET="$PLUGIN_ROOT/templates/settings-allowlist.json"
if [[ ! -f "$SNIPPET" ]]; then
    echo "WARN: missing $SNIPPET — skipping settings.json merge." >&2
else
    if [[ -f "$SETTINGS" ]]; then
        # Merge: union of permissions.allow arrays.
        tmp="$(mktemp)"
        jq --slurpfile add "$SNIPPET" '
            .permissions = (.permissions // {}) |
            .permissions.allow = ((.permissions.allow // []) + ($add[0].permissions.allow // []) | unique)
        ' "$SETTINGS" > "$tmp"
        mv "$tmp" "$SETTINGS"
        echo "Merged agent-harness allowlist entries into $SETTINGS."
    else
        cp "$SNIPPET" "$SETTINGS"
        echo "Created $SETTINGS with agent-harness allowlist entries."
    fi
fi

# 9. Print next steps -----------------------------------------------------
cat <<EOF

agent-harness initialized at $DEST.

Plugin version: $PLUGIN_VERSION

Next steps:
  1. Edit $DEST/config.toml — set required_commands (e.g., "pytest", "npm test")
     and code_paths globs that count as a "code change" for the Stop-hook gate.
  2. Edit $DEST/project-context.md — fill in project-specific guidance the
     subagents will treat as authoritative.
  3. (Optional) Append the orchestrator-contract section from
     $PLUGIN_ROOT/templates/claude-md-snippet.md to your project's CLAUDE.md so
     the main agent knows it's the orchestrator.
  4. Re-run any code change request — the harness will dispatch planner →
     builder → evaluator. Use /agent-harness-status, /agent-harness-on, and
     /agent-harness-off to inspect or bypass.
EOF
