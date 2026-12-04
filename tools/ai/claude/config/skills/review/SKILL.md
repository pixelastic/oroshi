---
name: review
description: Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to "review since X". Reviews changes along two axes — Code Review (does the code follow this repo's documented coding standards?) and Spec Review (does the code match the originating issue/PRD?). Runs both axes as parallel sub-agents and reports them side by side.
---

# Review

## Overview

Two-axis review of the diff between `HEAD` and a fixed point. Both axes run as
parallel sub-agents so they don't pollute each other's context, then this skill
aggregates their findings. Each sub-agent writes its report to a file in a run
folder.

## Core Workflow

### Step 1 — Determine args

**Goal:** Resolve named params into `review-diff` args and spec path.

**Exit criterion:** `ref:` and `spec:` resolved; ready to pass to sub-agents.

| Param         | Meaning                                                               |
| ------------- | --------------------------------------------------------------------- |
| `ref:<ref>`   | Diff base; passed to `review-diff`                                    |
| `spec:<path>` | Path to the spec file (issue or PRD); passed to the Spec Review agent |

**`ref:` values:**

| Value                | `review-diff` args                              |
| -------------------- | ----------------------------------------------- |
| `ref:dirty`          | All dirty files in repo                         |
| `ref:worktree`       | All changed files since start of worktree       |
| `ref:<branch>`       | All changed files since start of `<branch>`     |
| `ref:<commit>`       | All changed files in `<commit>`                 |
| `ref:<start>..<end>` | All changed files between `<start>` and `<end>` |

If `spec:` or `ref:` is absent and cannot be inferred from context, ask the user
— do not silently infer.

### Step 2 — Start the run

**Goal:** Create the run folder holding the diff and the spec copy.

**Exit criterion:** `runFolder` holds the path printed by `review-start`.

Run `review-start <ref> <spec>` via Bash, with the resolved `ref:` and `spec:`
values. Keep the folder path it prints as `runFolder`. Do not read the files in
it.

### Step 3 — Spawn sub-agents

**Goal:** Run Code Review and Spec Review in parallel without polluting each
other's context.

**Exit criterion:** The two sub-agents have returned.

Send a single message with two `Agent` tool calls. Use the `general-purpose`
subagent for both. Do not set `model`.

| Agent       | Brief                      | Description   | Report file                  |
| ----------- | -------------------------- | ------------- | ---------------------------- |
| Code Review | `references/code-agent.md` | `Code review` | `<runFolder>/review-code.md` |
| Spec Review | `references/spec-agent.md` | `Spec review` | `<runFolder>/review-spec.md` |

Every prompt follows its brief and adds: "Write your final report to
`<report file>`."

The reply of each sub-agent is not used. The report file is the output.

### Step 4 — Aggregate

**Goal:** Present both reports side by side without merging or reranking.

**Exit criterion:** Both reports displayed; one-line summary given.

1. Run `review-end <runFolder>` via Bash. It prints the code report path, then
   the spec report path. If it fails, a report is missing: tell the user which
   one and stop.
2. Read the two report files.

Present the two reports under `## Code Review` and `## Spec Review` headings,
verbatim or lightly cleaned. Do **not** merge or rerank findings — the two axes
are deliberately separate.

End with a one-line summary: total findings per axis, and the worst single issue
(if any) flagged.

### Step 5 — Handback

**Goal:** Return control to the calling context.

**Exit criterion:** Caller workflow resumed, or session ended.

- If this skill was invoked by another skill (e.g. `/ralph`):
  - Resume the calling skill's workflow immediately
  - Do not stop, do not wait for user input, do not end your turn.
- If this review was the only task requested:
  - Stop here and wait for user input.

## Common Rationalizations

| Rationalization                                             | Reality                                                                  |
| ----------------------------------------------------------- | ------------------------------------------------------------------------ |
| "The two findings overlap, I'll merge them into one report" | Merged reports hide which axis a finding belongs to. Keep them separate. |
| "Spec findings are minor, not worth reporting"              | Spec drift compounds. Report everything; let the user dismiss.           |

## Checklist

- [ ] Args determined from user intent
- [ ] `review-start` ran first and its folder path was kept
- [ ] Two sub-agents spawned in a single parallel message, with no `model`
- [ ] Each sub-agent ran `review-diff` itself — no diff pasted inline
- [ ] `review-end` ran after the sub-agents returned
- [ ] Reports presented under separate `## Code Review` and `## Spec Review`
      headings
- [ ] One-line summary at the end
