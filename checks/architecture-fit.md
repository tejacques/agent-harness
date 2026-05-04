---
id: architecture-fit
name: Architectural fit and design integrity
enabled: true
required: true
---

Evaluate whether the changes are well-architected and consistent with the
project's established design intent and patterns. Look for coupling that
should not exist, leaky abstractions, misplaced responsibilities, drift
from existing module boundaries, duplication of concerns, and signs of
structural decay. Where issues exist, provide concrete, named refactor
guidance — name the function or module and the specific change. Do not
provide vague aesthetic feedback.

The bar is whether a future contributor can extend this code without
inheriting confusion. If the architecture is becoming messy, say so
explicitly and propose how to improve it before this change is accepted.

For each finding, return: the file or module, the specific issue, the
concrete refactor that would resolve it.
