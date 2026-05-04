---
description: Bootstrap the current project with agent-harness — copies scripts/checks, instantiates config.toml and project-context.md from templates, and merges allowlist entries into .claude/settings.json.
---

Run: `bash "$(cat .harness/.plugin_root)/scripts/install/init.sh"`

After running, summarize the next steps the script printed (config.toml + project-context.md edits, optional CLAUDE.md addendum) and remind the user that the harness is now active and the next code change will dispatch the planner.
