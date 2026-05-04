---
id: tests-pass
name: Test suite health and change coverage
enabled: true
required: true
---

Discover and run the project's full automated test suite using whichever
runners and configurations the project defines. Confirm everything
passes. The required commands are listed in
`.claude/agent-harness/config.toml#builder.required_commands`; run those
and any others the project documents.

Beyond green, evaluate whether the changes are accompanied by tests that
meaningfully exercise the new or modified behavior — including edge
cases, failure paths, and regressions of nearby code. Identify behavior
that is changed but not tested.

Scope: health of the test suite as an artifact, and coverage proportional
to the change. Do not evaluate whether individual plan criteria are
proven here — that is `functional-acceptance`.

For each finding, return the failing test name (or the untested change),
the exact command and output, and a specific gap statement.
