---
id: functional-acceptance
name: Functional acceptance criteria
enabled: true
required: true
---

For each acceptance criterion in the plan file, produce direct evidence
the requirement is met. The evidence must be reproducible: an exact
command and its output, a specific file and lines that fulfill the
criterion, an MCP call and its response, a test name and the line of
code it exercises, or any other concrete demonstration.

"Appears implemented," "looks correct," and "the code is structured to
do this" are never acceptable as evidence. If a criterion's proof can
only be obtained by running something and you cannot run it in this
environment, surface that as a gap with a concrete manual test plan —
not as a pass.

Scope: completeness of proof per acceptance criterion. Do not evaluate
the health of the test suite as a whole here — that is `tests-pass`.

For each criterion, return:
- `criterion_id` — the numbered identifier from the plan.
- `status` — `pass` if reproducible evidence is in hand; `fail` otherwise.
- `evidence` — the command + output, file:lines, or MCP call + response.
- `gap` — when failing: a specific statement of what is missing and what
  the builder needs to do to satisfy the criterion.
