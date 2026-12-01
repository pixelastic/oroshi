---
name: review
description: Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to "review since X". Reviews changes along two axes — Code Review (does the code follow this repo's documented coding standards?) and Spec Review (does the code match the originating issue/PRD?). Runs both axes as parallel sub-agents and reports them side by side.
---

# Review

## Overview

Two-axis review of the diff between `HEAD` and a fixed point. Both axes run as
parallel sub-agents so they don't pollute each other's context, then this skill
aggregates their findings. A Haiku shadow of each axis runs alongside and saves
its report to disk, so Haiku can be compared with Sonnet later.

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

### Step 2 — Snapshot the inputs

**Goal:** Keep the diff and the spec, so the review can be replayed later.

**Exit criterion:** The shadow directory holds `diff.txt` and the spec copy.

1. Set `shadow` to
   `$OROSHI_FOLDER_STATE/review-shadow/<YYYY-MM-DDTHHMMSS>-<worktree>`, where
   `<worktree>` is `basename "$(git rev-parse --show-toplevel)"`. Create it.
2. Run `review-diff <args> > <shadow>/diff.txt` via Bash. Do not read the file.
3. Copy the `spec:` file to `<shadow>/spec.md`.

### Step 3 — Spawn sub-agents

**Goal:** Run Code Review and Spec Review in parallel without polluting each
other's context. Run a Haiku shadow of each axis to compare its quality with
Sonnet.

**Exit criterion:** The two Sonnet sub-agents have returned their reports. The
two shadow sub-agents have returned the fixed reply.

Send a single message with four `Agent` tool calls. Use the `general-purpose`
subagent for all four.

| Agent                | Brief                             | Description          | `model` | Report file               |
| -------------------- | --------------------------------- | -------------------- | ------- | ------------------------- |
| Code Review          | `references/code-agent.md`        | `Code review`        | (unset) | `<shadow>/sonnet-code.md` |
| Spec Review          | `references/spec-agent.md`        | `Spec review`        | (unset) | `<shadow>/sonnet-spec.md` |
| Code Review (shadow) | `references/code-agent-shadow.md` | `Code review shadow` | `haiku` | `<shadow>/haiku-code.md`  |
| Spec Review (shadow) | `references/spec-agent-shadow.md` | `Spec review shadow` | `haiku` | `<shadow>/haiku-spec.md`  |

Every prompt follows its brief and adds: "Write your final report to
`<report file>`."

The shadow briefs forbid any repo modification and end with a fixed reply
(`No relevant output. Use the output from the <axis> Review agent.`), which
tells the caller to use the Sonnet report instead.

The shadow reports are for later comparison only. Never read them, display them
or act on them.

### Step 4 — Aggregate

**Goal:** Present both reports side by side without merging or reranking.

**Exit criterion:** Both reports displayed; one-line summary given.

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

| Rationalization                                             | Reality                                                                    |
| ----------------------------------------------------------- | -------------------------------------------------------------------------- |
| "The two findings overlap, I'll merge them into one report" | Merged reports hide which axis a finding belongs to. Keep them separate.   |
| "Spec findings are minor, not worth reporting"              | Spec drift compounds. Report everything; let the user dismiss.             |
| "The Haiku shadow found something, I'll fix it too"         | Shadow reports are unproven. Never read them, display them or act on them. |

## Checklist

- [ ] Args determined from user intent
- [ ] `diff.txt` and `spec.md` saved in the shadow directory
- [ ] Four sub-agents spawned in a single parallel message (two Sonnet, two
      Haiku shadows)
- [ ] Each sub-agent ran `review-diff` itself — no diff pasted inline
- [ ] Shadow reports not read, displayed or acted on
- [ ] Reports presented under separate `## Code Review` and `## Spec Review`
      headings
- [ ] One-line summary at the end
