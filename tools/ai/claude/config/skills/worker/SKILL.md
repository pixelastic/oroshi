---
name: worker
description: Use when user asks to hand a task to a worker, or to delegate a task to a separate agent. Writes a brief with a Goal, Decisions, Files and a Done criterion, and opens a new Kitty tab with its own Claude session, which does the task and ends with a written result.
---

# Worker

## Overview

Delegate one task to an agent in a new Kitty tab, in the current directory, with
no worktree. The worker reads the brief, does the task, and never commits. It
ends with a short result that the main session reads through `/worker-update`.

A worker is not a tangent. A tangent is a discussion with a conclusion. A worker
is a task with a result.

---

## Core Workflow

### Step 1 — Write the brief

**Goal:** Give the worker just enough to do the task, with no history copied.

**Exit criterion:** Brief written at
`~/local/tmp/oroshi/claude/workers/<slug>.md`.

- **Slug:** derive a kebab-case slug of at most 2 words from the task.
- Follow `references/template.md`.
- Copy **[VERBATIM]** sections word-for-word; fill in **[DYNAMIC]** sections
  from the conversation.
- Reference files by path. Never copy their content.

### Step 2 — Start the worker

**Goal:** Open the tab.

**Exit criterion:** `worker-start` succeeded.

Run `worker-start <filepath>` once per brief. For several tasks, write one brief
per task and run `worker-start` once for each. Then output: "Worker opened in
tab `<slug>`".

---

## Common Rationalizations

| Rationalization                                    | Reality                                                        |
| -------------------------------------------------- | -------------------------------------------------------------- |
| "I'll paste the conversation so far, it's safer"   | The brief must stay short. Reference files and state the goal. |
| "I'll put two tasks in one worker"                 | One worker, one task. Open two workers instead.                |
| "The brief file is enough, no need for the script" | Without `worker-start`, no state folder and no tab exist.      |
| "I'll tell the worker to commit when it is done"   | The worker never commits. The user commits.                    |

---

## Checklist

- [ ] Slug derived (at most 2 words, kebab-case)
- [ ] Brief at `~/local/tmp/oroshi/claude/workers/<slug>.md`
- [ ] `## Agent Instructions` section is verbatim and first in the brief
- [ ] Brief holds the Goal, Decisions, Files, Done criterion and Constraints
      sections, with no copied history
- [ ] Brief states the `result.md` format
- [ ] Files referenced by path, not duplicated
- [ ] `worker-start <filepath>` run once per brief
- [ ] Output "Worker opened in tab `<slug>`"
