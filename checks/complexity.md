---
id: complexity
name: Complexity and cognitive load
enabled: true
required: true
---

Identify excessive complexity introduced or amplified by the changes, at
every level — file size, function length, branching depth, nesting,
control flow shape, and cognitive load required to follow a change end to
end.

Flag where simplification would meaningfully improve maintainability and
propose specific, minimal reductions — name the function and the
specific simplification. Do not penalize complexity that is intrinsic to
the problem; do penalize complexity that is incidental and avoidable.

For each finding, return: the file and line range, the complexity
metric or pattern triggering the finding, and the specific simplification
proposed.
