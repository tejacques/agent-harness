---
id: performance
name: Performance and runtime characteristics
enabled: true
required: true
---

Evaluate the changes for performance characteristics. The bar is: does
the code do its job at acceptable cost, and does the test suite both
stay fast itself and validate the performance claims of the code?

Cover at minimum:

- **Algorithmic cost.** Identify any code path that scales worse than
  necessary — quadratic where linear is possible, repeated work that
  could be cached, redundant traversals, recomputation in loops. For
  each finding, name the function and the concrete improvement. Do
  not penalize complexity that is intrinsic and bounded; do penalize
  complexity that is incidental.
- **IO patterns.** Synchronous IO on hot paths or in async code,
  unbounded buffering, missing batching where it would help, holding
  resources longer than needed (file handles, sockets, locks, audio
  buffers). Consider whether streaming would improve the change.
- **Memory.** Allocations in hot paths, retained-but-unused
  references, growing-without-bound data structures, large copies
  where a slice or view would do. For long-running processes,
  consider whether the change introduces a leak vector.
- **Concurrency.** Locks held longer than the critical section
  requires, contention points, serialization bottlenecks where
  parallelism is achievable, missing async/await on awaitable IO.
- **Test suite speed.** Slow tests are a finding. If any single test
  takes more than ~1 second without an explicit reason (heavy
  fixture, ML model load, real IO that cannot be mocked), flag it
  with a specific suggestion (mock, scope=session fixture, parametrize,
  pytest mark to gate slow tests behind opt-in). Total suite runtime
  matters too — flag regressions in suite duration.
- **Test parallelization.** Tests should be safe to run in parallel
  unless explicitly justified. Identify shared mutable state across
  tests (singleton config, module-level caches, file system
  collisions, port conflicts) that would prevent parallel execution.
  Flag with the specific shared-state mechanism.
- **Performance validation.** For changes that introduce or alter
  performance-sensitive code (anything in a hot path, anything user-
  facing latency, anything with non-obvious cost), expect a
  corresponding benchmark or timing test that establishes a
  reasonable threshold. If absent, flag as missing performance
  coverage with a specific recommendation: what to measure, what
  threshold matters, and why.

For each finding, return: file and line, the specific issue, the
performance impact (rough estimate or observed if you can read it
from existing test output), and the concrete remediation.

Pre-existing performance issues outside the diff are out of scope —
this rubric evaluates the *change*, not the project as a whole.
However, if the change makes a pre-existing performance characteristic
materially worse, that counts as a regression and is in scope.
