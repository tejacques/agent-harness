---
description: Disable the agent-harness for this Claude Code session (auto-resets on session restart).
---

Run: `bash .claude/agent-harness/scripts/harness/disable.sh`

After running, warn the user that the harness is now disabled and they're free-form editing without orchestrator/builder/evaluator enforcement until they run /agent-harness-on or start a fresh session.
