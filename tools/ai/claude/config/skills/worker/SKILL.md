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

### Step 1 — Run `worker-start`

**Goal:** Create the brief, the state folder and the tab in one call.

**Exit criterion:** The command printed "Worker opened in tab `<slug>`".

Each tool call costs one model turn. Run exactly one command per worker, and do
not write the brief to a file first.

```zsh
worker-start <slug> <<'WORKER_EOF'
<brief>
WORKER_EOF
```

- **Slug:** derive a kebab-case slug of at most 2 words from the task.
- **Brief (stdin):** follow `references/template.md`.
  - Copy **[VERBATIM]** sections word-for-word; fill in **[DYNAMIC]** sections
    from the conversation.
  - Reference files by path. Never copy their content.
- **Delimiter:** always `<<'WORKER_EOF'` with the quotes. The brief needs no
  escaping.
- **Several tasks:** run one `worker-start` per task.

---

## Common Rationalizations

| Rationalization                                  | Reality                                                         |
| ------------------------------------------------ | --------------------------------------------------------------- |
| "I'll paste the conversation so far, it's safer" | The brief must stay short. Reference files and state the goal.  |
| "I'll put two tasks in one worker"               | One worker, one task. Open two workers instead.                 |
| "I'll write the brief to a file first"           | That is a second turn. `worker-start` reads stdin.              |
| "I'll tell the worker to commit when it is done" | The worker never commits. The user commits.                     |
| "The worker can list open questions at the end"  | The main session lacks context. The worker asks in its own tab. |

---

## Checklist

- [ ] Slug derived (at most 2 words, kebab-case)
- [ ] `## Agent Instructions` section is verbatim and first in the brief
- [ ] Brief holds the Goal, Decisions, Files, Done criterion and Constraints
      sections, with no copied history
- [ ] Brief states the `conclusion.md` format, with no open questions section
- [ ] Brief tells the worker to ask blocking doubts at once, and to ask the
      other doubts in one message before `conclusion.md`, in its own tab
- [ ] Files referenced by path, not duplicated
- [ ] Brief passed on stdin with `<<'WORKER_EOF'`
- [ ] One `worker-start` command per worker, no other tool call before it
