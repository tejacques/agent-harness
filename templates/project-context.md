# Project Context

This file is appended to every agent-harness subagent's working context.
Read it at the start of your work and treat its contents as authoritative
project-specific guidance. Edit each section below to match your project.

## Product

<!-- What does this project do? Where is the master spec? Two or three sentences. -->

A short description of the product or library. The authoritative
specification is at `<path-to-spec>` — read it for module behavior, data
formats, external integrations, and the lifecycle of the main features.

## Module structure

<!-- The decomposition the project follows. Replace with your modules. -->

| Module | Responsibility |
|---|---|
| `<module>` | <one-line responsibility> |

When adding code, place it in the module that owns its responsibility.
New modules require a justification in the plan.

## Runtime constraints

<!-- Language version, OS requirements, system permissions, dependencies that affect testability. -->

- Language: <e.g., Python 3.11+, Node 20, Go 1.22>.
- Platform: <e.g., macOS 13+, Linux only, cross-platform>.
- System permissions: <e.g., Microphone, Screen Recording — required for X feature>.

## Testing posture

<!-- What test runner? What lints? What's untestable in this environment? -->

- Test runner: <e.g., `pytest` + `pytest-asyncio`>
- Linter: <e.g., `ruff check`>
- Reference test for style: <e.g., `tests/test_foo.py`>
- Headlessly untestable surfaces (UI, OS APIs, browser flows): the evaluator
  must accept either (a) a manual test script with verifiable observable
  output, or (b) an explicit gap with a manual test plan in the verdict
  report. "I cannot test this" is not a pass.

## Privacy and security

<!-- Data residency, API key handling, telemetry policy. -->

- <e.g., All user data stored locally only. No telemetry.>
- <e.g., API keys in `~/.config/<app>/config.toml` with 0600 permissions.>

## Conventions

<!-- Style rules, type-hint policy, comment policy, commit message style. -->

- Line length: <e.g., 100>.
- Type hints on all public APIs.
- Docstrings only when the *why* is non-obvious — names should make the *what* clear.
