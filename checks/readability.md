---
id: readability
name: Readability and intention-revealing code
enabled: true
required: true
---

Assess whether the code is clear and intention-revealing to a future
maintainer who lacks today's context. Evaluate naming, structure, control
flow shape, and the presence (or absence) of comments where the *why* is
non-obvious. Flag inconsistencies with surrounding style and conventions.

The standard is: would a competent engineer unfamiliar with this PR
understand what each change is doing and why on first read? If the
answer is no, identify the specific names, structures, or comments that
would close the gap.

For each finding, return: the file and line, the specific readability
issue, and the proposed change (rename, restructure, comment).
