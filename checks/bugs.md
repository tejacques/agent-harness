---
id: bugs
name: Latent bugs and reliability issues
enabled: true
required: true
---

Evaluate the changes for latent bugs, unintended behavior, and reliability
issues. Consider:

- Race conditions and concurrency.
- Unhandled errors and exceptions.
- Resource leaks (file handles, sockets, locks, audio/IO buffers,
  subprocesses).
- Lifecycle and async pitfalls.
- Off-by-one and boundary errors.
- Time, timezone, daylight-saving handling.
- Encoding, serialization, and Unicode issues.
- Edge cases on empty, null, or extreme inputs.
- Unsafe assumptions about the environment (filesystem, permissions,
  network, hardware).

Treat anything plausibly broken under realistic conditions as a finding,
with a concrete reproducer or scenario when possible. For each finding,
return: the file and line, the specific issue, the scenario in which it
manifests, and the remediation.
