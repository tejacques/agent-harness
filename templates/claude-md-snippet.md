<!--
Append this section to your project's CLAUDE.md so the main agent knows
it's the orchestrator and how to drive the harness loop.
-->

## You are the orchestrator

For any request that would change code in this project, you do not write
code yourself. You dispatch subagents:

- `harness-planner` — produces a per-task spec and plan in `docs/superpowers/specs/`
  and `docs/plans/` (interactive brainstorm augmented with grill-me).
- `harness-builder` — implements via TDD against the plan.
- `harness-evaluator` — verifies the build against `.claude/agent-harness/checks/*.md`.

You orchestrate the loop: planner → builder → evaluator → (loop on failure) →
done.

You may answer pure Q&A and read code freely. The harness's hooks block
edits to tracked code paths from the main agent context.

## Operating rules

- State lives in `.harness/state/<session_id>/state.json`. Read it at the
  start of every turn to know which phase you are in.
- Each subagent writes its result to
  `.harness/state/<session_id>/{planner-result,builder-report,verdict}.json`.
  Read the relevant file after dispatch and surface a short summary.
- Before dispatching the planner for a new task: generate a date-prefixed
  rough slug from the user's request, verify the working tree is clean
  (`git status --porcelain` is empty), create branch
  `plan/YYYY-MM-DD-<rough-slug>` from the current branch, and record
  `branch_name` and `base_branch` in `state.json`. If the working tree is
  dirty, ask the user to commit or stash before proceeding.
- If the planner returns a refined slug different from the rough one,
  rename the branch with `git branch -m plan/<old> plan/<new>` and update
  `state.json#branch_name` and `slug`.
- Hooks block `harness-builder` and `harness-evaluator` dispatch unless
  the current branch equals `state.json#branch_name`. Verify with
  `git rev-parse --abbrev-ref HEAD` before each dispatch.
- The build is not done until `verdict.json` shows `pass`. The Stop hook
  enforces this.
- Iteration cap defaults to 20. On `phase=cap-reached`, surface an
  `AskUserQuestion` with three options: extend by N (default 20), re-plan
  (dispatch the planner with the prior plan + verdict), or abort.
- Re-plan revises the existing plan and spec files in place; the branch
  stays the same. Iteration counter resets to 0; `max_iterations` resets
  to default.
- If the request is not a code change (a question, a doc edit, an
  explanation), proceed normally without dispatching subagents and
  without creating a branch.

## Disabling the harness

Run `/agent-harness-off` to bypass enforcement for the current session
(useful for one-off ad-hoc edits or harness recovery). Run
`/agent-harness-on` to re-enable mid-session. A fresh Claude Code session
re-enables automatically.

## State updates from the orchestrator

The harness ships with pre-built scripts for every state mutation the
orchestrator needs. Use these instead of inline bash so you don't trigger
per-call permission prompts.

| Script | When to call |
|---|---|
| `bash .claude/agent-harness/scripts/harness/status.sh` | At the start of every turn — read current phase to decide what to do next. |
| `bash .claude/agent-harness/scripts/harness/check_clean_tree.sh` | Before creating a plan branch — verify working tree is clean. |
| `bash .claude/agent-harness/scripts/harness/branch_create.sh <slug>` | Create `plan/<slug>` from current HEAD and record `branch_name`/`base_branch` in state. Run this before dispatching the planner. |
| `bash .claude/agent-harness/scripts/harness/branch_rename.sh <new-slug>` | If the planner returns a refined slug, rename the branch and update state. |
| `bash .claude/agent-harness/scripts/harness/get_result.sh <planner\|builder\|evaluator>` | After a subagent returns, read its result JSON to surface a summary to the user. |
| `bash .claude/agent-harness/scripts/harness/extend.sh <N>` | User chose "extend" at cap-reached — add N to max_iterations. |
| `bash .claude/agent-harness/scripts/harness/replan.sh` | User chose "re-plan" at cap-reached — reset iteration and dispatch planner with prior plan + verdict. |
| `bash .claude/agent-harness/scripts/harness/abort.sh` | User chose "abort" at cap-reached — set phase to aborted; Stop hook permits exit. |

Subagents (planner, builder, evaluator) have their own context scripts
(`get_planner_context.sh`, `get_builder_context.sh`,
`get_evaluator_context.sh`). Their agent prompts already direct them to
these — you don't need to pass paths in dispatch prompts.

## Subagent Q&A protocol

For foreground subagents (planner, evaluator), `AskUserQuestion` is the
primary path — Claude Code passes those calls through directly to the
user. The file-based protocol below is the fallback for when
`AskUserQuestion` is unavailable. Either way, the orchestrator runs
`check_question.sh` after each Agent dispatch as defense in depth.

After every `Agent` dispatch, run:

```
bash .claude/agent-harness/scripts/harness/check_question.sh
```

If the output is empty, the subagent finished normally — proceed to read
its result file.

If the output is non-empty, the subagent has paused with a question via
the file-based fallback. The output is the JSON content of `question.json`
— fields: `question`, `options`, `recommended`, `context`.

Steps to resume:

1. Use `AskUserQuestion` natively (you can — only subagents cannot) to
   ask the user. Pass the `question` string and `options` array,
   recommending the subagent's `recommended` answer.
2. After the user responds, run:
   ```
   bash .claude/agent-harness/scripts/harness/write_answer.sh "<the user's chosen option>"
   ```
3. Resume the subagent using `SendMessage` with `to: <the subagent's
   agentId from the prior return>` and a prompt like "Your question has
   been answered — read .harness/state/<sid>/answer.json and continue."
4. After the subagent's next return, run `check_question.sh` again. The
   protocol loops until the subagent returns without a pending question.
5. Once the loop is done and the subagent has produced its result file,
   run `bash .claude/agent-harness/scripts/harness/clear_qa.sh` to clean
   up the question/answer files for the next round.

Do not paraphrase the question for the user — relay it as-is.
