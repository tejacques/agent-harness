---
id: security
name: Security
enabled: true
required: true
---

Comprehensively evaluate the changes for security issues against industry
standards (OWASP Top 10, CWE common weaknesses, secure-coding norms
appropriate to the language and runtime). Cover at minimum:

- Authentication and authorization correctness.
- Secret and credential handling (in code, in logs, in error messages,
  on disk, in environment).
- Input validation and trust boundaries.
- Injection vectors (shell, SQL, template, deserialization, command).
- Transport and at-rest encryption.
- Dependency and supply-chain risks (new packages, version pins).
- Privilege scope and least-privilege adherence.
- Data exposure in logs, errors, telemetry, or remote calls.

Do not narrow the scope to the obvious — surface anything plausibly
exploitable or imprudent. For each finding, return: the file and line,
the specific issue, the relevant standard or weakness identifier, and
the concrete remediation.
